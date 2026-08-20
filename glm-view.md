# GLM View — Claude Reset Tracker

> Reviewed by GLM (Cline) · 2026-06-18 · Read-only audit (brief), no files modified

## What this is

A tiny Swift/SwiftUI macOS menu-bar app that shows the clock time of the next Claude 5-hour usage reset, tinted by real usage data pulled from Anthropic's usage endpoint. Self-contained, real shipped app with `build.sh`, ad-hoc signing.

## Tech stack

| Layer    | Tech                     |
| -------- | ------------------------ |
| Language | Swift                    |
| UI       | SwiftUI (menu bar)       |
| Build    | Package.swift + build.sh |
| Platform | macOS                    |

## Brief observations

**Strong points**

- Solves a real, personal pain point (when does my Claude quota reset?) — the best kind of utility.
- Menu-bar app is the correct UX for a glanceable status indicator.
- Self-contained Swift package — no Electron, no bloat.

**Concerns**

- Depends on Anthropic's usage endpoint — if that API changes or requires auth changes, the app breaks silently.
- Ad-hoc signing means it won't run on other Macs without re-signing.

## What I'd improve

1. **Add graceful degradation** — if the usage endpoint is unreachable, show "next reset: unknown" rather than crashing or showing stale data.
2. **Document the auth flow** in the README — how does it read Anthropic usage? Session cookie? API key?

## Verdict

A clean, purpose-built utility. Nothing to fix architecturally; just make it resilient to API changes.
