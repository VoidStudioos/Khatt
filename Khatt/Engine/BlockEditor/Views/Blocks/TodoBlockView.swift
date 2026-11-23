import SwiftUI

public struct TodoBlockView: View {
    let block: BlockItem
    let onToggle: () -> Void
    let onContentChange: (String) -> Void
    let onReturn: () -> Void

    public init(
        block: BlockItem,
        onToggle: @escaping () -> Void,
        onContentChange: @escaping (String) -> Void,
        onReturn: @escaping () -> Void
    ) {
        self.block = block
        self.onToggle = onToggle
        self.onContentChange = onContentChange
        self.onReturn = onReturn
    }

    public var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                onToggle()
            } label: {
                Image(systemName: block.isCompleted ? "checkmark.square.fill" : "square")
                    .font(.system(size: 19))
                    .foregroundStyle(block.isCompleted ? Color.accentColor : Color.secondary)
            }
            .buttonStyle(.plain)
            .padding(.top, 2)

            TextField(
                "To-do item...",
                text: Binding(
                    get: { block.content },
                    set: { onContentChange($0) }
                ),
                axis: .vertical
            )
            .font(.system(size: 16))
            .strikethrough(block.isCompleted, color: .secondary)
            .foregroundStyle(block.isCompleted ? .secondary : .primary)
            .onSubmit {
                onReturn()
            }
        }
    }
}
