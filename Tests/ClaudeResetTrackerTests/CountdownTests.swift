import AppKit
import XCTest
@testable import ClaudeResetTracker

final class CountdownTests: XCTestCase {
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    func testCountdownFormats() {
        XCTAssertEqual(SessionTracker.countdown(from: now, to: now.addingTimeInterval(17 * 60 + 59)), "17m")
        XCTAssertEqual(SessionTracker.countdown(from: now, to: now.addingTimeInterval(2 * 3600 + 17 * 60)), "2h 17m")
        XCTAssertEqual(SessionTracker.countdown(from: now, to: now.addingTimeInterval(27 * 3600 + 5 * 60)), "1d 3h")
        XCTAssertEqual(SessionTracker.countdown(from: now, to: now.addingTimeInterval(-60)), "0m")
    }

    func testMenuShowsClockAndBothTimers() {
        let segs = SessionTracker.menuSegments(
            fiveHourReset: now.addingTimeInterval(2 * 3600 + 17 * 60), fiveHourUtilization: 3,
            weeklyReset: now.addingTimeInterval(27 * 3600), weeklyUtilization: 72, now: now)
        XCTAssertEqual(segs.count, 2)
        XCTAssertTrue(segs[0].0.hasSuffix(" · 2h 17m"), segs[0].0)
        XCTAssertTrue(segs[0].0.contains(":"), "5-hour part keeps the reset clock time")
        XCTAssertEqual(segs[1].0, "  |  W 1d 3h")
        XCTAssertEqual(segs[1].1, MenuBarIcon.color(utilization: 72))
    }

    func testNoWindowStillShowsWeekly() {
        let segs = SessionTracker.menuSegments(
            fiveHourReset: nil, fiveHourUtilization: nil,
            weeklyReset: now.addingTimeInterval(3600), weeklyUtilization: 10, now: now)
        XCTAssertEqual(segs.map(\.0), ["—", "  |  W 1h 0m"])
    }

    func testSegmentedRenderSpeaksWholeLabel() {
        let image = MenuBarIcon.render(segments: [("1:39 AM · 2h 17m", MenuBarIcon.neutral), ("  |  W 1d 3h", MenuBarIcon.neutral)])
        XCTAssertEqual(image.accessibilityDescription, "1:39 AM · 2h 17m  |  W 1d 3h")
    }

    func testWeeklyResetParsed() {
        XCTAssertNotNil(UsageService.parseISO("2026-12-03T23:59:59.920000+00:00"))
    }
}
