import XCTest
@testable import Khatt

@MainActor
final class CanvasBoardTests: XCTestCase {
    var boardState: BoardDocumentState!

    override func setUp() async throws {
        try await super.setUp()
        boardState = BoardDocumentState(title: "Architecture Board")
    }

    override func tearDown() async throws {
        boardState = nil
        try await super.tearDown()
    }

    func testInitialBoardHasDefaultNodesAndConnector() {
        XCTAssertEqual(boardState.nodes.count, 2)
        XCTAssertEqual(boardState.connectors.count, 1)
    }

    func testAddMoveAndDeleteNodes() {
        let countBefore = boardState.nodes.count
        let newID = boardState.addNode(type: .shape, at: CGPoint(x: 600, y: 400))

        XCTAssertEqual(boardState.nodes.count, countBefore + 1)
        XCTAssertEqual(boardState.selectedNodeID, newID)

        boardState.moveNode(id: newID, toX: 950, toY: 750)
        let movedNode = boardState.nodes.first { $0.id == newID }
        XCTAssertEqual(movedNode?.x, 950)
        XCTAssertEqual(movedNode?.y, 750)

        boardState.deleteNode(id: newID)
        XCTAssertEqual(boardState.nodes.count, countBefore)
        XCTAssertNil(boardState.selectedNodeID)
    }

    func testConnectorCreationAndCascadeDelete() {
        let a = boardState.addNode(type: .sticky, at: CGPoint(x: 100, y: 100))
        let b = boardState.addNode(type: .text, at: CGPoint(x: 500, y: 300))

        let connectorsBefore = boardState.connectors.count
        boardState.toggleConnector(from: a, to: b)
        XCTAssertEqual(boardState.connectors.count, connectorsBefore + 1)

        // Deleting node `a` must automatically clean up its attached connector
        boardState.deleteNode(id: a)
        XCTAssertEqual(boardState.connectors.count, connectorsBefore)
    }

    func testSpatialCullingExcludesOffScreenNodes() {
        let onScreen = CanvasNodeModel(type: .sticky, x: 100, y: 100, width: 200, height: 180)
        let farOffScreen = CanvasNodeModel(type: .text, x: 6000, y: 6000, width: 200, height: 180)

        let state = BoardDocumentState(nodes: [onScreen, farOffScreen])
        let visible = state.visibleNodes(in: CGSize(width: 1024, height: 768))

        XCTAssertTrue(visible.contains { $0.id == onScreen.id })
        XCTAssertFalse(visible.contains { $0.id == farOffScreen.id })
    }

    func testViewportCoordinateConversionAndSerialization() {
        boardState.viewportOffset = CGSize(width: 200, height: 100)
        boardState.zoomScale = 2.0

        let worldPt = CGPoint(x: 50, y: 75)
        let screenPt = boardState.screenPoint(for: worldPt)
        XCTAssertEqual(screenPt.x, 300, accuracy: 0.001)
        XCTAssertEqual(screenPt.y, 250, accuracy: 0.001)

        let roundtripWorld = boardState.worldPoint(for: screenPt)
        XCTAssertEqual(roundtripWorld.x, worldPt.x, accuracy: 0.001)
        XCTAssertEqual(roundtripWorld.y, worldPt.y, accuracy: 0.001)

        let json = boardState.serialize()
        let restored = BoardDocumentState.load(from: json, documentID: boardState.documentID, title: boardState.title)
        XCTAssertEqual(restored.nodes.count, boardState.nodes.count)
        XCTAssertEqual(restored.zoomScale, 2.0, accuracy: 0.001)
    }
}
