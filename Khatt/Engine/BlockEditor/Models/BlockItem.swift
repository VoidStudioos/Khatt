import Foundation

/// Individual block unit with stable identity for low-invalidation list rendering.
public struct BlockItem: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public var type: BlockType
    public var content: String
    public var isCompleted: Bool
    public var isCollapsed: Bool
    public var properties: [String: String]
    public var orderIndex: Int

    public init(
        id: UUID = UUID(),
        type: BlockType = .text,
        content: String = "",
        isCompleted: Bool = false,
        isCollapsed: Bool = false,
        properties: [String: String] = [:],
        orderIndex: Int = 0
    ) {
        self.id = id
        self.type = type
        self.content = content
        self.isCompleted = isCompleted
        self.isCollapsed = isCollapsed
        self.properties = properties
        self.orderIndex = orderIndex
    }

    /// Exports block to standard Markdown format.
    public var markdownRepresentation: String {
        switch type {
        case .text:
            return content
        case .heading1:
            return "# \(content)"
        case .heading2:
            return "## \(content)"
        case .heading3:
            return "### \(content)"
        case .todo:
            let mark = isCompleted ? "x" : " "
            return "- [\(mark)] \(content)"
        case .code:
            let lang = properties["language"] ?? "swift"
            return "```\(lang)\n\(content)\n```"
        case .table:
            let tableData = BlockTableData.deserialize(from: content)
            var md = "| " + tableData.headers.joined(separator: " | ") + " |\n"
            md += "| " + tableData.headers.map { _ in "---" }.joined(separator: " | ") + " |\n"
            for row in tableData.rows {
                md += "| " + row.joined(separator: " | ") + " |\n"
            }
            return md
        case .image:
            let caption = properties["caption"] ?? "Image"
            let path = properties["assetID"] ?? ""
            return "![\(caption)](\(path))"
        case .toggle:
            let subtext = properties["subtext"] ?? ""
            return "<details><summary>\(content)</summary>\n\(subtext)\n</details>"
        case .link:
            let url = properties["url"] ?? "https://"
            let title = content.isEmpty ? url : content
            return "[\(title)](\(url))"
        }
    }
}
