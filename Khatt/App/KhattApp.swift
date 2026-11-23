import SwiftUI
import SwiftData

@main
struct KhattApp: App {
    @State private var authManager = AuthManager.shared
    @State private var typography = TypographyManager.shared

    // Initialize SwiftData container using SQLite store with schema [Folder, Document]
    let modelContainer: ModelContainer

    init() {
        // Cold launch execution strictly under 1s:
        // Initialize local credential cache
        AuthManager.shared.initialize()
        self.modelContainer = DatabaseContainer.create()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(authManager)
                .environment(typography)
                .modelContainer(modelContainer)
                .task {
                    // Deferred non-blocking background initialization
                    // Runs after the first UI frame has painted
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
        .onAppear {
            // Setup account purge callback for Guideline 5.1.1(v)
            setupDataPurgeHandler()
        }
    }

    private func setupDataPurgeHandler() {
        // When user initiates Delete Account, purge all SwiftData records and disk assets
        NotificationCenter.default.addObserver(
            forName: NSNotification.Name("KhattPurgeAllUserData"),
            object: nil,
            queue: .main
        ) { _ in
            Task {
                try? modelContext.delete(model: Document.self)
                try? modelContext.delete(model: Folder.self)
                try? modelContext.save()
                await AssetStoreManager.shared.purgeAllAssets()
            }
        }
    }
}
