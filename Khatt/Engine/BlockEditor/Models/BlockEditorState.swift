import Foundation
import SwiftUI
import SwiftData

/// MainActor observable state manager driving the low-invalidation Notion-style block editor.
@MainActor
@Observable
public final class BlockEditorState {
    public var documentID: UUID
    public var title: String
    public var blocks: [BlockItem]
    public var focusedBlockID: UUID?

    // Slash Command State
    public var isSlashMenuVisible: Bool = false
    public var slashQuery: String = ""
    public var slashTargetBlockID: UUID?

    public init(
        documentID: UUID = UUID(),
        title: String = "Untitled Page",
        blocks: [BlockItem] = []
    ) {
        self.documentID = documentID
        self.title = title
        if blocks.isEmpty {
            self.blocks = [BlockItem(type: .heading1, content: title, orderIndex: 0),
                           BlockItem(type: .text, content: "", orderIndex: 1)]
        } else {
            self.blocks = blocks
        }
    }

    // MARK: - Block Insertion & Manipulation

    @discardableResult
    public func insertBlock(type: BlockType, after targetID: UUID? = nil) -> UUID {
        let newBlock = BlockItem(type: type, content: "", orderIndex: 0)

        if let targetID, let index = blocks.firstIndex(where: { $0.id == targetID }) {
            blocks.insert(newBlock, at: index + 1)
        } else {
            blocks.append(newBlock)
        }

        reindexOrder()
        focusedBlockID = newBlock.id
        return newBlock.id
    }

    public func updateContent(id: UUID, content: String) {
        guard let index = blocks.firstIndex(where: { $0.id == id }) else { return }
        blocks[index].content = content

        // Check if user initiated slash command
        checkForSlashCommand(in: content, for: id)
    }

    public func updateProperties(id: UUID, key: String, value: String) {
        guard let index = blocks.firstIndex(where: { $0.id == id }) else { return }
        blocks[index].properties[key] = value
    }

    public func toggleTodo(id: UUID) {
        guard let index = blocks.firstIndex(where: { $0.id == id }) else { return }
        blocks[index].isCompleted.toggle()
    }

    public func toggleCollapse(id: UUID) {
        guard let index = blocks.firstIndex(where: { $0.id == id }) else { return }
        blocks[index].isCollapsed.toggle()
    }

    public func toggleBoldOnActiveBlock() {
        let targetID = focusedBlockID ?? blocks.last?.id
        guard let targetID, let index = blocks.firstIndex(where: { $0.id == targetID }) else { return }
        let current = blocks[index].content
        if current.hasPrefix("**") && current.hasSuffix("**") && current.count >= 4 {
            let trimmed = String(current.dropFirst(2).dropLast(2))
            blocks[index].content = trimmed
        } else {
            blocks[index].content = "**\(current)**"
        }
    }

    public func deleteBlock(id: UUID) {
        // Prevent deleting the very last block
        guard blocks.count > 1 else {
            if let index = blocks.firstIndex(where: { $0.id == id }) {
                blocks[index].content = ""
            }
            return
        }

        if let index = blocks.firstIndex(where: { $0.id == id }) {
            let previousIndex = max(0, index - 1)
            let previousID = blocks[previousIndex].id
            blocks.remove(at: index)
            reindexOrder()
            focusedBlockID = previousID
        }
    }

    public func moveBlock(from source: IndexSet, to destination: Int) {
        blocks.move(fromOffsets: source, toOffset: destination)
        reindexOrder()
    }

    public func transformBlock(id: UUID, to newType: BlockType) {
        guard let index = blocks.firstIndex(where: { $0.id == id }) else { return }
        blocks[index].type = newType

        // Clean up slash characters if transform was triggered via slash command
        if blocks[index].content.hasPrefix("/") {
            blocks[index].content = ""
        }
        isSlashMenuVisible = false
        slashTargetBlockID = nil
        slashQuery = ""
    }

    // MARK: - Slash Command Detection

    private func checkForSlashCommand(in text: String, for blockID: UUID) {
        if text.hasPrefix("/") {
            slashTargetBlockID = blockID
            slashQuery = String(text.dropFirst()).lowercased()
            isSlashMenuVisible = true
        } else {
            if slashTargetBlockID == blockID {
                isSlashMenuVisible = false
                slashTargetBlockID = nil
                slashQuery = ""
            }
        }
    }

    public func applySlashSelection(type: BlockType) {
        guard let targetID = slashTargetBlockID else { return }
        transformBlock(id: targetID, to: type)
    }

    // MARK: - Reindexing & Serialization

    private func reindexOrder() {
        for i in blocks.indices {
            blocks[i].orderIndex = i
        }
    }

    public func exportMarkdown() -> String {
        blocks.map(\.markdownRepresentation).joined(separator: "\n\n")
    }

    public func serialize() -> String {
        guard let data = try? JSONEncoder().encode(blocks),
              let json = String(data: data, encoding: .utf8) else {
            return "[]"
        }
        return json
    }

    public static func load(from json: String, documentID: UUID, title: String) -> BlockEditorState {
        guard let data = json.data(using: .utf8),
              let items = try? JSONDecoder().decode([BlockItem].self, from: data) else {
            return BlockEditorState(documentID: documentID, title: title)
        }
        return BlockEditorState(documentID: documentID, title: title, blocks: items)
    }
}
