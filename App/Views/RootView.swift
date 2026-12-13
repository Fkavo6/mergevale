import SwiftUI

/// The two screens, switched by the bar at the bottom (spec section 6).
struct RootView: View {
    let model: GameModel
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
        // Builds that ended while the app was in the background are reported when it comes back.
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { model.catchUp() }
        }
        // Wakes at the next build end. A new end restarts the task. The loop covers a wake before the end (the clock was
        // set back): it waits again. The wait is capped at an hour, so a bad saved end cannot overflow the sleep.
        .task(id: model.nextBuildEnd) {
            while let end = model.nextBuildEnd, !Task.isCancelled {
                let wait = min(max(0, end.timeIntervalSinceNow), 3600) + 0.5
                try? await Task.sleep(for: .seconds(wait))
                guard !Task.isCancelled else { return }
                model.catchUp()
            }
        }
    }
}
