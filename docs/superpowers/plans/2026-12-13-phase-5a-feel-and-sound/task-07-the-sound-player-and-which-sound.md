### Task 7: The sound player and which sound each event plays

**Files:**
- Create: `App/Feel/FeelMapping.swift` (FeelSound here; Task 8 adds FeelMotion to this file)
- Create: `App/Feel/SoundPlayer.swift`
- Test: `AppTests/FeelMappingTests.swift` (Task 8 appends two more test classes to this file)
- Test: `AppTests/SystemSoundPlayerTests.swift`

- [ ] **Step 1: Write the failing FeelSound tests**

Create `AppTests/FeelMappingTests.swift`:

```swift
import MergevaleCore
import XCTest
@testable import Mergevale

/// What each feel event plays and shows (phase 5 spec sections 4.1 to 4.3), checked without audio, haptics or views.
@MainActor
final class FeelMappingTests: XCTestCase {
    // MARK: Sounds (phase 5 spec section 4.3)

    func testAGeneratorTapPlaysTheGeneratorSound() {
        let event = FeelEvent.spawned(from: Coord(0, 0), to: Coord(1, 0), item: Item(chain: .lumber, tier: 1))
        XCTAssertEqual(FeelSound.cues(for: [event]), [.generatorTap])
    }

    func testABasketsLastPiecePlaysTheGeneratorSound() {
        let event = FeelEvent.spawned(from: Coord(3, 3), to: Coord(3, 3), item: Item(chain: .garden, tier: 1))
        XCTAssertEqual(FeelSound.cues(for: [event]), [.generatorTap])
    }

    func testAMergeIntoTierFourPlaysMergeFour() {
        let event = FeelEvent.merged(
            from: Coord(1, 1), into: Coord(2, 1), item: Item(chain: .lumber, tier: 4), isNewDiscovery: false, byDrag: false
        )
        XCTAssertEqual(FeelSound.cues(for: [event]), [.merge4])
    }

    func testEachMergePlaysThePitchOfTheTierItMade() {
        let expected: [SoundName] = [.merge2, .merge3, .merge4, .merge5, .merge6]
        for (tier, sound) in zip(2...6, expected) {
            let event = FeelEvent.merged(
                from: Coord(1, 1), into: Coord(2, 1), item: Item(chain: .stone, tier: tier), isNewDiscovery: true, byDrag: true
            )
            XCTAssertEqual(FeelSound.cues(for: [event]), [sound], "tier \(tier)")
        }
    }

    func testADraggedMergeSoundsLikeATappedOne() {
        let dragged = FeelEvent.merged(
            from: Coord(1, 1), into: Coord(2, 1), item: Item(chain: .roofing, tier: 3), isNewDiscovery: false, byDrag: true
        )
        let tapped = FeelEvent.merged(
            from: Coord(1, 1), into: Coord(2, 1), item: Item(chain: .roofing, tier: 3), isNewDiscovery: false, byDrag: false
        )
        XCTAssertEqual(FeelSound.cues(for: [dragged]), FeelSound.cues(for: [tapped]))
    }

    func testTwoMergesInOneBatchPlayOnlyTheFirstMergesPitch() {
        let first = FeelEvent.merged(
            from: Coord(1, 1), into: Coord(2, 1), item: Item(chain: .lumber, tier: 3), isNewDiscovery: false, byDrag: false
        )
        let second = FeelEvent.merged(
            from: Coord(4, 4), into: Coord(5, 4), item: Item(chain: .stone, tier: 5), isNewDiscovery: false, byDrag: true
        )
        XCTAssertEqual(FeelSound.cues(for: [first, second]), [.merge3])
    }

    func testEveryRefusedTapPlaysTheRefusedSound() {
        for reason in [RefusedTap.boardFull, .outOfEnergy, .clockHolds] {
            XCTAssertEqual(FeelSound.cues(for: [.refused(at: Coord(0, 0), reason: reason)]), [.refused], "\(reason)")
        }
    }

    func testSendingAPieceToTownPlaysTheSendSound() {
        let event = FeelEvent.sentToTown(from: Coord(2, 2), item: Item(chain: .lumber, tier: 6))
        XCTAssertEqual(FeelSound.cues(for: [event]), [.sendToTown])
    }

    func testCoinsFromACottageOrTheGiftPlayTheCoinSound() {
        XCTAssertEqual(FeelSound.cues(for: [.coinsCollected(amount: 12, source: .building(id: 3))]), [.coins])
        XCTAssertEqual(FeelSound.cues(for: [.coinsCollected(amount: 25, source: .gift(buildingID: 1))]), [.coins])
        XCTAssertEqual(FeelSound.cues(for: [.coinsCollected(amount: 25, source: .gift(buildingID: nil))]), [.coins])
    }

    func testABuildingFinishingPlaysTheJingle() {
        XCTAssertEqual(FeelSound.cues(for: [.buildingFinished(id: 4)]), [.buildingFinished])
    }

    func testTwoBuildingsFinishingTogetherPlayTheJingleOnce() {
        XCTAssertEqual(FeelSound.cues(for: [.buildingFinished(id: 4), .buildingFinished(id: 5)]), [.buildingFinished])
    }

    func testALandedGeneratorAndStartedEnergyPlayNothing() {
        XCTAssertEqual(FeelSound.cues(for: [.generatorLanded(chain: .bakery, at: Coord(6, 0)), .energyStarted]), [])
    }

    func testAnEmptyBatchPlaysNothing() {
        XCTAssertEqual(FeelSound.cues(for: []), [])
    }

    func testSoundsKeepTheOrderOfTheirEvents() {
        let coins = FeelEvent.coinsCollected(amount: 12, source: .building(id: 3))
        let finished = FeelEvent.buildingFinished(id: 4)
        let landed = FeelEvent.generatorLanded(chain: .bakery, at: Coord(6, 0))
        XCTAssertEqual(FeelSound.cues(for: [coins, landed, finished, .energyStarted]), [.coins, .buildingFinished])
        XCTAssertEqual(FeelSound.cues(for: [finished, .energyStarted, coins, landed]), [.buildingFinished, .coins])
    }

    func testEachKindPlaysOnceWhereItFirstAppears() {
        let tap = FeelEvent.spawned(from: Coord(0, 0), to: Coord(1, 0), item: Item(chain: .lumber, tier: 1))
        let merge = FeelEvent.merged(
            from: Coord(1, 0), into: Coord(2, 0), item: Item(chain: .lumber, tier: 2), isNewDiscovery: false, byDrag: true
        )
        XCTAssertEqual(FeelSound.cues(for: [tap, merge, tap, merge]), [.generatorTap, .merge2])
    }
}
```

