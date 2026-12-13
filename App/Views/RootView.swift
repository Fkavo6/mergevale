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
        // While the notes card asks, VoiceOver cannot reach the screens or the tab bar behind it.
        .accessibilityHidden(model.isAskingAboutNotes)
        .tint(Palette.newGame)
        // The notes card covers both screens and the tab bar while it asks (phase 4 spec section 5.2).
        .overlay {
            if model.isAskingAboutNotes {
                NotesAskCard(model: model)
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.2), value: model.isAskingAboutNotes)
        // One announcement per notice, whichever screen is showing it. `initial` also reads out a banner set while the model
        // was made, before any view existed (builds that ended while the app was closed).
        .onChange(of: model.notice?.id, initial: true) {
            if let notice = model.notice {
                AccessibilityNotification.Announcement(notice.text).post()
            }
        }
        // Coming back to the front removes the notes, reports builds that ended meanwhile and reads the time from the web
        // again. Going to the background schedules the notes.
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active:
                model.appBecameActive()
                Task { await readWebTime() }
            case .background:
                gameClock.appWentToBackground()
                model.appWentToBackground()
            default:
                break
            }
        }
        // The first open does the same as coming back. Catching up twice finds nothing the second time, and the once a
        // minute limit stops a second web read when the scene also turns active.
        .task {
            model.appBecameActive()
            await readWebTime()
        }
        // Wakes at the next build end, counted in game time. A new end restarts the task. The loop covers a wake before the
        // end (game time stood still): it waits again. The wait is capped at a minute, because a web reading can move game
        // time forward without changing the end, and the build should not finish late on screen.
        .task(id: model.nextBuildEnd) {
            while let left = model.secondsToNextBuildEnd, !Task.isCancelled {
                let wait = min(max(0, left), 60) + 0.5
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
