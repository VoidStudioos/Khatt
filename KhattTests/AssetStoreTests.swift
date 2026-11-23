import XCTest
@testable import Khatt

final class AssetStoreTests: XCTestCase {
    var tempDirectory: URL!
    var assetManager: AssetStoreManager!

    override func setUp() async throws {
        try await super.setUp()
        tempDirectory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        assetManager = AssetStoreManager(customDirectory: tempDirectory)
    }

    override func tearDown() async throws {
        await assetManager.purgeAllAssets()
        try? FileManager.default.removeItem(at: tempDirectory)
        try await super.tearDown()
    }

    func testSaveAndLoadAsset() async throws {
        let assetID = "test_drawing_\(UUID().uuidString)"
        let mockStrokeData = "PKDrawing_Binary_Mock_Data_12345".data(using: .utf8)!

        let savedURL = try await assetManager.saveAsset(id: assetID, data: mockStrokeData)
        XCTAssertTrue(FileManager.default.fileExists(atPath: savedURL.path))
        XCTAssertTrue(assetManager.assetExists(id: assetID))

        let loadedData = await assetManager.loadAsset(id: assetID)
        XCTAssertEqual(loadedData, mockStrokeData)

        await assetManager.deleteAsset(id: assetID)
        XCTAssertFalse(assetManager.assetExists(id: assetID))
    }

    func testPurgeAllAssets() async throws {
        let id1 = "asset_1"
        let id2 = "asset_2"
        let dummyData = "data".data(using: .utf8)!

        try await assetManager.saveAsset(id: id1, data: dummyData)
        try await assetManager.saveAsset(id: id2, data: dummyData)

        XCTAssertTrue(assetManager.assetExists(id: id1))
        XCTAssertTrue(assetManager.assetExists(id: id2))

        await assetManager.purgeAllAssets()

        XCTAssertFalse(assetManager.assetExists(id: id1))
        XCTAssertFalse(assetManager.assetExists(id: id2))
    }
}
