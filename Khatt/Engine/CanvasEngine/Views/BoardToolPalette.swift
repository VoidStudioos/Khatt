import SwiftUI

/// Bottom floating capsule palette matching `Wireframes/iPad · Board.png`:
/// Select · Sticky · Text · Image · Pen · Shape · Link
public struct BoardToolPalette: View {
    @Binding var activeTool: BoardToolType
    let onInsertTool: (CanvasNodeType) -> Void

    public init(
        activeTool: Binding<BoardToolType>,
        onInsertTool: @escaping (CanvasNodeType) -> Void
    ) {
        self._activeTool = activeTool
        self.onInsertTool = onInsertTool
    }

    public var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 18) {
                ForEach(BoardToolType.allCases) { tool in
                    Button {
                        if let nodeType = tool.nodeType {
                            onInsertTool(nodeType)
                        } else {
                            activeTool = .select
                        }
                    } label: {
                        Text(tool.rawValue)
                            .font(.system(size: 15, weight: activeTool == tool ? .semibold : .regular))
                            .foregroundStyle(activeTool == tool ? Color.khattAccent : Color.khattTextPrimary)
                    }
                }
            }
            .padding(.horizontal, 26)
            .padding(.vertical, 14)
        }
        .fixedSize(horizontal: true, vertical: false)
        .frame(maxWidth: 520)
        .background(
            Capsule()
                .fill(Color.khattElevated)
                .shadow(color: Color.black.opacity(0.08), radius: 14, x: 0, y: 6)
        )
        .overlay(
            Capsule()
                .stroke(Color.khattDivider, lineWidth: 1)
        )
    }
}
