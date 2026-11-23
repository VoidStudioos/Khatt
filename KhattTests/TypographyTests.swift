import XCTest
import SwiftUI
@testable import Khatt

@MainActor
final class TypographyTests: XCTestCase {
    var typography: TypographyManager!

    override func setUp() async throws {
        try await super.setUp()
        typography = TypographyManager()
    }

    func testSupportedFontFamilies() {
        let families = AppFontFamily.allCases
        XCTAssertEqual(families.count, 3)
        XCTAssertTrue(families.contains(.system))
        XCTAssertTrue(families.contains(.vazirmatn))
        XCTAssertTrue(families.contains(.shabnam))
    }

    func testSystemFontResolution() {
        typography.currentFontFamily = .system
        let font = typography.dynamicFont(for: .headline, weight: .bold)
        XCTAssertNotNil(font)
    }

    func testCustomFontResolutionFallbacks() {
        typography.currentFontFamily = .vazirmatn
        let fontVazir = typography.dynamicFont(for: .title, weight: .medium)
        XCTAssertNotNil(fontVazir)

        typography.currentFontFamily = .shabnam
        let fontShabnam = typography.dynamicFont(for: .body, weight: .regular)
        XCTAssertNotNil(fontShabnam)
    }
}
