import SwiftUI

@main
struct MergevaleApp: App {
    /// The game clock every timer runs on (phase 4 spec section 5.1).
    @State private var gameClock: GameClock
    @State private var model: GameModel

    init() {
        let clock = GameClock.live()
        _gameClock = State(initialValue: clock)
        _model = State(initialValue: GameModel(
            clock: { clock.now() },
            notes: SystemNoteCenter(),
            settings: UserDefaults.standard,
            clockHolds: { clock.isHolding }
        ))
    }

    var body: some Scene {
        WindowGroup {
            RootView(model: model, gameClock: gameClock)
        }
    }
}