- [ ] **Step 2: Run them and see them fail to build**

Run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/FeelMappingTests 2>&1 | tail -30
```

Expected: `Cannot find 'FeelSound' in scope`, mixed with follow-on errors such as `Type 'Any' cannot conform to 'Equatable'` and `Reference to member 'merge2' cannot be resolved without a contextual type`. Then `Testing cancelled because the build failed.`, `** TEST FAILED **`, and a failed SwiftCompile line for `AppTests/FeelMappingTests.swift`.

- [ ] **Step 3: Write FeelSound**

Create `App/Feel/FeelMapping.swift`:

```swift
import Foundation
import MergevaleCore

/// The sound each feel event plays (phase 5 spec section 4.3). Pure, so it is tested without audio; `FeelDirector`
/// plays what it returns when the Sound effects switch is on.
enum FeelSound {
    /// The five merge pitches, one per tier from 2 to 6 (decision D14).
    static let mergeSounds: Set<SoundName> = [.merge2, .merge3, .merge4, .merge5, .merge6]

    /// The sounds for one batch of events (what one action or one catch-up emitted), in the order of their events. Each
    /// kind of sound plays once per batch, at its first event: two buildings finishing together play one jingle, and a
    /// second merge in the batch adds no second merge sound. A merge plays the pitch of the tier it made. A landed
    /// generator and energy starting play nothing.
    static func cues(for events: [FeelEvent]) -> [SoundName] {
        var cues: [SoundName] = []
        for event in events {
            guard let cue = cue(for: event) else { continue }
            if cues.contains(where: { sameKind($0, cue) }) { continue }
            cues.append(cue)
        }
        return cues
    }

