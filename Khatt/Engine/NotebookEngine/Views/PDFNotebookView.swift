import SwiftUI
import PDFKit

/// Native PDF page renderer displaying imported PDF pages underneath the PencilKit ink layer.
public struct PDFNotebookView: View {
    let pdfAssetID: String
    let pageIndex: Int

    @State private var pdfDocument: PDFDocument?
    @State private var pageImage: UIImage?

    public init(pdfAssetID: String, pageIndex: Int) {
        self.pdfAssetID = pdfAssetID
        self.pageIndex = pageIndex
    }

    public var body: some View {
        ZStack {
            if let image = pageImage {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ProgressView("Rendering PDF Page...")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .task(id: pageIndex) {
            await loadAndRenderPage()
        }
    }

    private func loadAndRenderPage() async {
        guard let data = await AssetStoreManager.shared.loadAsset(id: pdfAssetID),
              let doc = PDFDocument(data: data) else {
            return
        }
        self.pdfDocument = doc
        guard let pdfPage = doc.page(at: pageIndex) else { return }

        // Render PDF page to high-res UIImage
        let pageRect = pdfPage.bounds(for: .mediaBox)
        let renderer = UIGraphicsImageRenderer(size: pageRect.size)
        let renderedImage = renderer.image { ctx in
            UIColor.white.set()
            ctx.fill(pageRect)
            ctx.cgContext.translateBy(x: 0.0, y: pageRect.size.height)
            ctx.cgContext.scaleBy(x: 1.0, y: -1.0)
            pdfPage.draw(with: .mediaBox, to: ctx.cgContext)
        }
        self.pageImage = renderedImage
    }
}
