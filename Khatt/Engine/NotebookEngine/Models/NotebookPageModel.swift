import Foundation

/// Model representing a single page within an Apple Pencil notebook.
public struct NotebookPageModel: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public var pageIndex: Int
    public var template: PaperTemplate
    public var strokeAssetID: String
    public var ocrText: String
    public var pdfPageIndex: Int?

    public init(
        id: UUID = UUID(),
        pageIndex: Int = 0,
        template: PaperTemplate = .lined,
        strokeAssetID: String = UUID().uuidString,
        ocrText: String = "",
        pdfPageIndex: Int? = nil
    ) {
        self.id = id
        self.pageIndex = pageIndex
        self.template = template
        self.strokeAssetID = strokeAssetID
        self.ocrText = ocrText
        self.pdfPageIndex = pdfPageIndex
    }
}
