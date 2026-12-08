import Foundation
import UIKit
import PencilKit
import PDFKit

/// Formats supported for exporting Khatt Pages, Notebooks, and Boards.
public enum ExportFormat: String, CaseIterable, Identifiable, Sendable {
    case pdf = "pdf"
    case markdown = "md"
    case png = "png"

    public var id: String { rawValue }
}

/// Generates clean PDF, Markdown, and PNG exports off the UI layout loop.
public enum DocumentExportService {

    // MARK: - Markdown Export

    public static func exportMarkdown(title: String, blocks: [BlockItem]) -> String {
        let header = "# \(title)\n\n"
        let body = blocks.map(\.markdownRepresentation).joined(separator: "\n\n")
        return header + body
    }

    public static func exportNotebookMarkdown(title: String, pages: [NotebookPageModel]) -> String {
        var lines = ["# \(title)", ""]
        for page in pages {
            lines.append("## Page \(page.pageIndex + 1) (\(page.template.localizedTitle))")
            lines.append(page.ocrText.isEmpty ? "_Handwritten notes_" : page.ocrText)
            lines.append("")
        }
        return lines.joined(separator: "\n")
    }

    public static func exportBoardMarkdown(title: String, nodes: [CanvasNodeModel]) -> String {
        var lines = ["# \(title)", ""]
        for node in nodes.sorted(by: { $0.zIndex < $1.zIndex }) {
            let label = node.text.isEmpty ? node.type.localizedTitle : node.text
            lines.append("- **[\(node.type.localizedTitle)]** \(label)")
            if let url = node.urlString, !url.isEmpty {
                lines.append("  - Link: \(url)")
            }
        }
        return lines.joined(separator: "\n")
    }

    // MARK: - PDF Export

    public static func exportPagePDF(title: String, blocks: [BlockItem]) -> Data {
        let pageBounds = CGRect(x: 0, y: 0, width: 612, height: 792) // US Letter
        let margin: CGFloat = 48
        let contentWidth = pageBounds.width - margin * 2
        let renderer = UIGraphicsPDFRenderer(bounds: pageBounds)

        return renderer.pdfData { context in
            context.beginPage()
            var cursorY: CGFloat = margin

            func ensureSpace(_ needed: CGFloat) {
                if cursorY + needed > pageBounds.height - margin {
                    context.beginPage()
                    cursorY = margin
                }
            }

            let titleAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 26, weight: .bold),
                .foregroundColor: UIColor.label
            ]
            cursorY += drawWrappedText(title, at: CGPoint(x: margin, y: cursorY), width: contentWidth, attributes: titleAttrs)
            cursorY += 16

