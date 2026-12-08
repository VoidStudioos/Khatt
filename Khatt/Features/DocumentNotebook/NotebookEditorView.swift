import SwiftUI
import SwiftData
@preconcurrency import PencilKit
import PDFKit
import UniformTypeIdentifiers

public struct NotebookEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.undoManager) private var undoManager

    @Bindable var document: Document
    @State private var notebookState: NotebookDocumentState

    // Active Tooling State
    @State private var selectedTool: NotebookToolType = .pen
    @State private var selectedColor: KhattTheme.PenColor = .inkBlue
    @State private var isShowingPagesDrawer = true
    @State private var isImportingPDF = false
    @State private var exportPayload: ExportSharePayload?
    @State private var ocrDebounceTask: Task<Void, Never>? = nil

    public init(document: Document) {
        self.document = document

        let initialJSON = document.searchIndexText
        let state = NotebookDocumentState.load(
            from: initialJSON,
            documentID: document.id,
            title: document.title
        )
        _notebookState = State(initialValue: state)
    }

    public var body: some View {
        ZStack(alignment: .bottom) {
            Color.khattBackground
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Top Wireframe Navigation Bar
                topNavigationBar

                Divider()
                    .background(Color.khattDivider)

                // Main Workspace: Pages Drawer + Full-bleed Canvas
                HStack(spacing: 0) {
                    // Left Pages Drawer matching wireframe
                    if isShowingPagesDrawer {
                        pagesThumbnailDrawer
                            .frame(width: 140)
                            .background(Color.khattSurface)
                            .transition(.move(edge: .leading))

                        Divider()
                            .background(Color.khattDivider)
                    }

                    // Center Canvas Area
                    centerCanvasArea
                }
            }

            // Floating Capsule Palette matching wireframe
            NotebookToolPalette(
                selectedTool: $selectedTool,
                selectedColor: $selectedColor
            )
            .padding(.bottom, 24)
        }
        .navigationBarBackButtonHidden(true)
        .sheet(item: $exportPayload) { payload in
            ShareSheet(activityItems: payload.items)
        }
        .fileImporter(
            isPresented: $isImportingPDF,
            allowedContentTypes: [.pdf],
            allowsMultipleSelection: false
        ) { result in
            handlePDFImport(result: result)
        }
    }

    // MARK: - Top Navigation Bar (matching wireframe: '< Library', 'PDF · Undo · Redo')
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
                .foregroundStyle(Color.khattTextPrimary)
            }

            Spacer()

            Text(document.title)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(Color.khattTextPrimary)

            Spacer()

            HStack(spacing: 12) {
                Button {
                    isImportingPDF = true
                } label: {
                    Text("PDF")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.khattTextPrimary)
                }

                Text("·")
                    .foregroundStyle(Color.khattTextSecondary)

                Button {
                    undoManager?.undo()
                } label: {
                    Text("Undo")
                        .font(.system(size: 14))
                        .foregroundStyle(undoManager?.canUndo == true ? Color.khattTextPrimary : Color.khattTextSecondary.opacity(0.5))
                }
                .disabled(undoManager?.canUndo != true)

                Text("·")
                    .foregroundStyle(Color.khattTextSecondary)

                Button {
                    undoManager?.redo()
                } label: {
                    Text("Redo")
                        .font(.system(size: 14))
                        .foregroundStyle(undoManager?.canRedo == true ? Color.khattTextPrimary : Color.khattTextSecondary.opacity(0.5))
                }
                .disabled(undoManager?.canRedo != true)

                Menu {
                    Button {
                        isShowingPagesDrawer.toggle()
                    } label: {
                        Label(isShowingPagesDrawer ? "Hide Pages" : "Show Pages", systemImage: "sidebar.left")
                    }

                    Menu("Paper Template") {
                        ForEach(PaperTemplate.allCases) { template in
                            Button {
                                notebookState.pages[notebookState.currentPageIndex].template = template
                                saveState()
                            } label: {
                                Label(template.localizedTitle, systemImage: template.iconName)
                            }
                        }
                    }

                    Menu("Export") {
                        Button {
                            let pagesSnapshot = notebookState.pages
                            let pdfID = notebookState.pdfAssetID
                            let docTitle = document.title
                            Task {
                                let pdfData = await DocumentExportService.exportNotebookPDF(
                                    title: docTitle,
                                    pages: pagesSnapshot,
                                    pdfAssetID: pdfID
                                )
                                if let url = DocumentExportService.writeTempFile(data: pdfData, filename: "\(sanitizedFilename).pdf") {
                                    exportPayload = ExportSharePayload(items: [url])
                                }
                            }
                        } label: {
                            Label("PDF Document (.pdf)", systemImage: "doc.richtext")
                        }

                        Button {
                            let currentPage = notebookState.currentPage
                            Task {
                                if let pngData = await DocumentExportService.exportNotebookPagePNG(page: currentPage),
                                   let url = DocumentExportService.writeTempFile(data: pngData, filename: "\(sanitizedFilename)_p\(currentPage.pageIndex + 1).png") {
                                    exportPayload = ExportSharePayload(items: [url])
                                }
                            }
                        } label: {
                            Label("Current Page PNG (.png)", systemImage: "photo")
                        }

                        Button {
                            let md = DocumentExportService.exportNotebookMarkdown(title: document.title, pages: notebookState.pages)
                            exportPayload = ExportSharePayload(items: [md])
                        } label: {
                            Label("Handwriting OCR Markdown (.md)", systemImage: "doc.plaintext")
                        }
                    }

                    Button(role: .destructive) {
                        notebookState.deletePage(at: notebookState.currentPageIndex)
                        saveState()
                    } label: {
                        Label("Delete Page", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.khattTextPrimary)
                        .padding(.leading, 4)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(Color.khattElevated)
    }

    // MARK: - Left Pages Drawer matching wireframe
    private var pagesThumbnailDrawer: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Pages")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.khattTextPrimary)
                Spacer()
                Button {
                    notebookState.addPage()
                    saveState()
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color.khattAccent)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)

            ScrollView {
                LazyVStack(spacing: 14) {
                    ForEach(notebookState.pages.indices, id: \.self) { index in
                        let isSelected = notebookState.currentPageIndex == index

                        VStack(spacing: 4) {
                            RoundedRectangle(cornerRadius: 10)
                                .fill(Color.khattBackground)
                                .aspectRatio(3/4, contentMode: .fit)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke(isSelected ? Color.khattAccent : Color.khattDivider, lineWidth: isSelected ? 2.5 : 1)
                                )
                                .overlay(
                                    Text("\(index + 1)")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(Color.khattTextSecondary)
                                        .padding(6),
                                    alignment: .topLeading
                                )
                                .onTapGesture {
                                    notebookState.currentPageIndex = index
                                }
                        }
                        .padding(.horizontal, 14)
                    }
                }
            }
        }
    }

    // MARK: - Center Canvas Area matching wireframe
    private var centerCanvasArea: some View {
        let currentPage = notebookState.currentPage

        return ZStack(alignment: .topLeading) {
            // Paper template subtitle matching wireframe: 'Full-bleed page · lined template'
            VStack {
                HStack {
                    Text("Full-bleed page · \(currentPage.template.localizedTitle.lowercased())")
                        .font(.system(size: 13))
                        .foregroundStyle(Color.khattTextSecondary)
                    Spacer()
                }
                .padding(.leading, 24)
                .padding(.top, 16)
                Spacer()
            }
            .zIndex(1)

            // Background Layer: PDF or Paper Template
            if let pdfAssetID = notebookState.pdfAssetID,
               let pdfPageIndex = currentPage.pdfPageIndex {
                PDFNotebookView(pdfAssetID: pdfAssetID, pageIndex: pdfPageIndex)
            } else {
                PaperBackgroundView(template: currentPage.template)
            }

            // Foreground PencilKit Interactive Canvas
            PencilCanvasView(
                strokeAssetID: currentPage.strokeAssetID,
                selectedTool: selectedTool,
                selectedColor: selectedColor,
                onDrawingChanged: { drawing in
                    handleDrawingStrokeUpdate(drawing: drawing, for: currentPage)
                }
            )
            .id(currentPage.id)
        }
    }

    // MARK: - Background Handwriting OCR & State Persistence
    private func handleDrawingStrokeUpdate(drawing: PKDrawing, for page: NotebookPageModel) {
        saveState()

        // Debounced asynchronous Vision OCR in background actor
        let pageID = page.id
        let drawingData = drawing.dataRepresentation()
        ocrDebounceTask?.cancel()
        ocrDebounceTask = Task.detached(priority: .utility) {
            try? await Task.sleep(nanoseconds: 1_200_000_000)
            guard !Task.isCancelled else { return }
            let recognized = await HandwritingRecognizer.shared.recognizeText(fromDrawingData: drawingData)
            if !recognized.isEmpty, !Task.isCancelled {
                await MainActor.run {
                    if let idx = notebookState.pages.firstIndex(where: { $0.id == pageID }) {
                        notebookState.pages[idx].ocrText = recognized
                        saveState()
                    }
                }
            }
        }
    }

    private func handlePDFImport(result: Result<[URL], Error>) {
        guard case .success(let urls) = result, let url = urls.first else { return }
        guard url.startAccessingSecurityScopedResource() else { return }
        defer { url.stopAccessingSecurityScopedResource() }

        guard let data = try? Data(contentsOf: url),
              let pdfDoc = PDFDocument(data: data) else { return }

        let pageCount = pdfDoc.pageCount
        let assetID = UUID().uuidString
        Task {
            _ = try? await AssetStoreManager.shared.saveAsset(id: assetID, data: data)
            await MainActor.run {
                notebookState.isPDFBacked = true
                notebookState.pdfAssetID = assetID
                notebookState.pages = (0..<pageCount).map { index in
                    NotebookPageModel(
                        pageIndex: index,
                        template: .blank,
                        strokeAssetID: UUID().uuidString,
                        pdfPageIndex: index
                    )
                }
                notebookState.currentPageIndex = 0
                saveState()
            }
        }
    }

    private var sanitizedFilename: String {
        let cleaned = document.title.trimmingCharacters(in: .whitespacesAndNewlines)
        return cleaned.isEmpty ? "KhattNotebook" : cleaned.replacingOccurrences(of: "/", with: "-")
    }

    private func saveState() {
        document.updatedAt = .now
        let serialized = notebookState.serialize()
        document.searchIndexText = serialized
        try? modelContext.save()

        let payload = SearchableDocumentPayload(
            id: document.id,
            title: document.title,
            documentType: .notebook,
            rawSerializedContent: serialized,
            tags: document.tags
        )
        Task {
            await SearchIndexEngine.shared.indexDocument(payload)
        }
    }
}
