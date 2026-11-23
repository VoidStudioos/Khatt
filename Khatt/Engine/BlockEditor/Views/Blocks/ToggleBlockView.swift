import SwiftUI

public struct ToggleBlockView: View {
    let block: BlockItem
    let onToggleCollapse: () -> Void
    let onContentChange: (String) -> Void
    let onSubtextChange: (String) -> Void

    public init(
        block: BlockItem,
        onToggleCollapse: @escaping () -> Void,
        onContentChange: @escaping (String) -> Void,
        onSubtextChange: @escaping (String) -> Void
    ) {
        self.block = block
        self.onToggleCollapse = onToggleCollapse
        self.onContentChange = onContentChange
        self.onSubtextChange = onSubtextChange
    }

    private var subtext: String {
        block.properties["subtext"] ?? ""
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Header Row
            HStack(spacing: 8) {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        onToggleCollapse()
                    }
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Color.secondary)
                        .rotationEffect(.degrees(block.isCollapsed ? 0 : 90))
                }
                .buttonStyle(.plain)

                TextField(
                    "Toggle header...",
                    text: Binding(
                        get: { block.content },
                        set: { onContentChange($0) }
                    )
                )
                .font(.system(size: 16, weight: .semibold))
            }

            // Expanded Collapsible Content
            if !block.isCollapsed {
                TextField(
                    "Hidden toggle content...",
                    text: Binding(
                        get: { subtext },
                        set: { onSubtextChange($0) }
                    ),
                    axis: .vertical
                )
                .font(.system(size: 15))
                .foregroundStyle(.secondary)
                .padding(.leading, 24)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(.vertical, 2)
    }
}
