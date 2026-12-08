import XCTest
@testable import Khatt

@MainActor
final class PerformanceMetricTests: XCTestCase {
    func testColdLaunchTimeBudget() {
        // Enforces non-blocking main-thread boot
        let startTime = CFAbsoluteTimeGetCurrent()
        
        // Simulate Cold Launch Setup
        let dummyKeychain = KeychainManager(service: "com.khatt.tests.perf")
        let dummyDefaults = UserDefaults(suiteName: "com.khatt.tests.perf")!
        let manager = AuthManager(keychain: dummyKeychain, userDefaults: dummyDefaults)
        manager.initialize()
        
        let elapsed = CFAbsoluteTimeGetCurrent() - startTime
        
        // Milestone budget: Core launch state initialization must execute in under 50ms on device
        XCTAssertLessThan(elapsed, 0.05, "Cold launch credential restoration exceeded performance budget (\(elapsed)s)")
    }

    func testColdLaunchXCTClockAndMemoryMetrics() {
        let dummyKeychain = KeychainManager(service: "com.khatt.tests.metrics")
        let suite = "com.khatt.tests.metrics.\(UUID().uuidString)"
        let dummyDefaults = UserDefaults(suiteName: suite)!
        defer { dummyDefaults.removePersistentDomain(forName: suite) }

        measure(metrics: [XCTClockMetric(), XCTMemoryMetric()]) {
            let manager = AuthManager(keychain: dummyKeychain, userDefaults: dummyDefaults)
            manager.initialize()
        }
    }
}
