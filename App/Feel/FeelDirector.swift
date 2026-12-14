import SwiftUI

/// Turns new entries of the model's feel log into sounds and haptics, each entry once (phase 5 spec sections 4.2 and
/// 4.3, decision D2). The app makes one, and RootView alone calls it: both tabs stay alive, so a tab that played sounds
/// would play them twice. It never starts or stops the music (that follows the Music switch, Task 16).
@MainActor
final class FeelDirector {
    /// Plays the sound effects.
    private let sound: SoundPlayer
    /// The Sound effects and Haptics switches, read at each call so a change counts at once.
    private let settings: FeelSettings
    /// The id of the newest feel already handled, nil before the first call. Starting at nil plays the feels the model
    /// logged before any view existed (the launch catch-up) once. It only moves forward in `handle`, even while both
    /// switches are off, so turning a switch back on never replays old moments.
    private(set) var cursor: Int?

    /// A director that plays through `sound` behind the switches in `settings`.
    init(sound: SoundPlayer, settings: FeelSettings) {
        self.sound = sound
        self.settings = settings
    }

    /// Handles the feels in `feels` newer than the cursor, as one batch: plays their sounds (`FeelSound.cues(for:)`)
    /// while Sound effects is on, and returns their strongest haptic (`FeelHaptic.feedback(for:)`) while Haptics is on,
    /// nil otherwise or when nothing is new. The cursor then points at the newest of them. An empty or older log (a new
    /// game empties the log, but ids keep counting) changes nothing.
    func handle(_ feels: [Feel]) -> SensoryFeedback? {
        let fresh = feels.filter { feel in cursor.map { feel.id > $0 } ?? true }
        guard let newest = fresh.map(\.id).max() else { return nil }
        cursor = newest
        let events = fresh.map(\.event)
        if settings.soundEffects {
            for cue in FeelSound.cues(for: events) {
                sound.play(cue)
            }
        }
        return settings.haptics ? FeelHaptic.feedback(for: events) : nil
    }

    /// The new town level card came up (phase 5 spec section 4.1): plays its jingle while Sound effects is on, and
    /// returns the success haptic while Haptics is on (phase 5 spec section 4.2), nil otherwise.
    func levelMomentShown() -> SensoryFeedback? {
        if settings.soundEffects {
            sound.play(.newLevel)
        }
        return settings.haptics ? .success : nil
    }

    /// Moves the cursor to `id` without playing anything, so the feels up to it never play. The app does not call it
    /// (its one director starts at nil, before the first feel is handled); tests use it to start in the middle of a log.
    func startCursor(at id: Int?) {
        cursor = id
    }
}
