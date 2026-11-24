import AppKit
import XCTest
@testable import ClaudeResetTracker

final class MenuBarIconTests: XCTestCase {
    func testUsageColorThresholds() {
        let green = NSColor(srgbRed: 34 / 255.0, green: 197 / 255.0, blue: 94 / 255.0, alpha: 1)
        let yellow = NSColor(srgbRed: 234 / 255.0, green: 179 / 255.0, blue: 8 / 255.0, alpha: 1)
        let red = NSColor(srgbRed: 239 / 255.0, green: 68 / 255.0, blue: 68 / 255.0, alpha: 1)

        XCTAssertEqual(MenuBarIcon.color(utilization: 49), green)
        XCTAssertEqual(MenuBarIcon.color(utilization: 50), yellow)
        XCTAssertEqual(MenuBarIcon.color(utilization: 79), yellow)
        XCTAssertEqual(MenuBarIcon.color(utilization: 80), red)
    }

    func testUnknownUsageIsGray() {
        let gray = NSColor(srgbRed: 0.6, green: 0.6, blue: 0.62, alpha: 1)
        XCTAssertEqual(MenuBarIcon.color(utilization: nil), gray)
    }

    /// The menu-bar extra paints the reset time into an NSImage. VoiceOver reads
    /// the image's accessibility description.
    func testRenderExposesPaintedTimeToVoiceOver() {
        let image = MenuBarIcon.render(text: "5:00 AM", color: MenuBarIcon.neutral)
        XCTAssertEqual(
            image.accessibilityDescription,
            "5:00 AM",
            "Menu bar extra is a bitmap; VoiceOver needs accessibilityDescription."
        )
    }
}
