import SwiftUI

@main
struct MergevaleApp: App {
    /// The game clock every timer runs on (phase 4 spec section 5.1).
    @State private var gameClock: GameClock
    @State private var model: GameModel
    /// The Sound effects, Music and Haptics switches, kept in the phone's settings (phase 5 spec section 4.4).
    @State private var feelSettings: FeelSettings
    /// The app's one sound player. Making it loads no sound and leaves the audio session alone, because the hosted
    /// tests run this init (phase 5 decision D15).
    @State private var sound: SystemSoundPlayer
    /// Plays each new moment's sound and haptic once, for RootView (phase 5 decision D2).
    @State private var director: FeelDirector

    init() {
        let clock = GameClock.live()
        _gameClock = State(initialValue: clock)
        _model = State(initialValue: GameModel(
            clock: { clock.now() },
            notes: SystemNoteCenter(),
            settings: UserDefaults.standard,
            clockHolds: { clock.isHolding }
        ))
        let feelSettings = FeelSettings(store: UserDefaults.standard)
        let sound = SystemSoundPlayer()
        _feelSettings = State(initialValue: feelSettings)
        _sound = State(initialValue: sound)
        _director = State(initialValue: FeelDirector(sound: sound, settings: feelSettings))
    }

    var body: some Scene {
        WindowGroup {
            RootView(model: model, gameClock: gameClock, settings: feelSettings, sound: sound, director: director)
        }
    }
}
