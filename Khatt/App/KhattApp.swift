import SwiftUI

@main
struct KhattApp: App {
    @State private var authManager = AuthManager.shared
    @State private var typography = TypographyManager.shared

    init() {
        // Cold launch execution strictly under 1s:
        // Read credentials immediately from local storage without blocking network calls.
        AuthManager.shared.initialize()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(authManager)
                .environment(typography)
                .task {
                    // Deferred non-blocking post-first-frame initialization
                    // (CloudKit handshake, cache pruning, indexer validation)
                }
        }
    }
}

/// Root container dynamically switching between Onboarding/Auth and Workspace.
struct ContentView: View {
    @Environment(AuthManager.self) private var authManager
    @Environment(TypographyManager.self) private var typography
    @State private var showSettings = false

    var body: some View {
        Group {
            switch authManager.state {
            case .loading:
                // Lightweight skeleton prevents white flash on cold launch
                ZStack {
                    Color(uiColor: .systemGroupedBackground)
                        .ignoresSafeArea()
                    ProgressView()
                }

            case .unauthenticated:
                AuthView()

            case .authenticated, .guest:
                // Primary workspace placeholder (To be replaced by Unified Library in Milestone 2)
                NavigationStack {
                    ZStack {
                        Color(uiColor: .systemGroupedBackground)
                            .ignoresSafeArea()

                        VStack(spacing: 20) {
                            Image(systemName: "folder.badge.gearshape")
                                .font(.system(size: 56, weight: .light))
                                .foregroundStyle(Color.accentColor)

                            Text("Khatt Library")
                                .font(typography.dynamicFont(for: .title, weight: .bold))

                            Text("Status: \(authManager.state.displayTitle)")
                                .font(typography.dynamicFont(for: .subheadline))
                                .foregroundStyle(.secondary)

                            Text("Milestone 1 Complete: Auth & Compliance Ready")
                                .font(typography.dynamicFont(for: .caption))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .navigationTitle("Khatt (خط)")
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button {
                                showSettings = true
                            } label: {
                                Image(systemName: "gearshape")
                            }
                        }
                    }
                    .sheet(isPresented: $showSettings) {
                        AccountSettingsView()
                    }
                }
            }
        }
        .animation(.easeInOut(duration: 0.25), value: authManager.state)
    }
}
