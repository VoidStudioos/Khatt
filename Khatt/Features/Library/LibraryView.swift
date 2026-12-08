@preconcurrency import Foundation
import SwiftUI
@preconcurrency import SwiftData

/// Navigation filter categories for the Library sidebar / top filter.
public enum LibrarySidebarFilter: Hashable {
    case all
    case recents
    case favorites
    case folder(Folder)

    public var title: String {
        switch self {
        case .all: return "All Documents"
        case .recents: return "Recents"
        case .favorites: return "Favorites"
        case .folder(let folder): return folder.name
        }
    }

    public var icon: String {
        switch self {
        case .all: return "tray.full.fill"
        case .recents: return "clock.fill"
        case .favorites: return "star.fill"
        case .folder(let folder): return folder.icon
        }
    }
}

public struct LibraryView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @Query(sort: \Document.lastOpenedAt, order: .reverse)
    private var allDocuments: [Document]

    @Query(sort: \Folder.name)
    private var allFolders: [Folder]

    private var rootFolders: [Folder] {
        allFolders.filter { $0.parent == nil }
    }

    @State private var selectedFilter: LibrarySidebarFilter? = .all
    @State private var selectedTypeFilter: DocumentType? = nil
    @State private var searchText: String = ""
    @State private var ftsMatchedDocumentIDs: Set<UUID> = []
    @State private var ftsSnippetsByID: [UUID: SearchResultItem] = [:]
    @State private var selectedDocument: Document?
    @Bindable private var syncManager: CloudSyncManager = .shared

    @State private var isShowingCreateDocSheet = false
    @State private var isShowingCreateFolderSheet = false
    @State private var isShowingSettings = false

    public init() {}

    public var body: some View {
        Group {
            if horizontalSizeClass == .compact {
                NavigationStack {
                    documentListContent
                        .navigationDestination(item: $selectedDocument) { doc in
                            documentDestinationView(for: doc)
                        }
                }
            } else {
                NavigationSplitView {
                    sidebarContent
                } content: {
                    documentListContent
                } detail: {
                    detailPlaceholder
                }
            }
        }
        .sheet(isPresented: $isShowingCreateDocSheet) {
            CreateDocumentSheet(preselectedFolder: currentFolderFilter)
        }
        .sheet(isPresented: $isShowingCreateFolderSheet) {
            CreateFolderSheet()
        }
        .sheet(isPresented: $isShowingSettings) {
            AccountSettingsView()
        }
        .task(id: searchText) {
            let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty {
                ftsMatchedDocumentIDs = []
                ftsSnippetsByID = [:]
            } else {
                let hits = await SearchIndexEngine.shared.search(query: trimmed)
                ftsMatchedDocumentIDs = Set(hits.map(\.id))
                ftsSnippetsByID = Dictionary(uniqueKeysWithValues: hits.map { ($0.id, $0) })
            }
        }
    }

    // MARK: - Sidebar Column
    private var sidebarContent: some View {
        List(selection: $selectedFilter) {
            Section("Library") {
                NavigationLink(value: LibrarySidebarFilter.all) {
                    Label("All Documents", systemImage: "tray.full.fill")
                }
                NavigationLink(value: LibrarySidebarFilter.recents) {
                    Label("Recents", systemImage: "clock.fill")
                }
                NavigationLink(value: LibrarySidebarFilter.favorites) {
                    Label("Favorites", systemImage: "star.fill")
                }
            }

            Section {
                ForEach(rootFolders) { folder in
                    NavigationLink(value: LibrarySidebarFilter.folder(folder)) {
                        Label(folder.name, systemImage: folder.icon)
                    }
                    .contextMenu {
                        Button(role: .destructive) {
                            deleteFolder(folder)
                        } label: {
                            Label("Delete Folder", systemImage: "trash")
                        }
                    }
                }
            } header: {
                HStack {
                    Text("Folders")
                    Spacer()
                    Button {
                        isShowingCreateFolderSheet = true
                    } label: {
                        Image(systemName: "folder.badge.plus")
                            .font(.system(size: 13))
                    }
                }
            }
        }
        .navigationTitle("Khatt (خط)")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    isShowingSettings = true
                } label: {
                    Image(systemName: "gearshape")
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Text(syncManager.status.displayLabel)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - Document Grid/List Column
    private var documentListContent: some View {
        VStack(spacing: 0) {
            // Document Type Filter Pills
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    typeFilterPill(title: "All", type: nil)
                    ForEach(DocumentType.allCases) { type in
                        typeFilterPill(title: type.localizedTitle, type: type)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            }
            .background(Color(uiColor: .systemGroupedBackground))

            Divider()

            // Main Grid
            if filteredDocuments.isEmpty {
                emptyStateView
            } else {
                ScrollView {
                    LazyVGrid(
                        columns: [GridItem(.adaptive(minimum: 165, maximum: 240), spacing: 14)],
                        spacing: 14
                    ) {
                        ForEach(filteredDocuments) { doc in
                            DocumentCardView(
                                document: doc,
                                onToggleFavorite: {
                                    doc.isFavorite.toggle()
                                    try? modelContext.save()
                                },
                                onDelete: {
                                    deleteDocument(doc)
                                },
                                onRename: { newName in
                                    doc.title = newName
                                    doc.updatedAt = .now
                                    try? modelContext.save()
                                }
                            )
                            .onTapGesture {
                                doc.lastOpenedAt = .now
                                selectedDocument = doc
                            }
                        }
                    }
                    .padding(16)
                }
                .accessibilityIdentifier("khatt_library_scroll")
                .background(Color(uiColor: .systemGroupedBackground))
            }
        }
        .navigationTitle((selectedFilter ?? .all).title)
        .searchable(text: $searchText, prompt: "Search titles & notes")
        .toolbar {
            if horizontalSizeClass == .compact {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Button {
                            selectedFilter = .all
                        } label: {
                            Label("All Documents", systemImage: "tray.full.fill")
                        }
                        Button {
                            selectedFilter = .recents
                        } label: {
                            Label("Recents", systemImage: "clock.fill")
                        }
                        Button {
                            selectedFilter = .favorites
                        } label: {
                            Label("Favorites", systemImage: "star.fill")
                        }
                        if !rootFolders.isEmpty {
                            Divider()
                            ForEach(rootFolders) { folder in
                                Button {
                                    selectedFilter = .folder(folder)
                                } label: {
                                    Label(folder.name, systemImage: folder.icon)
                                }
                            }
                        }
                        Divider()
                        Button {
                            isShowingCreateFolderSheet = true
                        } label: {
                            Label("New Folder", systemImage: "folder.badge.plus")
                        }
                        Button {
                            isShowingSettings = true
                        } label: {
                            Label("Settings", systemImage: "gearshape")
                        }
                    } label: {
                        Image(systemName: "line.3.horizontal.decrease.circle")
                    }
                }
            }
            ToolbarItem(placement: .primaryAction) {
                Button {
                    isShowingCreateDocSheet = true
                } label: {
                    Label("New Document", systemImage: "plus")
                }
            }
        }
    }

    @ViewBuilder
    private func documentDestinationView(for doc: Document) -> some View {
        switch doc.type {
        case .page:
            BlockEditorView(document: doc)
        case .notebook:
            NotebookEditorView(document: doc)
        case .board:
            BoardEditorView(document: doc)
        }
    }

    // MARK: - Detail Placeholder
    private var detailPlaceholder: some View {
        ZStack {
            Color(uiColor: .systemGroupedBackground)
                .ignoresSafeArea()

            if let doc = selectedDocument {
                documentDestinationView(for: doc)
            } else {
                VStack(spacing: 12) {
                    Image(systemName: "doc.text.magnifyingglass")
                        .font(.system(size: 48, weight: .light))
                        .foregroundStyle(.secondary)
                    Text("Select a document to open")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    // MARK: - Helper Views & Computed Properties
    private func typeFilterPill(title: String, type: DocumentType?) -> some View {
        let isSelected = selectedTypeFilter == type
        return Button {
            withAnimation(.easeInOut(duration: 0.15)) {
                selectedTypeFilter = type
            }
        } label: {
            HStack(spacing: 5) {
                if let type {
                    Image(systemName: type.iconName)
                        .font(.system(size: 11))
                }
                Text(title)
                    .font(.system(size: 12, weight: .medium))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(isSelected ? Color.accentColor : Color(uiColor: .secondarySystemGroupedBackground))
            .foregroundStyle(isSelected ? Color.white : Color.primary)
            .clipShape(Capsule())
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "note.text.badge.plus")
                .font(.system(size: 52, weight: .light))
                .foregroundStyle(.secondary)

            Text("No Documents Found")
                .font(.headline)

            Text("Create your first Page, Notebook, or Canvas Board to get started.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            Button {
                isShowingCreateDocSheet = true
            } label: {
                Label("Create Document", systemImage: "plus")
                    .font(.headline)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(Color.accentColor)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .padding(.top, 8)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(uiColor: .systemGroupedBackground))
    }

    private var currentFolderFilter: Folder? {
        if case .folder(let folder) = (selectedFilter ?? .all) {
            return folder
        }
        return nil
    }

    private var filteredDocuments: [Document] {
        allDocuments.filter { doc in
            // Filter by sidebar category
            switch selectedFilter ?? .all {
            case .all:
                break
            case .recents:
                break // Sorted by lastOpenedAt already
            case .favorites:
                guard doc.isFavorite else { return false }
            case .folder(let folder):
                guard doc.folder?.id == folder.id else { return false }
            }

            // Filter by type pill
            if let type = selectedTypeFilter {
                guard doc.type == type else { return false }
            }

            // Filter by search query (SQLite FTS5 index + instant fallback)
            if !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                let query = searchText.lowercased()
                let ftsMatch = ftsMatchedDocumentIDs.contains(doc.id)
                let titleMatch = doc.title.lowercased().contains(query)
                let tagMatch = doc.tags.contains { $0.lowercased().contains(query) }
                let searchIndexMatch = doc.searchIndexText.lowercased().contains(query)
                guard ftsMatch || titleMatch || tagMatch || searchIndexMatch else { return false }
            }

            return true
        }
    }

    private func deleteDocument(_ document: Document) {
        if selectedDocument?.id == document.id {
            selectedDocument = nil
        }
        let deletedID = document.id
        modelContext.delete(document)
        try? modelContext.save()
        Task {
            await SearchIndexEngine.shared.removeDocument(id: deletedID)
        }
    }

    private func deleteFolder(_ folder: Folder) {
        if case .folder(let current) = selectedFilter, current.id == folder.id {
            selectedFilter = .all
        }
        modelContext.delete(folder)
        try? modelContext.save()
    }
}
