import SwiftUI

public struct BlockRowContainer: View {
    let block: BlockItem
    @Bindable var editorState: BlockEditorState

    public init(block: BlockItem, editorState: BlockEditorState) {
        self.block = block
        self.editorState = editorState
    }

    public var body: some View {
        HStack(alignment: .top, spacing: 8) {
            // 6-Dot Drag / Type Indicator Handle matching wireframe
            Menu {
                Menu("Change Block Type") {
                    ForEach(BlockType.allCases) { type in
                        Button {
                            editorState.transformBlock(id: block.id, to: type)
                        } label: {
                            Label(type.localizedTitle, systemImage: type.iconName)
                        }
                    }
                }

                Button(role: .destructive) {
                    editorState.deleteBlock(id: block.id)
                } label: {
                    Label("Delete Block", systemImage: "trash")
                }
            } label: {
                Image(systemName: "circle.grid.2x3.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.secondary.opacity(0.35))
                    .frame(width: 18, height: 26)
            }
            .buttonStyle(.plain)

            // Content Block View based on BlockType
            contentView
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 3)
    }

    @ViewBuilder
    private var contentView: some View {
        switch block.type {
        case .text:
            TextBlockView(
                block: block,
                onContentChange: { editorState.updateContent(id: block.id, content: $0) },
                onReturn: { editorState.insertBlock(type: .text, after: block.id) }
            )
        case .heading1, .heading2, .heading3:
            HeadingBlockView(
                block: block,
                onContentChange: { editorState.updateContent(id: block.id, content: $0) },
                onReturn: { editorState.insertBlock(type: .text, after: block.id) }
            )
        case .todo:
            TodoBlockView(
                block: block,
                onToggle: { editorState.toggleTodo(id: block.id) },
                onContentChange: { editorState.updateContent(id: block.id, content: $0) },
                onReturn: { editorState.insertBlock(type: .todo, after: block.id) }
            )
        case .table:
            TableBlockView(
                block: block,
                onTableDataChange: { editorState.updateContent(id: block.id, content: $0) }
            )
        case .code:
            CodeBlockView(
                block: block,
                onContentChange: { editorState.updateContent(id: block.id, content: $0) },
                onLanguageChange: { editorState.updateProperties(id: block.id, key: "language", value: $0) }
            )
        case .image:
            ImageBlockView(
                block: block,
                onAssetSaved: { editorState.updateProperties(id: block.id, key: "assetID", value: $0) },
                onCaptionChange: { editorState.updateProperties(id: block.id, key: "caption", value: $0) }
            )
        case .toggle:
            ToggleBlockView(
                block: block,
                onToggleCollapse: { editorState.toggleCollapse(id: block.id) },
                onContentChange: { editorState.updateContent(id: block.id, content: $0) },
                onSubtextChange: { editorState.updateProperties(id: block.id, key: "subtext", value: $0) }
            )
        case .link:
            LinkBlockView(
                block: block,
                onTitleChange: { editorState.updateContent(id: block.id, content: $0) },
                onURLChange: { editorState.updateProperties(id: block.id, key: "url", value: $0) }
            )
        }
    }
}
