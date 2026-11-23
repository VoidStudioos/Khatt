import XCTest
@testable import Khatt

@MainActor
final class BlockEditorPerformanceTests: XCTestCase {
    func testOneThousandBlocksPerformance() {
        // Construct 1,000 blocks with stable IDs
        var items: [BlockItem] = []
        items.reserveCapacity(1000)

        for i in 0..<1000 {
            let type: BlockType = (i % 4 == 0) ? .heading2 : (i % 4 == 1 ? .todo : .text)
            items.append(BlockItem(
                id: UUID(),
                type: type,
                content: "Paragraph content line #\(i)",
                isCompleted: (i % 2 == 0),
                orderIndex: i
            ))
        }

        let state = BlockEditorState(blocks: items)
        XCTAssertEqual(state.blocks.count, 1000)

        // 1. Benchmark Single Block Content Update (avoiding full-document re-computation)
        let updateStart = CFAbsoluteTimeGetCurrent()
        let targetID = state.blocks[500].id
        state.updateContent(id: targetID, content: "Updated mid-document content")
        let updateDuration = CFAbsoluteTimeGetCurrent() - updateStart

        // Update latency must be under 3ms
        XCTAssertLessThan(updateDuration, 0.003, "Single block update in 1000-block document took too long: \(updateDuration)s")

        // 2. Benchmark Markdown Serialization of 1,000 blocks
        let exportStart = CFAbsoluteTimeGetCurrent()
        let markdown = state.exportMarkdown()
        let exportDuration = CFAbsoluteTimeGetCurrent() - exportStart

        XCTAssertFalse(markdown.isEmpty)
        // Markdown export of 1000 blocks must take under 25ms
        XCTAssertLessThan(exportDuration, 0.025, "1000-block markdown serialization took too long: \(exportDuration)s")
    }
}
