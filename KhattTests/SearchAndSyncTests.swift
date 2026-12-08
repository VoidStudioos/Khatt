import XCTest
import SwiftData
@testable import Khatt

final class MockCloudSyncTransport: CloudSyncTransport, @unchecked Sendable {
    var available: Bool = true
    var pushedCount: Int = 0
    var purgeCalled: Bool = false

    func isAvailable() async -> Bool { available }

    func pushDocuments(_ documents: [SyncDocumentDTO]) async throws {
        pushedCount = documents.count
    }

    func purgePrivateRecords() async throws {
        purgeCalled = true
    }
}

final class SearchAndSyncTests: XCTestCase {
    var tempDBURL: URL!
    var searchEngine: SearchIndexEngine!

    override func setUp() async throws {
        try await super.setUp()
        tempDBURL = FileManager.default.temporaryDirectory.appendingPathComponent("khatt_fts_test_\(UUID().uuidString).sqlite")
        searchEngine = SearchIndexEngine(databaseURL: tempDBURL)
    }

    override func tearDown() async throws {
        await searchEngine.purgeAll()
        searchEngine = nil
        try? FileManager.default.removeItem(at: tempDBURL)
        try await super.tearDown()
    }

    func testFTS5SearchAcrossTextHandwritingAndPersian() async throws {
        let blocks = [BlockItem(type: .text, content: "Architecture roadmap and یادداشت فارسی")]
        let blockJSON = String(data: try JSONEncoder().encode(blocks), encoding: .utf8)!

        let pagePayload = SearchableDocumentPayload(
            id: UUID(),
            title: "Project Plan",
            documentType: .page,
            rawSerializedContent: blockJSON,
            tags: ["roadmap"]
        )

        let notebookPages = [
            NotebookPageModel(pageIndex: 0, template: .lined, ocrText: "Handwritten quantum equation notes")
        ]
        let notebookJSON = String(data: try JSONEncoder().encode(notebookPages), encoding: .utf8)!
        let notebookPayload = SearchableDocumentPayload(
            id: UUID(),
            title: "Physics Sketch",
            documentType: .notebook,
            rawSerializedContent: notebookJSON,
            tags: ["science"]
        )

        await searchEngine.indexBatch([pagePayload, notebookPayload])

        // 1. Search typed English text
        let roadmapHits = await searchEngine.search(query: "roadmap")
        XCTAssertEqual(roadmapHits.first?.id, pagePayload.id)

        // 2. Search Persian UTF-8 text
        let persianHits = await searchEngine.search(query: "یادداشت")
        XCTAssertEqual(persianHits.first?.id, pagePayload.id)

        // 3. Search Notebook Vision handwriting OCR
        let ocrHits = await searchEngine.search(query: "quantum")
        XCTAssertEqual(ocrHits.first?.id, notebookPayload.id)
        XCTAssertEqual(ocrHits.first?.matchedInHandwriting, true)
    }

    func testSearchLatencyUnder100msWith1000Documents() async throws {
        var batch: [SearchableDocumentPayload] = []
        batch.reserveCapacity(1000)

        for i in 0..<1000 {
            let blocks = [BlockItem(type: .text, content: "Document body content item number \(i) with alpha beta gamma")]
            let json = String(data: try JSONEncoder().encode(blocks), encoding: .utf8)!
            let extra = (i == 777) ? " needleTokenXYZ" : ""
            batch.append(SearchableDocumentPayload(
                id: UUID(),
                title: "Note \(i)\(extra)",
                documentType: .page,
                rawSerializedContent: json,
                tags: ["tag\(i % 10)"]
            ))
        }

        await searchEngine.indexBatch(batch)

        let start = CFAbsoluteTimeGetCurrent()
        let results = await searchEngine.search(query: "needleTokenXYZ")
        let duration = CFAbsoluteTimeGetCurrent() - start

        XCTAssertEqual(results.count, 1)
        // Non-negotiable requirement: results in under 100ms
        XCTAssertLessThan(duration, 0.10, "FTS5 search over 1,000 docs exceeded 100ms budget: \(duration)s")
    }

    func testExportsGenerateValidPDFPNGAndMarkdown() async {
        let blocks = [
            BlockItem(type: .heading1, content: "Export Title"),
            BlockItem(type: .todo, content: "Ship Khatt", isCompleted: true)
        ]

        let md = DocumentExportService.exportMarkdown(title: "Export Title", blocks: blocks)
        XCTAssertTrue(md.contains("# Export Title"))
        XCTAssertTrue(md.contains("- [x] Ship Khatt"))

        let pdfData = DocumentExportService.exportPagePDF(title: "Export Title", blocks: blocks)
        XCTAssertTrue(pdfData.count > 100)
        XCTAssertEqual(String(data: pdfData.prefix(4), encoding: .ascii), "%PDF")

        let pngData = DocumentExportService.exportPagePNG(title: "Export Title", blocks: blocks)
        XCTAssertNotNil(pngData)
        XCTAssertEqual(pngData?.prefix(4), Data([0x89, 0x50, 0x4E, 0x47]))
    }

    @MainActor
    func testCloudSyncManagerGuestVsAuthenticated() async throws {
        let container = DatabaseContainer.create(inMemory: true)
        let context = container.mainContext
        context.insert(Document(title: "Sync Doc", type: .page))
        try context.save()

        let mockTransport = MockCloudSyncTransport()
        let manager = CloudSyncManager(transport: mockTransport)

        // Guest stays localOnly
        await manager.syncIfEligible(authState: .guest, modelContext: context)
        XCTAssertEqual(manager.status, .localOnly)
        XCTAssertEqual(mockTransport.pushedCount, 0)

        // Authenticated pushes documents
        await manager.syncIfEligible(
            authState: .authenticated(userId: "apple_123", email: nil, fullName: nil),
            modelContext: context
        )
        XCTAssertEqual(mockTransport.pushedCount, 1)
        if case .synced = manager.status {
            // Expected
        } else {
            XCTFail("Expected .synced status, got \(manager.status)")
        }

        await manager.purgeCloudData()
        XCTAssertTrue(mockTransport.purgeCalled)
        XCTAssertEqual(manager.status, .localOnly)
    }
}
