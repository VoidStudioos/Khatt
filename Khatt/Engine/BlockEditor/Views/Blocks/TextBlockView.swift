import SwiftUI

public struct TextBlockView: View {
    let block: BlockItem
    let onContentChange: (String) -> Void
    let onReturn: () -> Void

    public init(
        block: BlockItem,
        onContentChange: @escaping (String) -> Void,
        onReturn: @escaping () -> Void
    ) {
        self.block = block
        self.onContentChange = onContentChange
        self.onReturn = onReturn
    }

    public var body: some View {
        TextField(
            "Type '/' for commands...",
            text: Binding(
                get: { block.content },
                set: { onContentChange($0) }
            ),
            axis: .vertical
        )
        .font(.system(size: 16))
        .lineSpacing(4)
        .onSubmit {
            onReturn()
        }
    }
}
