import SwiftUI
import SwiftData

public struct AccountSettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var authManager: AuthManager = .shared
    @Bindable var typography: TypographyManager = .shared
    @Bindable var syncManager: CloudSyncManager = .shared

    @State private var showDeleteConfirmation = false
    @State private var showSignOutConfirmation = false

    public init() {}

    public var body: some View {
        NavigationStack {
            List {
                // MARK: - Identity Section
                Section(header: Text("Account").font(typography.dynamicFont(for: .caption, weight: .semibold))) {
                    HStack(spacing: 14) {
                        Image(systemName: authManager.state.isGuest ? "person.crop.circle.badge.clock" : "person.crop.circle.fill.badge.checkmark")
                            .font(.system(size: 36))
                            .foregroundStyle(authManager.state.isGuest ? Color.secondary : Color.accentColor)

                        VStack(alignment: .leading, spacing: 4) {
                            Text(authManager.state.displayTitle)
                                .font(typography.dynamicFont(for: .headline))
                                .foregroundStyle(Color.primary)

                            Text(authManager.state.isGuest ? "Local storage only (No cloud sync)" : "iCloud Status: \(syncManager.status.displayLabel)")
                                .font(typography.dynamicFont(for: .subheadline))
                                .foregroundStyle(Color.secondary)
                        }
                    }
                    .padding(.vertical, 6)

                    if authManager.state.isAuthenticated {
                        Button {
                            Task {
                                await syncManager.syncIfEligible(authState: authManager.state, modelContext: modelContext)
                            }
                        } label: {
                            Label("Sync Now", systemImage: "arrow.triangle.2.circlepath")
                                .font(typography.dynamicFont(for: .body))
                        }
                        .disabled(syncManager.status == .syncing)
                    }

                    if authManager.state.isGuest {
                        Button {
                            authManager.signOut() // Returns to AuthView to sign in with Apple
                        } label: {
                            Label("Sign in with Apple for iCloud", systemImage: "apple.logo")
                                .font(typography.dynamicFont(for: .body, weight: .medium))
                        }
                    }
                }

                // MARK: - Typography & Appearance
                Section(header: Text("Typography & Script").font(typography.dynamicFont(for: .caption, weight: .semibold))) {
                    Picker("Font Family", selection: $typography.currentFontFamily) {
                        ForEach(AppFontFamily.allCases) { family in
                            Text(family.localizedName)
                                .font(typography.dynamicFont(for: .body, overrideFamily: family))
                                .tag(family)
                        }
                    }
                    .pickerStyle(.menu)

                    Text("Khatt supports native RTL layout with bilingual English and Persian typography.")
                        .font(typography.dynamicFont(for: .caption))
                        .foregroundStyle(Color.secondary)
                }

                // MARK: - Account Management (Guideline 5.1.1(v))
                Section(header: Text("Session & Data Management").font(typography.dynamicFont(for: .caption, weight: .semibold))) {
                    if authManager.state.isAuthenticated {
                        Button(role: .none) {
                            showSignOutConfirmation = true
                        } label: {
                            Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                                .font(typography.dynamicFont(for: .body))
                        }

                        Button(role: .destructive) {
                            showDeleteConfirmation = true
                        } label: {
                            Label("Delete Account", systemImage: "trash.fill")
                                .font(typography.dynamicFont(for: .body, weight: .medium))
                                .foregroundStyle(.red)
                        }
                    } else if authManager.state.isGuest {
                        Button(role: .destructive) {
                            showDeleteConfirmation = true
                        } label: {
                            Label("Reset Local Data", systemImage: "trash")
                                .font(typography.dynamicFont(for: .body))
                                .foregroundStyle(.red)
                        }
                    }
                }

                // MARK: - App Store & Legal
                Section(header: Text("About").font(typography.dynamicFont(for: .caption, weight: .semibold))) {
                    HStack {
                        Text("Version")
                            .font(typography.dynamicFont(for: .body))
                        Spacer()
                        Text("1.0.0 (Build 1)")
                            .font(typography.dynamicFont(for: .body))
                            .foregroundStyle(Color.secondary)
                    }

                    HStack {
                        Text("Privacy Policy")
                            .font(typography.dynamicFont(for: .body))
                        Spacer()
                        Text("Zero Tracking")
                            .font(typography.dynamicFont(for: .footnote))
                            .foregroundStyle(Color.green)
                    }
                }
            }
            .navigationTitle("Settings")
            .confirmationDialog(
                "Sign Out",
                isPresented: $showSignOutConfirmation,
                titleVisibility: .visible
            ) {
                Button("Sign Out", role: .destructive) {
                    authManager.signOut()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Your local documents will remain on this device, but iCloud sync will be paused.")
            }
            .confirmationDialog(
                "Delete Account & Wipe Data",
                isPresented: $showDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("Delete Account & Erase All", role: .destructive) {
                    authManager.deleteAccount {
                        NotificationCenter.default.post(name: NSNotification.Name("KhattPurgeAllUserData"), object: nil)
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This action is irreversible. All saved credentials, local caches, and synced records will be permanently deleted.")
            }
        }
    }
}
