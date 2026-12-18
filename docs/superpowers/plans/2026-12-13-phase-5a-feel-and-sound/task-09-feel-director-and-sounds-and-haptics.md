### Task 9: Feel director, and sounds and haptics from RootView

**Files:**
- Create: `App/Feel/FeelDirector.swift`
- Modify: `App/MergevaleApp.swift` (lines 5 to 24: stored properties, `init`, `body`)
- Modify: `App/Views/RootView.swift` (lines 5 to 8 stored properties; lines 30 to 34 the notice announcement, new modifiers after it; lines 68 to 69 the `readWebTime` doc comment, new helper before it; line 75 end of file, new struct after it. Line numbers are from the file before this task's first edit; find each snippet by its text.)
- Test: `AppTests/FeelDirectorTests.swift` (new)

This task needs Tasks 2 to 7 in. One test, `testABuildThatEndedWhileTheAppWasClosedPlaysItsJingleOnceOnTheFirstLook`, also relies on Task 3: the catch-up the model runs in `init` logs `.buildingFinished(id:)`.

- [ ] **Step 1: Write the failing director tests**

Create `AppTests/FeelDirectorTests.swift`:

```swift
import MergevaleCore
import SwiftUI
import XCTest
@testable import Mergevale

/// The feel director (phase 5 spec sections 4.2 and 4.3, decision D2): each new feel's sound and haptic plays once,
/// behind the Settings switches; feels logged before the first look (the launch catch-up) still play once; the level
/// card plays its jingle and the success haptic.
@MainActor
final class FeelDirectorTests: XCTestCase {
    private var folder: URL!
    private final class Clock {
        var now = Date(timeIntervalSince1970: 3_000_000)
    }
    /// Records what the director asked to play.
    @MainActor
    private final class FakeSoundPlayer: SoundPlayer {
        private(set) var played: [SoundName] = []
        private(set) var musicCalls: [Bool] = []
        var hasMusic = false
        func play(_ sound: SoundName) { played.append(sound) }
        func setMusic(playing: Bool) { musicCalls.append(playing) }
    }
    private let clock = Clock()
    private let a = Coord(0, 0)
    private let b = Coord(1, 0)

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: folder)
    }

    // MARK: Helpers

    /// A director on a fake player, with the Sound effects and Haptics switches set as given (kept in memory).
    private func makeDirector(sounds: Bool = true, haptics: Bool = true) -> (FeelDirector, FakeSoundPlayer, FeelSettings) {
        let settings = FeelSettings(store: MemoryStore())
        settings.soundEffects = sounds
        settings.haptics = haptics
        let player = FakeSoundPlayer()
        return (FeelDirector(sound: player, settings: settings), player, settings)
    }

    /// A merge into a piece of `tier`, as feel `id`.
    private func merge(_ id: Int, tier: Int) -> Feel {
        let item = Item(chain: .lumber, tier: tier)
        return Feel(id: id, event: .merged(from: a, into: b, item: item, isNewDiscovery: false, byDrag: false))
    }

    /// A refused generator tap, as feel `id`.
    private func refused(_ id: Int) -> Feel {
        Feel(id: id, event: .refused(at: a, reason: .boardFull))
    }

    /// A generator tap, as feel `id`.
    private func spawn(_ id: Int) -> Feel {
        Feel(id: id, event: .spawned(from: a, to: b, item: Item(chain: .lumber, tier: 1)))
    }

    private var saveURL: URL { folder.appendingPathComponent("save.json") }

    private func makeModel(_ state: GameState) throws -> GameModel {
        try JSONEncoder().encode(state).write(to: saveURL)
        let clock = self.clock
        return GameModel(saveURL: saveURL, clock: { clock.now })
    }

    private func parts(_ kind: BuildingKind) -> [Item] {
        Catalog.building(kind).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
    }

    /// Puts a blueprint of `kind` at `origin` and fills it with every part through the core, at the clock's time.
    /// Returns its id.
    @discardableResult
    private func addFullBlueprint(_ kind: BuildingKind, at origin: Coord, to g: inout GameState) -> Int {
        g.storage = parts(kind)
        guard case .placed(let id) = g.placeBlueprint(kind, at: origin) else {
            XCTFail("the blueprint did not fit")
            return 0
        }
        for _ in parts(kind) { _ = g.addPart(fromStorage: 0, now: clock.now) }
        return id
    }

    // MARK: New feels

    func testANewMergePlaysItsTierSoundAndReturnsALightTap() {
        let (director, player, _) = makeDirector()
        let haptic = director.handle([merge(1, tier: 4)])
        XCTAssertEqual(player.played, [.merge4])
        XCTAssertEqual(haptic, FeelHaptic.Kind.lightTap.feedback)
    }

    func testOneBatchPlaysEachSoundOnceAndReturnsItsStrongestHaptic() {
        let (director, player, _) = makeDirector()
        let log = [
            merge(1, tier: 2), Feel(id: 2, event: .buildingFinished(id: 3)), Feel(id: 3, event: .buildingFinished(id: 4)),
        ]
        let haptic = director.handle(log)
        XCTAssertEqual(player.played, [.merge2, .buildingFinished])
        XCTAssertEqual(haptic, .success)
    }

    func testAFeelWithNoSoundOrHapticPlaysNothing() {
        let (director, player, _) = makeDirector()
        let log = [Feel(id: 1, event: .energyStarted), Feel(id: 2, event: .generatorLanded(chain: .bakery, at: b))]
        XCTAssertNil(director.handle(log))
        XCTAssertEqual(player.played, [])
        XCTAssertEqual(director.cursor, 2)
    }

    // MARK: The cursor

    func testHandlingTheSameLogAgainPlaysNothing() {
        let (director, player, _) = makeDirector()
        let log = [spawn(1), merge(2, tier: 3)]
        _ = director.handle(log)
        XCTAssertNil(director.handle(log))
        XCTAssertEqual(player.played, [.generatorTap, .merge3])
    }

    func testOnlyFeelsNewerThanTheCursorPlay() {
        let (director, player, _) = makeDirector()
        _ = director.handle([merge(1, tier: 4)])
        let haptic = director.handle([merge(1, tier: 4), refused(2)])
        XCTAssertEqual(player.played, [.merge4, .refused])
        XCTAssertEqual(haptic, .warning)
        XCTAssertEqual(director.cursor, 2)
    }

    func testAnEmptyLogAfterANewGameDoesNotMoveTheCursorBack() {
        let (director, player, _) = makeDirector()
        _ = director.handle([spawn(1), spawn(2)])
        // Start over empties the log, but ids keep counting, so the new game's first feel is newer than the cursor.
        XCTAssertNil(director.handle([]))
        XCTAssertEqual(director.cursor, 2)
        _ = director.handle([refused(3)])
        XCTAssertEqual(player.played, [.generatorTap, .refused])
    }

    func testATrimmedLogPlaysOnlyItsNewFeels() {
        let (director, player, _) = makeDirector()
        _ = director.handle([spawn(1), spawn(2), spawn(3)])
        // The model keeps only the newest entries, so the oldest ones the director saw may be gone.
        _ = director.handle([spawn(3), merge(4, tier: 5), refused(5)])
        XCTAssertEqual(player.played, [.generatorTap, .merge5, .refused])
        XCTAssertEqual(director.cursor, 5)
    }

    func testStartCursorSkipsTheFeelsUpToIt() {
        let (director, player, _) = makeDirector()
        director.startCursor(at: 2)
        _ = director.handle([spawn(1), merge(2, tier: 2), refused(3)])
        XCTAssertEqual(player.played, [.refused])
    }

    // MARK: Feels logged before the first look

    func testAFreshDirectorPlaysTheFeelsAlreadyInTheLogOnce() {
        let (director, player, _) = makeDirector()
        XCTAssertNil(director.cursor)
        _ = director.handle([spawn(7), merge(8, tier: 2)])
        _ = director.handle([spawn(7), merge(8, tier: 2)])
        XCTAssertEqual(player.played, [.generatorTap, .merge2])
    }

    func testABuildThatEndedWhileTheAppWasClosedPlaysItsJingleOnceOnTheFirstLook() throws {
        var g = GameState.newGame()
        addFullBlueprint(.cottage, at: Coord(1, 6), to: &g)
        let id = addFullBlueprint(.cottage, at: Coord(4, 6), to: &g)
        clock.now = clock.now.addingTimeInterval(3600)
        // The model catches up while it is made, before any view exists (phase 5 decision D9).
        let model = try makeModel(g)
        XCTAssertTrue(model.feels.contains { $0.event == .buildingFinished(id: id) }, "\(model.feels)")
        let (director, player, _) = makeDirector()
        XCTAssertEqual(director.handle(model.feels), .success)
        XCTAssertNil(director.handle(model.feels))
        XCTAssertEqual(player.played, [.buildingFinished])
    }

    // MARK: The switches

    func testWithSoundEffectsOffNothingPlaysButTheHapticStillComes() {
        let (director, player, _) = makeDirector(sounds: false)
        XCTAssertEqual(director.handle([refused(1)]), .warning)
        XCTAssertEqual(player.played, [])
    }

    func testWithHapticsOffTheSoundPlaysAndNoHapticComes() {
        let (director, player, _) = makeDirector(haptics: false)
        XCTAssertNil(director.handle([Feel(id: 1, event: .buildingFinished(id: 2))]))
        XCTAssertEqual(player.played, [.buildingFinished])
    }

    func testFeelsHandledWhileBothSwitchesWereOffAreNotPlayedWhenTheyComeBackOn() {
        let (director, player, settings) = makeDirector(sounds: false, haptics: false)
        let log = [merge(1, tier: 6)]
        XCTAssertNil(director.handle(log))
        settings.soundEffects = true
        settings.haptics = true
        XCTAssertNil(director.handle(log))
        XCTAssertEqual(player.played, [])
        XCTAssertEqual(director.handle(log + [refused(2)]), .warning)
        XCTAssertEqual(player.played, [.refused])
    }

    // MARK: The level card

    func testTheLevelCardPlaysItsJingleAndReturnsSuccess() {
        let (director, player, _) = makeDirector()
        XCTAssertEqual(director.levelMomentShown(), .success)
        XCTAssertEqual(player.played, [.newLevel])
    }

    func testTheLevelCardFollowsBothSwitches() {
        let (director, player, settings) = makeDirector(sounds: false, haptics: false)
        XCTAssertNil(director.levelMomentShown())
        XCTAssertEqual(player.played, [])
        settings.haptics = true
        XCTAssertEqual(director.levelMomentShown(), .success)
        XCTAssertEqual(player.played, [])
    }

    func testTheDirectorNeverTouchesTheMusic() {
        let (director, player, _) = makeDirector()
        _ = director.handle([spawn(1)])
        _ = director.levelMomentShown()
        XCTAssertEqual(player.musicCalls, [])
    }
}
```

- [ ] **Step 2: Run the director tests and see them fail**

The new test file needs the project regenerated first. Run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/FeelDirectorTests 2>&1 | tail -30
```

Expected: the test target does not build. The tail lists follow-on errors such as `Reference to member 'merge2' cannot be resolved without a contextual type` and `Type 'Equatable' has no member 'success'`; the first error, `Cannot find type 'FeelDirector' in scope`, may sit above the last 30 lines. Then come `Testing cancelled because the build failed.`, `** TEST FAILED **`, and `The following build commands failed:` naming `FeelDirectorTests.swift`.

- [ ] **Step 3: Write `FeelDirector`**

Create `App/Feel/FeelDirector.swift`:

```swift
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
```

- [ ] **Step 4: Regenerate the project and see the director tests pass**

Run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/FeelDirectorTests 2>&1 | tail -30
```

Expected: near the end, `Test Suite 'Selected tests' passed` and `Executed 16 tests, with 0 failures (0 unexpected)`, then `** TEST SUCCEEDED **`.

- [ ] **Step 5: Commit the director**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Feel/FeelDirector.swift AppTests/FeelDirectorTests.swift && git commit -m "App: feel director plays each new moment once behind the switches" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```

- [ ] **Step 6: Make the settings, the player and the director in `MergevaleApp`**

Nothing here plays a sound or touches the audio session. Per decision D15, making a `SystemSoundPlayer` (Task 7) loads nothing and leaves the session alone, which matters because the hosted tests run this `init`. In `App/MergevaleApp.swift`, replace (lines 5 to 24):

```swift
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
```

with:

```swift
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
```

- [ ] **Step 7: Play the sounds and haptics from `RootView`**

Make four edits in `App/Views/RootView.swift`. Settings and the sound player come down as `let` properties, like `model`; there is no EnvironmentObject.

Edit 1. Replace (lines 5 to 8):

```swift
    let model: GameModel
    /// The game clock, read from the web when the app opens and when it comes back to the front (phase 4 spec section 3).
    let gameClock: GameClock
    @Environment(\.scenePhase) private var scenePhase
```

with:

```swift
    let model: GameModel
    /// The game clock, read from the web when the app opens and when it comes back to the front (phase 4 spec section 3).
    let gameClock: GameClock
    /// The Sound effects, Music and Haptics switches (phase 5 spec section 4.4).
    let settings: FeelSettings
    /// The app's one sound player (phase 5 spec section 4.3).
    let sound: SoundPlayer
    /// Plays each new moment's sound and returns its haptic, once (phase 5 decision D2).
    let director: FeelDirector
    @Environment(\.scenePhase) private var scenePhase
    /// The haptic to play next. Each one gets a new number, so the same haptic twice in a row still plays.
    @State private var haptic: HapticBeat?
```

Edit 2. Replace (lines 30 to 34):

```swift
        .onChange(of: model.notice?.id, initial: true) {
            if let notice = model.notice {
                AccessibilityNotification.Announcement(notice.text).post()
            }
        }
```

with:

```swift
        .onChange(of: model.notice?.id, initial: true) {
            if let notice = model.notice {
                AccessibilityNotification.Announcement(notice.text).post()
            }
        }
        // Sounds and haptics for new moments come from here only (phase 5 decision D2): both tabs stay alive, so a tab
        // would play them twice. `initial` also plays, once, what the model logged before any view existed (builds that
        // ended while the app was closed).
        .onChange(of: model.feels.last?.id, initial: true) {
            playHaptic(director.handle(model.feels))
        }
        // The new town level card's jingle and success haptic (phase 5 spec sections 4.2 and 4.3). `initial` covers a
        // card the launch catch-up already put up; a card held under a sheet sets no id until it shows.
        .onChange(of: model.levelMoment?.id, initial: true) { _, id in
            if id != nil {
                playHaptic(director.levelMomentShown())
            }
        }
        .sensoryFeedback(trigger: haptic) { _, beat in beat?.feedback }
```

Edit 3. Replace (lines 68 to 69):

```swift
    /// Reads the time from the web (at most once a minute, silent on failure). When a reading came in, the town catches up
    /// to it, since game time may have moved.
```

with:

```swift
    /// Plays `feedback` through the `sensoryFeedback` modifier, nil plays nothing (phase 5 spec section 4.2).
    private func playHaptic(_ feedback: SensoryFeedback?) {
        guard let feedback else { return }
        haptic = HapticBeat(number: (haptic?.number ?? 0) + 1, feedback: feedback)
    }

    /// Reads the time from the web (at most once a minute, silent on failure). When a reading came in, the town catches up
    /// to it, since game time may have moved.
```

Edit 4. Replace the end of the file (lines 70 to 75):

```swift
    private func readWebTime() async {
        if await gameClock.checkWebTime() {
            model.catchUp()
        }
    }
}
```

with:

```swift
    private func readWebTime() async {
        if await gameClock.checkWebTime() {
            model.catchUp()
        }
    }
}

