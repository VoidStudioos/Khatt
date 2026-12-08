import XCTest

final class LaunchAndScrollPerformanceTests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testColdLaunchPerformanceMetric() throws {
        let app = XCUIApplication()
        measure(metrics: [XCTApplicationLaunchMetric(waitUntilResponsive: true)]) {
            app.launch()
        }
    }

    @MainActor
    func testGuestEntryAndLibraryScrollHitchMetric() throws {
        let app = XCUIApplication()
        app.launch()

        // Enter guest mode if on first-launch Auth screen
        let guestButton = app.buttons["khatt_continue_guest_button"]
        if guestButton.waitForExistence(timeout: 3) {
            guestButton.tap()
        }

        // Create a document if library is empty so scroll container is mounted
        let newDocButton = app.buttons["New Document"]
        if newDocButton.waitForExistence(timeout: 3) {
            newDocButton.tap()
            let createButton = app.buttons["Create"]
            if createButton.waitForExistence(timeout: 3) {
                createButton.tap()
            }
        }

        let scrollView = app.scrollViews["khatt_library_scroll"]
        if scrollView.waitForExistence(timeout: 3) {
            measure(metrics: [XCTOSSignpostMetric.scrollingAndDecelerationMetric]) {
                scrollView.swipeUp(velocity: .fast)
                scrollView.swipeDown(velocity: .fast)
            }
        }
    }
}
