import SwiftUI

/// The two screens, switched by the bar at the bottom (spec section 6).
struct RootView: View {
    let model: GameModel
    /// The game clock, read from the web when the app opens and when it comes back to the front (phase 4 spec section 3).
    let gameClock: GameClock
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TabView {
            ContentView(model: model)
                .tabItem { Label("Board", systemImage: "square.grid.3x3.fill") }
            TownView(model: model)
                .tabItem { Label("Town", systemImage: "house.fill") }
        }
        .tint(Palette.newGame)
        // One announcement per notice, whichever screen is showing it. `initial` also reads out a banner set while the model
        // was made, before any view existed (builds that ended while the app was closed).
        .onChange(of: model.notice?.id, initial: true) {
            if let notice = model.notice {
                AccessibilityNotification.Announcement(notice.text).post()
            }
        }
        // Builds that ended while the app was in the background are reported when it comes back, and the time is read
        // from the web again.
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                model.catchUp()
                Task { await readWebTime() }
            }
        }
        // The first open reads the time from the web too. The once a minute limit stops a second read when the scene
        // also turns active.
        .task { await readWebTime() }
        // Wakes at the next build end, counted in game time. A new end restarts the task. The loop covers a wake before the
        // end (game time stood still): it waits again. The wait is capped at an hour, so a bad saved end cannot overflow
        // the sleep.
        .task(id: model.nextBuildEnd) {
            while let left = model.secondsToNextBuildEnd, !Task.isCancelled {
                let wait = min(max(0, left), 3600) + 0.5
                try? await Task.sleep(for: .seconds(wait))
                guard !Task.isCancelled else { return }
                model.catchUp()
            }
        }
    }

    /// Reads the time from the web (at most once a minute, silent on failure). When a reading came in, the town catches up
    /// to it, since game time may have moved.
    private func readWebTime() async {
        if await gameClock.checkWebTime() {
            model.catchUp()
        }
    }
}
