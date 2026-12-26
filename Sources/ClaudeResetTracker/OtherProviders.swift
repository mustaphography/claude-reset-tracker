import Foundation

/// GPT, Gemini and Antigravity limits, read from the local usage feed
/// (`~/.mufasa/feeds/usage.json`). This app makes no GPT or Gemini requests itself.
struct FeedLimits {
    struct Window {
        var used: Double?     // 0–100
        var resetsAt: Date?
        static let unknown = Window(used: nil, resetsAt: nil)
    }

    var fiveHour: Window
    var weekly: Window
    var readAt: Date?

    static let folder = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent(".mufasa/feeds")

    static func load() -> [String: FeedLimits] {
        guard let data = try? Data(contentsOf: folder.appendingPathComponent("usage.json")) else { return [:] }
        return parse(data)
    }

    /// Keys: "claude", "gpt", "gemini", plus "antigravity" (its Claude + GPT allowance).
    static func parse(_ data: Data) -> [String: FeedLimits] {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let providers = root["providers"] as? [[String: Any]] else { return [:] }
        var out: [String: FeedLimits] = [:]
        for p in providers {
            guard let id = p["id"] as? String else { continue }
            let readAt = UsageService.parseISO(p["readAt"] as? String)
            out[id] = FeedLimits(fiveHour: window(p["fiveHour"]), weekly: window(p["weekly"]), readAt: readAt)
            if let third = p["thirdParty"] as? [String: Any] {
                out["antigravity"] = FeedLimits(
                    fiveHour: window(third["fiveHour"]), weekly: window(third["weekly"]), readAt: readAt)
            }
        }
        return out
    }

    private static func window(_ any: Any?) -> Window {
        let w = any as? [String: Any]
        return Window(used: (w?["usedPct"] as? NSNumber)?.doubleValue,
                      resetsAt: UsageService.parseISO(w?["resetsAt"] as? String))
    }

    /// Ask the feed to read every provider again now.
    static func requestRefresh() {
        guard FileManager.default.fileExists(atPath: folder.path) else { return }
        FileManager.default.createFile(atPath: folder.appendingPathComponent("usage.refresh").path, contents: nil)
    }
}
