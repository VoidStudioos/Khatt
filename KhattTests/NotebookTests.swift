import XCTest
@testable import Khatt

@MainActor
final class NotebookTests: XCTestCase {
    var notebookState: NotebookDocumentState!

    override func setUp() async throws {
        try await super.setUp()
        notebookState = NotebookDocumentState(title: "Math Notes")
    }

    override func tearDown() async throws {
        notebookState = nil
        try await super.tearDown()
    }

    func testInitialSinglePage() {
        XCTAssertEqual(notebookState.pages.count, 1)
        XCTAssertEqual(notebookState.currentPageIndex, 0)
        XCTAssertEqual(notebookState.currentPage.template, .lined)
    }

    func testAddAndReorderPages() {
        notebookState.addPage(template: .grid)
        notebookState.addPage(template: .dot)

        XCTAssertEqual(notebookState.pages.count, 3)
        XCTAssertEqual(notebookState.currentPageIndex, 2)
        XCTAssertEqual(notebookState.pages[1].template, .grid)
        XCTAssertEqual(notebookState.pages[2].template, .dot)

        // Move last page to beginning
        notebookState.reorderPages(from: IndexSet(integer: 2), to: 0)
        XCTAssertEqual(notebookState.pages[0].template, .dot)
        XCTAssertEqual(notebookState.pages[0].pageIndex, 0)
    }

    func testDeletePageBounds() {
        notebookState.addPage()
        XCTAssertEqual(notebookState.pages.count, 2)

        notebookState.deletePage(at: 1)
        XCTAssertEqual(notebookState.pages.count, 1)

        // Cannot delete the final remaining page
        notebookState.deletePage(at: 0)
        XCTAssertEqual(notebookState.pages.count, 1)
    }

    func testSerializationRoundtrip() {
        notebookState.addPage(template: .blank)
        let json = notebookState.serialize()

        let loaded = NotebookDocumentState.load(
            from: json,
            documentID: notebookState.documentID,
            title: notebookState.title
        )

        XCTAssertEqual(loaded.pages.count, 2)
        XCTAssertEqual(loaded.pages[1].template, .blank)
    }
}
