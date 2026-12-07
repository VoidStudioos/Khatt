import XCTest
@testable import Khatt

@MainActor
final class AuthTests: XCTestCase {
    var suiteName: String!
    var userDefaults: UserDefaults!
    var keychain: KeychainManager!
    var authManager: AuthManager!

    override func setUp() async throws {
        try await super.setUp()
        suiteName = "com.khatt.tests.\(UUID().uuidString)"
        userDefaults = UserDefaults(suiteName: suiteName)!
        keychain = KeychainManager(service: "com.khatt.tests.keychain.\(UUID().uuidString)")
        authManager = AuthManager(keychain: keychain, userDefaults: userDefaults)
    }

    override func tearDown() async throws {
        keychain.clearAll()
        userDefaults.removePersistentDomain(forName: suiteName)
        try await super.tearDown()
    }

    func testInitialStateUnauthenticated() {
        authManager.initialize()
        XCTAssertEqual(authManager.state, .unauthenticated)
        XCTAssertFalse(authManager.state.isAuthenticated)
        XCTAssertFalse(authManager.state.isGuest)
    }

    func testGuestModeActivation() {
        authManager.initialize()
        authManager.continueAsGuest()

        XCTAssertEqual(authManager.state, .guest)
        XCTAssertTrue(authManager.state.isGuest)
        XCTAssertFalse(authManager.state.isAuthenticated)

        // Verify state is preserved across app reboots
        let rebootAuthManager = AuthManager(keychain: keychain, userDefaults: userDefaults)
        rebootAuthManager.initialize()
        XCTAssertEqual(rebootAuthManager.state, .guest)
    }

    func testSignOutClearsState() {
        authManager.continueAsGuest()
        XCTAssertEqual(authManager.state, .guest)

        authManager.signOut()
        XCTAssertEqual(authManager.state, .unauthenticated)
    }

    func testAccountDeletionGuidelineCompliance() {
        // Setup authenticated dummy credentials
        keychain.set("mock_user_12345", forKey: "apple_user_id")
        keychain.set("user@privaterelay.appleid.com", forKey: "apple_user_email")

        var dataPurgeCalled = false

        authManager.deleteAccount {
            dataPurgeCalled = true
        }

        XCTAssertTrue(dataPurgeCalled, "Data purge callback must be invoked on account deletion")
        XCTAssertNil(keychain.get(forKey: "apple_user_id"), "Keychain credentials must be wiped")
        XCTAssertNil(keychain.get(forKey: "apple_user_email"))
        XCTAssertEqual(authManager.state, .unauthenticated)
    }

    func testKeychainReadWriteCycle() {
        let key = "test_token_key"
        let value = "secure_token_abc_xyz"

        let saveResult = keychain.set(value, forKey: key)
        XCTAssertTrue(saveResult)

        let retrieved = keychain.get(forKey: key)
        XCTAssertEqual(retrieved, value)

        let deleteResult = keychain.delete(forKey: key)
        XCTAssertTrue(deleteResult)
        XCTAssertNil(keychain.get(forKey: key))
    }
}
