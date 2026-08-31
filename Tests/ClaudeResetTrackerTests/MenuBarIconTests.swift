import AppKit
import XCTest
@testable import ClaudeResetTracker

/// The menu-bar extra paints the reset time into an NSImage. VoiceOver cannot
/// OCR those pixels — AppKit only speaks `NSImage.accessibilityDescription`.
final class MenuBarIconTests: XCTestCase {
    func testRenderExposesPaintedTimeToVoiceOver() {
        let image = MenuBarIcon.render(text: "5:00 AM", color: MenuBarIcon.neutral)
        XCTAssertEqual(
            image.accessibilityDescription,
            "5:00 AM",
            "Menu bar extra is a bitmap; VoiceOver needs accessibilityDescription."
        )
    }
}
