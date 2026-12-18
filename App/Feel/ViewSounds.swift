import Foundation

/// The sounds the views play themselves (phase 5 spec section 4.3): button taps, and sheets and menus opening and
/// closing. The game's moments (a merge, coins, a finished building) play from `RootView` through `FeelDirector`
/// instead. Both use the app's one player, and both stay quiet while the Sound effects switch is off. It also starts and
/// stops the music loop, which has its own switch.
@MainActor
struct ViewSounds {
    /// The app's one player, shared with `FeelDirector`.
    let player: SoundPlayer
    /// The Settings switches.
    let settings: FeelSettings

    /// Plays `name` while the Sound effects switch is on; does nothing while it is off.
    func play(_ name: SoundName) {
        guard settings.soundEffects else { return }
        player.play(name)
    }

    /// The sound of a sheet or menu opening or closing. A close that let a held moment or the level card play its own sound
    /// (`GameModel.closeWasLoud`) makes none, so one tap still makes one sound.
    func playCover(open: Bool, closeWasLoud: Bool) {
        if open {
            play(.sheetOpen)
        } else if !closeWasLoud {
            play(.sheetClose)
        }
    }

    /// Plays the music loop while the app is in front (`inFront`) and the Music switch is on, and stops it otherwise
    /// (phase 5 spec section 4.3). With no loop in the app (5A, contract D10) it does nothing at all, so the audio
    /// session is never set up for music that does not exist.
    func updateMusic(inFront: Bool) {
        guard player.hasMusic else { return }
        player.setMusic(playing: inFront && settings.music)
    }
}
