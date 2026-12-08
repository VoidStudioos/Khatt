import SwiftUI
import SwiftData

@main
struct KhattApp: App {
    @State private var authManager = AuthManager.shared
    @State private var typography = TypographyManager.shared
    @State private var syncManager = CloudSyncManager.shared

    // Initialize SwiftData container using SQLite store with schema [Folder, Document]
    let modelContainer: ModelContainer

    init() {
        // Cold launch execution strictly under 1s:
        // Initialize local credential cache
        MainActor.assumeIsolated {
            AuthManager.shared.initialize()
        }
        self.modelContainer = DatabaseContainer.create()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(authManager)
                .environment(typography)
                .environment(syncManager)
                .modelContainer(modelContainer)
                .task {
                    // Deferred non-blocking post-first-frame initialization (<1s cold launch)
                    let context = modelContainer.mainContext
                    let docs = (try? context.fetch(FetchDescriptor<Document>())) ?? []
                    let payloads = docs.map { doc in
                        SearchableDocumentPayload(
                            id: doc.id,
                            title: doc.title,
                            documentType: doc.type,
                            rawSerializedContent: doc.searchIndexText,
                            tags: doc.tags
                        )
                    }
                    await SearchIndexEngine.shared.indexBatch(payloads)
                    await syncManager.syncIfEligible(authState: authManager.state, modelContext: context)
                }
        }
    }
}

/// Root container dynamically switching between Onboarding/Auth and the Unified Library.
struct ContentView: View {
    @Environment(AuthManager.self) private var authManager
    @Environment(TypographyManager.self) private var typography
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        Group {
            switch authManager.state {
            case .loading:
                ZStack {
                    Color(uiColor: .systemGroupedBackground)
                        .ignoresSafeArea()
                    ProgressView()
                }

            case .unauthenticated:
                AuthView()

            case .authenticated, .guest:
                LibraryView()
        }
        }
        .animation(.easeInOut(duration: 0.25), value: authManager.state)
        .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("KhattPurgeAllUserData"))) { _ in
            Task { @MainActor in
                try? modelContext.delete(model: Document.self)
                try? modelContext.delete(model: Folder.self)
                try? modelContext.save()
                await AssetStoreManager.shared.purgeAllAssets()
                await SearchIndexEngine.shared.purgeAll()
                await CloudSyncManager.shared.purgeCloudData()
            }
        }
    }
}
