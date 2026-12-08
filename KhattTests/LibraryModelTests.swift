@preconcurrency import Foundation
import XCTest
@preconcurrency import SwiftData
@testable import Khatt

@MainActor
final class LibraryModelTests: XCTestCase {
    var container: ModelContainer!
    var context: ModelContext!

    override func setUp() async throws {
        try await super.setUp()
        container = DatabaseContainer.create(inMemory: true)
        context = container.mainContext
    }

    override func tearDown() async throws {
        container = nil
        context = nil
        try await super.tearDown()
    }

    func testCreateAllDocumentTypes() throws {
        let page = Document(title: "Block Page", type: .page)
        let notebook = Document(title: "Handwritten Notebook", type: .notebook)
        let board = Document(title: "Infinite Board", type: .board)

        context.insert(page)
        context.insert(notebook)
        context.insert(board)
        try context.save()

        let descriptor = FetchDescriptor<Document>()
        let results = try context.fetch(descriptor)

        XCTAssertEqual(results.count, 3)
        XCTAssertTrue(results.contains { $0.type == .page })
        XCTAssertTrue(results.contains { $0.type == .notebook })
        XCTAssertTrue(results.contains { $0.type == .board })
    }

    func testFolderHierarchyAndCascade() throws {
        let parentFolder = Folder(name: "Root Folder")
        let subFolder = Folder(name: "Subfolder", parent: parentFolder)
        let document = Document(title: "Nested Doc", type: .page, folder: subFolder)

        context.insert(parentFolder)
        context.insert(subFolder)
        context.insert(document)
        try context.save()

        XCTAssertEqual(parentFolder.subfolders.count, 1)
        XCTAssertEqual(subFolder.documents.count, 1)
        XCTAssertEqual(document.folder?.name, "Subfolder")

        // Test cascade deletion
        context.delete(parentFolder)
        try context.save()

        let folderFetch = try context.fetch(FetchDescriptor<Folder>())
        XCTAssertEqual(folderFetch.count, 0)
    }

    func testFavoritesAndRecentsQuery() throws {
        let oldDoc = Document(
            title: "Old Doc",
            type: .page,
            isFavorite: false,
            lastOpenedAt: Date(timeIntervalSinceNow: -3600)
        )
        let recentFavoriteDoc = Document(
            title: "Recent Fav",
            type: .notebook,
            isFavorite: true,
            lastOpenedAt: Date.now
        )

        context.insert(oldDoc)
        context.insert(recentFavoriteDoc)
        try context.save()

        // Fetch favorites
        let favDescriptor = FetchDescriptor<Document>(predicate: #Predicate { $0.isFavorite == true })
        let favs = try context.fetch(favDescriptor)
        XCTAssertEqual(favs.count, 1)
        XCTAssertEqual(favs.first?.title, "Recent Fav")

        // Fetch sorted by recents
        let recentsDescriptor = FetchDescriptor<Document>(sortBy: [SortDescriptor(\.lastOpenedAt, order: .reverse)])
        let recents = try context.fetch(recentsDescriptor)
        XCTAssertEqual(recents.first?.title, "Recent Fav")
    }
}
