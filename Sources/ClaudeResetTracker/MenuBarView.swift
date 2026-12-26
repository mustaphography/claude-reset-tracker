import SwiftUI

struct MenuBarView: View {
    @ObservedObject var tracker: SessionTracker
    @State private var feed: [String: FeedLimits] = FeedLimits.load()
    @AppStorage("antigravityDrawerOpen") private var drawerOpen = false

    private static let weekdayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.setLocalizedDateFormatFromTemplate("EEE jmm")
        return f
    }()

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.timeStyle = .short
        f.dateStyle = .none
        return f
    }()

    private static let claudeTint = Color.orange
    private static let gptTint = Color.teal
    private static let geminiTint = Color.blue

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            columnTitles
            row("Claude", tint: Self.claudeTint, fiveHour: claudeFiveHour, weekly: claudeWeekly)
            // The GPT plan has no 5-hour window, so that cell stays empty.
            row("GPT", tint: Self.gptTint, fiveHour: nil,
                weekly: feed["gpt"]?.weekly ?? .unknown, readAt: feed["gpt"]?.readAt)
            row("Gemini", tint: Self.geminiTint, fiveHour: feed["gemini"]?.fiveHour ?? .unknown,
                weekly: feed["gemini"]?.weekly ?? .unknown, readAt: feed["gemini"]?.readAt)
            if tracker.authExpired {
                Text("Claude Code login expired. Run `claude` and sign in, then click Refresh.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            drawer
            Divider()
            footer
        }
        .padding(12)
        .frame(width: 268)
        .onAppear {
            tracker.refresh()
            feed = FeedLimits.load()
        }
        .onReceive(Timer.publish(every: 5, on: .main, in: .common).autoconnect()) { _ in
            feed = FeedLimits.load()
        }
    }

    // If the app's own request is refused, use the feed's last good Claude reading.
    private var claudeFiveHour: FeedLimits.Window {
        if tracker.utilization == nil, let w = feed["claude"]?.fiveHour, w.used != nil { return w }
        return FeedLimits.Window(used: tracker.utilization,
                                 resetsAt: tracker.hasActiveSession ? tracker.nextReset : nil)
    }

    private var claudeWeekly: FeedLimits.Window {
        if tracker.weeklyUtilization == nil, let w = feed["claude"]?.weekly, w.used != nil { return w }
        return FeedLimits.Window(used: tracker.weeklyUtilization, resetsAt: tracker.weeklyReset)
    }

    private var columnTitles: some View {
        HStack(spacing: 4) {
            Color.clear.frame(width: 54, height: 1)
            Text("5-hour reset").frame(maxWidth: .infinity, alignment: .leading)
            Text("Weekly reset").frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 8)
        .font(.caption2)
        .foregroundStyle(.secondary)
    }

    private func row(_ name: String, tint: Color, fiveHour: FeedLimits.Window?,
                     weekly: FeedLimits.Window, readAt: Date? = nil) -> some View {
        HStack(spacing: 4) {
            VStack(alignment: .leading, spacing: 1) {
                Text(name)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(tint)
                // Say so when the feed has stopped updating, rather than pass old numbers off as live.
                if let readAt, Date().timeIntervalSince(readAt) > 900 {
                    Text("\(SessionTracker.countdown(from: readAt, to: Date())) old")
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 54, alignment: .leading)
            cell(fiveHour, formatter: Self.timeFormatter)
            cell(weekly, formatter: Self.weekdayFormatter)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(tint.opacity(0.13), in: RoundedRectangle(cornerRadius: 7))
    }

    private func cell(_ window: FeedLimits.Window?, formatter: DateFormatter) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            if let window {
                let now = Date()
                let reset = window.resetsAt.flatMap { $0 > now ? $0 : nil }
                Text(reset.map { formatter.string(from: $0) } ?? "—")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Color(nsColor: MenuBarIcon.color(utilization: window.used)))
                Text(detail(used: window.used, reset: reset, now: now))
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func detail(used: Double?, reset: Date?, now: Date) -> String {
        guard let used else { return "unknown" }
        var text = "\(Int(used.rounded()))% used"
        if let reset { text += " · \(SessionTracker.countdown(from: now, to: reset))" }
        return text
    }

    @ViewBuilder private var drawer: some View {
        Button {
            drawerOpen.toggle()
        } label: {
            HStack(spacing: 4) {
                Image(systemName: drawerOpen ? "chevron.down" : "chevron.right")
                    .frame(width: 10)
                Text("Antigravity")
                Spacer()
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        if drawerOpen {
            // One shared allowance for Claude and GPT inside Antigravity.
            row("Claude\n+ GPT", tint: .purple, fiveHour: feed["antigravity"]?.fiveHour ?? .unknown,
                weekly: feed["antigravity"]?.weekly ?? .unknown, readAt: feed["antigravity"]?.readAt)
        }
    }

    private var footer: some View {
        HStack(spacing: 8) {
            Button {
                tracker.refresh()
                FeedLimits.requestRefresh()
                feed = FeedLimits.load()
            } label: {
                Label("Refresh", systemImage: "arrow.clockwise")
                    .labelStyle(.titleAndIcon)
            }
            .buttonStyle(.plain)
            .opacity(tracker.isLoading ? 0.5 : 1)
            .disabled(tracker.isLoading)

            Spacer()

            Button {
                NSApplication.shared.terminate(nil)
            } label: {
                Text("Quit")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .keyboardShortcut("q")
        }
        .font(.caption)
    }
}
