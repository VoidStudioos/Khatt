import SwiftUI
import SwiftData
import UIKit

public struct BlockEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.undoManager) private var undoManager

    @Bindable var document: Document
    @State private var editorState: BlockEditorState

    @State private var isShowingShareSheet = false
    @State private var exportedText = ""
    @State private var saveDebounceTask: Task<Void, Never>? = nil

    public init(document: Document) {
        self.document = document

        let initialJSON = document.searchIndexText
        let state = BlockEditorState.load(
            from: initialJSON,
            documentID: document.id,
            title: document.title
        )
        _editorState = State(initialValue: state)
    }

    public var body: some View {
        ZStack(alignment: .bottom) {
            Color(uiColor: .systemBackground)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Top Custom Wireframe Header
                topNavigationBar

                Divider()

                // Scrollable Content
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        // Big Editorial Serif Page Title matching Wireframe
                        TextField(
                            "Page Title",
                            text: $editorState.title,
                            axis: .vertical
                        )
                        .font(.system(size: 38, weight: .bold, design: .serif))
                        .foregroundStyle(Color.primary)
                        .padding(.top, 24)
                        .padding(.horizontal, 28)
                        .onChange(of: editorState.title) { _, newTitle in
                            document.title = newTitle.isEmpty ? "Untitled Page" : newTitle
                            saveDocument()
                        }

                        // Block Rows List
                        LazyVStack(alignment: .leading, spacing: 8) {
                            ForEach(editorState.blocks) { block in
                                BlockRowContainer(
                                    block: block,
                                    editorState: editorState
                                )
                                .padding(.horizontal, 20)
                            }
                        }
                        .padding(.bottom, 120) // Bottom spacing for floating capsule toolbar
                    }
                }
                .scrollDismissesKeyboard(.interactively)
            }

            // Floating Slash Menu (Positioned above floating toolbar)
            if editorState.isSlashMenuVisible {
                VStack {
                    Spacer()
                    HStack {
                        SlashCommandMenu(
                            query: editorState.slashQuery,
                            onSelect: { type in
                                editorState.applySlashSelection(type: type)
                                saveDocument()
                            },
                            onDismiss: {
                                editorState.isSlashMenuVisible = false
                            }
                        )
                        .padding(.leading, 32)
                        Spacer()
                    }
                    .padding(.bottom, 90)
                }
                .transition(.scale(scale: 0.95).combined(with: .opacity))
            }

            // Floating Capsule Toolbar matching Wireframe
            floatingCapsuleToolbar
                .padding(.bottom, 24)
        }
        .navigationBarBackButtonHidden(true)
        .sheet(isPresented: $isShowingShareSheet) {
            ShareSheet(activityItems: [exportedText])
        }
        .onChange(of: editorState.blocks) { _, _ in
            // 500ms Debounced save prevents main-thread JSON serialization hitches on keystrokes
            saveDebounceTask?.cancel()
            saveDebounceTask = Task {
                try? await Task.sleep(nanoseconds: 500_000_000)
                guard !Task.isCancelled else { return }
                await MainActor.run {
                    saveDocument()
                }
            }
        }
        .onDisappear {
            // Guarantee immediate disk persistence on view exit
            saveDebounceTask?.cancel()
            saveDocument()
        }
    }

    // MARK: - Top Navigation Bar matching Wireframe
    private var topNavigationBar: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 14, weight: .semibold))
                    Text("Library")
                        .font(.system(size: 16))
                }
                .foregroundStyle(Color.primary)
            }

            Spacer()

            Text(editorState.title)
                .font(.system(size: 16, weight: .bold))
                .lineLimit(1)

            Spacer()

            HStack(spacing: 12) {
                Text("Synced")
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)

                Text("·")
                    .foregroundStyle(.secondary)

                Button {
                    undoManager?.undo()
                } label: {
                    Text("Undo")
                        .font(.system(size: 14))
                        .foregroundStyle(undoManager?.canUndo == true ? Color.primary : Color.secondary.opacity(0.5))
                }
                .disabled(undoManager?.canUndo != true)

                Text("·")
                    .foregroundStyle(.secondary)

                Button {
                    undoManager?.redo()
                } label: {
                    Text("Redo")
                        .font(.system(size: 14))
                        .foregroundStyle(undoManager?.canRedo == true ? Color.primary : Color.secondary.opacity(0.5))
                }
                .disabled(undoManager?.canRedo != true)

                Menu {
                    Button {
                        exportedText = editorState.exportMarkdown()
                        isShowingShareSheet = true
                    } label: {
                        Label("Export Markdown", systemImage: "arrow.up.doc")
                    }

                    Button {
                        document.isFavorite.toggle()
                        try? modelContext.save()
                    } label: {
                        Label(document.isFavorite ? "Unfavorite" : "Favorite", systemImage: document.isFavorite ? "star.fill" : "star")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.primary)
                        .padding(.leading, 4)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(Color(uiColor: .systemBackground))
    }

    // MARK: - Floating Capsule Toolbar matching Wireframe
    private var floatingCapsuleToolbar: some View {
        HStack(spacing: 24) {
            Button {
                editorState.toggleBoldOnActiveBlock()
            } label: {
                Text("B")
                    .font(.system(size: 16, weight: .bold))
            }

            Button {
                // Slash / Italic command
                withAnimation(.easeInOut(duration: 0.15)) {
                    editorState.isSlashMenuVisible.toggle()
                }
            } label: {
                Text("/")
                    .font(.system(size: 16, weight: .medium, design: .serif))
            }

            Button {
                editorState.insertBlock(type: .heading1)
            } label: {
                Text("H1")
                    .font(.system(size: 14, weight: .bold))
            }

            Button {
                editorState.insertBlock(type: .text)
            } label: {
                Text("•")
                    .font(.system(size: 20, weight: .bold))
            }

            Button {
                editorState.insertBlock(type: .todo)
            } label: {
                Image(systemName: "square")
                    .font(.system(size: 16))
            }

            Button {
                // Ink / pencil quick insert
                editorState.insertBlock(type: .code)
            } label: {
                Image(systemName: "pencil")
                    .font(.system(size: 15))
            }
        }
        .foregroundStyle(Color.primary)
        .padding(.horizontal, 28)
        .padding(.vertical, 14)
        .background(
            Capsule()
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
                .shadow(color: Color.black.opacity(0.12), radius: 16, x: 0, y: 6)
        )
        .overlay(
            Capsule()
                .stroke(Color.secondary.opacity(0.18), lineWidth: 1)
        )
    }

    private func saveDocument() {
        document.updatedAt = .now
        document.searchIndexText = editorState.serialize()
        try? modelContext.save()
    }
}

/// Native UIActivityViewController wrapper for iOS export.
public struct ShareSheet: UIViewControllerRepresentable {
    public let activityItems: [Any]

    public init(activityItems: [Any]) {
        self.activityItems = activityItems
    }

    public func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    public func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
