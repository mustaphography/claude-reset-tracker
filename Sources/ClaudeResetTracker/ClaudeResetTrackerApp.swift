import SwiftUI
import AppKit

@main
struct ClaudeResetTrackerApp: App {
    @StateObject private var tracker = SessionTracker()

    var body: some Scene {
        MenuBarExtra {
            MenuBarView(tracker: tracker)
        } label: {
            let image = tracker.menuBarImage
            Image(nsImage: image)
                .accessibilityLabel(image.accessibilityDescription ?? "Claude Reset Tracker")
        }
        .menuBarExtraStyle(.window)
    }
}