            for block in blocks {
                let text = blockDisplayString(block)
                guard !text.isEmpty else { continue }
                let attrs = attributes(for: block.type)
                let estimatedHeight = measureTextHeight(text, width: contentWidth, attributes: attrs)
                ensureSpace(estimatedHeight + 10)
                cursorY += drawWrappedText(text, at: CGPoint(x: margin, y: cursorY), width: contentWidth, attributes: attrs)
                cursorY += 10
            }
        }
    }

    public static func exportNotebookPDF(
        title: String,
        pages: [NotebookPageModel],
        pdfAssetID: String?
    ) async -> Data {
        let pageBounds = CGRect(x: 0, y: 0, width: 612, height: 792)
        let renderer = UIGraphicsPDFRenderer(bounds: pageBounds)

        var sourcePDF: PDFDocument?
        if let pdfAssetID, let pdfData = await AssetStoreManager.shared.loadAsset(id: pdfAssetID) {
            sourcePDF = PDFDocument(data: pdfData)
        }

        var drawings: [UUID: PKDrawing] = [:]
        for page in pages {
            if let data = await AssetStoreManager.shared.loadAsset(id: page.strokeAssetID),
               let drawing = try? PKDrawing(data: data) {
                drawings[page.id] = drawing
            }
        }

        return renderer.pdfData { context in
            for page in pages {
                context.beginPage()
                let cg = context.cgContext

                if let pdfIdx = page.pdfPageIndex, let pdfPage = sourcePDF?.page(at: pdfIdx) {
                    cg.saveGState()
                    UIColor.white.setFill()
                    cg.fill(pageBounds)
                    let media = pdfPage.bounds(for: .mediaBox)
                    let scale = min(pageBounds.width / max(media.width, 1), pageBounds.height / max(media.height, 1))
                    cg.translateBy(x: 0, y: pageBounds.height)
                    cg.scaleBy(x: scale, y: -scale)
                    pdfPage.draw(with: .mediaBox, to: cg)
                    cg.restoreGState()
                } else {
                    drawPaperTemplate(page.template, in: pageBounds, cgContext: cg)
                }

                if let drawing = drawings[page.id], !drawing.bounds.isEmpty {
                    let inkImage = drawing.image(from: pageBounds, scale: 2.0)
                    inkImage.draw(in: pageBounds)
                }
            }
        }
    }

    public static func exportBoardPDF(title: String, nodes: [CanvasNodeModel], connectors: [CanvasConnectorModel]) -> Data {
        let pageBounds = CGRect(x: 0, y: 0, width: 1024, height: 768)
        let renderer = UIGraphicsPDFRenderer(bounds: pageBounds)

        return renderer.pdfData { context in
            context.beginPage()
            let image = exportBoardImage(nodes: nodes, connectors: connectors, targetSize: pageBounds.size)
            image.draw(in: pageBounds)
        }
    }

    // MARK: - PNG Image Export

    public static func exportNotebookPagePNG(
        page: NotebookPageModel,
        size: CGSize = CGSize(width: 1224, height: 1584)
    ) async -> Data? {
        var drawing: PKDrawing?
        if let data = await AssetStoreManager.shared.loadAsset(id: page.strokeAssetID) {
            drawing = try? PKDrawing(data: data)
        }

        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { ctx in
            let bounds = CGRect(origin: .zero, size: size)
            drawPaperTemplate(page.template, in: bounds, cgContext: ctx.cgContext)
            if let drawing, !drawing.bounds.isEmpty {
                let ink = drawing.image(from: bounds, scale: 1.0)
                ink.draw(in: bounds)
            }
        }
        return image.pngData()
    }

    public static func exportBoardPNG(nodes: [CanvasNodeModel], connectors: [CanvasConnectorModel]) -> Data? {
        exportBoardImage(nodes: nodes, connectors: connectors, targetSize: CGSize(width: 1200, height: 900)).pngData()
    }

    public static func exportPagePNG(title: String, blocks: [BlockItem]) -> Data? {
        let size = CGSize(width: 800, height: 1000)
        let margin: CGFloat = 48
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { _ in
            UIColor(hex: "#FBFAF7").setFill()
            UIRectFill(CGRect(origin: .zero, size: size))

            var y: CGFloat = margin
            let titleAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 28, weight: .bold),
                .foregroundColor: UIColor(hex: "#14161A")
            ]
            y += drawWrappedText(title, at: CGPoint(x: margin, y: y), width: size.width - margin * 2, attributes: titleAttrs)
            y += 16

            for block in blocks.prefix(24) {
                let text = blockDisplayString(block)
                guard !text.isEmpty else { continue }
                let attrs = attributes(for: block.type)
                y += drawWrappedText(text, at: CGPoint(x: margin, y: y), width: size.width - margin * 2, attributes: attrs)
                y += 10
                if y > size.height - margin { break }
            }
        }
        return image.pngData()
    }

    /// Writes exported data to a temporary file URL suitable for UIActivityViewController.
    public static func writeTempFile(data: Data, filename: String) -> URL? {
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        do {
            try data.write(to: tempURL, options: .atomic)
            return tempURL
        } catch {
            return nil
        }
    }

    // MARK: - Rendering Primitives

    private static func exportBoardImage(
        nodes: [CanvasNodeModel],
        connectors: [CanvasConnectorModel],
        targetSize: CGSize
    ) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: targetSize)
        return renderer.image { ctx in
            let cg = ctx.cgContext
            UIColor(hex: "#FBFAF7").setFill()
            cg.fill(CGRect(origin: .zero, size: targetSize))

            var bounds = CGRect.null
            for node in nodes {
                bounds = bounds.union(node.frame)
            }
            if bounds.isNull || bounds.isEmpty {
                bounds = CGRect(x: 0, y: 0, width: targetSize.width, height: targetSize.height)
            } else {
                bounds = bounds.insetBy(dx: -60, dy: -60)
            }

            let scale = min(targetSize.width / max(bounds.width, 1), targetSize.height / max(bounds.height, 1))
            let offsetX = (targetSize.width - bounds.width * scale) / 2 - bounds.minX * scale
            let offsetY = (targetSize.height - bounds.height * scale) / 2 - bounds.minY * scale

            let lookup = Dictionary(uniqueKeysWithValues: nodes.map { ($0.id, $0) })
            cg.setStrokeColor(UIColor(hex: "#3B5BDB").cgColor)
            cg.setLineWidth(max(1.5, 2.0 * scale))
            for conn in connectors {
                guard let s = lookup[conn.sourceNodeID], let t = lookup[conn.targetNodeID] else { continue }
                let p1 = s.anchorPoint(toward: t.center)
                let p2 = t.anchorPoint(toward: s.center)
                cg.move(to: CGPoint(x: p1.x * scale + offsetX, y: p1.y * scale + offsetY))
                cg.addLine(to: CGPoint(x: p2.x * scale + offsetX, y: p2.y * scale + offsetY))
                cg.strokePath()
            }

            for node in nodes.sorted(by: { $0.zIndex < $1.zIndex }) {
                let rect = CGRect(
                    x: node.x * scale + offsetX,
                    y: node.y * scale + offsetY,
                    width: node.width * scale,
                    height: node.height * scale
                )
                let path = UIBezierPath(roundedRect: rect, cornerRadius: 10 * scale)
                if node.type == .sticky {
                    UIColor(hex: "#3B5BDB").withAlphaComponent(0.12).setFill()
                    UIColor(hex: "#3B5BDB").setStroke()
                } else {
                    UIColor.white.setFill()
                    UIColor(hex: "#E4E1DA").setStroke()
                }
                path.fill()
                path.lineWidth = 1.2
                path.stroke()

                if !node.text.isEmpty {
                    let attrs: [NSAttributedString.Key: Any] = [
                        .font: UIFont.systemFont(ofSize: max(9, 14 * scale), weight: .medium),
                        .foregroundColor: UIColor(hex: "#14161A")
                    ]
                    let textRect = rect.insetBy(dx: 8 * scale, dy: 8 * scale)
                    (node.text as NSString).draw(in: textRect, withAttributes: attrs)
                }
            }
        }
    }

    private static func drawPaperTemplate(_ template: PaperTemplate, in bounds: CGRect, cgContext: CGContext) {
        UIColor(hex: "#FBFAF7").setFill()
        cgContext.fill(bounds)

        cgContext.setStrokeColor(UIColor(hex: "#E4E1DA").cgColor)
        cgContext.setFillColor(UIColor(hex: "#E4E1DA").cgColor)
        cgContext.setLineWidth(0.8)

        switch template {
        case .blank:
            break
        case .lined:
            let spacing: CGFloat = 28
            var y: CGFloat = spacing + 40
            while y < bounds.height {
                cgContext.move(to: CGPoint(x: 0, y: y))
                cgContext.addLine(to: CGPoint(x: bounds.width, y: y))
                y += spacing
            }
            cgContext.strokePath()
        case .grid:
            let spacing: CGFloat = 24
            var y: CGFloat = 0
            while y < bounds.height {
                cgContext.move(to: CGPoint(x: 0, y: y))
                cgContext.addLine(to: CGPoint(x: bounds.width, y: y))
                y += spacing
            }
            var x: CGFloat = 0
            while x < bounds.width {
                cgContext.move(to: CGPoint(x: x, y: 0))
                cgContext.addLine(to: CGPoint(x: x, y: bounds.height))
                x += spacing
            }
            cgContext.strokePath()
        case .dot:
            let spacing: CGFloat = 24
            var y = spacing
            while y < bounds.height {
                var x = spacing
                while x < bounds.width {
                    cgContext.fillEllipse(in: CGRect(x: x - 1, y: y - 1, width: 2, height: 2))
                    x += spacing
                }
                y += spacing
            }
        }
    }

    private static func blockDisplayString(_ block: BlockItem) -> String {
        switch block.type {
        case .todo:
            return "\(block.isCompleted ? "[x]" : "[ ]") \(block.content)"
        case .toggle:
            let sub = block.properties["subtext"] ?? ""
            return sub.isEmpty ? "▸ \(block.content)" : "▾ \(block.content)\n  \(sub)"
        case .link:
            let url = block.properties["url"] ?? ""
            return url.isEmpty ? block.content : "\(block.content) (\(url))"
        case .table:
            let table = BlockTableData.deserialize(from: block.content)
            return ([table.headers.joined(separator: " | ")] + table.rows.map { $0.joined(separator: " | ") }).joined(separator: "\n")
        default:
            return block.content
        }
    }

    private static func attributes(for type: BlockType) -> [NSAttributedString.Key: Any] {
        let font: UIFont
        switch type {
        case .heading1: font = .systemFont(ofSize: 22, weight: .bold)
        case .heading2: font = .systemFont(ofSize: 18, weight: .bold)
        case .heading3: font = .systemFont(ofSize: 16, weight: .semibold)
        case .code: font = .monospacedSystemFont(ofSize: 12, weight: .regular)
        default: font = .systemFont(ofSize: 14, weight: .regular)
        }
        return [.font: font, .foregroundColor: UIColor(hex: "#14161A")]
    }

    private static func measureTextHeight(_ text: String, width: CGFloat, attributes: [NSAttributedString.Key: Any]) -> CGFloat {
        let rect = (text as NSString).boundingRect(
            with: CGSize(width: width, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: attributes,
            context: nil
        )
        return ceil(rect.height)
    }

    private static func drawWrappedText(
        _ text: String,
        at origin: CGPoint,
        width: CGFloat,
        attributes: [NSAttributedString.Key: Any]
    ) -> CGFloat {
        let height = measureTextHeight(text, width: width, attributes: attributes)
        let drawRect = CGRect(x: origin.x, y: origin.y, width: width, height: height)
        (text as NSString).draw(in: drawRect, withAttributes: attributes)
        return height
    }
}
