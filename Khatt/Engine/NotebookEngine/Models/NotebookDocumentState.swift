import Foundation
import SwiftUI

/// Observable coordinator managing notebook page collection, active page navigation, and PDF binding.
@MainActor
@Observable
public final class NotebookDocumentState {
    public var documentID: UUID
    public var title: String
    public var pages: [NotebookPageModel]
    public var currentPageIndex: Int
    public var isPDFBacked: Bool
    public var pdfAssetID: String?

    public init(
        documentID: UUID = UUID(),
        title: String = "Untitled Notebook",
        pages: [NotebookPageModel] = [],
        currentPageIndex: Int = 0,
        isPDFBacked: Bool = false,
        pdfAssetID: String? = nil
    ) {
        self.documentID = documentID
        self.title = title
        let resolvedPages = pages.isEmpty
            ? [NotebookPageModel(pageIndex: 0, template: .lined)]
            : pages
        self.pages = resolvedPages
        self.currentPageIndex = min(max(0, currentPageIndex), max(0, resolvedPages.count - 1))
        self.isPDFBacked = isPDFBacked
        self.pdfAssetID = pdfAssetID
    }

    public var currentPage: NotebookPageModel {
        guard pages.indices.contains(currentPageIndex) else {
            return pages.first ?? NotebookPageModel(pageIndex: 0)
        }
        return pages[currentPageIndex]
    }

    public func addPage(template: PaperTemplate? = nil) {
        let chosenTemplate = template ?? (pages.last?.template ?? .lined)
        let newPage = NotebookPageModel(
            pageIndex: pages.count,
            template: chosenTemplate,
            strokeAssetID: UUID().uuidString
        )
        pages.append(newPage)
        currentPageIndex = pages.count - 1
    }

    public func deletePage(at index: Int) {
        guard pages.count > 1, pages.indices.contains(index) else { return }
        pages.remove(at: index)
        for i in pages.indices {
            pages[i].pageIndex = i
        }
        currentPageIndex = min(currentPageIndex, pages.count - 1)
    }

    public func reorderPages(from source: IndexSet, to destination: Int) {
        pages.move(fromOffsets: source, toOffset: destination)
        for i in pages.indices {
            pages[i].pageIndex = i
        }
    }

    public func serialize() -> String {
        guard let data = try? JSONEncoder().encode(pages),
              let json = String(data: data, encoding: .utf8) else {
            return "[]"
        }
        return json
    }

    public static func load(from json: String, documentID: UUID, title: String) -> NotebookDocumentState {
        guard let data = json.data(using: .utf8),
              let pages = try? JSONDecoder().decode([NotebookPageModel].self, from: data) else {
            return NotebookDocumentState(documentID: documentID, title: title)
        }
        return NotebookDocumentState(documentID: documentID, title: title, pages: pages)
    }
}
