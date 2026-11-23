import SwiftUI

public struct HeadingBlockView: View {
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

    private var fontSize: CGFloat {
        switch block.type {
        case .heading1: return 28
        case .heading2: return 22
        case .heading3: return 18
        default: return 16
        }
    }

    private var fontWeight: Font.Weight {
        switch block.type {
        case .heading1: return .bold
        case .heading2: return .bold
        case .heading3: return .semibold
        default: return .regular
        }
    }

    public var body: some View {
        TextField(
            block.type.placeholder,
            text: Binding(
                get: { block.content },
                set: { onContentChange($0) }
            ),
            axis: .vertical
        )
        .font(.system(size: fontSize, weight: fontWeight))
        .padding(.vertical, 2)
        .onSubmit {
            onReturn()
        }
    }
}
