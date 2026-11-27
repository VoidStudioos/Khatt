import SwiftUI

/// Floating minimal tool palette matching the official Khatt notebook wireframe.
public struct NotebookToolPalette: View {
    @Binding var selectedTool: NotebookToolType
    @Binding var selectedColor: KhattTheme.PenColor
    @State private var isShowingColorPicker = false

    public init(
        selectedTool: Binding<NotebookToolType>,
        selectedColor: Binding<KhattTheme.PenColor>
    ) {
        self._selectedTool = selectedTool
        self._selectedColor = selectedColor
    }

    public var body: some View {
        HStack(spacing: 20) {
            ForEach(NotebookToolType.allCases) { tool in
                Button {
                    selectedTool = tool
                } label: {
                    Text(tool.rawValue)
                        .font(.system(size: 15, weight: selectedTool == tool ? .semibold : .regular))
                        .foregroundStyle(selectedTool == tool ? Color.khattAccent : Color.khattTextPrimary)
                }
            }

            // Divider
            Rectangle()
                .fill(Color.khattDivider)
                .frame(width: 1, height: 18)

            // Color Selector Trigger matching wireframe (• Color)
            Button {
                isShowingColorPicker.toggle()
            } label: {
                HStack(spacing: 6) {
                    Circle()
                        .fill(selectedColor.color)
                        .frame(width: 9, height: 9)

                    Text("Color")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(Color.khattTextPrimary)
                }
            }
            .popover(isPresented: $isShowingColorPicker) {
                colorPopoverContent
                    .presentationCompactAdaptation(.popover)
            }
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 14)
        .background(
            Capsule()
                .fill(Color.khattElevated)
                .shadow(color: Color.black.opacity(0.1), radius: 14, x: 0, y: 6)
        )
        .overlay(
            Capsule()
                .stroke(Color.khattDivider, lineWidth: 1)
        )
    }

    private var colorPopoverContent: some View {
        HStack(spacing: 14) {
            ForEach(KhattTheme.PenColor.allCases) { penColor in
                Circle()
                    .fill(penColor.color)
                    .frame(width: 24, height: 24)
                    .overlay(
                        Circle()
                            .stroke(Color.primary.opacity(0.2), lineWidth: 1)
                    )
                    .overlay(
                        Circle()
                            .stroke(Color.accentColor, lineWidth: selectedColor == penColor ? 2 : 0)
                            .padding(-3)
                    )
                    .onTapGesture {
                        selectedColor = penColor
                        isShowingColorPicker = false
                    }
            }
        }
        .padding(14)
    }
}