/// One haptic for `sensoryFeedback` to play. The number counts up, so two equal haptics in a row are still two changes.
private struct HapticBeat: Equatable {
    /// Counts up with each haptic asked for.
    let number: Int
    /// The haptic to play.
    let feedback: SensoryFeedback
}
```

The trigger is the whole `HapticBeat`, and the closure returns the new value's feedback. Each beat has a new number, so a second identical haptic still fires, and the closure never reads stale state.

- [ ] **Step 8: Run all app tests**

Run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test 2>&1 | tail -30
```

Expected: near the end, `Test Suite 'All tests' passed` and `Executed N tests, with 0 failures (0 unexpected)`, where N is the total after Task 8 plus 16. Then `** TEST SUCCEEDED **`. To check for warnings, run the same command with `2>&1 | grep -E "warning:" | grep -E "Feel|RootView|MergevaleApp"` in place of `| tail -30`: it prints nothing.

- [ ] **Step 9: Manual check on the spare simulator**

Use the spare iPhone 17e (E4EC7AA6) only; never use 60D753E3. Build, install and launch:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' -derivedDataPath .build/dd-sim build 2>&1 | tail -3
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcrun simctl install E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED .build/dd-sim/Build/Products/Debug-iphonesimulator/Mergevale.app && xcrun simctl launch E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale
```

Expected: `** BUILD SUCCEEDED **`, then `com.dunewaterstudio.mergevale: <pid>`. The Simulator plays sound through the Mac's current output, so turn the Mac's volume up. On this simulator only, tap the round arrow at the top right of the board (New game) and choose Start over, for a clean board. Then check:

1. Tap the Tool shed once: one short drop sound. Tap it 5 times quickly: every tap sounds, and the sounds overlap instead of cutting each other off.
2. Pick a Twig, then tap another Twig: a pluck. Keep merging Lumber up to tiers 3, 4, 5 and 6: each pluck is higher than the one before.
3. Drag one Twig onto another: the same pluck as a tap merge.
4. Keep tapping a generator until "The board is full" shows: the error sound plays with each refused tap.
5. Pick a top tier piece (tier 6) and tap Send to town: one send sound.
6. Switch between Board and Town 5 times: no sound plays on a switch, so nothing replays.
7. If a cottage on this save shows a coin bubble, tap it: one coin sound, not two.
8. Terminate and relaunch (`xcrun simctl terminate E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale`, then the launch command above) with nothing pending: no sound at launch.

Not checked here: haptics (the Simulator plays none; checked on a real phone in Task 17); the level card jingle (checked in Task 17's walkthrough once Task 13's card is on screen); the switches on screen (covered by this task's unit tests, and on screen once Task 16's Settings sheet exists).

- [ ] **Step 10: Commit the wiring**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/MergevaleApp.swift App/Views/RootView.swift && git commit -m "App: RootView plays the feel sounds and haptics" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```


