import XCTest
@testable import Khatt

@MainActor
final class CanvasPerformanceTests: XCTestCase {
    func testSpatialCullingWithFiveHundredPlusNodes() {
        // Populate 600 nodes spread across a wide 12,000 x 12,000 infinite canvas
        var nodes: [CanvasNodeModel] = []
        nodes.reserveCapacity(600)

        for i in 0..<600 {
            let col = Double(i % 25) * 480.0
            let row = Double(i / 25) * 480.0
            let type: CanvasNodeType = (i % 3 == 0) ? .sticky : (i % 3 == 1 ? .text : .shape)
            nodes.append(CanvasNodeModel(
                type: type,
                x: col,
                y: row,
                zIndex: i,
                text: "Node #\(i)"
            ))
        }

        let state = BoardDocumentState(nodes: nodes)
        XCTAssertEqual(state.spatialIndex.count, 600)

        // Benchmark visible-rect spatial culling query for a standard iPad Pro viewport
        let viewport = CGSize(width: 1366, height: 1024)
        let queryStart = CFAbsoluteTimeGetCurrent()
        let visible = state.visibleNodes(in: viewport)
        let queryDuration = CFAbsoluteTimeGetCurrent() - queryStart

        // Only a small subset of the 600 objects should be mounted on screen
        XCTAssertLessThan(visible.count, 30)
        // Must execute well within a 16ms (60fps) frame budget — target < 5ms
        XCTAssertLessThan(queryDuration, 0.005, "Spatial culling query for 600 nodes exceeded 5ms budget: \(queryDuration)s")

        // Benchmark serialization of 600 nodes
        let encoder = JSONEncoder()
        _ = try? encoder.encode(Array(nodes.prefix(1)))
        let serializeStart = CFAbsoluteTimeGetCurrent()
        let json = state.serialize()
        let serializeDuration = CFAbsoluteTimeGetCurrent() - serializeStart

        XCTAssertFalse(json.isEmpty)
        XCTAssertLessThan(serializeDuration, 0.05, "600-node board serialization exceeded 50ms budget: \(serializeDuration)s")
    }
}
