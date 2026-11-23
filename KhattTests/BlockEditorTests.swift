import XCTest
@testable import Khatt

@MainActor
final class BlockEditorTests: XCTestCase {
    var editorState: BlockEditorState!

    override func setUp() async throws {
        try await super.setUp()
        editorState = BlockEditorState(title: "Test Page")
    }

    override func tearDown() async throws {
        editorState = nil
        try await super.tearDown()
    }

    func testInsertAllBlockTypes() {
        for type in BlockType.allCases {
            let id = editorState.insertBlock(type: type)
            XCTAssertTrue(editorState.blocks.contains { $0.id == id && $0.type == type })
        }
        XCTAssertEqual(editorState.blocks.count, BlockType.allCases.count + 2) // +2 initial default blocks
    }

    func testTodoToggle() {
        let todoID = editorState.insertBlock(type: .todo)
        let blockBefore = editorState.blocks.first { $0.id == todoID }!
        XCTAssertFalse(blockBefore.isCompleted)

        editorState.toggleTodo(id: todoID)
        let blockAfter = editorState.blocks.first { $0.id == todoID }!
        XCTAssertTrue(blockAfter.isCompleted)
    }

    func testSlashCommandTransformation() {
        let textID = editorState.insertBlock(type: .text)
        editorState.updateContent(id: textID, content: "/code")

        XCTAssertTrue(editorState.isSlashMenuVisible)
        XCTAssertEqual(editorState.slashQuery, "code")

        editorState.applySlashSelection(type: .code)
        let transformedBlock = editorState.blocks.first { $0.id == textID }!
        XCTAssertEqual(transformedBlock.type, .code)
        XCTAssertFalse(editorState.isSlashMenuVisible)
    }

    func testBlockReordering() {
        let block1 = editorState.insertBlock(type: .heading1)
        editorState.updateContent(id: block1, content: "First")
        let block2 = editorState.insertBlock(type: .heading2)
        editorState.updateContent(id: block2, content: "Second")

        let initialIndices = editorState.blocks.map(\.id)
        let index1 = initialIndices.firstIndex(of: block1)!

        // Move block1 down
        editorState.moveBlock(from: IndexSet(integer: index1), to: initialIndices.count)

        let reorderedLast = editorState.blocks.last!
        XCTAssertEqual(reorderedLast.id, block1)
    }

    func testMarkdownExport() {
        let freshState = BlockEditorState(blocks: [
            BlockItem(type: .heading1, content: "My Title"),
            BlockItem(type: .todo, content: "Buy milk", isCompleted: true),
            BlockItem(type: .code, content: "print(123)", properties: ["language": "swift"])
        ])

        let md = freshState.exportMarkdown()
        XCTAssertTrue(md.contains("# My Title"))
        XCTAssertTrue(md.contains("- [x] Buy milk"))
        XCTAssertTrue(md.contains("```swift\nprint(123)\n```"))
    }
}