    /// The sound for one event, nil for an event that plays none.
    static func cue(for event: FeelEvent) -> SoundName? {
        switch event {
        case .spawned:
            return .generatorTap
        case .refused:
            return .refused
        case .merged(_, _, let item, _, _):
            return .merge(tier: item.tier)
        case .sentToTown:
            return .sendToTown
        case .coinsCollected:
            return .coins
        case .buildingFinished:
            return .buildingFinished
        case .generatorLanded, .energyStarted:
            return nil
        }
    }

    /// True when `a` and `b` are the same kind of sound: the same sound, or two merge pitches.
    private static func sameKind(_ a: SoundName, _ b: SoundName) -> Bool {
        a == b || (mergeSounds.contains(a) && mergeSounds.contains(b))
    }
}
```

- [ ] **Step 4: Run them and see them pass**

Run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/FeelMappingTests 2>&1 | tail -30
```

Expected: `** TEST SUCCEEDED **`, with 15 tests run.

- [ ] **Step 5: Write the failing sound player tests**

None of these tests plays a sound. They check the pools through `nextPlayer(for:)`, and the silent cases use the test bundle, which holds no sounds.

Create `AppTests/SystemSoundPlayerTests.swift`:

```swift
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
```

- [ ] **Step 6: Run them and see them fail to build**

Run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/SystemSoundPlayerTests 2>&1 | tail -30
```

Expected: `Cannot find 'SystemSoundPlayer' in scope`, `Testing cancelled because the build failed.`, `** TEST FAILED **`, and a failed SwiftCompile line for `AppTests/SystemSoundPlayerTests.swift`.

- [ ] **Step 7: Write the SoundPlayer protocol and SystemSoundPlayer**

Create `App/Feel/SoundPlayer.swift`. Nothing in it runs at app start (D15): Task 9 makes `SystemSoundPlayer()` in `MergevaleApp.init`, and the hosted tests run that init.

```swift
import AVFoundation

/// Plays the game's sound effects and its music loop (phase 5 spec section 4.3). The app uses `SystemSoundPlayer`; tests
/// use a fake that records calls. It does not read the Settings switches: callers check `FeelSettings.soundEffects`
/// before `play` and `FeelSettings.music` before `setMusic(playing: true)`.
@MainActor
protocol SoundPlayer: AnyObject {
    /// Plays one sound effect from its start. The same sound asked for again while it plays overlaps instead of cutting
    /// off (decision D14).
    func play(_ sound: SoundName)
    /// Starts or pauses the music loop. Starting does nothing when no loop is bundled or the player's own music plays.
    func setMusic(playing: Bool)
    /// True when a music loop is bundled, so the Settings sheet shows its Music switch (decision D10).
    var hasMusic: Bool { get }
}

/// The app's sound player: `AVAudioPlayer`s on an ambient audio session, so the silent switch mutes the game and the
/// player's own music keeps playing (phase 5 spec section 4.3). Making one touches no audio, because the hosted tests run
/// `MergevaleApp.init`: the session is set and every sound is loaded on the first `play` or `setMusic(playing: true)`
/// (decision D15). Each sound has a pool of `poolSize` players used in turn, so fast taps overlap (decision D14).
@MainActor
final class SystemSoundPlayer: SoundPlayer {
    /// How many players each sound has: a fourth quick repeat restarts the oldest one.
    static let poolSize = 3
    /// The music loop's file name in the bundle. Phase 5A bundles none (decision D10).
    static let musicName = "music-loop"
    /// The music loop's file type: AAC, to keep the app small.
    static let musicExtension = "m4a"
    /// How loud the loop plays, against 1 for the sound effects.
    static let musicVolume: Float = 0.35

    /// Where the sounds are looked up: the app, or in tests a bundle with no sounds.
    private let bundle: Bundle
    /// Each sound's players, filled by `prepare`.
    private var pools: [SoundName: [AVAudioPlayer]] = [:]
    /// The pool index each sound uses next.
    private var nextIndex: [SoundName: Int] = [:]
    /// The music loop's player, made the first time the loop starts.
    private var musicPlayer: AVAudioPlayer?
    /// True once the audio session is ambient and the sounds are loaded.
    private(set) var isPrepared = false
    /// True once any player set the shared audio session to ambient, so a second player (in tests) does not set it again
    /// while it is on.
    private static var sessionIsAmbient = false

    /// A player that looks its sounds up in `bundle`. It touches no audio until the first sound or music start.
    init(bundle: Bundle = .main) {
        self.bundle = bundle
    }

