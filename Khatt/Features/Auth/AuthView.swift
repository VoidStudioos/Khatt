import SwiftUI
import AuthenticationServices

public struct AuthView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Bindable var authManager: AuthManager = .shared
    @Bindable var typography: TypographyManager = .shared

    public init() {}

    public var body: some View {
        NavigationStack {
            ZStack {
                Color(uiColor: .systemGroupedBackground)
                    .ignoresSafeArea()

                VStack(spacing: 32) {
                    Spacer(minLength: 20)

                    // MARK: - App Identity Header
                    VStack(spacing: 12) {
                        Image(systemName: "pencil.and.scribble")
                            .font(.system(size: 64, weight: .light))
                            .foregroundStyle(Color.accentColor)
                            .accessibilityHidden(true)

                        Text("Khatt")
                            .font(typography.dynamicFont(for: .largeTitle, weight: .bold))
                            .foregroundStyle(Color.primary)

                        Text("خط — Notes, Ink & Canvas")
                            .font(typography.dynamicFont(for: .title3, weight: .medium))
                            .foregroundStyle(Color.secondary)

                        Text("Your unified space for block pages, handwritten notebooks, and infinite canvas boards.")
                            .font(typography.dynamicFont(for: .subheadline))
                            .foregroundStyle(Color.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                            .padding(.top, 4)
                    }

                    Spacer()

                    // MARK: - Error Banner
                    if let error = authManager.errorMessage {
                        HStack(spacing: 10) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.red)
                            Text(error)
                                .font(typography.dynamicFont(for: .footnote))
                                .foregroundStyle(.red)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Color.red.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .padding(.horizontal, 24)
                    }

                    // MARK: - Action Buttons
                    VStack(spacing: 14) {
                        // Sign in with Apple Button
                        SignInWithAppleButton(
                            .signIn,
                            onRequest: { request in
                                request.requestedScopes = [.fullName, .email]
                            },
                            onCompletion: { result in
                                switch result {
                                case .success(let authorization):
                                    authManager.handleAuthorization(authorization)
                                case .failure(let error):
                                    authManager.handleAuthorizationError(error)
                                }
                            }
                        )
                        .signInWithAppleButtonStyle(colorScheme == .dark ? .white : .black)
                        .frame(maxWidth: 360, minHeight: 52, maxHeight: 52)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .accessibilityLabel("Sign in with Apple")

                        // Guest / Continue Without Account
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                authManager.continueAsGuest()
                            }
                        } label: {
                            HStack {
                                Image(systemName: "person.crop.circle")
                                Text("Continue without account")
                            }
                            .font(typography.dynamicFont(for: .body, weight: .semibold))
                            .foregroundStyle(Color.primary)
                            .frame(maxWidth: 360, minHeight: 50)
                            .background(Color(uiColor: .secondarySystemGroupedBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
                            )
                        }
                        .accessibilityIdentifier("khatt_continue_guest_button")
                        .accessibilityHint("Use all note-taking features locally on this device without creating an account.")

                        // Privacy & App Review Notice
                        Text("No account required to write or draw. Signing in with Apple enables private iCloud sync across your iPhone and iPad.")
                            .font(typography.dynamicFont(for: .caption2))
                            .foregroundStyle(Color.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 28)
                            .padding(.top, 6)
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 24)
                }
            }
        }
    }
}
