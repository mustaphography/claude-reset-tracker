# Claude Reset Tracker

A tiny macOS menu bar app that shows the **clock time** of your next Claude 5‑hour usage reset and tints it by your **real usage**. Glance up, see `5:00 AM` in green/yellow/red. That's it.

No countdown to do math on, no notifications, no telemetry. It reads your real usage straight from Anthropic's own usage endpoint (the same way the [Nimbalyst](https://github.com/Nimbalyst/nimbalyst) editor does).

## GPT, Gemini and Antigravity rows (optional)

The popover can also show GPT, Gemini and Antigravity limits. The app does not fetch these itself: it reads them from `~/.mufasa/feeds/usage.json`, written by a separate local script that is not part of this repository. Without that file, those rows show `—` and the Claude row works as usual.

## Why it exists

Claude's 5‑hour rate window opens with your first message and resets 5 hours later. Knowing the **clock time** of the reset ("11:00 PM") is more useful than a moving "1h 47m left," and a quick color tells you how much of your limit you've burned without opening anything.

## Install

Requires macOS 13 (Ventura) or newer, Swift 5.9 or newer (included with Xcode or Command Line Tools), and a logged‑in Claude Code (`claude`).

```bash
git clone https://github.com/mustaphography/claude-reset-tracker.git
cd claude-reset-tracker
./build.sh --install
```

That compiles the app, packages it as `Claude Reset Tracker.app`, copies it to `/Applications`, and launches it. Look for the colored time in your menu bar.

**macOS may show a Keychain prompt when the tracker refreshes.** The requesting executable is `/usr/bin/security`, which the tracker uses to read your Claude Code token. For a safer one-time approval, choose **Allow**. macOS will ask again on each refresh.

**Always Allow** grants `/usr/bin/security` ongoing access to this Keychain item. Any program that invokes that helper can then read the item without another prompt. You can revoke the approval in **Keychain Access**. A future version could use `Security.framework` to request access under the app's own identity.

To launch on login: System Settings → General → Login Items → add `Claude Reset Tracker`.

## How it works

The menu bar shows your next reset time, colored by how much of the 5‑hour limit you've used:

| Usage | Color |
| --- | --- |
| Above 0% and below 50% | 🟢 green |
| 50% to below 80% | 🟡 yellow |
| 80% and up | 🔴 red |
| Unknown | gray |

At exactly 0% no window is active, so the menu bar shows `—`. Anthropic supplies the live percentage and, when available, the reset time.

1. Reads your Claude Code OAuth token from the macOS Keychain (item `Claude Code-credentials`).
2. Calls `GET https://api.anthropic.com/api/oauth/usage` with that token (headers: `Authorization: Bearer …`, `anthropic-beta: oauth-2025-04-20`).
3. Reads `five_hour.utilization` (your usage %) and `five_hour.resets_at` (the exact reset instant), plus `seven_day` for the weekly figure.
4. Re‑checks every 5 minutes, and every time you open the popover.

Refreshing never launches `claude` or sends a local webhook to start a usage window. It runs `/usr/bin/security` to read the token. When no window is active, send a message in Claude Code to start one. The next refresh will display its reset time when available.

This is the same approach the open‑source Nimbalyst editor uses, including the 50% / 80% color thresholds.

**Endpoint stability:** The OAuth usage endpoint is undocumented and may change its response format or authentication requirements without notice, making live usage unavailable. When the API supplies no reset time, the tracker attempts to reconstruct an active window from local transcripts using first prompt + 5 hours, rounded up to a UTC hour. A reconstructed time is gray when the live usage percentage is unknown; transcripts cannot recover account-wide percentages or weekly usage, and no reset is shown if neither source provides an active window.

### Offline fallback

If you're offline or your login has expired, the app falls back to **reconstructing** the reset from your local transcripts in `~/.claude/projects/` (or `$CLAUDE_CONFIG_DIR/projects`): it finds your first prompt of the current window and computes first‑message + 5h, **rounded up to the top of the UTC hour** (the reset can only round up — rounding down would hand out free quota). In this mode the time still shows, in gray, but the usage color is unavailable.

## Privacy & security

- The tracker reads the OAuth token from the Keychain item **Claude Code created** (`Claude Code-credentials`) via `/usr/bin/security`. [UsageService.swift](Sources/ClaudeResetTracker/UsageService.swift)
- It sends the token only to **`https://api.anthropic.com/api/oauth/usage`**, Anthropic's usage endpoint. It uses an ephemeral session, disables caching, and refuses redirects.
- It **never writes the token to disk, never logs it, and never sends it anywhere else.** No analytics, no third‑party servers, no network calls besides that one Anthropic endpoint.

## States

| What you see | What it means |
| --- | --- |
| **Colored time (e.g. `5:00 AM`)** | The color reflects live 5‑hour usage. If the API omits the reset time, the tracker can reconstruct it from local transcripts. Click to see the 5‑hour and weekly percentages when available, rounded to whole numbers. |
| **Gray time** | The reset time is available and live 5‑hour usage is unknown. |
| **Usage unavailable** | No active window can be shown, and the login has expired or the Claude Code Keychain item is missing or unreadable. If your login expired, run `claude`, sign in, then click Refresh. If macOS prompts for Keychain access, choose **Allow**. |
| **—** | The menu bar has no reset time to show. Open the popover for details. |

## Limitations

- **Account‑wide and accurate.** Because the numbers come from Anthropic's account‑level endpoint, they reflect your real usage across machines and clients — not just this Mac. (The old transcript‑only approach couldn't do this; the API can.)
- **Needs a logged‑in Claude Code.** The token comes from Claude Code's Keychain item. No Claude Code login → no usage (offline fallback shows the reconstructed time in gray).
- **Ad‑hoc signed.** On first launch macOS may say "from an unidentified developer." Right‑click the app → Open → Open. After that it launches normally.

## Project layout

```
claude-reset-tracker/
├── Package.swift
├── Sources/ClaudeResetTracker/
│   ├── ClaudeResetTrackerApp.swift   # @main, MenuBarExtra wiring
│   ├── SessionTracker.swift          # state, API + transcript fallback, refresh loop
│   ├── UsageService.swift            # Keychain read + Anthropic usage API
│   ├── MenuBarIcon.swift             # colored-time rendering + thresholds
│   └── MenuBarView.swift             # the small popover UI
├── build.sh                          # SPM build + .app bundle wrapper
├── LICENSE
└── README.md
```

Pure Swift, SwiftUI `MenuBarExtra`, no external dependencies. The release binary is around 200 KB.

## Development

```bash
swift build          # debug build
swift test           # unit tests (reset arithmetic, colour thresholds, no auto-start, usage session)
./build.sh           # release .app in ./build
```

## Disclaimer

Not affiliated with or endorsed by Anthropic. The usage endpoint this app reads is undocumented and may change or stop working at any time.

## License

MIT. See [LICENSE](LICENSE).