    /// True when `music-loop.m4a` is in the bundle.
    var hasMusic: Bool {
        bundle.url(forResource: Self.musicName, withExtension: Self.musicExtension) != nil
    }

    /// Plays `sound` from its start on the next player in its pool. A sound that is not bundled stays silent.
    func play(_ sound: SoundName) {
        guard let player = nextPlayer(for: sound) else { return }
        player.currentTime = 0
        player.play()
    }

    /// Starts the loop (forever, quietly) or pauses it. With no loop bundled, starting touches no audio at all. While
    /// the player's own music plays (`secondaryAudioShouldBeSilencedHint`), starting pauses the loop instead, so the two
    /// do not play together; the next start, such as the app coming back to the front, checks again.
    func setMusic(playing: Bool) {
        guard playing else {
            musicPlayer?.pause()
            return
        }
        guard let url = bundle.url(forResource: Self.musicName, withExtension: Self.musicExtension) else { return }
        prepare()
        guard !AVAudioSession.sharedInstance().secondaryAudioShouldBeSilencedHint else {
            musicPlayer?.pause()
            return
        }
        if musicPlayer == nil {
            let loop = try? AVAudioPlayer(contentsOf: url)
            loop?.numberOfLoops = -1
            loop?.volume = Self.musicVolume
            musicPlayer = loop
        }
        if let musicPlayer, !musicPlayer.isPlaying {
            musicPlayer.play()
        }
    }

    /// Sets the ambient session (once for the whole app) and loads every sound's pool (once for this player). A sound
    /// that is missing or cannot be read gets no players and stays silent. The players are not prepared one by one:
    /// on the spare simulator, making all 42 took about 30 ms but preparing them took about 0.35 s on the main thread,
    /// so each player prepares itself the first time it plays, and playback turns the session on by itself.
    func prepare() {
        guard !isPrepared else { return }
        isPrepared = true
        if !Self.sessionIsAmbient {
            Self.sessionIsAmbient = true
            try? AVAudioSession.sharedInstance().setCategory(.ambient)
        }
        for sound in SoundName.allCases {
            guard let url = bundle.url(forResource: sound.rawValue, withExtension: SoundName.fileExtension) else {
                continue
            }
            pools[sound] = (0..<Self.poolSize).compactMap { _ in try? AVAudioPlayer(contentsOf: url) }
        }
    }

    /// The player `sound` uses now, after `prepare`. The next call for the same sound gets the next player in its pool,
    /// round robin, and each sound keeps its own turn. Nil when the sound is not bundled.
    func nextPlayer(for sound: SoundName) -> AVAudioPlayer? {
        prepare()
        guard let pool = pools[sound], !pool.isEmpty else { return nil }
        let index = nextIndex[sound, default: 0] % pool.count
        nextIndex[sound] = (index + 1) % pool.count
        return pool[index]
    }
}
```

- [ ] **Step 8: Run the sound tests and see them pass**

Run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/FeelMappingTests -only-testing:MergevaleTests/SystemSoundPlayerTests 2>&1 | tail -30
```

Expected: `** TEST SUCCEEDED **`, with 22 tests run: FeelMappingTests 15 and SystemSoundPlayerTests 7. No "UI unresponsiveness" runtime warnings should appear. They did appear in an earlier draft that called `prepareToPlay()` on every player and set the category on each new player.

- [ ] **Step 9: Run the whole app suite**

Run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test 2>&1 | tail -30
```

Expected: `** TEST SUCCEEDED **`. Record the count from the last `Executed N tests, with 0 failures` line for the phase report. Tasks 5 to 7 add 39 tests: FeelSettings 10, BundledSounds 7, FeelMapping 15, SystemSoundPlayer 7. In a scratch clone of phase-5 on the spare iPhone 17e, with a stand-in FeelEvent.swift for Tasks 1 to 4, the whole app suite after Tasks 5 to 7 ran 318 tests with 0 failures.

- [ ] **Step 10: Commit**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Feel/FeelMapping.swift App/Feel/SoundPlayer.swift AppTests/FeelMappingTests.swift AppTests/SystemSoundPlayerTests.swift && git status --short && git commit -m "App: the sound player (ambient session, three players per sound, optional music loop) and the sound for each feel event" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```

Expected: `git status --short` lists only the four files, staged as `A `; then the commit is made.


