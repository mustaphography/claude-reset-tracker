import XCTest
@testable import ClaudeResetTracker

final class OtherProvidersTests: XCTestCase {
    func testParsesFeedAndKeepsMissingWindowsUnknown() {
        let json = """
        {"providers":[
          {"id":"gpt","fiveHour":{"usedPct":null,"resetsAt":null},
           "weekly":{"usedPct":12.5,"resetsAt":"2027-01-03T02:46:13+03:00"},"readAt":"2026-12-27T02:46:12+03:00"},
          {"id":"gemini","fiveHour":{"usedPct":0,"resetsAt":"2026-12-27T07:43:20+03:00"},"weekly":null,
           "thirdParty":{"fiveHour":{"usedPct":50},"weekly":{"usedPct":25}}},
          {"fiveHour":{}}
        ]}
        """
        let out = FeedLimits.parse(Data(json.utf8))
        XCTAssertEqual(out.count, 3)
        XCTAssertEqual(out["antigravity"]?.fiveHour.used, 50)
        XCTAssertNil(out["gpt"]?.fiveHour.used)
        XCTAssertEqual(out["gpt"]?.weekly.used, 12.5)
        XCTAssertNotNil(out["gpt"]?.weekly.resetsAt)
        XCTAssertEqual(out["gemini"]?.fiveHour.used, 0)
        XCTAssertNil(out["gemini"]?.weekly.resetsAt)
    }

    func testBadFeedIsEmpty() {
        XCTAssertTrue(FeedLimits.parse(Data("nope".utf8)).isEmpty)
    }
}
