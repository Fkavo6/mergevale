import Foundation
import Observation

/// The three switches in the Settings sheet (phase 5 spec section 4.4): sound effects, music and haptics, all on at
/// first. Each change is kept at once in the settings store (the phone's settings in the app, memory in tests), outside
/// the game save, so Start over keeps the player's choices.
@MainActor
@Observable
final class FeelSettings {
    /// The settings key for the Sound effects switch.
    static let soundEffectsKey = "feel.sounds"
    /// The settings key for the Music switch.
    static let musicKey = "feel.music"
    /// The settings key for the Haptics switch.
    static let hapticsKey = "feel.haptics"

    /// True when the game plays its sound effects.
    var soundEffects: Bool {
        didSet { store.set(soundEffects, forKey: Self.soundEffectsKey) }
    }
    /// True when the game plays its music loop (once one is bundled, decision D10).
    var music: Bool {
        didSet { store.set(music, forKey: Self.musicKey) }
    }
    /// True when the game taps the phone for merges, finished buildings, new levels and refused taps (phase 5 spec
    /// section 4.2).
    var haptics: Bool {
        didSet { store.set(haptics, forKey: Self.hapticsKey) }
    }

    /// Where the switches are kept.
    @ObservationIgnored private let store: KeyValueStore

    /// Reads the switches from `store`. A switch that was never changed has no stored value and counts as on; reading
    /// stores nothing.
    init(store: KeyValueStore) {
        self.store = store
        soundEffects = store.object(forKey: Self.soundEffectsKey) as? Bool ?? true
        music = store.object(forKey: Self.musicKey) as? Bool ?? true
        haptics = store.object(forKey: Self.hapticsKey) as? Bool ?? true
    }
}
