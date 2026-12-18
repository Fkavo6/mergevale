import XCTest
@testable import Mergevale

/// The app's sound player (phase 5 spec section 4.3; decisions D10, D14 and D15), checked without playing a sound:
/// making it touches no audio, every sound gets its own pool of three players used in turn, a missing file stays silent,
/// and this build has no music loop. These run in the app (hosted tests), so `Bundle.main` is the app.
@MainActor
final class SystemSoundPlayerTests: XCTestCase {
    /// A bundle with no sounds and no music: the test bundle itself.
    private var bundleWithNoSounds: Bundle { Bundle(for: SystemSoundPlayerTests.self) }

    func testMakingThePlayerTouchesNoAudio() {
        let player = SystemSoundPlayer()
        _ = player.hasMusic
        XCTAssertFalse(player.isPrepared)
    }

    func testTheFirstSoundLoadsAPoolOfThreePlayersForEverySound() throws {
        let player = SystemSoundPlayer()
        _ = try XCTUnwrap(player.nextPlayer(for: .button))
        XCTAssertTrue(player.isPrepared)
        for sound in SoundName.allCases {
            var seen: Set<ObjectIdentifier> = []
            for _ in 0..<SystemSoundPlayer.poolSize {
                let next = try XCTUnwrap(player.nextPlayer(for: sound), sound.rawValue)
                seen.insert(ObjectIdentifier(next))
            }
            XCTAssertEqual(seen.count, 3, sound.rawValue)
        }
    }

    func testFastRepeatsTakeTurnsAndTheFourthUsesTheFirstPlayerAgain() throws {
        let player = SystemSoundPlayer()
        let first = try XCTUnwrap(player.nextPlayer(for: .merge3))
        let second = try XCTUnwrap(player.nextPlayer(for: .merge3))
        let third = try XCTUnwrap(player.nextPlayer(for: .merge3))
        let fourth = try XCTUnwrap(player.nextPlayer(for: .merge3))
        XCTAssertFalse(first === second)
        XCTAssertFalse(second === third)
        XCTAssertFalse(first === third)
        XCTAssertTrue(fourth === first)
    }

    func testEachSoundKeepsItsOwnTurn() throws {
        let player = SystemSoundPlayer()
        let firstButton = try XCTUnwrap(player.nextPlayer(for: .button))
        _ = player.nextPlayer(for: .coins)
        _ = player.nextPlayer(for: .coins)
        let secondButton = try XCTUnwrap(player.nextPlayer(for: .button))
        XCTAssertFalse(secondButton === firstButton)
    }

    func testASoundThatIsNotBundledStaysSilent() {
        let player = SystemSoundPlayer(bundle: bundleWithNoSounds)
        XCTAssertNil(player.nextPlayer(for: .button))
        player.play(.button)
        XCTAssertTrue(player.isPrepared)
    }

    func testWithNoLoopBundledStartingTheMusicTouchesNoAudio() {
        let player = SystemSoundPlayer(bundle: bundleWithNoSounds)
        XCTAssertFalse(player.hasMusic)
        player.setMusic(playing: true)
        player.setMusic(playing: false)
        XCTAssertFalse(player.isPrepared)
    }

    /// Decision D10: no loop ships in 5A, so the Settings sheet hides its Music switch. When the loop is bundled (after
    /// Flynn's yes on the ElevenLabs batch), this assertion turns to true in the same commit.
    func testThisBuildBundlesNoMusicLoopYet() {
        XCTAssertFalse(SystemSoundPlayer().hasMusic)
    }
}
