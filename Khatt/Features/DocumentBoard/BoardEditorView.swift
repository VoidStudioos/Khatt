import SwiftUI
import SwiftData

/// Freeform-style infinite canvas editor matching `Wireframes/iPad · Board.png`.
public struct BoardEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Bindable var document: Document
    @State private var boardState: BoardDocumentState
    @State private var viewportSize: CGSize = CGSize(width: 1024, height: 768)
    @State private var isFocusMode = false
    @State private var saveDebounceTask: Task<Void, Never>? = nil

    public init(document: Document) {
        self.document = document
        let state = BoardDocumentState.load(
            from: document.searchIndexText,
            documentID: document.id,
            title: document.title
        )
        _boardState = State(initialValue: state)
    }

    public var body: some View {
        ZStack {
            // Infinite 2D Pan/Zoom Canvas with Spatial Culling
            BoardCanvasSurface(boardState: boardState) { newSize in
                viewportSize = newSize
            }
            .ignoresSafeArea()

            // Overlay Chrome (Hidden in Focus Mode)
            if !isFocusMode {
                VStack {
                    topOverlayBar
                    Spacer()

                    if boardState.pendingConnectorSourceID != nil {
                        Text("Tap another node to connect")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(Color.khattTextPrimary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Color.khattElevated)
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(Color.khattAccent, lineWidth: 1))
                            .padding(.bottom, 8)
                    }

                    BoardToolPalette(activeTool: $boardState.activeTool) { nodeType in
                        insertNodeAtViewportCenter(type: nodeType)
                    }
                    .padding(.bottom, 22)
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
            } else {
                VStack {
                    HStack {
                        Spacer()
                        Button {
                            withAnimation(.easeInOut(duration: 0.15)) {
                                isFocusMode = false
                            }
                        } label: {
                            Image(systemName: "arrow.down.right.and.arrow.up.left")
                                .font(.system(size: 14))
                                .foregroundStyle(Color.khattTextPrimary)
                                .padding(10)
                                .background(Color.khattElevated)
                                .clipShape(Circle())
                                .overlay(Circle().stroke(Color.khattDivider, lineWidth: 1))
                        }
                    }
                    Spacer()
                }
                .padding(18)
            }
        }
        .navigationBarBackButtonHidden(true)
        .onChange(of: boardState.nodes) { _, _ in
            scheduleDebouncedSave()
        }
        .onChange(of: boardState.connectors) { _, _ in
            scheduleDebouncedSave()
        }
        .onDisappear {
            saveDebounceTask?.cancel()
            saveBoard()
        }
    }

    // MARK: - Top Overlay Bar (Back, Zoom %, Focus, Mini-map)
    private var topOverlayBar: some View {
        HStack(alignment: .top) {
            HStack(spacing: 12) {
                Button {
                    dismiss()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 13, weight: .semibold))
                        Text("Library")
                            .font(.system(size: 14, weight: .medium))
                    }
                    .foregroundStyle(Color.khattTextPrimary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(Color.khattElevated)
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(Color.khattDivider, lineWidth: 1))
                }

                // Zoom percentage pill matching wireframe ('100%')
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        boardState.resetViewport()
                    }
                } label: {
                    Text("\(Int(round(boardState.zoomScale * 100)))%")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Color.khattTextSecondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Color.khattElevated)
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(Color.khattDivider, lineWidth: 1))
                }
                .accessibilityLabel("Reset zoom to 100 percent")

                Button {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        isFocusMode = true
                    }
                } label: {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(.system(size: 13))
                        .foregroundStyle(Color.khattTextSecondary)
                        .padding(8)
                        .background(Color.khattElevated)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(Color.khattDivider, lineWidth: 1))
                }
                .accessibilityLabel("Focus mode")
            }

            Spacer()

            BoardMiniMapView(
                nodes: boardState.nodes,
                visibleWorldRect: boardState.visibleWorldRect(viewportSize: viewportSize, buffer: 0),
                onTapCenter: { _ in
                    withAnimation(.easeInOut(duration: 0.2)) {
                        boardState.resetViewport()
                    }
                }
            )
        }
    }

    private func insertNodeAtViewportCenter(type: CanvasNodeType) {
        let screenCenter = CGPoint(x: viewportSize.width / 2.0, y: viewportSize.height / 2.0)
        var worldCenter = boardState.worldPoint(for: screenCenter)
        let stagger = Double((boardState.nodes.count % 5) * 18)
        worldCenter.x += stagger
        worldCenter.y += stagger
        boardState.addNode(type: type, at: worldCenter)
    }

    private func scheduleDebouncedSave() {
        saveDebounceTask?.cancel()
        saveDebounceTask = Task {
            try? await Task.sleep(nanoseconds: 500_000_000)
            guard !Task.isCancelled else { return }
            await MainActor.run {
                saveBoard()
            }
        }
    }

    private func saveBoard() {
        document.updatedAt = .now
        document.searchIndexText = boardState.serialize()
        try? modelContext.save()
    }
}
