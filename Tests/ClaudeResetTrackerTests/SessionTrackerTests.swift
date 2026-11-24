import XCTest
@testable import ClaudeResetTracker

/// Synthetic-fixture tests for the offline transcript fallback. Every fixture is
/// written into a per-test temp directory; nothing here touches the Keychain,
/// the network, or the real ~/.claude tree.
final class SessionTrackerTests: XCTestCase {
    private static let window: TimeInterval = 5 * 60 * 60
    private static let lookback: TimeInterval = 12 * 60 * 60

    private var tempDir: URL!

    private static let iso: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    override func setUpWithError() throws {
        tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("claude-reset-tracker-tests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: tempDir)
    }

    // MARK: - Window reconstruction

    /// A local-command meta entry (caveat/stdout) never reaches the Anthropic
    /// API, so it cannot open a usage window. If the only activity after the
    /// previous window's reset is such an entry, there is no active window.
    func testMetaEntriesDoNotOpenPhantomWindow() throws {
        try writeTranscript(lines: [
            userPrompt(ago: 6.5 * 3600),                 // real window, reset ~1.5h ago
            assistantReply(ago: 6.4 * 3600),
            toolResult(ago: 6.3 * 3600),
            metaCaveat(ago: 25 * 60),                    // local command, long after reset
            localCommandStdout(ago: 20 * 60),
        ])

        XCTAssertNil(detectStart())
    }

    /// A real user prompt landing after the previous window's reset opens a new
    /// window — the meta filter must not suppress genuine activity.
    func testRealPromptAfterResetOpensNewWindow() throws {
        try writeTranscript(lines: [
            userPrompt(ago: 6.5 * 3600),
            assistantReply(ago: 6.4 * 3600),
            userPrompt(ago: 20 * 60, text: "another real question"),
        ])

        let start = try XCTUnwrap(detectStart())
        XCTAssertEqual(start.timeIntervalSinceNow, -20 * 60, accuracy: 60)
    }

    /// Prompts within a single window keep the window's first prompt as start.
    func testOngoingWindowReturnsFirstPrompt() throws {
        try writeTranscript(lines: [
            userPrompt(ago: 2 * 3600),
            assistantReply(ago: 110 * 60),
            toolResult(ago: 100 * 60),
            userPrompt(ago: 30 * 60, text: "follow-up"),
        ])

        let start = try XCTUnwrap(detectStart())
        XCTAssertEqual(start.timeIntervalSinceNow, -2 * 3600, accuracy: 60)
    }

    /// An expired window with no later activity means no active window.
    func testExpiredWindowWithNoLaterPromptsReturnsNil() throws {
        try writeTranscript(lines: [
            userPrompt(ago: 6.5 * 3600),
            assistantReply(ago: 6.4 * 3600),
        ])

        XCTAssertNil(detectStart())
    }

    // MARK: - Reset-time rounding (UTC)

    func testResetTimeRoundsUpToTopOfUTCHour() throws {
        let start = try XCTUnwrap(Self.iso.date(from: "2026-08-31T10:20:00.000Z"))
        let expected = try XCTUnwrap(Self.iso.date(from: "2026-08-31T16:00:00.000Z"))
        XCTAssertEqual(SessionTracker.resetTime(forStart: start, window: Self.window), expected)
    }

    func testResetTimeKeepsExactHourBoundary() throws {
        let start = try XCTUnwrap(Self.iso.date(from: "2026-08-31T10:00:00.000Z"))
        let expected = try XCTUnwrap(Self.iso.date(from: "2026-08-31T15:00:00.000Z"))
        XCTAssertEqual(SessionTracker.resetTime(forStart: start, window: Self.window), expected)
    }

    /// The refresh code in SessionTracker never launches `claude` or sends a
    /// local webhook to start a window. UsageService runs `/usr/bin/security`
    /// to read the token.
    func testTrackerHasNoAutomaticWindowKickoffSideEffects() throws {
        let packageRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let sourceURL = packageRoot
            .appendingPathComponent("Sources/ClaudeResetTracker/SessionTracker.swift")
        let source = try String(contentsOf: sourceURL, encoding: .utf8)

        XCTAssertFalse(source.contains("kickoffNextWindowIfNeeded"))
        XCTAssertFalse(source.contains("claude-reset-kickoff"))
        XCTAssertFalse(source.contains("Process()"))
    }

    // MARK: - Fixtures

    private func detectStart() -> Date? {
        SessionTracker.detectActiveSessionStart(
            at: tempDir.path,
            windowDuration: Self.window,
            lookbackDuration: Self.lookback
        )
    }

    private func writeTranscript(lines: [String]) throws {
        let projectDir = tempDir.appendingPathComponent("-Users-test-some-project", isDirectory: true)
        try FileManager.default.createDirectory(at: projectDir, withIntermediateDirectories: true)
        let file = projectDir.appendingPathComponent("3fa85f64-5717-4562-b3fc-2c963f66afa6.jsonl")
        try lines.joined(separator: "\n").write(to: file, atomically: true, encoding: .utf8)
    }

    private func stamp(_ ago: TimeInterval) -> String {
        Self.iso.string(from: Date().addingTimeInterval(-ago))
    }

    private func userPrompt(ago: TimeInterval, text: String = "hello") -> String {
        #"{"type":"user","isSidechain":false,"message":{"role":"user","content":"\#(text)"},"timestamp":"\#(stamp(ago))"}"#
    }

    private func assistantReply(ago: TimeInterval) -> String {
        #"{"type":"assistant","message":{"role":"assistant","content":[{"type":"text","text":"hi there"}]},"timestamp":"\#(stamp(ago))"}"#
    }

    private func toolResult(ago: TimeInterval) -> String {
        #"{"type":"user","isSidechain":false,"message":{"role":"user","content":[{"type":"tool_result","tool_use_id":"toolu_01ABC","content":"ok"}]},"timestamp":"\#(stamp(ago))"}"#
    }

    private func metaCaveat(ago: TimeInterval) -> String {
        #"{"type":"user","isSidechain":false,"isMeta":true,"message":{"role":"user","content":"Caveat: The messages below were generated by the user while running local commands."},"timestamp":"\#(stamp(ago))"}"#
    }

    private func localCommandStdout(ago: TimeInterval) -> String {
        #"{"type":"user","isSidechain":false,"isMeta":true,"message":{"role":"user","content":"<local-command-stdout>$ /cost</local-command-stdout>"},"timestamp":"\#(stamp(ago))"}"#
    }
}
