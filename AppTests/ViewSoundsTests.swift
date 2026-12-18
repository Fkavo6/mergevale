import XCTest
@testable import Mergevale

/// The sounds the views play themselves and the press feel of the game's own buttons (phase 5 spec section 4.3): button
/// and sheet sounds play only while Sound effects is on, the music follows its switch and the app being in front, and a
/// pressed button shrinks a little unless Reduce Motion is on.
@MainActor
final class ViewSoundsTests: XCTestCase {
    /// Records what the views asked the player to do.
    private final class FakeSoundPlayer: SoundPlayer {
        var played: [SoundName] = []
        var music: [Bool] = []
        var hasMusic = false
        func play(_ sound: SoundName) { played.append(sound) }
        func setMusic(playing: Bool) { music.append(playing) }
    }

    private let player = FakeSoundPlayer()
    private let settings = FeelSettings(store: MemoryStore())

    private var sounds: ViewSounds { ViewSounds(player: player, settings: settings) }

    func testButtonAndSheetSoundsPlayWhileSoundEffectsIsOn() {
        sounds.play(.button)
        sounds.play(.sheetOpen)
        sounds.play(.sheetClose)
        XCTAssertEqual(player.played, [.button, .sheetOpen, .sheetClose])
    }

    func testASheetThatClosesOnAMomentWithItsOwnSoundStaysQuiet() {
        sounds.playCover(open: true, closeWasLoud: true)
        XCTAssertEqual(player.played, [.sheetOpen], "opening always sounds")
        sounds.playCover(open: false, closeWasLoud: true)
        XCTAssertEqual(player.played, [.sheetOpen])
        sounds.playCover(open: false, closeWasLoud: false)
        XCTAssertEqual(player.played, [.sheetOpen, .sheetClose])
    }

    func testNothingPlaysWhileSoundEffectsIsOff() {
        settings.soundEffects = false
        sounds.play(.button)
        XCTAssertEqual(player.played, [])
    }

    func testWithNoMusicLoopTheMusicIsNeverStartedOrStopped() {
        sounds.updateMusic(inFront: true)
        sounds.updateMusic(inFront: false)
        XCTAssertEqual(player.music, [])
    }

    func testTheMusicPlaysInFrontWithItsSwitchOnAndStopsOtherwise() {
        player.hasMusic = true
        sounds.updateMusic(inFront: true)
        sounds.updateMusic(inFront: false)
        settings.music = false
        sounds.updateMusic(inFront: true)
        XCTAssertEqual(player.music, [true, false, false])
    }

    func testTheMusicDoesNotFollowTheSoundEffectsSwitch() {
        player.hasMusic = true
        settings.soundEffects = false
        sounds.updateMusic(inFront: true)
        XCTAssertEqual(player.music, [true])
    }

    func testAPressedButtonShrinksTo96PercentUnlessReduceMotionIsOn() {
        XCTAssertEqual(PressFeel.scale(pressed: true, reduceMotion: false), 0.96)
        XCTAssertEqual(PressFeel.scale(pressed: true, reduceMotion: true), 1)
        XCTAssertEqual(PressFeel.scale(pressed: false, reduceMotion: false), 1)
        XCTAssertEqual(PressFeel.scale(pressed: false, reduceMotion: true), 1)
    }
}
