import Foundation
import AuthenticationServices
import SwiftUI

/// Observable coordinator managing Apple ID authentication, Guest mode, and Keychain persistence.
@MainActor
@Observable
public final class AuthManager {
    public static let shared = AuthManager()

    public private(set) var state: AuthState = .loading
    public var errorMessage: String?

    private let keychain: KeychainManager
    private let userDefaults: UserDefaults

    private enum Keys {
        static let appleUserId = "apple_user_id"
        static let userEmail = "apple_user_email"
        static let userFullName = "apple_user_fullname"
        static let isGuestMode = "khatt_guest_mode_enabled"
        static let hasCompletedOnboarding = "khatt_onboarding_completed"
    }

    public init(
        keychain: KeychainManager = .shared,
        userDefaults: UserDefaults = .standard
    ) {
        self.keychain = keychain
        self.userDefaults = userDefaults
    }

    /// Fast initial boot restoration from Keychain & UserDefaults.
    public func initialize() {
        if let userId = keychain.get(forKey: Keys.appleUserId), !userId.isEmpty {
            let email = keychain.get(forKey: Keys.userEmail)
            let fullName = keychain.get(forKey: Keys.userFullName)
            state = .authenticated(userId: userId, email: email, fullName: fullName)
            // Verify credential validity asynchronously in background without blocking launch
            Task {
                await verifyCredentialState(for: userId)
            }
        } else if userDefaults.bool(forKey: Keys.isGuestMode) {
            state = .guest
        } else {
            state = .unauthenticated
        }
    }

    /// Asynchronously check if the Apple ID authorization is still active or revoked.
    public func verifyCredentialState(for userId: String) async {
        let provider = ASAuthorizationAppleIDProvider()
        do {
            let credentialState = try await provider.credentialState(forUserID: userId)
            switch credentialState {
            case .authorized:
                // Still authorized, state remains .authenticated
                break
            case .revoked, .notFound:
                // User revoked app access in Apple ID settings
                handleRevokedCredentials()
            case .transferred:
                break
            @unknown default:
                break
            }
        } catch {
            // Network issue or temporary failure; do not lock user out of offline notes
        }
    }

    /// Handles successful ASAuthorization response from Sign in with Apple.
    public func handleAuthorization(_ authorization: ASAuthorization) {
        guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential else {
            errorMessage = "Invalid authorization credential received."
            return
        }

        let userId = credential.user
        keychain.set(userId, forKey: Keys.appleUserId)

        // Apple only sends full name and email on the FIRST authorization.
        var email = keychain.get(forKey: Keys.userEmail)
        if let credentialEmail = credential.email, !credentialEmail.isEmpty {
            email = credentialEmail
            keychain.set(credentialEmail, forKey: Keys.userEmail)
        }

        var fullNameString = keychain.get(forKey: Keys.userFullName)
        if let nameComponents = credential.fullName {
            let formatted = PersonNameComponentsFormatter().string(from: nameComponents).trimmingCharacters(in: .whitespacesAndNewlines)
            if !formatted.isEmpty {
                fullNameString = formatted
                keychain.set(formatted, forKey: Keys.userFullName)
            }
        }

        userDefaults.set(false, forKey: Keys.isGuestMode)
        userDefaults.set(true, forKey: Keys.hasCompletedOnboarding)
        errorMessage = nil
        state = .authenticated(userId: userId, email: email, fullName: fullNameString)
    }

    /// Handles authorization error (e.g. user canceled or network error).
    public func handleAuthorizationError(_ error: Error) {
        if let authError = error as? ASAuthorizationError {
            switch authError.code {
            case .canceled:
                // User simply dismissed the prompt; do not display an alarming error
                errorMessage = nil
            case .failed:
                errorMessage = "Authentication failed. Please try again."
            case .invalidResponse:
                errorMessage = "Invalid response from Apple ID server."
            case .notHandled:
                errorMessage = "Sign in request was not handled."
            case .unknown:
                errorMessage = "An unexpected error occurred during sign in."
            default:
                errorMessage = "Sign in with Apple encountered an error (\(authError.code.rawValue))."
            }
        } else {
            errorMessage = error.localizedDescription
        }
    }

    /// Guest mode lets the user use all core note-taking features locally without an account.
    public func continueAsGuest() {
        userDefaults.set(true, forKey: Keys.isGuestMode)
        userDefaults.set(true, forKey: Keys.hasCompletedOnboarding)
        errorMessage = nil
        state = .guest
    }

    /// Signs out the user, clearing credentials and returning to unauthenticated state.
    public func signOut() {
        keychain.clearAll()
        userDefaults.set(false, forKey: Keys.isGuestMode)
        errorMessage = nil
        state = .unauthenticated
    }

    /// In-app Account Deletion complying strictly with App Store Guideline 5.1.1(v).
    /// Wipes all local and cloud credentials and resets app to clean state.
    public func deleteAccount(onDataPurge: (() -> Void)? = nil) {
        // 1. Purge all local Keychain data
        keychain.clearAll()

        // 2. Clear user preferences
        userDefaults.removeObject(forKey: Keys.appleUserId)
        userDefaults.removeObject(forKey: Keys.userEmail)
        userDefaults.removeObject(forKey: Keys.userFullName)
        userDefaults.set(false, forKey: Keys.isGuestMode)
        userDefaults.set(false, forKey: Keys.hasCompletedOnboarding)

        // 3. Trigger callback for database/asset store purge
        onDataPurge?()

        // 4. Return to unauthenticated state
        errorMessage = nil
        state = .unauthenticated
    }

    private func handleRevokedCredentials() {
        keychain.clearAll()
        if userDefaults.bool(forKey: Keys.isGuestMode) {
            state = .guest
        } else {
            state = .unauthenticated
        }
    }
}
