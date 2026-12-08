@preconcurrency import Foundation
import XCTest
@preconcurrency import SwiftData
@testable import Khatt

@MainActor
final class LibraryPerformanceTests: XCTestCase {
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

    func testLargeLibraryFetchPerformance() throws {
        // Populate 500 documents
        let totalDocs = 500
        for i in 0..<totalDocs {
            let type: DocumentType = (i % 3 == 0) ? .page : (i % 3 == 1 ? .notebook : .board)
            let doc = Document(
                title: "Document \(i)",
                type: type,
                isFavorite: (i % 5 == 0),
                tags: ["tag\(i % 10)"],
                searchIndexText: "keyword\(i % 20)"
            )
            context.insert(doc)
        }
        try context.save()

        // Measure query time for recents sort
        let startTime = CFAbsoluteTimeGetCurrent()

        var descriptor = FetchDescriptor<Document>(
            sortBy: [SortDescriptor(\.lastOpenedAt, order: .reverse)]
        )
        descriptor.fetchLimit = 50 // Typical page size for Lazy loading
        let fetchedDocs = try context.fetch(descriptor)

        let queryDuration = CFAbsoluteTimeGetCurrent() - startTime

        XCTAssertEqual(fetchedDocs.count, 50)
        // Performance budget: 50-document lazy query must execute in under 30ms
        XCTAssertLessThan(queryDuration, 0.03, "Query for 50 documents exceeded 30ms performance budget (\(queryDuration)s)")
    }
}
