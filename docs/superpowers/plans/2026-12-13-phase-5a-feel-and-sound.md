# Phase 5A, Feel and Sound: Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task by task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make every tap in Mergevale feel alive (motion, haptics, 14 sound effects, a small Settings sheet, the town tab badge, the new town level card and the idle nudge) on today's art, with no story and no new save data (phase 5 spec sections 4.1 to 4.4).

**Architecture:** GameModel keeps one numbered feel log (`feels: [Feel]`) that every action appends to. RootView alone turns new entries into sounds and haptics, and the Board and Town views run only their own animations from the same log, each with its own cursor, so nothing plays twice or replays after a tab switch. The level card is stored state that counts as a cover, so the level banner and town news wait until it closes. Every Reduce Motion choice goes through one tested table (`FeelMotion`), and the core package gains only a pure pair finder for the idle nudge.

**Tech Stack:** Swift 5 language mode, SwiftUI on iOS 17+ (`sensoryFeedback`, `keyframeAnimator`, `contentTransition(.numericText)`, `TabView(selection:)`, `.badge`), AVFoundation (`AVAudioPlayer`, ambient session), XcodeGen, XCTest; the MergevaleCore Swift package (Linux safe, no UI imports); Kenney CC0 sounds converted with ffmpeg and afconvert.

**Spec:** `docs/superpowers/specs/2026-12-13-phase-5-polish-and-story-design.md` (sections 2.1, 4.1 to 4.4, 8, 9.3, 10, 11).

**Status (2026-12-13):** ready to run. Written and reviewed; a text check then applied every edit to the 13 files that two or more tasks share, in task order, on scratch copies, and every quoted block matched exactly once. No Swift has been compiled yet. Flynn answered spec section 2.1 on 2026-12-13 ("3a": all six as recommended), so Task 1 Step 0 passes. He asked for coding to go through ai-bridge (Codex) where it fits; Claude reviews each change, runs the tests and commits. 

---

## Before you start

Commands (use exactly):
- Regenerate the project after adding or removing files: `cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate`
- Core tests: `cd /Users/flynnkavanaugh/Documents/GitHub/mergevale/Packages/MergevaleCore && swift test --filter <TestClass>` (all: `swift test`)
- App tests, on the spare iPhone 17e simulator only: `cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/<TestClass> 2>&1 | tail -30` (all app tests: drop `-only-testing`).
- Never use simulator 60D753E3 (Flynn's iPhone 17 with his own save): never boot it, install on it, erase it or name it in a command.
- Commit trailers: the commit commands below carry this planning session's `Co-Authored-By` and `Claude-Session` lines. Use the attribution lines your own session's harness gives instead.
- Commit: stage files by explicit path only (`git add <paths>`), never `git add -A` or `.`; never commit `Mergevale.xcodeproj`, `App/Info.plist` or anything in `build/`. Message format: `git commit -m "<subject>" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"`.
- Branch: `phase-5a`, made from `phase-5` in Task 1. No push, no PR, no TestFlight upload without Flynn's yes.

Editing rules:
- Line numbers in the Files lists and steps are guides from when the plan was written. Always match the quoted text. A Find block that does not match exactly once means stop and look, never guess.
- Tasks run in order; each builds on the ones before it.

Code style: `///` doc comments in plain sentences on every type and member, citing "phase 5 spec section 4.x" where it helps; no file headers; no em dashes or en dashes anywhere (code, comments, strings, docs); U.S. spelling; imports `import MergevaleCore` then `import SwiftUI` (Foundation and Observation in the model, which must not import SwiftUI); fonts through `Typeface`, colors through `Palette`; decorative views get `.accessibilityHidden(true)` and `.allowsHitTesting(false)`; Reduce Motion through `@Environment(\.accessibilityReduceMotion)`. Test names are full sentences. Tests are XCTest `@MainActor final class ...: XCTestCase` with `@testable import Mergevale`, following the existing makeModel and Clock pattern (see `AppTests/GameModelNoticeTests.swift`).

## Decisions

The recommended option was taken for each. D4, D6, D7, D8, D9 and D10 change the approved spec and are the six items in spec section 2.1 waiting for Flynn.

D1. One publish point: GameModel keeps a numbered, append-only feel log `feels: [Feel]` (newest last, trimmed to the last 32, ids never reused). One action can emit several events. Nothing goes into GameState or the core result enums (GameState is Codable/Hashable; core tests compare exact result cases).
D2. Sounds and haptics play only from RootView (both tabs keep views alive; banners exist twice). Board and Town views run only their own animations, each with its own cursor set to the current last id on appear (no replay of history).
D3. Catch-up events found under a cover (sheet, dialog, notes card, level card) are held in `heldFeels` and released in `updateCover`, together with `heldNews`.
D4. The New town level card is stored state (`levelMoment`), not an event, and it counts as a cover: the "Town level N!" banner waits until the card closes (spec 5.2 order: level moment, then banners). Two levels in one catch-up make one card for the highest level with all lines. All three news paths go through the same hold: catch-up (`catchUp()`, `caughtUpNow()`), the first cottage's instant finish (`putPart` `.allPartsIn`, GameModel.swift:754) and a Park bed's Charm (`putProducer` `.decorPlaced`, :737). Those last two call `show()` directly today, so they change to a `tell(_:_:)` helper that holds the text in `heldNews` while covered (which now includes the level card). Exactly 10 app test assertions expect the level banner right away (grep 2026-12-13: GameModelBakeryTests 427; GameModelEnergyTests 141; GameModelBuildTests 209, 221, 366, 453, 544, 570; GameModelGardenTests 113, 174); each calls `model.closeLevelMoment()` first.
D5. Closing a level card that refilled energy bumps the `energyPulse` counter (in `closeLevelMoment()`). The energy count lives in the Board header, so it plays a waiting pulse when the Board is next on screen, or at once if the card closed over the Board (Task 12).
D6. The clock-hold refusal of a generator tap also shakes (it is a refused generator tap; spec 4.1 lists board full and out of energy). Emitted only from tapCell, never from refusedWhileClockHolds (shared by town actions).
D7. Settings gear takes the New game slot in the board header (a fifth 44 pt item truncates "Mergevale"; measured in the code map). "Start over" moves into the Settings sheet as a destructive row with today's confirmation text. Deviation from spec 4.4, noted.
D8. Send to town: Reduce Motion fades the piece out; full motion flies a copy toward an estimated Town tab point (no tab bar frame API) and fades. Both raise a number badge on the Town tab (`.badge(unseenSentCount)`, an Int badge, which SwiftUI hides at 0; whether an empty badge draws a plain dot is unverified, so no dot), cleared when the Town tab appears. A real tab bounce needs the 5C custom tab bar (spec 6.2). Deviation from spec 4.1 (dot, bounce), noted.
D9. Building finished: the dust puff and settle play only for finishes that happen while the Town tab is on screen (live). Finishes found at launch or after time away just appear finished with the banner (as today), plus the sound and haptic when the banner shows.
D10. Music: no loop is bundled in 5A (the ElevenLabs batch needs Flynn's yes after a balance check). The player copes with a missing file, and the Music switch is hidden while no loop is bundled. Sound effects and haptics switches show.
D11. Idle nudge: once per idle stretch (re-armed by the next touch), off under Reduce Motion, skipped while covered, while a cell is picked, during a drag, or when the board tab is not on screen. Wall time (Task.sleep), never the game clock.
D12. Button sounds go through a `PressFeel` ButtonStyle (press scale 0.96, off with Reduce Motion) plus `sound.play(.button)` in the action at chosen points; sheet open sound next to each `setCovered(true)` site. Never two sounds for one tap (a Shop buy plays only the button sound).
D13. Order delivered sound and haptic are 5B (no orders yet). The file is bundled in 5B.
D14. Sound overlap and pitch: `AVAudioPlayer.rate` changes speed and is believed to keep pitch, so the rising merge pitch uses five pre-rendered files (merge-2 to merge-6, +0, +2, +4, +5, +7 semitones, rendered with ffmpeg `asetrate`), each checked by the bundled sounds test. Each sound has a pool of 3 players used round robin, so fast taps overlap instead of cutting off.
D15. Nothing starts audio or sets the audio session in `MergevaleApp.init` (the hosted tests run it): `SystemSoundPlayer` loads players and sets the ambient category lazily on the first `play` or `setMusic(playing: true)`.
D16. The four Kenney `License.txt` files are renamed `Kenney-InterfaceSounds-License.txt`, `Kenney-ImpactSounds-License.txt`, `Kenney-MusicJingles-License.txt`, `Kenney-UIAudio-License.txt` (flat bundling would collide on one name; XcodeGen bundles them, checked 2026-12-13).
D17. The Start over dialog inside the Settings sheet does not call `setCovered` (a single Bool; only the sheet's own onChange does).
D18. The hidden tab question does not matter: sounds and haptics live in RootView, and Board and Town animations run only while their view is on screen (`@State visible` set in onAppear and onDisappear).
D19. Notifications row: `NoteCenter` gains `readStatus(then:)`; when the system was never asked the row reads "Turn on notes" and asks the system (same path as the notes card's Yes); otherwise it opens `UIApplication.openNotificationSettingsURLString`. FakeNotes implements it.

## Shared names (the starting contract)

This is the contract the writers started from. The tasks went past it in a few reviewed places, and where the two differ the task text wins: `FeelHaptic` lives in its own file, `App/Feel/FeelHaptic.swift`, and adds `FeelHaptic.Kind` (Task 8); `SystemSoundPlayer` makes its players on first use rather than all at launch (Task 7); `landWaitingGenerators()` returns `(landings: [GeneratorLanding], text: String?)` and `landedFeels(_:)` turns landings into feels (Task 2); `GameModel.feelLogSize` is 32 (Task 2); `MergeablePair` has a public `init(first:second:)` (Task 1); `NoteCenter.readStatus(then:)` answers with an app enum `NotesStatus` (Task 16); the idle nudge waits on `IdleNudge.Conditions`, not the touch count alone (Task 15); Task 11 adds `CellMotion` and friends in `App/Feel/BoardMotion.swift`. Appendix A has the full notes.

App/Feel/FeelEvent.swift
```swift
enum RefusedTap: Equatable, Sendable { case boardFull, outOfEnergy, clockHolds }
enum CoinSource: Equatable, Sendable { case building(id: Int), gift(buildingID: Int?) }
enum FeelEvent: Equatable, Sendable {
    case spawned(from: Coord, to: Coord, item: Item)
    case refused(at: Coord, reason: RefusedTap)
    case merged(from: Coord, into: Coord, item: Item, isNewDiscovery: Bool, byDrag: Bool)
    case sentToTown(from: Coord, item: Item)
    case generatorLanded(chain: ChainID, at: Coord)
    case coinsCollected(amount: Int, source: CoinSource)
    case buildingFinished(id: Int)
    case energyStarted
}
struct Feel: Equatable, Identifiable, Sendable { let id: Int; let event: FeelEvent }
```
(No `levelReached` or `energyRefilled` event: the level card and the energy pulse are stored state, D4 and D5.)

App/Feel/LevelMoment.swift
```swift
struct LevelMoment: Equatable, Identifiable, Sendable {
    let id: Int
    let level: Int
    /// What the level brought, one sentence each (unlocks, arrivals, "Energy refilled."), without "Town level N!".
    let lines: [String]
    let energyRefilled: Bool
}
```

GameModel additions
- `private(set) var feels: [Feel] = []`, `@ObservationIgnored private var feelCount = 0`, `@ObservationIgnored private var heldFeels: [FeelEvent] = []`
- `private func emit(_ events: [FeelEvent])` (holds when covered only for catch-up events; see D3: action results emit at once, catch-up results go through `emit(caughtUp:)`)
- `private(set) var levelMoment: LevelMoment?`, `@ObservationIgnored private var heldLevel: LevelMoment?`, `@ObservationIgnored private var levelCount = 0`, `func closeLevelMoment()`
- `private(set) var energyPulse = 0`
- `private(set) var unseenSentCount = 0`, `func townSeen()`
- `private(set) var isScreenCovered = false` (observed mirror of the private cover state, for the idle nudge)
- `report(_ result: MoveResult, from: Coord, byDrag: Bool)` replaces `report(_:)`
- `landWaitingGenerators()` returns the landings as well as the text
- `newGame()` clears feels, heldFeels, levelMoment, heldLevel, unseenSentCount

Core (Linux-safe): `public struct MergeablePair: Hashable, Sendable { public let first: Coord; public let second: Coord }` and `extension Board { public func firstMergeablePair() -> MergeablePair? }` in Board.swift.

App/Feel/FeelSettings.swift: `@MainActor @Observable final class FeelSettings { var soundEffects: Bool; var music: Bool; var haptics: Bool; init(store: KeyValueStore) }`, keys "feel.sounds", "feel.music", "feel.haptics", missing key = on.

App/Feel/SoundName.swift: `enum SoundName: String, CaseIterable, Sendable { case generatorTap = "generator-tap", merge2 = "merge-2", merge3 = "merge-3", merge4 = "merge-4", merge5 = "merge-5", merge6 = "merge-6", refused, sendToTown = "send-to-town", coins, buildingFinished = "building-finished", newLevel = "new-level", button, sheetOpen = "sheet-open", sheetClose = "sheet-close"; static func merge(tier: Int) -> SoundName }` (tier clamped to 2...6; files App/Resources/Sounds/<raw>.caf). Music file, when it exists: App/Resources/Sounds/music-loop.m4a.

App/Feel/SoundPlayer.swift
```swift
@MainActor protocol SoundPlayer: AnyObject {
    func play(_ sound: SoundName)
    func setMusic(playing: Bool)
    var hasMusic: Bool { get }
}
@MainActor final class SystemSoundPlayer: SoundPlayer  // AVAudioPlayer per sound, preloaded; ambient session; music file "music-loop.m4a" optional
```
Tests use a private `FakeSoundPlayer` that records calls.

App/Feel/FeelMapping.swift (pure, tested)
```swift
enum FeelSound { static func cues(for events: [FeelEvent]) -> [SoundName] }  // one cue per kind per batch, in event order; merge uses SoundName.merge(tier:)
enum FeelHaptic { static func feedback(for events: [FeelEvent]) -> SensoryFeedback? }  // strongest of the batch
enum FeelMotion {
    enum Moment: CaseIterable { case generatorTap, refusedTap, merge, sendToTown, collectCoins, energyRefilled, buildingFinished, newLevel, idleNudge }
    enum Motion: Equatable { case arcAndSquash, fadeIn, shake, none, pullAndPop, flyToTab, fadeOutWithBadge, coinFlightAndRoll, instantCount, pulse, puffAndSettle, fade, cardWithConfetti, card, wiggle }
    static func motion(for moment: Moment, reduceMotion: Bool) -> Motion   // the spec 4.1 table, both columns; tested row by row
    static func mergePop(tier: Int) -> CGFloat                              // peak scale 1.12 + 0.02 * tier
}
```
Level card sound and haptic: RootView plays `.newLevel` and `.success` when `levelMoment?.id` changes to non-nil.

App/Views/BoardGeometry.swift: `enum BoardGeometry { static let gap: CGFloat = 6; static func side(for size: CGSize) -> CGFloat; static func center(_ c: Coord, side: CGFloat) -> CGPoint; static func coord(at point: CGPoint, side: CGFloat) -> Coord? }` (moved out of BoardView, behavior unchanged).

Views: App/Views/LevelUpCard.swift, App/Views/SettingsSheet.swift, App/Feel/PressFeel.swift, App/Views/Confetti.swift, App/Views/DustPuff.swift, App/Views/Sparkle.swift (decorative, hidden from accessibility, no hit testing).

## File map

- Task 1: Branch and core pair finder: `Packages/MergevaleCore/Sources/MergevaleCore/Board.swift`, `Packages/MergevaleCore/Tests/MergevaleCoreTests/BoardTests.swift`
- Task 2: Feel log and board events: `App/Feel/FeelEvent.swift`, `App/Model/GameModel.swift`, `AppTests/GameModelFeelTests.swift`
- Task 3: Town feel events and holding them under a cover: `App/Feel/FeelEvent.swift`, `App/Model/GameModel.swift`, `AppTests/GameModelFeelTests.swift`
- Task 4: Level moment as a cover: `App/Feel/LevelMoment.swift`, `App/Model/GameModel.swift`, `AppTests/GameModelBakeryTests.swift`, `AppTests/GameModelEnergyTests.swift`, `AppTests/GameModelBuildTests.swift`, `AppTests/GameModelGardenTests.swift`, `AppTests/GameModelNotesTests.swift`, `AppTests/GameModelLevelMomentTests.swift`
- Task 5: Feel switches in the settings store: `App/Feel/FeelSettings.swift`, `AppTests/FeelSettingsTests.swift`
- Task 6: Bundled sounds: `App/Feel/SoundName.swift`, `App/Resources/Sounds/`, `project.yml`, `App/Resources/PrivacyInfo.xcprivacy`, `AppTests/BundledSoundsTests.swift`
- Task 7: The sound player and which sound each event plays: `App/Feel/FeelMapping.swift`, `App/Feel/SoundPlayer.swift`, `AppTests/FeelMappingTests.swift`, `AppTests/SystemSoundPlayerTests.swift`
- Task 8: Haptic and motion mapping: `App/Feel/FeelHaptic.swift`, `App/Feel/FeelMapping.swift`, `AppTests/FeelMappingTests.swift`
- Task 9: Feel director, and sounds and haptics from RootView: `App/Feel/FeelDirector.swift`, `App/MergevaleApp.swift`, `App/Views/RootView.swift`, `AppTests/FeelDirectorTests.swift`
- Task 10: BoardGeometry, the board's cell math in one testable place: `App/Views/BoardGeometry.swift`, `App/Views/BoardView.swift`, `AppTests/BoardGeometryTests.swift`
- Task 11: Board motion: `App/Feel/BoardMotion.swift`, `App/Views/Sparkle.swift`, `App/Views/BoardGhostView.swift`, `App/Views/CellView.swift`, `App/Views/BoardView.swift`, `AppTests/BoardMotionTests.swift`
- Task 12: Town motion (coins fly to a rolling count, buildings settle with a dust puff, the energy count pulses): `App/Views/DustPuff.swift`, `App/Views/TownView.swift`, `App/Views/TownGridView.swift`, `App/Views/CoinCount.swift`, `App/Views/EnergyCount.swift`, `AppTests/ViewTextTests.swift`
- Task 13: Level card: `App/Views/Confetti.swift`, `App/Views/LevelUpCard.swift`, `App/Views/RootView.swift`, `AppTests/ViewTextTests.swift`, `AppTests/ConfettiBurstTests.swift`
- Task 14: Town tab badge: `App/Views/RootView.swift`, `AppTests/ViewTextTests.swift`, `AppTests/GameModelFeelTests.swift`
- Task 15: Idle nudge: `App/Model/GameModel.swift`, `App/Feel/IdleNudge.swift`, `App/Views/BoardView.swift`, `AppTests/GameModelTouchTests.swift`, `AppTests/IdleNudgeTests.swift`
- Task 16: Settings sheet, press feel and sounds on buttons: `App/Feel/ViewSounds.swift`, `App/Feel/PressFeel.swift`, `App/Views/SettingsSheet.swift`, `App/Model/Notifications.swift`, `App/Model/GameModel.swift`, `App/Views/ContentView.swift`, `App/Views/RootView.swift`, `App/Views/TownView.swift`, `App/Views/ShopSheet.swift`, `App/Views/TownToolRow.swift`, `App/Views/NotesAskCard.swift`, `App/Views/BoardHintPanel.swift`, `App/Views/LevelUpCard.swift`, `App/Views/Palette.swift`, `AppTests/ViewSoundsTests.swift`, `AppTests/GameModelNotesTests.swift`, `AppTests/ViewTextTests.swift`
- Task 17: Finish: version, full test run, walkthrough, docs and report: `project.yml`, `docs/HANDOFF.md`, `docs/RELEASING.md`

## Tasks

### Task 1: Branch and core pair finder

**Files:**
- Modify: `Packages/MergevaleCore/Sources/MergevaleCore/Board.swift` (append after line 150, the closing brace of `struct Board` and the end of the file)
- Test: `Packages/MergevaleCore/Tests/MergevaleCoreTests/BoardTests.swift` (lines 60 to 68: the last test and the class's closing brace)

- [ ] **Step 0: Check Flynn's answers to spec section 2.1**

Open `docs/superpowers/specs/2026-12-13-phase-5-polish-and-story-design.md` section 2.1. Each of items 1 to 6 must have Flynn's answer recorded. If any answer differs from the recommended option, stop and revise the affected tasks first: 7 and 16 (gear, Start over, Music switch), 11 and 14 (send to town), 12 (dust puff), 4 and 13 (level card), 2 (clock hold refusal). If no answers are recorded, stop: nothing in 5A is built before them.

- [ ] **Step 1: Create the branch**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git switch phase-5 && git switch -c phase-5a
```

Expected: `Already on 'phase-5'` (or `Switched to branch 'phase-5'`), then `Switched to a new branch 'phase-5a'`.

- [ ] **Step 2: Write the failing tests**

In `BoardTests.swift`, replace the last test and the closing brace (lines 60 to 68) so the new tests sit at the end of the class.

Before:

```swift
    func testNearestEmptyIsNilOnAFullBoard() {
        var board = Board()
        for c in Board.allCoords {
            board[c] = .item(Item(chain: .lumber, tier: 1))
        }
        XCTAssertEqual(board.emptyCount, 0)
        XCTAssertNil(board.nearestEmpty(to: Coord(3, 4)))
    }
}
```

After:

```swift
    func testNearestEmptyIsNilOnAFullBoard() {
        var board = Board()
        for c in Board.allCoords {
            board[c] = .item(Item(chain: .lumber, tier: 1))
        }
        XCTAssertEqual(board.emptyCount, 0)
        XCTAssertNil(board.nearestEmpty(to: Coord(3, 4)))
    }

    // MARK: The first mergeable pair (the idle nudge, phase 5 spec section 4.1)

    func testFirstMergeablePairOnANewGameIsTheTwoTwigs() {
        XCTAssertEqual(
            GameState.newGame().board.firstMergeablePair(),
            MergeablePair(first: Coord(2, 4), second: Coord(4, 4))
        )
    }

    func testFirstMergeablePairStartsFromTheEarliestCellInReadingOrder() {
        var board = Board()
        let twig = Item(chain: .lumber, tier: 1)
        let pebble = Item(chain: .stone, tier: 1)
        board[Coord(3, 2)] = .item(twig)
        board[Coord(4, 2)] = .item(twig)
        board[Coord(6, 1)] = .item(pebble)
        board[Coord(0, 5)] = .item(pebble)
        // The Pebble at (6, 1) comes first in reading order, so its pair wins over the two Twigs side by side.
        XCTAssertEqual(board.firstMergeablePair(), MergeablePair(first: Coord(6, 1), second: Coord(0, 5)))
    }

    func testFirstMergeablePairTakesTheFirstLaterPartnerInReadingOrder() {
        var board = Board()
        let clay = Item(chain: .roofing, tier: 1)
        board[Coord(1, 0)] = .item(clay)
        board[Coord(4, 6)] = .item(clay)
        board[Coord(2, 3)] = .item(clay)
        XCTAssertEqual(board.firstMergeablePair(), MergeablePair(first: Coord(1, 0), second: Coord(2, 3)))
    }

    func testFirstMergeablePairSkipsGenerators() {
        var board = Board()
        board[Coord(0, 0)] = .generator(Generator(chain: .lumber))
        board[Coord(1, 0)] = .generator(Generator(chain: .lumber))
        XCTAssertNil(board.firstMergeablePair())
    }

    func testFirstMergeablePairSkipsBreadBaskets() {
        var board = Board()
        board[Coord(0, 0)] = .basket(Basket(pieces: 2))
        board[Coord(1, 0)] = .basket(Basket(pieces: 2))
        XCTAssertNil(board.firstMergeablePair())
    }

    func testFirstMergeablePairSkipsTopTierPieces() {
        var board = Board()
        let wall = Item(chain: .lumber, tier: 6)
        let brick = Item(chain: .stone, tier: 3)
        board[Coord(0, 0)] = .item(wall)
        board[Coord(1, 0)] = .item(wall)
        XCTAssertNil(board.firstMergeablePair(), "two top tier pieces do not merge")
        board[Coord(5, 7)] = .item(brick)
        board[Coord(6, 8)] = .item(brick)
        XCTAssertEqual(board.firstMergeablePair(), MergeablePair(first: Coord(5, 7), second: Coord(6, 8)))
    }

    func testFirstMergeablePairIsNilWhenNoTwoPiecesMerge() {
        var board = Board()
        XCTAssertNil(board.firstMergeablePair(), "an empty board")
        board[Coord(3, 4)] = .item(Item(chain: .lumber, tier: 1))
        XCTAssertNil(board.firstMergeablePair(), "a lone Twig")
        board[Coord(4, 4)] = .item(Item(chain: .lumber, tier: 2))
        XCTAssertNil(board.firstMergeablePair(), "a Twig and a Plank are different tiers")
        board[Coord(5, 4)] = .item(Item(chain: .stone, tier: 1))
        XCTAssertNil(board.firstMergeablePair(), "a Twig and a Pebble are different chains")
    }

    func testFirstMergeablePairFindsAPairSplitFarApart() {
        var board = Board()
        let bud = Item(chain: .garden, tier: 1)
        board[Coord(0, 0)] = .item(bud)
        board[Coord(6, 8)] = .item(bud)
        XCTAssertEqual(board.firstMergeablePair(), MergeablePair(first: Coord(0, 0), second: Coord(6, 8)))
    }

    func testFirstMergeablePairSkipsALonePieceBeforeALaterPair() {
        var board = Board()
        let wheat = Item(chain: .bakery, tier: 1)
        let pebble = Item(chain: .stone, tier: 1)
        board[Coord(0, 0)] = .item(wheat)
        board[Coord(3, 3)] = .item(pebble)
        board[Coord(5, 7)] = .item(pebble)
        XCTAssertEqual(board.firstMergeablePair(), MergeablePair(first: Coord(3, 3), second: Coord(5, 7)))
    }
}
```

- [ ] **Step 3: Run the tests and see them fail**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale/Packages/MergevaleCore && swift test --filter BoardTests
```

Expected: the build fails with `error: cannot find 'MergeablePair' in scope` and `error: value of type 'Board' has no member 'firstMergeablePair'`.

- [ ] **Step 4: Write the pair finder**

Append to the end of `Board.swift`, after line 150. Add no import: the core runs on Linux CI.

```swift
/// Two cells whose items merge with each other, for the idle nudge (phase 5 spec section 4.1).
public struct MergeablePair: Hashable, Sendable {
    /// The pair's cell that comes first in reading order.
    public let first: Coord
    /// The later cell, holding an item equal to the one in `first`.
    public let second: Coord

    public init(first: Coord, second: Coord) {
        self.first = first
        self.second = second
    }
}

extension Board {
    /// The first two cells, in reading order, whose items merge: the earliest cell holding an item below the top tier that
    /// has an equal item later on the board, paired with the first such later cell. Generators and bread baskets never
    /// merge, so they are skipped. Nil when no two items merge. Used by the idle nudge (phase 5 spec section 4.1).
    public func firstMergeablePair() -> MergeablePair? {
        let coords = Board.allCoords
        for (index, first) in coords.enumerated() {
            guard case .item(let item)? = self[first], !item.isTopTier else { continue }
            if let second = coords[(index + 1)...].first(where: { self[$0] == .item(item) }) {
                return MergeablePair(first: first, second: second)
            }
        }
        return nil
    }
}
```

- [ ] **Step 5: Run the tests and see them pass**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale/Packages/MergevaleCore && swift test --filter BoardTests
```

Expected: `Executed 16 tests, with 0 failures` (7 old and 9 new). Then run the whole core suite:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale/Packages/MergevaleCore && swift test
```

Expected: `Executed 282 tests, with 0 failures` (273 before this task). These were the results on 2026-12-13 in a scratch copy of phase-5 with this exact code.

- [ ] **Step 6: Commit**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add Packages/MergevaleCore/Sources/MergevaleCore/Board.swift Packages/MergevaleCore/Tests/MergevaleCoreTests/BoardTests.swift && git commit -m "Core: find the first mergeable pair for the idle nudge" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```

---

### Task 2: Feel log and board events

This task adds the feel log to `GameModel` (D1) and the board events: spawned, refused, merged, sent to town, and generator landed. It also adds the Town tab's sent count. Every event emits at once because each one is an action's own result (D3). Holding catch-up events under a cover comes in Task 3. Line numbers are from phase-5 HEAD before this task's edits. Make the edits in the order given, and each before snippet will match exactly once.

**Files:**
- Create: `App/Feel/FeelEvent.swift`
- Modify: `App/Model/GameModel.swift`: lines 32 to 34 (`collectFlash`, `flashCount`), 121 to 149 (`tapCell`), 158 to 161 (`drop`), 163 to 171 (`newGame`), 226 to 228 (`sendSelectedToTown`, the `.sent` case), 242 to 247 (`landWaitingGenerators`), and 824 to 849 (the end of `show` and `report`)
- Test (create): `AppTests/GameModelFeelTests.swift`

- [ ] **Step 1: Write the failing tests**

Create `AppTests/GameModelFeelTests.swift`. Every starting state is already caught up, so the model's own catch-up at launch finds nothing, even after Task 3 starts emitting catch-up events. The spawned tier is random (the model seeds its RNG at random), so the spawn tests check the cells and read the piece from the board.

```swift
import MergevaleCore
import XCTest
@testable import Mergevale

/// The feel log (phase 5 spec section 4): which moments the model reports, with the cells and pieces the motion, sounds and
/// haptics need, and how the log is numbered and trimmed. Every starting state here is already caught up, so the model's
/// own catch-up when it opens finds nothing and the log starts empty.
@MainActor
final class GameModelFeelTests: XCTestCase {
    private var folder: URL!

    private final class Clock {
        var now = Date(timeIntervalSince1970: 3_000_000)
        var holds = false
    }

    private let clock = Clock()

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: folder)
    }

    // MARK: Helpers

    private let toolShed = GameState.toolShedStart
    private let quarryCart = GameState.quarryCartStart
    private let twig = Item(chain: .lumber, tier: 1)
    private let plank = Item(chain: .lumber, tier: 2)
    private let frame = Item(chain: .lumber, tier: 5)
    private let wall = Item(chain: .lumber, tier: 6)
    private let foundation = Item(chain: .stone, tier: 6)
    private let roof = Item(chain: .roofing, tier: 6)
    private let pebble = Item(chain: .stone, tier: 1)

    private var saveURL: URL { folder.appendingPathComponent("save.json") }

    /// A model that starts from `state`, on the test clock.
    private func makeModel(_ state: GameState) throws -> GameModel {
        try JSONEncoder().encode(state).write(to: saveURL)
        let clock = self.clock
        return GameModel(saveURL: saveURL, clock: { clock.now }, clockHolds: { clock.holds })
    }

    /// The Tool shed and the Quarry cart, plus the given items.
    private func state(_ items: [Coord: Item], discovered: Set<Item> = []) -> GameState {
        var board = Board()
        board[toolShed] = .generator(Generator(chain: .lumber))
        board[quarryCart] = .generator(Generator(chain: .stone))
        for (c, item) in items {
            board[c] = .item(item)
        }
        return GameState(board: board, discovered: discovered)
    }

    /// No empty cell: the two generators, the given items, and Pebbles everywhere else.
    private func fullBoard(_ items: [Coord: Item] = [:], discovered: Set<Item> = []) -> GameState {
        var filled = items
        for c in Board.allCoords where c != toolShed && c != quarryCart && filled[c] == nil {
            filled[c] = pebble
        }
        return state(filled, discovered: discovered)
    }

    /// A new game with its first cottage finished and caught up (energy on, the Flour sack landed), then energy set to 0.
    private func gameWithNoEnergy() -> GameState {
        var g = GameState.newGame()
        var cottage = Building(id: 1, kind: .cottage, origin: Coord(1, 6))
        cottage.parts = [wall, wall, foundation, roof]
        cottage.isFinished = true
        cottage.earningSince = clock.now
        g.town.buildings = [cottage]
        g.town.nextBuildingID = 2
        _ = g.catchUp(now: clock.now)
        g.energy = Energy(points: 0, countedSince: clock.now)
        return g
    }

    /// The events in the log, oldest first.
    private func events(_ model: GameModel) -> [FeelEvent] {
        model.feels.map(\.event)
    }

    /// Thrown when the log holds something other than the feel a test expects, which fails that test.
    private struct UnexpectedFeel: Error {
        let event: FeelEvent?
    }

    /// The one spawn in the log; anything else fails the test.
    private func onlySpawn(_ model: GameModel) throws -> (from: Coord, to: Coord, item: Item) {
        XCTAssertEqual(model.feels.count, 1, "one tap, one feel")
        guard case .spawned(let from, let to, let item)? = model.feels.last?.event else {
            throw UnexpectedFeel(event: model.feels.last?.event)
        }
        return (from, to, item)
    }

    // MARK: The log

    func testANewModelHasAnEmptyFeelLogAndNoSentCount() throws {
        let model = try makeModel(GameState.newGame())
        XCTAssertEqual(model.feels, [])
        XCTAssertEqual(model.unseenSentCount, 0)
    }

    // MARK: Generator taps

    func testAGeneratorTapEmitsSpawnedFromTheGeneratorToTheNearestEmptyCell() throws {
        let model = try makeModel(GameState.newGame())
        model.tapCell(toolShed)
        let spawn = try onlySpawn(model)
        XCTAssertEqual(spawn.from, toolShed)
        XCTAssertEqual(spawn.to, Coord(1, 7))
        XCTAssertEqual(spawn.item.chain, .lumber)
        XCTAssertEqual(model.state.board[spawn.to], .item(spawn.item), "the event names the piece that landed")
    }

    func testABasketTapEmitsSpawnedToTheNearestEmptyCell() throws {
        var g = state([:])
        g.board[Coord(0, 0)] = .basket(Basket(pieces: 3))
        let model = try makeModel(g)
        model.tapCell(Coord(0, 0))
        let spawn = try onlySpawn(model)
        XCTAssertEqual(spawn.from, Coord(0, 0))
        XCTAssertEqual(spawn.to, Coord(1, 0))
        XCTAssertEqual(spawn.item.tier, 2)
        XCTAssertEqual(model.state.board[spawn.to], .item(spawn.item))
    }

    func testTheLastPieceOfABasketSpawnsInTheBasketsOwnCell() throws {
        var g = state([:])
        g.board[Coord(0, 0)] = .basket(Basket(pieces: 1))
        let model = try makeModel(g)
        model.tapCell(Coord(0, 0))
        let spawn = try onlySpawn(model)
        XCTAssertEqual(spawn.from, Coord(0, 0))
        XCTAssertEqual(spawn.to, Coord(0, 0))
        XCTAssertEqual(model.state.board[Coord(0, 0)], .item(spawn.item))
    }

    // MARK: Refused taps

    func testAGeneratorTapOnAFullBoardEmitsRefusedBoardFull() throws {
        let model = try makeModel(fullBoard())
        model.tapCell(toolShed)
        XCTAssertEqual(events(model), [.refused(at: toolShed, reason: .boardFull)])
        XCTAssertEqual(model.notice?.kind, .boardFull, "the banner is as before")
    }

    func testABasketTapOnAFullBoardEmitsRefusedBoardFull() throws {
        var g = fullBoard()
        g.board[Coord(0, 0)] = .basket(Basket(pieces: 3))
        let model = try makeModel(g)
        model.tapCell(Coord(0, 0))
        XCTAssertEqual(events(model), [.refused(at: Coord(0, 0), reason: .boardFull)])
    }

    func testAGeneratorTapWithNoEnergyEmitsRefusedOutOfEnergy() throws {
        let model = try makeModel(gameWithNoEnergy())
        XCTAssertEqual(model.feels, [], "the starting state was already caught up")
        model.tapCell(toolShed)
        XCTAssertEqual(events(model), [.refused(at: toolShed, reason: .outOfEnergy)])
        XCTAssertEqual(model.notice?.kind, .notAllowed, "the banner is as before")
    }

    func testAGeneratorTapWhileTheClockHoldsEmitsRefusedClockHolds() throws {
        clock.holds = true
        let model = try makeModel(GameState.newGame())
        model.tapCell(toolShed)
        XCTAssertEqual(events(model), [.refused(at: toolShed, reason: .clockHolds)])
        XCTAssertEqual(model.notice?.text, GameModel.clockHoldsText)
    }

    func testATownActionWhileTheClockHoldsEmitsNoFeel() throws {
        clock.holds = true
        let model = try makeModel(GameState.newGame())
        model.collectGift()
        model.buyPiece(twig)
        XCTAssertEqual(model.feels, [], "only a board tap shakes; the town actions share the refusal")
        XCTAssertEqual(model.notice?.text, GameModel.clockHoldsText)
    }

    func testPicksMovesAndSwapsEmitNoFeel() throws {
        let model = try makeModel(state([Coord(0, 0): twig, Coord(1, 0): pebble]))
        model.tapCell(Coord(5, 5))
        model.tapCell(Coord(0, 0))
        model.tapCell(Coord(0, 0))
        model.tapCell(Coord(0, 0))
        model.tapCell(Coord(3, 3))
        model.drop(from: Coord(3, 3), to: Coord(1, 0))
        model.pick(toolShed)
        XCTAssertEqual(model.feels, [])
        XCTAssertEqual(model.state.board[Coord(1, 0)], .item(twig), "the moves really happened")
    }

    // MARK: Merges

    func testAMergeByTwoTapsEmitsMergedFromThePickedCellNotByDrag() throws {
        let model = try makeModel(state([Coord(2, 4): twig, Coord(4, 4): twig], discovered: [twig]))
        model.tapCell(Coord(2, 4))
        model.tapCell(Coord(4, 4))
        XCTAssertEqual(events(model), [
            .merged(from: Coord(2, 4), into: Coord(4, 4), item: plank, isNewDiscovery: true, byDrag: false),
        ])
    }

    func testAMergeByDragEmitsMergedByDrag() throws {
        let model = try makeModel(state([Coord(2, 4): twig, Coord(4, 4): twig], discovered: [twig]))
        model.drop(from: Coord(2, 4), to: Coord(4, 4))
        XCTAssertEqual(events(model), [
            .merged(from: Coord(2, 4), into: Coord(4, 4), item: plank, isNewDiscovery: true, byDrag: true),
        ])
    }

    func testAMergeIntoAKnownPieceStillEmitsMerged() throws {
        let model = try makeModel(state([Coord(2, 4): twig, Coord(4, 4): twig], discovered: [twig, plank]))
        model.drop(from: Coord(2, 4), to: Coord(4, 4))
        XCTAssertEqual(events(model), [
            .merged(from: Coord(2, 4), into: Coord(4, 4), item: plank, isNewDiscovery: false, byDrag: true),
        ])
        XCTAssertNil(model.notice, "still no banner for a known piece")
    }

    func testATopTierMergeEmitsMergedWithTheTopTierPiece() throws {
        let lower = Set((1...5).map { Item(chain: .lumber, tier: $0) })
        let model = try makeModel(state([Coord(2, 4): frame, Coord(4, 4): frame], discovered: lower))
        model.drop(from: Coord(2, 4), to: Coord(4, 4))
        XCTAssertEqual(events(model), [
            .merged(from: Coord(2, 4), into: Coord(4, 4), item: wall, isNewDiscovery: true, byDrag: true),
        ])
        XCTAssertEqual(model.notice?.kind, .readyForTown)
    }

    func testAMergeThatLandsAWaitingGeneratorEmitsTheLandingAfterTheMerge() throws {
        var g = fullBoard([Coord(0, 0): twig, Coord(1, 0): twig], discovered: [twig, plank])
        g.pendingGenerators = [.bakery]
        let model = try makeModel(g)
        model.drop(from: Coord(0, 0), to: Coord(1, 0))
        XCTAssertEqual(events(model), [
            .merged(from: Coord(0, 0), into: Coord(1, 0), item: plank, isNewDiscovery: false, byDrag: true),
            .generatorLanded(chain: .bakery, at: Coord(0, 0)),
        ])
        XCTAssertEqual(model.feels.map(\.id), [1, 2], "one action, two numbers in a row")
        XCTAssertEqual(model.notice?.text, "The Flour sack has arrived.")
    }

    // MARK: Send to town

    func testSendingAPickedTopTierPieceEmitsSentToTownAndCountsItForTheTab() throws {
        let model = try makeModel(state([Coord(0, 0): wall]))
        model.tapCell(Coord(0, 0))
        model.sendSelectedToTown()
        XCTAssertEqual(events(model), [.sentToTown(from: Coord(0, 0), item: wall)])
        XCTAssertEqual(model.unseenSentCount, 1)
        XCTAssertEqual(model.notice?.text, "Timber wall went to the town.")
    }

    func testTheVoiceOverSendEmitsSentToTownAndCountsToo() throws {
        let model = try makeModel(state([Coord(0, 0): wall, Coord(1, 0): wall]))
        model.sendToTown(from: Coord(0, 0))
        model.tapCell(Coord(1, 0))
        model.sendSelectedToTown()
        XCTAssertEqual(events(model), [
            .sentToTown(from: Coord(0, 0), item: wall),
            .sentToTown(from: Coord(1, 0), item: wall),
        ])
        XCTAssertEqual(model.unseenSentCount, 2)
    }

    func testSeeingTheTownClearsTheSentCount() throws {
        let model = try makeModel(state([Coord(0, 0): wall]))
        model.sendToTown(from: Coord(0, 0))
        model.townSeen()
        XCTAssertEqual(model.unseenSentCount, 0)
        XCTAssertEqual(events(model), [.sentToTown(from: Coord(0, 0), item: wall)], "the log is not touched")
    }

    func testASendWithStorageFullEmitsNothingAndCountsNothing() throws {
        var g = state([Coord(0, 0): wall])
        g.storage = Array(repeating: foundation, count: Economy.storageSize)
        let model = try makeModel(g)
        model.sendToTown(from: Coord(0, 0))
        XCTAssertEqual(model.feels, [])
        XCTAssertEqual(model.unseenSentCount, 0)
        XCTAssertEqual(model.notice?.text, "Storage is full. Use a piece from storage first.")
    }

    func testASendThatLandsAWaitingGeneratorEmitsTheLandingAfterTheSend() throws {
        var g = fullBoard([Coord(0, 0): wall])
        g.pendingGenerators = [.bakery]
        let model = try makeModel(g)
        model.sendToTown(from: Coord(0, 0))
        XCTAssertEqual(events(model), [
            .sentToTown(from: Coord(0, 0), item: wall),
            .generatorLanded(chain: .bakery, at: Coord(0, 0)),
        ])
        XCTAssertEqual(model.notice?.text, "Timber wall went to the town. The Flour sack has arrived.")
    }

    // MARK: Numbering and trimming

    func testFeelIdsCountUpAndTheLogKeepsTheLast32() throws {
        let model = try makeModel(fullBoard())
        for _ in 0..<40 {
            model.tapCell(toolShed)
        }
        XCTAssertEqual(GameModel.feelLogSize, 32)
        XCTAssertEqual(model.feels.count, 32)
        XCTAssertEqual(model.feels.map(\.id), Array(9...40))
        XCTAssertEqual(model.feels.last?.event, .refused(at: toolShed, reason: .boardFull))
    }

    func testNewGameClearsTheLogAndTheSentCountButNeverReusesAnId() throws {
        let model = try makeModel(state([Coord(0, 0): wall]))
        model.sendToTown(from: Coord(0, 0))
        XCTAssertEqual(model.feels.map(\.id), [1])
        model.newGame()
        XCTAssertEqual(model.feels, [])
        XCTAssertEqual(model.unseenSentCount, 0)
        model.tapCell(toolShed)
        XCTAssertEqual(model.feels.map(\.id), [2], "a reader whose cursor is at 1 still sees the next feel")
    }
}
```

- [ ] **Step 2: Regenerate the project, run the tests and see them fail**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/GameModelFeelTests 2>&1 | tail -30
```

Expected: the test build fails with `cannot find type 'FeelEvent' in scope` and ends with `** TEST FAILED **`.

- [ ] **Step 3: Create the feel event types**

Create `App/Feel/FeelEvent.swift`. The names and cases match the contract exactly. It is pure data and imports only MergevaleCore.

```swift
import MergevaleCore

/// Why a generator or bread basket tap was refused. Each one shakes the piece that was tapped (phase 5 spec section 4.1).
enum RefusedTap: Equatable, Sendable {
    /// No empty cell to drop into.
    case boardFull
    /// A generator tap with no energy left (phase 4 spec section 4.1).
    case outOfEnergy
    /// The game clock holds after a restart, so the tap waits (phase 4 spec section 5.1). The spec lists only the first two;
    /// this is a refused tap all the same, so it shakes too.
    case clockHolds
}

/// Where collected coins came from, so they can fly from that spot to the coin count (phase 5 spec section 4.1).
enum CoinSource: Equatable, Sendable {
    /// A building's coin bubble.
    case building(id: Int)
    /// The Town Hall's daily gift. The id is the finished Town Hall's, nil when none is found.
    case gift(buildingID: Int?)
}

/// One moment the player should see, hear or feel (phase 5 spec section 4). The game model adds these to its feel log; the
/// board and town views animate the ones they own, and the root view plays the sounds and haptics. Each event carries the
/// cells and pieces it needs, because the board has already changed by the time a view reads it.
enum FeelEvent: Equatable, Sendable {
    /// A generator or bread basket at `from` dropped `item` into `to`. The last piece of a basket lands in the basket's own
    /// cell, so `from` and `to` are then the same.
    case spawned(from: Coord, to: Coord, item: Item)
    /// The generator or bread basket at `at` was tapped and refused.
    case refused(at: Coord, reason: RefusedTap)
    /// The piece from `from` merged into `into`, making `item`. `isNewDiscovery` is true the first time `item` was ever
    /// made. `byDrag` is true when a drag brought the piece over (it is already there, so only the pop plays) and false
    /// for a pick and a tap (both pieces pull together first).
    case merged(from: Coord, into: Coord, item: Item, isNewDiscovery: Bool, byDrag: Bool)
    /// The top tier `item` in `from` went into storage.
    case sentToTown(from: Coord, item: Item)
    /// A generator that waited for a free cell landed in `at`.
    case generatorLanded(chain: ChainID, at: Coord)
    /// `amount` coins went into the total.
    case coinsCollected(amount: Int, source: CoinSource)
    /// Building `id` finished.
    case buildingFinished(id: Int)
    /// Energy turned on with the first cottage (phase 4 spec section 4.1).
    case energyStarted
}

/// A feel event with its number in the game model's log. Numbers count up from 1 and are never reused, even after Start
/// over, so a reader keeps the last number it handled and acts only on newer ones.
struct Feel: Equatable, Identifiable, Sendable {
    let id: Int
    let event: FeelEvent
}
```

- [ ] **Step 4: Add the log, the sent count and `emit` to GameModel**

In `App/Model/GameModel.swift`, add the stored properties after `flashCount` (lines 32 to 34).

Before:

```swift
    /// The coins just collected, for the rising number over the cottage.
    private(set) var collectFlash: CollectFlash? = nil
    @ObservationIgnored private var flashCount = 0
```

After:

```swift
    /// The coins just collected, for the rising number over the cottage.
    private(set) var collectFlash: CollectFlash? = nil
    @ObservationIgnored private var flashCount = 0
    /// The feel log (phase 5 spec section 4): the moments just played on the board and in the town, newest last, for the
    /// motion, sounds and haptics. One action can add several. Only the last `feelLogSize` are kept. Ids count up and are
    /// never reused, so each reader keeps the last id it handled and acts only on newer ones.
    private(set) var feels: [Feel] = []
    /// How many feels the log keeps. A reader that falls further behind only misses motion; the game state is the truth.
    static let feelLogSize = 32
    /// The id of the newest feel ever added. Start over does not reset it, so ids are never reused.
    @ObservationIgnored private var feelCount = 0
    /// Top tier pieces sent to the town since the Town tab was last on screen, for the number on the tab (phase 5 spec
    /// section 4.1).
    private(set) var unseenSentCount = 0
```

Then add `emit` between `show` and `report` (lines 827 to 831). Do not change `report` yet.

Before:

```swift
        noticeCount += 1
        notice = Notice(id: noticeCount, kind: kind, text: full)
    }

    private func report(_ result: MoveResult) {
```

After:

```swift
        noticeCount += 1
        notice = Notice(id: noticeCount, kind: kind, text: full)
    }

    /// Adds `events` to the feel log at once, in order, each with the next id, and drops the oldest past `feelLogSize`.
    /// The log is written once per call, so one action makes one change for the views to see. An action's own results
    /// come here directly.
    private func emit(_ events: [FeelEvent]) {
        guard !events.isEmpty else { return }
        var log = feels
        for event in events {
            feelCount += 1
            log.append(Feel(id: feelCount, event: event))
        }
        feels = Array(log.suffix(Self.feelLogSize))
    }

    private func report(_ result: MoveResult) {
```

- [ ] **Step 5: Emit spawns and refused taps from `tapCell`**

Replace the generator and basket branch of `tapCell` (lines 130 to 143). The clock hold refusal is emitted here, never inside `refusedWhileClockHolds()`, which seven town and shop actions share (D6). The old combined `.spawned, .notAGenerator` case is split so the spawn can be emitted, and `.notAGenerator` still only saves, as before.

Before:

```swift
        case .some(.generator), .some(.basket):
            if refusedWhileClockHolds() { return }
            var generatorRNG = rng
            let result = state.tap(c, now: clock(), rng: &generatorRNG)
            rng = generatorRNG
            switch result {
            case .boardFull:
                show(.boardFull, "The board is full. Merge or move pieces to make room.")
            case .outOfEnergy(let nextIn):
                show(.notAllowed, EnergyText.outOfEnergy(nextIn: nextIn))
                askAboutNotesIfDue()
            case .spawned, .notAGenerator:
                save()
            }
```

After:

```swift
        case .some(.generator), .some(.basket):
            if refusedWhileClockHolds() {
                // A refused tap shakes, the clock hold included. Emitted here and not in `refusedWhileClockHolds`, which
                // the town actions share.
                emit([.refused(at: c, reason: .clockHolds)])
                return
            }
            var generatorRNG = rng
            let result = state.tap(c, now: clock(), rng: &generatorRNG)
            rng = generatorRNG
            switch result {
            case .boardFull:
                emit([.refused(at: c, reason: .boardFull)])
                show(.boardFull, "The board is full. Merge or move pieces to make room.")
            case .outOfEnergy(let nextIn):
                emit([.refused(at: c, reason: .outOfEnergy)])
                show(.notAllowed, EnergyText.outOfEnergy(nextIn: nextIn))
                askAboutNotesIfDue()
            case .spawned(let at, let item):
                emit([.spawned(from: c, to: at, item: item)])
                save()
            case .notAGenerator:
                save()
            }
```

- [ ] **Step 6: Pass the source cell and the drag flag into `report`**

`GameModel.swift` does not compile again until Step 7 changes `landWaitingGenerators`, so build only at Step 9.

Change the pick then tap merge in `tapCell` (lines 122 to 128) to pass `byDrag: false`.

Before:

```swift
        if let from = selected {
            selected = nil
            if from != c {
                report(state.move(from: from, to: c))
            }
            return
        }
```

After:

```swift
        if let from = selected {
            selected = nil
            if from != c {
                report(state.move(from: from, to: c), from: from, byDrag: false)
            }
            return
        }
```

Change `drop` (lines 158 to 161) to pass `byDrag: true`.

Before:

```swift
    func drop(from a: Coord, to b: Coord) {
        selected = nil
        report(state.move(from: a, to: b))
    }
```

After:

```swift
    func drop(from a: Coord, to b: Coord) {
        selected = nil
        report(state.move(from: a, to: b), from: a, byDrag: true)
    }
```

Replace the start of `report` (lines 831 to 842). The rest of the function (`case .nothing, .moved, .swapped:` to the end) stays as it is.

Before:

```swift
    private func report(_ result: MoveResult) {
        switch result {
        case .merged(_, let item, let isNew):
            // A merge frees a cell, so a waiting generator may land. One notice carries both texts.
            let arrived = landWaitingGenerators()
            if item.isTopTier {
                show(.readyForTown, joined("\(item.name) is ready for the town.", arrived))
            } else if isNew {
                show(.newPiece, joined("New piece: \(item.name)!", arrived))
            } else if let arrived {
                show(.townNews, arrived)
            }
```

After:

```swift
    /// Tells what a move did. A merge goes into the feel log with the cell the piece came from and whether a drag brought
    /// it (phase 5 spec section 4.1), followed by any generator it let land; a top tier piece or a first discovery also
    /// gets a banner. The game is saved when anything moved.
    private func report(_ result: MoveResult, from: Coord, byDrag: Bool) {
        switch result {
        case .merged(let into, let item, let isNew):
            // A merge frees a cell, so a waiting generator may land. One notice carries both texts.
            let landed = landWaitingGenerators()
            emit([.merged(from: from, into: into, item: item, isNewDiscovery: isNew, byDrag: byDrag)]
                + Self.landedFeels(landed.landings))
            if item.isTopTier {
                show(.readyForTown, joined("\(item.name) is ready for the town.", landed.text))
            } else if isNew {
                show(.newPiece, joined("New piece: \(item.name)!", landed.text))
            } else if let arrived = landed.text {
                show(.townNews, arrived)
            }
```

- [ ] **Step 7: Emit sends, count them for the tab, and return the landings**

Replace the `.sent` case in `sendSelectedToTown` (lines 226 to 228). `.storageFull` and `.notTopTier` stay as they are and emit nothing.

Before:

```swift
        case .sent(let item):
            show(.townNews, joined("\(item.name) went to the town.", landWaitingGenerators()))
            save()
```

After:

```swift
        case .sent(let item):
            let landed = landWaitingGenerators()
            emit([.sentToTown(from: c, item: item)] + Self.landedFeels(landed.landings))
            unseenSentCount += 1
            show(.townNews, joined("\(item.name) went to the town.", landed.text))
            save()
```

Replace `landWaitingGenerators` (lines 242 to 247) and add `townSeen()` and `landedFeels` next to it. `townSeen()` writes only when the count changes, so a Town tab appearing with no unseen pieces causes no observation change.

Before:

```swift
    /// Lands the generators that were waiting for a free cell. Returns what to tell the player, nil when none landed.
    private func landWaitingGenerators() -> String? {
        let landings = state.landPendingGenerators()
        guard !landings.isEmpty else { return nil }
        return landings.map { "The \(Catalog.generator($0.chain).name) has arrived." }.joined(separator: " ")
    }
```

After:

```swift
    /// The Town tab is on screen: the number on it goes away.
    func townSeen() {
        if unseenSentCount != 0 {
            unseenSentCount = 0
        }
    }

    /// Lands the generators that were waiting for a free cell. Returns where each landed, for the feel log, and what to
    /// tell the player, nil when none landed.
    private func landWaitingGenerators() -> (landings: [GeneratorLanding], text: String?) {
        let landings = state.landPendingGenerators()
        guard !landings.isEmpty else { return ([], nil) }
        return (landings, landings.map { "The \(Catalog.generator($0.chain).name) has arrived." }.joined(separator: " "))
    }

    /// The feel events for generators that just landed, in landing order.
    private static func landedFeels(_ landings: [GeneratorLanding]) -> [FeelEvent] {
        landings.map { .generatorLanded(chain: $0.chain, at: $0.at) }
    }
```

- [ ] **Step 8: Clear the log and the count on Start over**

Replace `newGame` (lines 163 to 171). `feelCount` is not reset, so ids are never reused, and a view or director cursor that stopped at an old id still sees the next feel.

Before:

```swift
    func newGame() {
        state = GameState.newGame()
        selected = nil
        notice = nil
        heldNews = nil
        townMode = .idle
        collectFlash = nil
        save()
    }
```

After:

```swift
    func newGame() {
        state = GameState.newGame()
        selected = nil
        notice = nil
        heldNews = nil
        townMode = .idle
        collectFlash = nil
        // The old game's moments must not play on the new board. `feelCount` keeps counting, so no id comes back.
        feels = []
        unseenSentCount = 0
        save()
    }
```

- [ ] **Step 9: Regenerate the project, run the new tests and see them pass**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/GameModelFeelTests 2>&1 | tail -30
```

Expected: `Executed 22 tests, with 0 failures` and `** TEST SUCCEEDED **`.

- [ ] **Step 10: Run every app test and see the old ones still pass unchanged**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test 2>&1 | tail -30
```

Expected: `Executed 301 tests, with 0 failures` (279 before this task, plus 22) and `** TEST SUCCEEDED **`. No existing test changes. Checked on 2026-12-13 in a scratch copy of phase-5 with this exact code: the app and test targets built for the iOS simulator (`** TEST BUILD SUCCEEDED **`), and these 22 tests plus 140 existing GameModel tests passed in a macOS build of the model. The simulator run itself is still to do here.

- [ ] **Step 11: Commit**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Feel/FeelEvent.swift App/Model/GameModel.swift AppTests/GameModelFeelTests.swift && git commit -m "App: feel log with board events (spawn, refused tap, merge, send to town, generator landed)" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```


### Task 3: Town feel events and holding them under a cover

**Files:**
- Modify: `App/Feel/FeelEvent.swift` (the `generatorLanded` case and its doc comment, lines 37 to 38)
- Modify: `App/Model/GameModel.swift` (after Task 2: lines 32 to 33 `collectFlash`; 76 to 78 `noticeIDAtCover`; 192 to 195 end of `newGame`; 205 to 214 `updateCover`; 308 to 310 `newsText`; 540 to 549 `catchUp(at:)`; 730 to 733 `collect(_:now:)`; 777 to 779 `putProducer` `.decorPlaced`; 796 to 797 `putPart` first cottage; 841 to 844 `collectGift(now:)`; 871 to 881 `emit(_:)`)
- Test: `AppTests/GameModelFeelTests.swift` (append inside the class: replace the last three lines of the file, the end of testNewGameClearsTheLogAndTheSentCountButNeverReusesAnId and the class's closing brace)

What this task adds: the town's feel events (`coinsCollected`, `buildingFinished` and `energyStarted`, plus `generatorLanded` for a milestone's new generator), the hold for feel events that town news brings while a cover is up (decision D3: `heldFeels`, logged in `updateCover` together with `heldNews`), and the observed `isScreenCovered` mirror for the idle nudge (D11). An action's own result (coins collected) is logged at once even under a cover; what a catch-up finds waits. Every town state in these tests stays under the 6 points of level 2, so Task 4's level card does not change what they expect. No banner text changes.

- [ ] **Step 1: Write the failing tests**

In `AppTests/GameModelFeelTests.swift`, replace the end of the file (the last three lines: the end of testNewGameClearsTheLogAndTheSentCountButNeverReusesAnId and the class's closing brace):

```swift
        XCTAssertEqual(model.feels.map(\.id), [2], "a reader whose cursor is at 1 still sees the next feel")
    }
}
```

with:

```swift
        XCTAssertEqual(model.feels.map(\.id), [2], "a reader whose cursor is at 1 still sees the next feel")
    }

    // MARK: Town helpers

    private func parts(_ kind: BuildingKind) -> [Item] {
        Catalog.building(kind).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
    }

    /// Puts a blueprint of `kind` at `origin` and fills it with `partsIn` parts through the core, at the clock's time. The
    /// parts not put in stay in storage, so the model can put them in. Returns the blueprint's id.
    @discardableResult
    private func addBlueprint(_ kind: BuildingKind, at origin: Coord, partsIn: Int, to g: inout GameState) -> Int {
        g.storage = parts(kind)
        guard case .placed(let id) = g.placeBlueprint(kind, at: origin) else {
            XCTFail("the blueprint did not fit")
            return 0
        }
        for _ in 0..<partsIn { _ = g.addPart(fromStorage: 0, now: clock.now) }
        return id
    }

    /// A new game with its first cottage (id 1) finished at (1, 6) with its starting coins waiting, so energy is on, the
    /// Flour sack is on the board and the next cottage takes 15 minutes. 2 points: level 1, and every town below stays
    /// under the 6 points of level 2, so no level card (Task 4) changes what these tests see.
    private func gameWithFirstCottage() -> GameState {
        var g = GameState.newGame()
        addBlueprint(.cottage, at: Coord(1, 6), partsIn: 4, to: &g)
        return g
    }

    /// Adds a finished Town Hall at (0, 0), so its gift is ready. Returns its id.
    @discardableResult
    private func addFinishedHall(to g: inout GameState) -> Int {
        let id = g.town.nextBuildingID
        var hall = Building(id: id, kind: .townhall, origin: Coord(0, 0))
        hall.parts = parts(.townhall)
        hall.isFinished = true
        hall.earningSince = clock.now
        g.town.buildings.append(hall)
        g.town.nextBuildingID += 1
        return id
    }

    /// Where the generator of `chain` stands on the model's board.
    private func cell(of chain: ChainID, in model: GameModel) throws -> Coord {
        try XCTUnwrap(Board.allCoords.first { model.state.board[$0] == .generator(Generator(chain: chain)) })
    }

    // MARK: Coins

    func testCollectingACottageLogsTheCoinsFromThatBuildingAndKeepsTheFlash() throws {
        let model = try makeModel(gameWithFirstCottage())
        let waiting = model.amountWaiting(in: 1)
        XCTAssertGreaterThan(waiting, 0)
        XCTAssertTrue(model.collect(1))
        XCTAssertEqual(model.feels.map(\.event), [.coinsCollected(amount: waiting, source: .building(id: 1))])
        XCTAssertEqual(model.collectFlash?.buildingID, 1)
        XCTAssertEqual(model.collectFlash?.amount, waiting)
    }

    func testTheTownHallGiftLogsItsCoinsAndRaisesThemOverTheHall() throws {
        var g = gameWithFirstCottage()
        let hall = addFinishedHall(to: &g)
        let model = try makeModel(g)
        model.collectGift()
        XCTAssertEqual(
            model.feels.map(\.event),
            [.coinsCollected(amount: Economy.giftCoins, source: .gift(buildingID: hall))]
        )
        XCTAssertEqual(model.collectFlash?.buildingID, hall)
        XCTAssertEqual(model.collectFlash?.amount, 25)
        XCTAssertEqual(model.notice?.text, "Gift: 25 coins and a bread basket.", "the banner is as before")
    }

    func testAGiftRefusedByAFullBoardLogsNothing() throws {
        var g = gameWithFirstCottage()
        addFinishedHall(to: &g)
        for c in Board.allCoords where g.board[c] == nil {
            g.board[c] = .item(twig)
        }
        let model = try makeModel(g)
        model.collectGift()
        XCTAssertEqual(model.notice?.kind, .boardFull)
        XCTAssertEqual(model.feels, [])
        XCTAssertNil(model.collectFlash)
    }

    // MARK: Buildings finished

    func testACatchUpLogsEachFinishedBuildingInTheOrderTheyFinished() throws {
        var g = gameWithFirstCottage()
        let cottage = addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        g.ownedBlueprints = [.warehouse]
        let warehouse = addBlueprint(.warehouse, at: Coord(0, 0), partsIn: 7, to: &g)
        let model = try makeModel(g)
        XCTAssertEqual(model.feels, [], "nothing was due when the game opened")
        clock.now = clock.now.addingTimeInterval(86_400)
        model.catchUp()
        XCTAssertEqual(model.feels.map(\.event), [.buildingFinished(id: cottage), .buildingFinished(id: warehouse)])
        XCTAssertEqual(model.notice?.text, "Cottage and Warehouse finished! Storage holds 16.", "the banner is as before")
    }

    func testACatchUpThatFindsNothingLogsNothing() throws {
        var g = gameWithFirstCottage()
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        let model = try makeModel(g)
        clock.now = clock.now.addingTimeInterval(600)
        model.catchUp()
        XCTAssertEqual(model.feels, [], "ten minutes in, the 15 minute build is not due")
    }

    func testTheFirstCottageLogsItsFinishThenTheFlourSackThenEnergyStarting() throws {
        var g = GameState.newGame()
        let id = addBlueprint(.cottage, at: Coord(1, 6), partsIn: 3, to: &g)
        let model = try makeModel(g)
        model.tapStorage(0)
        model.tapTownTile(Coord(1, 6))
        let sack = try cell(of: .bakery, in: model)
        XCTAssertEqual(
            model.feels.map(\.event),
            [.buildingFinished(id: id), .generatorLanded(chain: .bakery, at: sack), .energyStarted]
        )
    }

    func testOpeningASaveWhoseBuildEndedWhileClosedLogsTheFinish() throws {
        var g = gameWithFirstCottage()
        let id = addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        clock.now = clock.now.addingTimeInterval(3_600)
        let model = try makeModel(g)
        XCTAssertEqual(model.feels.map(\.event), [.buildingFinished(id: id)], "RootView reads it on its first frame")
    }

    // MARK: Under a cover (decision D3)

    func testCatchUpFeelsWaitUnderACoverAndAreLoggedOnceWhenItCloses() throws {
        var g = gameWithFirstCottage()
        let id = addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        let model = try makeModel(g)
        model.setCovered(true)
        clock.now = clock.now.addingTimeInterval(901)
        model.catchUp()
        XCTAssertEqual(model.feels, [], "nothing plays under the cover")
        XCTAssertEqual(model.state.town.building(id: id)?.isFinished, true, "the game moved on all the same")
        model.setCovered(false)
        XCTAssertEqual(model.feels.map(\.event), [.buildingFinished(id: id)])
        XCTAssertEqual(model.notice?.text, "Cottage finished!", "together with its banner")
        model.setCovered(true)
        model.setCovered(false)
        XCTAssertEqual(model.feels.map(\.event), [.buildingFinished(id: id)], "logged once")
    }

    func testAnActionUnderACoverLogsItsOwnFeelAtOnceAndHoldsWhatItsCatchUpFound() throws {
        var g = gameWithFirstCottage()
        let id = addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        let model = try makeModel(g)
        model.setCovered(true)
        clock.now = clock.now.addingTimeInterval(901)
        XCTAssertTrue(model.collect(1))
        let coins = try XCTUnwrap(model.collectFlash?.amount)
        XCTAssertEqual(model.feels.map(\.event), [.coinsCollected(amount: coins, source: .building(id: 1))])
        model.setCovered(false)
        XCTAssertEqual(
            model.feels.map(\.event),
            [.coinsCollected(amount: coins, source: .building(id: 1)), .buildingFinished(id: id)]
        )
        XCTAssertEqual(model.notice?.text, "Cottage finished!")
    }

    func testIsScreenCoveredFollowsTheCover() throws {
        let model = try makeModel(gameWithFirstCottage())
        XCTAssertFalse(model.isScreenCovered)
        model.setCovered(true)
        XCTAssertTrue(model.isScreenCovered)
        model.setCovered(false)
        XCTAssertFalse(model.isScreenCovered)
    }

    func testANewGameDropsFeelsHeldUnderACover() throws {
        var g = gameWithFirstCottage()
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        let model = try makeModel(g)
        model.setCovered(true)
        clock.now = clock.now.addingTimeInterval(901)
        model.catchUp()
        model.newGame()
        model.setCovered(false)
        XCTAssertEqual(model.feels, [], "the old town's finish does not play in the new game")
        XCTAssertNil(model.notice)
    }
}
```

The new tests use the class's own helpers from Task 2 (`makeModel`, `clock`, `twig`) and add town helpers modeled on GameModelBuildTests. `collect(1)` returns `true` here because the first cottage at (1, 6) touches the starting road and holds its starting coins.

- [ ] **Step 2: Run the tests and see them fail**

Run:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/GameModelFeelTests 2>&1 | tail -30
```
Expected: the test target does not build. The tail lists `Value of type 'GameModel' has no member 'isScreenCovered'` (three times), then `Testing cancelled because the build failed.` and `** TEST FAILED **`.

- [ ] **Step 3: Add the held feels and the observed cover**

In `App/Model/GameModel.swift`, replace (lines 76 to 78):

```swift
    /// The notice showing when the cover opened, so closing can tell a banner an action showed under the cover from an
    /// older one.
    @ObservationIgnored private var noticeIDAtCover: Int?
```

with:

```swift
    /// The notice showing when the cover opened, so closing can tell a banner an action showed under the cover from an
    /// older one.
    @ObservationIgnored private var noticeIDAtCover: Int?
    /// Feel events that town news brought while the screen was covered, logged when the cover closes together with
    /// `heldNews` (phase 5 decision D3), so a finish never plays its sound and haptic unseen under a sheet.
    @ObservationIgnored private var heldFeels: [FeelEvent] = []
    /// True while something covers the screen: an observed copy of `isCovered`, which the idle nudge reads (phase 5
    /// decision D11). Written only when it changes, so views are not woken for nothing.
    private(set) var isScreenCovered = false
```

In `App/Model/GameModel.swift`, replace (lines 192 to 195, the end of `newGame()` as Task 2 left it):

```swift
        feels = []
        unseenSentCount = 0
        save()
    }
```

with:

```swift
        feels = []
        heldFeels = []
        unseenSentCount = 0
        save()
    }
```

- [ ] **Step 4: Hold catch-up feels under a cover and log them when it closes**

In `App/Model/GameModel.swift`, replace (lines 205 to 214, the top of `updateCover`):

```swift
    /// Works out `isCovered` from the views, the notes card and the system prompt, and tells the news that waited when
    /// nothing covers the screen any more.
    private func updateCover() {
        let covered = viewCovered || isAskingAboutNotes || awaitingSystemAnswer
        if covered, !isCovered {
            noticeIDAtCover = notice?.id
        }
        isCovered = covered
        guard !covered, let text = heldNews else { return }
        heldNews = nil
```

with:

```swift
    /// Works out `isCovered` (and its observed copy `isScreenCovered`) from the views, the notes card and the system
    /// prompt. When nothing covers the screen any more, the feel events that waited are logged and the news that waited
    /// is told, so the sound, the haptic and the banner come together (phase 5 decision D3).
    private func updateCover() {
        let covered = viewCovered || isAskingAboutNotes || awaitingSystemAnswer
        if covered, !isCovered {
            noticeIDAtCover = notice?.id
        }
        isCovered = covered
        if isScreenCovered != covered {
            isScreenCovered = covered
        }
        guard !covered else { return }
        let feelsThatWaited = heldFeels
        heldFeels = []
        emit(feelsThatWaited)
        guard let text = heldNews else { return }
        heldNews = nil
```

The rest of `updateCover` (the `if let shown = notice ...` block that tells the held banner) stays as it is. The feel events go into the log before the banner is shown, so RootView's sound, haptic and announcement come in the same update.

In `App/Model/GameModel.swift`, replace (lines 871 to 882, `emit(_:)` from Task 2):

```swift
    /// Adds `events` to the feel log at once, in order, each with the next id, and drops the oldest past `feelLogSize`.
    /// The log is written once per call, so one action makes one change for the views to see. An action's own results
    /// come here directly.
    private func emit(_ events: [FeelEvent]) {
        guard !events.isEmpty else { return }
        var log = feels
        for event in events {
            feelCount += 1
            log.append(Feel(id: feelCount, event: event))
        }
        feels = Array(log.suffix(Self.feelLogSize))
    }
```

with:

```swift
    /// Adds `events` to the feel log at once, in order, each with the next id, and drops the oldest past `feelLogSize`.
    /// The log is written once per call, so one action makes one change for the views to see. An action's own results
    /// come here directly.
    private func emit(_ events: [FeelEvent]) {
        guard !events.isEmpty else { return }
        var log = feels
        for event in events {
            feelCount += 1
            log.append(Feel(id: feelCount, event: event))
        }
        feels = Array(log.suffix(Self.feelLogSize))
    }

    /// Logs the feel events that town news brought (a catch-up, the first cottage's instant finish, a Park bed's Charm):
    /// at once, or, while something covers the screen, held in `heldFeels` until `updateCover` logs them with the held
    /// banner (phase 5 decision D3). An action's own results (coins collected, a merge) go straight to `emit(_:)`.
    private func emit(caughtUp events: [FeelEvent]) {
        if isCovered {
            heldFeels += events
        } else {
            emit(events)
        }
    }
```

- [ ] **Step 5: Turn town news into feel events at all three news paths**

In `App/Feel/FeelEvent.swift`, replace (lines 37 to 38):

```swift
    /// A generator that waited for a free cell landed in `at`.
    case generatorLanded(chain: ChainID, at: Coord)
```

with:

```swift
    /// A generator of `chain` landed in cell `at`: one that waited for a free cell, or a milestone's new generator (the
    /// Flour sack, the Flower basket) that found one at once.
    case generatorLanded(chain: ChainID, at: Coord)
```

In `App/Model/GameModel.swift`, replace (lines 308 to 310, `newsText`):

```swift
    private func newsText(_ news: TownNews) -> String? {
        joinedOptional(finishedText(news.finished), milestoneText(news.milestones))
    }
```

with:

```swift
    private func newsText(_ news: TownNews) -> String? {
        joinedOptional(finishedText(news.finished), milestoneText(news.milestones))
    }

    /// The feel events for what town news found (phase 5 spec section 4.1): each finished building in the order it
    /// finished, then the milestones' events.
    private func feelEvents(_ news: TownNews) -> [FeelEvent] {
        news.finished.map { FeelEvent.buildingFinished(id: $0) } + feelEvents(news.milestones)
    }

    /// The feel events for milestones just reached, in banner order: each new generator that found a cell, then energy
    /// turning on. A level is not a feel event (phase 5 decisions D4 and D5).
    private func feelEvents(_ news: MilestoneNews) -> [FeelEvent] {
        Self.landedFeels(news.landed)
            + (news.energyStarted ? [FeelEvent.energyStarted] : [])
    }
```

In `App/Model/GameModel.swift`, replace (lines 540 to 549, `catchUp(at:)`):

```swift
    /// Brings the town up to `now` and saves when anything changed. Returns what to tell the player, nil when nothing
    /// happened; the caller shows it or holds it.
    private func catchUp(at now: Date) -> String? {
        let before = state
        let news = state.catchUp(now: now)
        if state != before {
            save()
        }
        return newsText(news)
    }
```

with:

```swift
    /// Brings the town up to `now` and saves when anything changed. What it found goes into the feel log, or waits while
    /// the screen is covered (`emit(caughtUp:)`). Returns what to tell the player, nil when nothing happened; the caller
    /// shows it or holds it.
    private func catchUp(at now: Date) -> String? {
        let before = state
        let news = state.catchUp(now: now)
        if state != before {
            save()
        }
        emit(caughtUp: feelEvents(news))
        return newsText(news)
    }
```

`catchUp(at:)` feeds both `catchUp()` and `caughtUpNow()`, and the launch catch-up in `init`, so every catch-up logs its finishes once. `plannedNotes()` catches up copies of `GameState` directly and never calls it, so planning notes logs nothing.

In `App/Model/GameModel.swift`, replace (lines 777 to 779, `putProducer`):

```swift
        case .decorPlaced(_, let news):
            save()
            if let text = milestoneText(news) { show(.townNews, text) }
```

with:

```swift
        case .decorPlaced(_, let news):
            save()
            emit(caughtUp: feelEvents(news))
            if let text = milestoneText(news) { show(.townNews, text) }
```

In `App/Model/GameModel.swift`, replace (lines 796 to 797, `putPart`):

```swift
                // The town's first cottage takes no time, so it is finished already.
                if let text = newsText(found) { show(.townNews, text) }
```

with:

```swift
                // The town's first cottage takes no time, so it is finished already.
                emit(caughtUp: feelEvents(found))
                if let text = newsText(found) { show(.townNews, text) }
```

- [ ] **Step 6: Log collected coins, and raise the gift's coins over the Town Hall**

In `App/Model/GameModel.swift`, replace (lines 32 to 33):

```swift
    /// The coins just collected, for the rising number over the cottage.
    private(set) var collectFlash: CollectFlash? = nil
```

with:

```swift
    /// The coins just collected, for the rising number over the cottage, or over the Town Hall for its daily gift.
    private(set) var collectFlash: CollectFlash? = nil
```

In `App/Model/GameModel.swift`, replace (lines 730 to 733, `collect(_:now:)`):

```swift
        case .collected(let amount):
            flashCount += 1
            collectFlash = CollectFlash(id: flashCount, buildingID: id, amount: amount)
            save()
```

with:

```swift
        case .collected(let amount):
            flashCount += 1
            collectFlash = CollectFlash(id: flashCount, buildingID: id, amount: amount)
            emit([.coinsCollected(amount: amount, source: .building(id: id))])
            save()
```

In `App/Model/GameModel.swift`, replace (lines 841 to 844, `collectGift(now:)`):

```swift
        case .collected:
            show(.townNews, "Gift: \(Economy.giftCoins) coins and a bread basket.")
            save()
            return true
```

with:

```swift
        case .collected:
            // The gift's coins rise over the Town Hall and go into the log like a cottage's (phase 5 spec section 4.1). A
            // gift is ready only with a finished Town Hall, so the id is always found.
            let hallID = state.town.buildings.first { $0.kind == .townhall && $0.isFinished }?.id
            if let hallID {
                flashCount += 1
                collectFlash = CollectFlash(id: flashCount, buildingID: hallID, amount: Economy.giftCoins)
            }
            emit([.coinsCollected(amount: Economy.giftCoins, source: .gift(buildingID: hallID))])
            show(.townNews, "Gift: \(Economy.giftCoins) coins and a bread basket.")
            save()
            return true
```

`CollectFlash.buildingID` is a plain `Int`, so the flash is set only when the hall is found (always, since the core gives a gift only with a finished Town Hall), while `CoinSource.gift(buildingID:)` keeps its optional as the contract has it. Bread baskets from an oven and a gift refused by a full board log nothing, as GameModelBakeryTests line 102 (`collectFlash` stays nil for baskets) expects. TownGridView already draws `RisingCoins` over any building whose id matches the flash, so the "+25" rises over the Town Hall with no view change.

- [ ] **Step 7: Run the new tests and see them pass**

Run:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/GameModelFeelTests 2>&1 | tail -30
```
Expected: `Executed 33 tests, with 0 failures (0 unexpected)` (22 from Task 2 and 11 new) and `** TEST SUCCEEDED **`.

- [ ] **Step 8: Run every app test**

Run:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test 2>&1 | tail -30
```
Expected: `Executed 312 tests, with 0 failures (0 unexpected)` (301 after Task 2, plus 11) and `** TEST SUCCEEDED **`. No existing test changes: every banner text is the same, `collectFlash` still has amount 20 after a cottage collect (GameModelTownTests line 117) and stays set after a collect (GameModelBuildTests lines 299 and 315), and the gift's banner is unchanged (GameModelGardenTests).

- [ ] **Step 9: Commit**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Feel/FeelEvent.swift App/Model/GameModel.swift AppTests/GameModelFeelTests.swift && git commit -m "App: town feel events (coins, finishes, arrivals, energy) held under a cover" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```
Expected: one commit with 3 files changed; `git status --short` shows nothing afterwards.

### Task 4: Level moment as a cover

**Files:**
- Create: `App/Feel/LevelMoment.swift`
- Modify: `App/Model/GameModel.swift` (after Task 3: lines 28 to 29 `isAskingAboutNotes`; 66 to 69 the `isCovered` doc comment; 198 to 202 end of `newGame`; 212 to 216 top of `updateCover`; 309 to 317 `milestoneText`; 335 to 338 `feelEvents(_: MilestoneNews)`; 557 to 558 the `catchUp()` doc comment; 574 to 579 end of `catchUp(at:)`; 808 to 811 `putProducer` `.decorPlaced`; 828 to 830 `putPart` first cottage; 905 to 910 `show`)
- Modify: `AppTests/GameModelBakeryTests.swift` (lines 422 to 428), `AppTests/GameModelEnergyTests.swift` (lines 139 to 141), `AppTests/GameModelBuildTests.swift` (lines 208 to 209, 220 to 221, 363 to 367, 449 to 451, 541 to 545, 569 to 570), `AppTests/GameModelGardenTests.swift` (lines 112 to 113, 172 to 174): the 10 assertions of decision D4
- Modify: `AppTests/GameModelNotesTests.swift` (insert before line 257, `testTheCardAsksInTheSpecsWords`)
- Test: `AppTests/GameModelLevelMomentTests.swift` (new)

What this task adds: the New town level card as stored state (`levelMoment`) that covers the screen (decision D4), so the "Town level N!" banner and the feel events found with it wait until `closeLevelMoment()` (spec section 5.2 order: the level moment, then the banners). All three news paths make the card through one `recordLevels(_:)`, called before anything is logged or told: the catch-up (`catchUp(at:)`, which serves `catchUp()`, `caughtUpNow()` and the launch), the first cottage's instant finish (`putPart`) and a Park bed's Charm (`putProducer`). The last two now tell their banner through `tell(_:_:)`, which holds it while covered. A level found under another cover waits in `heldLevel` and becomes the card when that cover closes. Closing a card that refilled energy bumps `energyPulse` (decision D5). Spec section 2.1 item 5 says this changes 10 existing app tests; Step 10 shows each one.

- [ ] **Step 1: Write the failing tests**

Create `AppTests/GameModelLevelMomentTests.swift`:

```swift
import MergevaleCore
import XCTest
@testable import Mergevale

/// The New town level card (phase 5 spec section 4.1, decisions D4 and D5): which levels make a card, its lines, how it
/// covers the screen so the banner and the feel events found with it wait until it closes, how it waits behind a sheet,
/// and the energy pulse when a card that refilled energy closes.
@MainActor
final class GameModelLevelMomentTests: XCTestCase {
    private var folder: URL!
    private final class Clock {
        var now = Date(timeIntervalSince1970: 3_000_000)
    }
    private let clock = Clock()
    private let parkBed = Item(chain: .garden, tier: 6)
    private let roof = Item(chain: .roofing, tier: 6)
    /// The level 2 card's lines when energy was already on and the Warehouse is not owned yet.
    private let level2Lines = [
        "Energy refilled.", "The Warehouse blueprint is free to build.", "The Flower basket has arrived.",
    ]

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: folder)
    }

    // MARK: Helpers

    private var saveURL: URL { folder.appendingPathComponent("save.json") }

    private func makeModel(_ state: GameState) throws -> GameModel {
        try JSONEncoder().encode(state).write(to: saveURL)
        let clock = self.clock
        return GameModel(saveURL: saveURL, clock: { clock.now })
    }

    private func parts(_ kind: BuildingKind) -> [Item] {
        Catalog.building(kind).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
    }

    private func finished(_ kind: BuildingKind, id: Int, at origin: Coord) -> Building {
        var b = Building(id: id, kind: kind, origin: origin)
        b.parts = parts(kind)
        b.isFinished = true
        b.earningSince = clock.now
        return b
    }

    /// A new game with `cottages` finished cottages along the top rows (ids from 1), its milestones handed out, so a model
    /// made from it opens with no banner and no card; then `storage` goes into storage. Each cottage is 2 points: level 2
    /// from 3 cottages, level 3 from 8.
    private func town(cottages: Int, storage: [Item] = []) -> GameState {
        var g = GameState.newGame()
        for i in 0..<cottages {
            g.town.buildings.append(finished(.cottage, id: i + 1, at: Coord((i % 4) * 2, (i / 4) * 2)))
        }
        g.town.nextBuildingID = cottages + 1
        g.catchUp(now: clock.now)
        g.storage = storage
        return g
    }

    /// Puts a blueprint of `kind` at `origin` and fills it with `partsIn` parts through the core, at the clock's time. The
    /// parts not put in stay in storage, so the model can put them in. Returns the blueprint's id.
    @discardableResult
    private func addBlueprint(_ kind: BuildingKind, at origin: Coord, partsIn: Int, to g: inout GameState) -> Int {
        g.storage = parts(kind)
        guard case .placed(let id) = g.placeBlueprint(kind, at: origin) else {
            XCTFail("the blueprint did not fit")
            return 0
        }
        for _ in 0..<partsIn { _ = g.addPart(fromStorage: 0, now: clock.now) }
        return id
    }

    /// A model of a level 1 town with 2 finished cottages and energy on, whose third cottage (returned as `id`) is being
    /// built and ends 15 minutes after the clock's time: the catch-up after that reaches level 2. `storage` goes into
    /// storage.
    private func modelWithThirdCottageBuilding(storage: [Item] = []) throws -> (model: GameModel, id: Int) {
        var g = town(cottages: 2)
        let id = addBlueprint(.cottage, at: Coord(4, 0), partsIn: 4, to: &g)
        g.storage = storage
        return (try makeModel(g), id)
    }

    /// Where the generator of `chain` stands on the model's board.
    private func cell(of chain: ChainID, in model: GameModel) throws -> Coord {
        try XCTUnwrap(Board.allCoords.first { model.state.board[$0] == .generator(Generator(chain: chain)) })
    }

    /// Puts the stored Park bed at `index` on grass tile `c`, as a player does: pick it, then tap the tile.
    private func placeParkBed(_ index: Int, at c: Coord, in model: GameModel) {
        model.tapStorage(index)
        model.tapTownTile(c)
    }

    // MARK: A level reached by a catch-up

    func testACatchUpThatReachesALevelShowsTheCardAndHoldsTheBannerAndFeelsUntilItCloses() throws {
        let (model, id) = try modelWithThirdCottageBuilding()
        XCTAssertNil(model.levelMoment)
        clock.now = clock.now.addingTimeInterval(901)
        model.catchUp()
        let moment = try XCTUnwrap(model.levelMoment)
        XCTAssertEqual(moment.level, 2)
        XCTAssertEqual(moment.lines, level2Lines)
        XCTAssertTrue(moment.energyRefilled)
        XCTAssertTrue(model.isScreenCovered, "the card covers the screen")
        XCTAssertNil(model.notice, "the banner waits behind the card")
        XCTAssertEqual(model.feels, [], "so do the finish's sound and haptic")
        model.closeLevelMoment()
        XCTAssertNil(model.levelMoment)
        XCTAssertFalse(model.isScreenCovered)
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(
            model.notice?.text,
            "Cottage finished! Town level 2! Energy refilled. The Warehouse blueprint is free to build. The Flower basket has arrived."
        )
        let basket = try cell(of: .garden, in: model)
        XCTAssertEqual(model.feels.map(\.event), [.buildingFinished(id: id), .generatorLanded(chain: .garden, at: basket)])
    }

    func testClosingACardThatRefilledEnergyPulsesTheEnergyCountOnce() throws {
        let (model, _) = try modelWithThirdCottageBuilding()
        clock.now = clock.now.addingTimeInterval(901)
        model.catchUp()
        XCTAssertEqual(model.energyPulse, 0, "no pulse under the card")
        model.closeLevelMoment()
        XCTAssertEqual(model.energyPulse, 1)
        model.closeLevelMoment()
        XCTAssertEqual(model.energyPulse, 1, "closing again with no card does nothing")
    }

    func testTwoLevelsInOneCatchUpMakeOneCardForTheHighestWithEveryLine() throws {
        // 8 cottages are 16 points, but the save has handed out only level 1: the launch catch-up crosses levels 2 and 3.
        var g = town(cottages: 1)
        for i in 1..<8 {
            g.town.buildings.append(finished(.cottage, id: i + 1, at: Coord((i % 4) * 2, (i / 4) * 2)))
        }
        g.town.nextBuildingID = 9
        let model = try makeModel(g)
        let moment = try XCTUnwrap(model.levelMoment, "the card is ready before any view exists")
        XCTAssertEqual(moment.level, 3)
        XCTAssertEqual(moment.lines, [
            "Energy refilled.", "The Warehouse blueprint is free to build.", "The Town Hall blueprint is free to build.",
            "The Flower basket has arrived.",
        ])
        XCTAssertNil(model.notice)
        model.closeLevelMoment()
        XCTAssertNil(model.levelMoment, "one card, not two")
        XCTAssertEqual(
            model.notice?.text,
            "Town level 2! Town level 3! Energy refilled. The Warehouse blueprint is free to build. The Town Hall blueprint is free to build. The Flower basket has arrived."
        )
    }

    func testAnActionsOwnFeelIsLoggedAtOnceWhileWhatItsCatchUpFoundWaitsBehindTheCard() throws {
        // The first cottage sits by the road at (1, 6) with coins waiting; the second and third finish unseen.
        var g = GameState.newGame()
        addBlueprint(.cottage, at: Coord(1, 6), partsIn: 4, to: &g)
        let second = addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        let third = addBlueprint(.cottage, at: Coord(4, 0), partsIn: 4, to: &g)
        let model = try makeModel(g)
        clock.now = clock.now.addingTimeInterval(86_400)
        XCTAssertTrue(model.collect(1))
        let coins = try XCTUnwrap(model.collectFlash?.amount)
        XCTAssertEqual(model.levelMoment?.level, 2)
        XCTAssertEqual(model.feels.map(\.event), [.coinsCollected(amount: coins, source: .building(id: 1))])
        XCTAssertNil(model.notice)
        model.closeLevelMoment()
        let basket = try cell(of: .garden, in: model)
        XCTAssertEqual(model.feels.map(\.event), [
            .coinsCollected(amount: coins, source: .building(id: 1)),
            .buildingFinished(id: second),
            .buildingFinished(id: third),
            .generatorLanded(chain: .garden, at: basket),
        ])
        XCTAssertEqual(
            model.notice?.text,
            "2 buildings finished! Town level 2! Energy refilled. The Warehouse blueprint is free to build. The Flower basket has arrived."
        )
    }

    // MARK: The two news paths that do not catch up

    func testAParkBedThatReachesALevelShowsTheCardBeforeItsBanner() throws {
        let model = try makeModel(town(cottages: 6, storage: [parkBed]))  // 12 points: level 2
        placeParkBed(0, at: Coord(7, 9), in: model)
        XCTAssertEqual(model.state.town.building(at: Coord(7, 9))?.kind, .parkbed)
        let moment = try XCTUnwrap(model.levelMoment)
        XCTAssertEqual(moment.level, 3)
        XCTAssertEqual(moment.lines, ["Energy refilled.", "The Town Hall blueprint is free to build."])
        XCTAssertNil(model.notice, "the banner waits behind the card")
        model.closeLevelMoment()
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(model.notice?.text, "Town level 3! Energy refilled. The Town Hall blueprint is free to build.")
        XCTAssertEqual(model.feels, [], "a level alone logs no feel event")
    }

    func testAParkBedLevelAfterAFinishTheTapFoundKeepsTheFinishInTheBannerAfterTheCard() throws {
        // 5 cottages (10 points, level 2) and a sixth that ends unseen: the tap's catch-up finishes it (12 points, still
        // level 2) and shows its banner, then the Park bed reaches level 3 and the card covers that banner.
        var g = town(cottages: 5)
        let sixth = addBlueprint(.cottage, at: Coord(2, 2), partsIn: 4, to: &g)
        g.storage = [parkBed]
        let model = try makeModel(g)
        clock.now = clock.now.addingTimeInterval(901)
        placeParkBed(0, at: Coord(7, 9), in: model)
        XCTAssertEqual(model.levelMoment?.level, 3)
        XCTAssertEqual(model.notice?.text, "Cottage finished!", "shown before the card opened")
        XCTAssertEqual(model.feels.map(\.event), [.buildingFinished(id: sixth)], "the finish came before the card")
        model.closeLevelMoment()
        XCTAssertEqual(
            model.notice?.text,
            "Cottage finished! Town level 3! Energy refilled. The Town Hall blueprint is free to build.",
            "the banner reads as it did before the card existed"
        )
    }

    func testTheFirstCottageThatReachesALevelShowsTheCardBeforeItsBanner() throws {
        // A Park bed's 5 Charm with no cottage is level 1. The first cottage takes no time, so its last part finishes it
        // at once: 7 points, level 2, and energy turns on (it is not refilled).
        var g = GameState.newGame()
        g.storage = [parkBed]
        guard case .decorPlaced = g.placeProducer(fromStorage: 0, at: Coord(7, 9), now: clock.now) else {
            return XCTFail("the Park bed did not fit")
        }
        let id = addBlueprint(.cottage, at: Coord(1, 6), partsIn: 3, to: &g)
        XCTAssertEqual(g.storage, [roof])
        let model = try makeModel(g)
        XCTAssertNil(model.levelMoment)
        model.tapStorage(0)
        model.tapTownTile(Coord(1, 6))
        let moment = try XCTUnwrap(model.levelMoment)
        XCTAssertEqual(moment.level, 2)
        XCTAssertEqual(moment.lines, [
            "The Warehouse blueprint is free to build.", "The Flour sack has arrived.", "The Flower basket has arrived.",
            EnergyText.started,
        ])
        XCTAssertFalse(moment.energyRefilled)
        XCTAssertNil(model.notice)
        XCTAssertEqual(model.feels, [])
        model.closeLevelMoment()
        XCTAssertEqual(model.energyPulse, 0, "energy turned on, it was not refilled, so nothing pulses")
        XCTAssertEqual(
            model.notice?.text,
            "Cottage finished! Town level 2! The Warehouse blueprint is free to build. The Flour sack has arrived. The Flower basket has arrived. Energy is on: each tap uses 1, and 1 comes back every 2 min."
        )
        let sack = try cell(of: .bakery, in: model)
        let basket = try cell(of: .garden, in: model)
        XCTAssertEqual(model.feels.map(\.event), [
            .buildingFinished(id: id),
            .generatorLanded(chain: .bakery, at: sack),
            .generatorLanded(chain: .garden, at: basket),
            .energyStarted,
        ])
    }

    // MARK: Behind another cover

    func testALevelReachedWhileTheShopIsOpenShowsItsCardWhenTheShopCloses() throws {
        let (model, id) = try modelWithThirdCottageBuilding()
        model.setCovered(true)
        clock.now = clock.now.addingTimeInterval(901)
        model.catchUp()
        XCTAssertNil(model.levelMoment, "a card would show behind the sheet")
        XCTAssertNil(model.notice)
        model.setCovered(false)
        XCTAssertEqual(model.levelMoment?.level, 2, "the card comes first")
        XCTAssertEqual(model.levelMoment?.lines, level2Lines)
        XCTAssertTrue(model.isScreenCovered)
        XCTAssertNil(model.notice, "then the banner")
        XCTAssertEqual(model.feels, [])
        model.closeLevelMoment()
        XCTAssertEqual(
            model.notice?.text,
            "Cottage finished! Town level 2! Energy refilled. The Warehouse blueprint is free to build. The Flower basket has arrived."
        )
        XCTAssertEqual(model.feels.first?.event, .buildingFinished(id: id))
        XCTAssertEqual(model.energyPulse, 1)
    }

    func testTwoLevelsReachedUnderOneCoverMakeOneCardForTheHighest() throws {
        // Level 2 from the third cottage, then two Park beds: 6 + 10 = 16 points, level 3. All while the Shop is open.
        let (model, _) = try modelWithThirdCottageBuilding(storage: [parkBed, parkBed])
        model.setCovered(true)
        clock.now = clock.now.addingTimeInterval(901)
        model.catchUp()
        placeParkBed(0, at: Coord(7, 9), in: model)
        placeParkBed(0, at: Coord(6, 9), in: model)
        XCTAssertEqual(model.state.townLevel.level, 3)
        XCTAssertNil(model.levelMoment)
        model.setCovered(false)
        let moment = try XCTUnwrap(model.levelMoment)
        XCTAssertEqual(moment.level, 3)
        XCTAssertEqual(moment.lines, level2Lines + ["The Town Hall blueprint is free to build."], "each line once")
        XCTAssertTrue(moment.energyRefilled)
        XCTAssertNil(model.notice)
        model.closeLevelMoment()
        XCTAssertNil(model.levelMoment, "one card, not two")
        XCTAssertEqual(
            model.notice?.text,
            "Cottage finished! Town level 2! Energy refilled. The Warehouse blueprint is free to build. The Flower basket has arrived. Town level 3! Energy refilled. The Town Hall blueprint is free to build."
        )
        XCTAssertEqual(model.energyPulse, 1)
    }

    func testALevelReachedWhileACardShowsGetsItsOwnCardAfterIt() throws {
        let (model, _) = try modelWithThirdCottageBuilding(storage: [parkBed, parkBed])
        clock.now = clock.now.addingTimeInterval(901)
        model.catchUp()
        let first = try XCTUnwrap(model.levelMoment)
        XCTAssertEqual(first.level, 2)
        placeParkBed(0, at: Coord(7, 9), in: model)
        placeParkBed(0, at: Coord(6, 9), in: model)
        XCTAssertEqual(model.levelMoment, first, "the card showing does not change under the player")
        model.closeLevelMoment()
        let second = try XCTUnwrap(model.levelMoment)
        XCTAssertEqual(second.level, 3)
        XCTAssertEqual(second.lines, ["Energy refilled.", "The Town Hall blueprint is free to build."])
        XCTAssertNotEqual(second.id, first.id)
        XCTAssertNil(model.notice, "the banner still waits")
        XCTAssertEqual(model.energyPulse, 1)
        model.closeLevelMoment()
        XCTAssertEqual(
            model.notice?.text,
            "Cottage finished! Town level 2! Energy refilled. The Warehouse blueprint is free to build. The Flower basket has arrived. Town level 3! Energy refilled. The Town Hall blueprint is free to build."
        )
        XCTAssertEqual(model.energyPulse, 2)
        XCTAssertFalse(model.isScreenCovered)
    }

    // MARK: A new game

    func testANewGameDropsTheCardAndUncoversTheScreen() throws {
        let (model, _) = try modelWithThirdCottageBuilding()
        clock.now = clock.now.addingTimeInterval(901)
        model.catchUp()
        XCTAssertNotNil(model.levelMoment)
        model.newGame()
        XCTAssertNil(model.levelMoment)
        XCTAssertFalse(model.isScreenCovered)
        XCTAssertNil(model.notice, "the old town's news is not told")
        XCTAssertEqual(model.feels, [])
        model.closeLevelMoment()
        XCTAssertEqual(model.energyPulse, 0, "closing with no card does nothing")
        model.tapCell(Coord(2, 4))
        model.tapCell(Coord(4, 4))
        XCTAssertEqual(model.notice?.text, "New piece: Plank!", "banners show at once again")
    }

    func testANewGameDropsALevelThatWaitedBehindASheet() throws {
        let (model, _) = try modelWithThirdCottageBuilding()
        model.setCovered(true)
        clock.now = clock.now.addingTimeInterval(901)
        model.catchUp()
        model.newGame()
        model.setCovered(false)
        XCTAssertNil(model.levelMoment, "the old town's level does not show in the new game")
        XCTAssertNil(model.notice)
        XCTAssertFalse(model.isScreenCovered)
    }
}
```

In `AppTests/GameModelNotesTests.swift`, replace (line 257):

```swift
    func testTheCardAsksInTheSpecsWords() {
```

with:

```swift
    func testALevelReachedUnderTheNotesCardShowsItsLevelCardAfterTheAnswer() throws {
        // The second cottage is being built when the third's last part goes in, so the third waits for a builder, which
        // opens the notes card. A day later both have finished: 3 cottages, level 2, found while the card still asks.
        var g = gameWithFirstCottage()
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        addBlueprint(.cottage, at: Coord(4, 0), partsIn: 3, to: &g)
        let model = try makeModel(g)
        model.tapStorage(0)
        model.tapTownTile(Coord(4, 0))
        XCTAssertTrue(model.isAskingAboutNotes)
        clock.now = clock.now.addingTimeInterval(86_400)
        model.catchUp()
        XCTAssertNil(model.levelMoment, "the level card does not open over the notes card")
        model.answerNotesAsk(yes: false)
        XCTAssertEqual(model.levelMoment?.level, 2, "it opens when the notes card closes")
        XCTAssertEqual(model.notice?.text, "All parts are in. The cottage waits for a builder.", "the news still waits")
        model.closeLevelMoment()
        XCTAssertEqual(
            model.notice?.text,
            "2 buildings finished! Town level 2! Energy refilled. The Warehouse blueprint is free to build. The Flower basket has arrived."
        )
    }

    func testTheCardAsksInTheSpecsWords() {
```

- [ ] **Step 2: Regenerate the project and see the tests fail**

A new test file was added, so run:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate
```
Expected: `Created project at /Users/flynnkavanaugh/Documents/GitHub/mergevale/Mergevale.xcodeproj`.

Then run:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/GameModelLevelMomentTests -only-testing:MergevaleTests/GameModelNotesTests 2>&1 | tail -30
```
Expected: the test target does not build. The tail lists `Value of type 'GameModel' has no member 'levelMoment'`, `Value of type 'GameModel' has no member 'closeLevelMoment'` and `Value of type 'GameModel' has no member 'energyPulse'` (several times each), then `Testing cancelled because the build failed.` and `** TEST FAILED **`.

- [ ] **Step 3: Create the level moment type**

Create `App/Feel/LevelMoment.swift`:

```swift
/// The New town level card (phase 5 spec section 4.1, decision D4). It is stored state, not a feel event, so it survives
/// the launch catch-up (which runs before any view exists) and can wait behind a sheet. While it shows it covers the
/// screen, so the "Town level N!" banner waits until it closes (phase 5 spec section 5.2: the level moment first, then the
/// banners).
struct LevelMoment: Equatable, Identifiable, Sendable {
    /// Counts up for each card, so a card that follows another right away still changes the id the views watch.
    let id: Int
    /// The town level reached; the highest one when one catch-up crossed two.
    let level: Int
    /// What the level brought, one sentence each (unlocks, arrivals, "Energy refilled."), without "Town level N!".
    let lines: [String]
    /// True when the level filled energy that was already on, so the energy count pulses when the card closes (decision
    /// D5).
    let energyRefilled: Bool
}
```

Then regenerate the project for the new file:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate
```
Expected: `Created project at /Users/flynnkavanaugh/Documents/GitHub/mergevale/Mergevale.xcodeproj`.

- [ ] **Step 4: Add the card's stored state**

In `App/Model/GameModel.swift`, replace (lines 28 to 29):

```swift
    /// True while the game's own card asks whether to send notes (phase 4 spec section 5.2).
    private(set) var isAskingAboutNotes = false
```

with:

```swift
    /// True while the game's own card asks whether to send notes (phase 4 spec section 5.2).
    private(set) var isAskingAboutNotes = false
    /// The New town level card while it shows, nil otherwise (phase 5 spec section 4.1, decision D4). It covers the screen
    /// like a sheet: news found meanwhile waits until `closeLevelMoment()`.
    private(set) var levelMoment: LevelMoment?
    /// A level reached while something else covered the screen, shown as the card when that cover closes.
    @ObservationIgnored private var heldLevel: LevelMoment?
    /// The id of the newest level card.
    @ObservationIgnored private var levelCount = 0
    /// Counts up each time a level card that refilled energy closes, so the energy count pulses then (decision D5). Never
    /// reset, not even by a new game, so a view keyed on it never pulses for nothing.
    private(set) var energyPulse = 0
```

In `App/Model/GameModel.swift`, replace (lines 66 to 69, the doc comment of `isCovered`):

```swift
    /// True while something covers the screen: the Shop sheet, the Build menu or the Start over question (the views say so
    /// through `setCovered`), the notes card, or the system's prompt after it. Every catch-up then (one with no tap, like a
    /// build ending, and the one before an action) keeps its news in `heldNews` instead of showing it under the cover,
    /// where it would time out unseen. Worked out in `updateCover`.
```

with:

```swift
    /// True while something covers the screen: the Shop sheet, the Build menu or the Start over question (the views say so
    /// through `setCovered`), the notes card, the system's prompt after it, or the level card (phase 5 decision D4). Every
    /// catch-up then (one with no tap, like a build ending, and the one before an action) keeps its news in `heldNews`
    /// instead of showing it under the cover, where it would time out unseen. Worked out in `updateCover`.
```

- [ ] **Step 5: Split the milestone sentences and record levels**

In `App/Model/GameModel.swift`, replace (lines 309 to 317, the body of `milestoneText`; its doc comment above stays):

```swift
    private func milestoneText(_ news: MilestoneNews) -> String? {
        let levels = news.levels.map { "Town level \($0)!" }
        let refilled = news.energyRefilled ? [EnergyText.refilled] : []
        let free = news.unlocked.map { "The \(Catalog.building($0).name) blueprint is free to build." }
        let arrived = news.landed.map { "The \(Catalog.generator($0.chain).name) has arrived." }
        let started = news.energyStarted ? [EnergyText.started] : []
        let sentences = levels + refilled + free + arrived + started
        return sentences.isEmpty ? nil : sentences.joined(separator: " ")
    }
```

with:

```swift
    private func milestoneText(_ news: MilestoneNews) -> String? {
        let sentences = news.levels.map { "Town level \($0)!" } + milestoneLines(news)
        return sentences.isEmpty ? nil : sentences.joined(separator: " ")
    }

    /// The milestone sentences that follow the levels, in banner order: "Energy refilled.", the blueprints that are free
    /// now, the generators that arrived, then the sentence that energy is on. The level card shows them one per line
    /// (phase 5 decision D4).
    private func milestoneLines(_ news: MilestoneNews) -> [String] {
        let refilled = news.energyRefilled ? [EnergyText.refilled] : []
        let free = news.unlocked.map { "The \(Catalog.building($0).name) blueprint is free to build." }
        let arrived = news.landed.map { "The \(Catalog.generator($0.chain).name) has arrived." }
        let started = news.energyStarted ? [EnergyText.started] : []
        return refilled + free + arrived + started
    }
```

In `App/Model/GameModel.swift`, replace (lines 335 to 338, `feelEvents(_: MilestoneNews)` from Task 3):

```swift
    private func feelEvents(_ news: MilestoneNews) -> [FeelEvent] {
        Self.landedFeels(news.landed)
            + (news.energyStarted ? [FeelEvent.energyStarted] : [])
    }
```

with:

```swift
    private func feelEvents(_ news: MilestoneNews) -> [FeelEvent] {
        Self.landedFeels(news.landed)
            + (news.energyStarted ? [FeelEvent.energyStarted] : [])
    }

    /// Makes the New town level card for the levels in `news` (phase 5 decision D4): one card for the highest level, with
    /// every line. With nothing covering the screen it shows at once and becomes the cover, so the banner and the feel
    /// events found with it wait until it closes. Under another cover (a sheet, the notes card, a card already showing) it
    /// waits in `heldLevel`, and a second level found meanwhile joins it: one card for the highest level, every line once.
    /// Nothing happens when no level was reached. Every news path calls it before it logs or tells anything.
    private func recordLevels(_ news: MilestoneNews) {
        guard let reached = news.levels.max() else { return }
        levelCount += 1
        var level = reached
        var lines = milestoneLines(news)
        var refilled = news.energyRefilled
        if let waiting = heldLevel {
            level = max(waiting.level, level)
            lines = waiting.lines + lines.filter { !waiting.lines.contains($0) }
            refilled = refilled || waiting.energyRefilled
        }
        let moment = LevelMoment(id: levelCount, level: level, lines: lines, energyRefilled: refilled)
        if isCovered {
            heldLevel = moment
        } else {
            levelMoment = moment
            updateCover()
        }
    }
```

`recordLevels` raises the cover through `updateCover()`, never by setting `isCovered` itself, so `isScreenCovered` and `noticeIDAtCover` stay right. It runs inside `catchUp(at:)`, before `catchUp()` and `caughtUpNow()` look at `isCovered`, so they hold the level banner in `heldNews` exactly as they do under a sheet. A banner an action then shows under the card (for example "The cottage is being built. Ready in 15 min.") is joined after the held news when the card closes if it is still showing, by the code `updateCover` already has.

- [ ] **Step 6: Close the card, and count it as a cover**

In `App/Model/GameModel.swift`, replace (lines 212 to 216, the doc comment and first line of `updateCover` from Task 3):

```swift
    /// Works out `isCovered` (and its observed copy `isScreenCovered`) from the views, the notes card and the system
    /// prompt. When nothing covers the screen any more, the feel events that waited are logged and the news that waited
    /// is told, so the sound, the haptic and the banner come together (phase 5 decision D3).
    private func updateCover() {
        let covered = viewCovered || isAskingAboutNotes || awaitingSystemAnswer
```

with:

```swift
    /// The level card closed: its Continue button, a tap or the escape gesture (phase 5 spec section 4.1). A refill pulses
    /// the energy count now that it can be seen (decision D5), and what waited behind the card follows: a level card that
    /// waited, or the feel events and the banner.
    func closeLevelMoment() {
        guard let moment = levelMoment else { return }
        levelMoment = nil
        if moment.energyRefilled {
            energyPulse += 1
        }
        updateCover()
    }

    /// Works out `isCovered` (and its observed copy `isScreenCovered`) from the views, the notes card, the system prompt
    /// and the level card. A level that waited behind another cover becomes the card first (decision D4), and the news
    /// keeps waiting behind it. When nothing covers the screen any more, the feel events that waited are logged and the
    /// news that waited is told, so the sound, the haptic and the banner come together (phase 5 decision D3).
    private func updateCover() {
        let otherCover = viewCovered || isAskingAboutNotes || awaitingSystemAnswer
        if !otherCover, levelMoment == nil, let waiting = heldLevel {
            heldLevel = nil
            levelMoment = waiting
        }
        let covered = otherCover || levelMoment != nil
```

The rest of `updateCover` stays as Task 3 left it. A waiting level becomes the card on the same pass, so `covered` stays true and neither `heldFeels` nor `heldNews` is let out until that card closes too.

In `App/Model/GameModel.swift`, replace (lines 198 to 202, the end of `newGame()` as Task 3 left it):

```swift
        feels = []
        heldFeels = []
        unseenSentCount = 0
        save()
    }
```

with:

```swift
        feels = []
        heldFeels = []
        levelMoment = nil
        heldLevel = nil
        unseenSentCount = 0
        // The level card no longer covers the screen. Nothing waits any more, so this only works out the cover again.
        updateCover()
        save()
    }
```

`levelCount` is not reset, so a card in the new game never reuses an id.

- [ ] **Step 7: Make the card from all three news paths**

In `App/Model/GameModel.swift`, replace (lines 574 to 579, the end of `catchUp(at:)`):

```swift
        if state != before {
            save()
        }
        emit(caughtUp: feelEvents(news))
        return newsText(news)
    }
```

with:

```swift
        if state != before {
            save()
        }
        recordLevels(news.milestones)
        emit(caughtUp: feelEvents(news))
        return newsText(news)
    }
```

In `App/Model/GameModel.swift`, replace (lines 557 to 558, in the doc comment of `catchUp()`):

```swift
    /// milestones are handed out. What happened becomes one banner; the game is saved when anything changed. While a sheet
    /// or dialog covers the screen the banner waits until it closes (see `setCovered`).
```

with:

```swift
    /// milestones are handed out. What happened becomes one banner; the game is saved when anything changed. While a
    /// sheet, a dialog or the level card covers the screen the banner waits until it closes (see `setCovered`).
```

In `App/Model/GameModel.swift`, replace (lines 905 to 910, `show`):

```swift
    private func show(_ kind: Notice.Kind, _ text: String) {
        let full = catchUpText.map { "\($0) \(text)" } ?? text
        catchUpText = nil
        noticeCount += 1
        notice = Notice(id: noticeCount, kind: kind, text: full)
    }
```

with:

```swift
    private func show(_ kind: Notice.Kind, _ text: String) {
        let full = catchUpText.map { "\($0) \(text)" } ?? text
        catchUpText = nil
        noticeCount += 1
        notice = Notice(id: noticeCount, kind: kind, text: full)
    }

    /// Tells news that an action found itself (the first cottage's instant finish, a Park bed's Charm): a banner now, or,
    /// while something covers the screen (the level card included), held with the other news until `updateCover` tells
    /// it as town news (phase 5 decision D4). Like `show`, it puts the text the action's catch-up showed first and uses
    /// it up, so the banner after the card reads as it would have with no card.
    private func tell(_ kind: Notice.Kind, _ text: String) {
        guard isCovered else {
            show(kind, text)
            return
        }
        let full = catchUpText.map { "\($0) \(text)" } ?? text
        catchUpText = nil
        heldNews = joinedOptional(heldNews, full)
    }
```

In `App/Model/GameModel.swift`, replace (lines 808 to 811, `putProducer`):

```swift
        case .decorPlaced(_, let news):
            save()
            emit(caughtUp: feelEvents(news))
            if let text = milestoneText(news) { show(.townNews, text) }
```

with:

```swift
        case .decorPlaced(_, let news):
            save()
            recordLevels(news)
            emit(caughtUp: feelEvents(news))
            if let text = milestoneText(news) { tell(.townNews, text) }
```

In `App/Model/GameModel.swift`, replace (lines 828 to 830, `putPart`):

```swift
                // The town's first cottage takes no time, so it is finished already.
                emit(caughtUp: feelEvents(found))
                if let text = newsText(found) { show(.townNews, text) }
```

with:

```swift
                // The town's first cottage takes no time, so it is finished already.
                recordLevels(found.milestones)
                emit(caughtUp: feelEvents(found))
                if let text = newsText(found) { tell(.townNews, text) }
```

`tell` carries `catchUpText` into the held news the way `show` puts it in front of a banner: when one tap's catch-up shows "Cottage finished!" and its Park bed then reaches level 3, the banner after the card still reads "Cottage finished! Town level 3! ..." (tested by `testAParkBedLevelAfterAFinishTheTapFoundKeepsTheFinishInTheBannerAfterTheCard`).

- [ ] **Step 8: Run the new tests and see them pass**

Run:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/GameModelLevelMomentTests -only-testing:MergevaleTests/GameModelNotesTests 2>&1 | tail -30
```
Expected: `Executed 27 tests, with 0 failures (0 unexpected)` (12 in GameModelLevelMomentTests, 15 in GameModelNotesTests) and `** TEST SUCCEEDED **`.

- [ ] **Step 9: Run every app test and see the 10 old level assertions fail**

Run:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test 2>&1 | grep -oE 'error: -\[MergevaleTests\.[A-Za-z0-9]+ [A-Za-z0-9]+\]' | sort -u
```
This is the all-tests command from 5a-tasks.md with a filter in place of `tail -30`, so all 10 failing test names fit in the output.
Expected: exactly these 10 lines (11 failed assertions in 10 tests; `testAParkBedThatReachesALevelShowsTheLevelNews` fails on both its `.kind` and its text), and nothing else fails:
```
error: -[MergevaleTests.GameModelBakeryTests testTheThirdCottageBannerSaysTheWarehouseBlueprintIsFree]
error: -[MergevaleTests.GameModelBuildTests testAMilestoneFoundBeforeAPartGoesInIsNotLost]
error: -[MergevaleTests.GameModelBuildTests testAVersion4SaveTellsItsTownLevelOnce]
error: -[MergevaleTests.GameModelBuildTests testBuyingTheWarehouseBlueprintSpendsNothingWhenTheLastCottageFreedIt]
error: -[MergevaleTests.GameModelBuildTests testCatchUpPastThreeBuildsCountsThem]
error: -[MergevaleTests.GameModelBuildTests testCatchUpPastTwoBuildsOfTheSameKindCountsThem]
error: -[MergevaleTests.GameModelBuildTests testMilestoneSentencesTellTheLevelThenFreedBlueprintsThenArrivals]
error: -[MergevaleTests.GameModelEnergyTests testANewLevelSaysEnergyRefilledRightAfterTheLevel]
error: -[MergevaleTests.GameModelGardenTests testAParkBedThatReachesALevelShowsTheLevelNews]
error: -[MergevaleTests.GameModelGardenTests testLevel3FreesTheTownHallBlueprint]
```
Each fails because `notice` is still nil (for example `XCTAssertEqual failed: ("nil") is not equal to ("Optional("2 buildings finished! Town level 2! ...")")`): the banner now waits behind the card.

- [ ] **Step 10: Close the card first in the 10 old assertions**

Each test reaches a level and then reads the banner, which now waits behind the card; each one closes the card before its first read of `notice` (old -> new).

1. In `AppTests/GameModelBakeryTests.swift` (`testTheThirdCottageBannerSaysTheWarehouseBlueprintIsFree`, lines 422 to 428), replace (old):

```swift
        clock.now = clock.now.addingTimeInterval(86_400)
        model.catchUp()
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(
            model.notice?.text,
            "Cottage finished! Town level 2! Energy refilled. The Warehouse blueprint is free to build. The Flower basket has arrived."
        )
```

with (new):

```swift
        clock.now = clock.now.addingTimeInterval(86_400)
        model.catchUp()
        model.closeLevelMoment()
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(
            model.notice?.text,
            "Cottage finished! Town level 2! Energy refilled. The Warehouse blueprint is free to build. The Flower basket has arrived."
        )
```

2. In `AppTests/GameModelEnergyTests.swift` (`testANewLevelSaysEnergyRefilledRightAfterTheLevel`, lines 139 to 141), replace (old):

```swift
        XCTAssertEqual(model.state.energy?.points, 100)
        let text = model.notice?.text ?? "no banner"
        XCTAssertTrue(text.hasPrefix("Town level 2! Energy refilled. "), text)
```

with (new):

```swift
        XCTAssertEqual(model.state.energy?.points, 100)
        model.closeLevelMoment()
        let text = model.notice?.text ?? "no banner"
        XCTAssertTrue(text.hasPrefix("Town level 2! Energy refilled. "), text)
```

3. In `AppTests/GameModelBuildTests.swift` (`testCatchUpPastTwoBuildsOfTheSameKindCountsThem`, lines 208 to 209), replace (old):

```swift
        model.catchUp()
        XCTAssertEqual(model.notice?.text, "2 buildings finished! Town level 2! Energy refilled. The Flower basket has arrived.")
```

with (new):

```swift
        model.catchUp()
        model.closeLevelMoment()
        XCTAssertEqual(model.notice?.text, "2 buildings finished! Town level 2! Energy refilled. The Flower basket has arrived.")
```

4. In `AppTests/GameModelBuildTests.swift` (`testCatchUpPastThreeBuildsCountsThem`, lines 220 to 221), replace (old):

```swift
        model.catchUp()
        XCTAssertEqual(model.notice?.text, "3 buildings finished! Town level 2! Energy refilled. The Flower basket has arrived.")
```

with (new):

```swift
        model.catchUp()
        model.closeLevelMoment()
        XCTAssertEqual(model.notice?.text, "3 buildings finished! Town level 2! Energy refilled. The Flower basket has arrived.")
```

5. In `AppTests/GameModelBuildTests.swift` (`testAMilestoneFoundBeforeAPartGoesInIsNotLost`, lines 363 to 367), replace (old):

```swift
        model.tapTownTile(Coord(0, 0))
        XCTAssertEqual(
            model.notice?.text,
            "2 buildings finished! Town level 2! Energy refilled. The Warehouse blueprint is free to build. The Flower basket has arrived. The cottage is being built. Ready in 15 min."
        )
```

with (new):

```swift
        model.tapTownTile(Coord(0, 0))
        model.closeLevelMoment()
        XCTAssertEqual(
            model.notice?.text,
            "2 buildings finished! Town level 2! Energy refilled. The Warehouse blueprint is free to build. The Flower basket has arrived. The cottage is being built. Ready in 15 min."
        )
```

6. In `AppTests/GameModelBuildTests.swift` (`testBuyingTheWarehouseBlueprintSpendsNothingWhenTheLastCottageFreedIt`, lines 449 to 451), replace (old):

```swift
        XCTAssertEqual(model.state.coins, 500, "it was free by then")
        XCTAssertTrue(model.state.owns(.warehouse))
        XCTAssertEqual(
```

with (new):

```swift
        XCTAssertEqual(model.state.coins, 500, "it was free by then")
        XCTAssertTrue(model.state.owns(.warehouse))
        model.closeLevelMoment()
        XCTAssertEqual(
```

7. In `AppTests/GameModelBuildTests.swift` (`testMilestoneSentencesTellTheLevelThenFreedBlueprintsThenArrivals`, lines 541 to 545), replace (old):

```swift
        let model = try makeModel(g)
        XCTAssertEqual(
            model.notice?.text,
            "Town level 2! The Warehouse blueprint is free to build. The Flour sack has arrived. The Flower basket has arrived. Energy is on: each tap uses 1, and 1 comes back every 2 min."
        )
```

with (new):

```swift
        let model = try makeModel(g)
        model.closeLevelMoment()
        XCTAssertEqual(
            model.notice?.text,
            "Town level 2! The Warehouse blueprint is free to build. The Flour sack has arrived. The Flower basket has arrived. Energy is on: each tap uses 1, and 1 comes back every 2 min."
        )
```

8. In `AppTests/GameModelBuildTests.swift` (`testAVersion4SaveTellsItsTownLevelOnce`, lines 569 to 570), replace (old):

```swift
        let first = GameModel(saveURL: saveURL, clock: { clock.now })
        XCTAssertEqual(first.notice?.text, "Town level 2! The Flower basket has arrived. Energy is on: each tap uses 1, and 1 comes back every 2 min.", "the Warehouse is owned already")
```

with (new):

```swift
        let first = GameModel(saveURL: saveURL, clock: { clock.now })
        first.closeLevelMoment()
        XCTAssertEqual(first.notice?.text, "Town level 2! The Flower basket has arrived. Energy is on: each tap uses 1, and 1 comes back every 2 min.", "the Warehouse is owned already")
```

The second model made later in that test reads `levelReached` 2 from the save, so it makes no card and its `XCTAssertNil(second.notice, "told once")` stays true.

9. In `AppTests/GameModelGardenTests.swift` (`testLevel3FreesTheTownHallBlueprint`, lines 112 to 113), replace (old):

```swift
        model.catchUp()
        XCTAssertEqual(model.notice?.text, "Cottage finished! Town level 3! Energy refilled. The Town Hall blueprint is free to build.")
```

with (new):

```swift
        model.catchUp()
        model.closeLevelMoment()
        XCTAssertEqual(model.notice?.text, "Cottage finished! Town level 3! Energy refilled. The Town Hall blueprint is free to build.")
```

10. In `AppTests/GameModelGardenTests.swift` (`testAParkBedThatReachesALevelShowsTheLevelNews`, lines 172 to 174), replace (old):

```swift
        model.tapTownTile(Coord(7, 9))
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(model.notice?.text, "Town level 3! Energy refilled. The Town Hall blueprint is free to build.")
```

with (new):

```swift
        model.tapTownTile(Coord(7, 9))
        model.closeLevelMoment()
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(model.notice?.text, "Town level 3! Energy refilled. The Town Hall blueprint is free to build.")
```

- [ ] **Step 11: Run every app test and see them pass**

Run:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test 2>&1 | tail -30
```
Expected: `Executed 325 tests, with 0 failures (0 unexpected)` (312 after Task 3, plus 13: 12 in GameModelLevelMomentTests and 1 in GameModelNotesTests) and `** TEST SUCCEEDED **`.

- [ ] **Step 12: Commit**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Feel/LevelMoment.swift App/Model/GameModel.swift AppTests/GameModelLevelMomentTests.swift AppTests/GameModelNotesTests.swift AppTests/GameModelBakeryTests.swift AppTests/GameModelEnergyTests.swift AppTests/GameModelBuildTests.swift AppTests/GameModelGardenTests.swift && git commit -m "App: New town level card as a cover (held banners, held levels, energy pulse)" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```
Expected: one commit with 8 files changed; `git status --short` shows nothing afterwards (Mergevale.xcodeproj and App/Info.plist are ignored and never staged).


### Task 5: Feel switches in the settings store

**Files:**
- Create: `App/Feel/FeelSettings.swift`
- Test: `AppTests/FeelSettingsTests.swift`

- [ ] **Step 1: Write the failing tests**

Create `AppTests/FeelSettingsTests.swift`:

```swift
import XCTest
@testable import Mergevale

/// The three feel switches (phase 5 spec section 4.4): all on at first, each one kept in the settings store as soon as it
/// changes, and read back on the next launch. Built on `MemoryStore`, so the simulator's real settings are never touched.
@MainActor
final class FeelSettingsTests: XCTestCase {
    func testEverySwitchIsOnWhenNothingIsStored() {
        let settings = FeelSettings(store: MemoryStore())
        XCTAssertTrue(settings.soundEffects)
        XCTAssertTrue(settings.music)
        XCTAssertTrue(settings.haptics)
    }

    func testMakingTheSettingsStoresNothing() {
        let store = MemoryStore()
        _ = FeelSettings(store: store)
        XCTAssertNil(store.object(forKey: "feel.sounds"))
        XCTAssertNil(store.object(forKey: "feel.music"))
        XCTAssertNil(store.object(forKey: "feel.haptics"))
    }

    func testTurningSoundEffectsOffStoresOnlyThatSwitch() {
        let store = MemoryStore()
        let settings = FeelSettings(store: store)
        settings.soundEffects = false
        XCTAssertEqual(store.object(forKey: "feel.sounds") as? Bool, false)
        XCTAssertNil(store.object(forKey: "feel.music"))
        XCTAssertNil(store.object(forKey: "feel.haptics"))
    }

    func testTurningMusicOffStoresOnlyThatSwitch() {
        let store = MemoryStore()
        let settings = FeelSettings(store: store)
        settings.music = false
        XCTAssertEqual(store.object(forKey: "feel.music") as? Bool, false)
        XCTAssertNil(store.object(forKey: "feel.sounds"))
        XCTAssertNil(store.object(forKey: "feel.haptics"))
    }

    func testTurningHapticsOffStoresOnlyThatSwitch() {
        let store = MemoryStore()
        let settings = FeelSettings(store: store)
        settings.haptics = false
        XCTAssertEqual(store.object(forKey: "feel.haptics") as? Bool, false)
        XCTAssertNil(store.object(forKey: "feel.sounds"))
        XCTAssertNil(store.object(forKey: "feel.music"))
    }

    func testASwitchTurnedBackOnIsStoredAsOn() {
        let store = MemoryStore()
        let settings = FeelSettings(store: store)
        settings.haptics = false
        settings.haptics = true
        XCTAssertEqual(store.object(forKey: "feel.haptics") as? Bool, true)
    }

    func testStoredOffSwitchesAreReadBack() {
        let store = MemoryStore()
        store.set(false, forKey: "feel.sounds")
        store.set(false, forKey: "feel.music")
        store.set(false, forKey: "feel.haptics")
        let settings = FeelSettings(store: store)
        XCTAssertFalse(settings.soundEffects)
        XCTAssertFalse(settings.music)
        XCTAssertFalse(settings.haptics)
    }

    func testAChoiceSurvivesTheNextLaunch() {
        let store = MemoryStore()
        FeelSettings(store: store).music = false
        let nextLaunch = FeelSettings(store: store)
        XCTAssertFalse(nextLaunch.music)
        XCTAssertTrue(nextLaunch.soundEffects)
        XCTAssertTrue(nextLaunch.haptics)
    }

    func testAValueThatIsNotYesOrNoCountsAsOn() {
        let store = MemoryStore()
        store.set("off", forKey: "feel.sounds")
        XCTAssertTrue(FeelSettings(store: store).soundEffects)
    }

    func testThePhonesSettingsKeepTheSwitches() throws {
        let name = "mergevale-test-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        FeelSettings(store: defaults).soundEffects = false
        let nextLaunch = FeelSettings(store: defaults)
        XCTAssertFalse(nextLaunch.soundEffects)
        XCTAssertTrue(nextLaunch.music)
    }
}
```

- [ ] **Step 2: Run the tests and see them fail**

Run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/FeelSettingsTests 2>&1 | tail -30
```

Expected: the build fails. The tail shows `Cannot find 'FeelSettings' in scope` (several times), `Testing cancelled because the build failed.`, `** TEST FAILED **`, and under "The following build commands failed:" the SwiftCompile line for `AppTests/FeelSettingsTests.swift`.

- [ ] **Step 3: Write FeelSettings**

Create `App/Feel/FeelSettings.swift`. `@Observable` keeps the `didSet` observers, and they do not run in `init`, so making the settings stores nothing. This was checked with a small macOS program: after one switch changed, the store held `false` and the observation tracker fired.

```swift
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
```

- [ ] **Step 4: Run the tests and see them pass**

Run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/FeelSettingsTests 2>&1 | tail -30
```

Expected: `** TEST SUCCEEDED **`, with 10 tests run (FeelSettingsTests).

- [ ] **Step 5: Commit**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Feel/FeelSettings.swift AppTests/FeelSettingsTests.swift && git status --short && git commit -m "App: the feel switches (sound effects, music, haptics), all on at first and kept in the settings store" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```

Expected: `git status --short` lists only the two files, both staged (`A `), then the commit is made.

### Task 6: Bundled sounds

**Files:**
- Create: `App/Feel/SoundName.swift`
- Create: `App/Resources/Sounds/` with 14 sound files: `generator-tap.caf`, `merge-2.caf`, `merge-3.caf`, `merge-4.caf`, `merge-5.caf`, `merge-6.caf`, `refused.caf`, `send-to-town.caf`, `coins.caf`, `building-finished.caf`, `new-level.caf`, `button.caf`, `sheet-open.caf`, `sheet-close.caf`
- Create: in the same folder, the four renamed license files from D16 (`Kenney-InterfaceSounds-License.txt`, `Kenney-UIAudio-License.txt`, `Kenney-ImpactSounds-License.txt`, `Kenney-MusicJingles-License.txt`) and `SOURCES.md`
- Modify: `project.yml:26-29` (the App source `excludes` list)
- Modify: `App/Resources/PrivacyInfo.xcprivacy:7-8` (the last two lines of the comment at lines 3-8; nothing else)
- Test: `AppTests/BundledSoundsTests.swift`

- [ ] **Step 1: Write the failing tests**

Create `AppTests/BundledSoundsTests.swift`:

```swift
import AVFoundation
import XCTest
@testable import Mergevale

/// The sound effects really are inside the app (phase 5 spec section 4.3), with the Kenney license texts beside them.
/// These run in the app (hosted tests), so `Bundle.main` is the app. A name that fails here would be a silent tap.
@MainActor
final class BundledSoundsTests: XCTestCase {
    /// The bundled file for `sound`, failing the test when it is missing.
    private func bundledURL(_ sound: SoundName, file: StaticString = #filePath, line: UInt = #line) throws -> URL {
        try XCTUnwrap(
            Bundle.main.url(forResource: sound.rawValue, withExtension: SoundName.fileExtension),
            "Missing sound: \(sound.rawValue).\(SoundName.fileExtension)",
            file: file,
            line: line
        )
    }

    func testEverySoundIsBundled() {
        for sound in SoundName.allCases {
            XCTAssertNotNil(
                Bundle.main.url(forResource: sound.rawValue, withExtension: "caf"),
                "Missing sound: \(sound.rawValue).caf"
            )
        }
    }

    func testEverySoundOpensAndIsShort() throws {
        for sound in SoundName.allCases {
            let player = try AVAudioPlayer(contentsOf: bundledURL(sound))
            XCTAssertGreaterThan(player.duration, 0.05, "\(sound.rawValue) is too short to hear")
            XCTAssertLessThan(player.duration, 2, "\(sound.rawValue) is longer than a sound effect should be")
        }
    }

    /// Raising the pitch by n semitones with `asetrate` also shortens the file by 2^(n/12), so each merge file's length
    /// against merge-2 shows its pitch step (decision D14: +0, +2, +4, +5, +7 semitones).
    func testEachMergeSoundIsPitchedUpByItsStep() throws {
        let base = try AVAudioPlayer(contentsOf: bundledURL(.merge2)).duration
        let steps: [(sound: SoundName, semitones: Double)] = [(.merge3, 2), (.merge4, 4), (.merge5, 5), (.merge6, 7)]
        for step in steps {
            let duration = try AVAudioPlayer(contentsOf: bundledURL(step.sound)).duration
            XCTAssertEqual(duration / base, pow(2, -step.semitones / 12), accuracy: 0.02, step.sound.rawValue)
        }
    }

    func testEachMergeTierHasItsOwnSound() {
        XCTAssertEqual(SoundName.merge(tier: 2), .merge2)
        XCTAssertEqual(SoundName.merge(tier: 3), .merge3)
        XCTAssertEqual(SoundName.merge(tier: 4), .merge4)
        XCTAssertEqual(SoundName.merge(tier: 5), .merge5)
        XCTAssertEqual(SoundName.merge(tier: 6), .merge6)
    }

    func testMergeTiersOutsideTwoToSixUseTheNearestSound() {
        XCTAssertEqual(SoundName.merge(tier: 1), .merge2)
        XCTAssertEqual(SoundName.merge(tier: 0), .merge2)
        XCTAssertEqual(SoundName.merge(tier: 7), .merge6)
        XCTAssertEqual(SoundName.merge(tier: 40), .merge6)
    }

    func testTheFileNamesMatchTheSoundList() {
        XCTAssertEqual(SoundName.allCases.map(\.rawValue), [
            "generator-tap", "merge-2", "merge-3", "merge-4", "merge-5", "merge-6", "refused", "send-to-town", "coins",
            "building-finished", "new-level", "button", "sheet-open", "sheet-close",
        ])
    }

    func testTheFourKenneyLicensesAreBundled() {
        let names = [
            "Kenney-InterfaceSounds-License",
            "Kenney-ImpactSounds-License",
            "Kenney-MusicJingles-License",
            "Kenney-UIAudio-License",
        ]
        for name in names {
            XCTAssertNotNil(Bundle.main.url(forResource: name, withExtension: "txt"), "Missing license: \(name).txt")
        }
    }
}
```

- [ ] **Step 2: Run the tests and see them fail to build**

Run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/BundledSoundsTests 2>&1 | tail -30
```

Expected: `Cannot find type 'SoundName' in scope`, `Testing cancelled because the build failed.`, `** TEST FAILED **`.

- [ ] **Step 3: Write SoundName**

Create `App/Feel/SoundName.swift`. It needs no imports.

```swift
/// Every sound effect the game plays (phase 5 spec section 4.3). The raw value is the file name in
/// `App/Resources/Sounds`, bundled at the app's top level; `SOURCES.md` there says which Kenney file each one came from.
enum SoundName: String, CaseIterable, Sendable {
    /// A generator or basket hands out a piece.
    case generatorTap = "generator-tap"
    /// A merge into tier 2, the lowest pitch. Each higher tier is a few semitones higher (decision D14).
    case merge2 = "merge-2"
    /// A merge into tier 3, 2 semitones above merge-2.
    case merge3 = "merge-3"
    /// A merge into tier 4, 4 semitones above merge-2.
    case merge4 = "merge-4"
    /// A merge into tier 5, 5 semitones above merge-2.
    case merge5 = "merge-5"
    /// A merge into tier 6, 7 semitones above merge-2.
    case merge6 = "merge-6"
    /// A generator tap the game refused (board full, out of energy, or the clock is checking the time).
    case refused
    /// A top piece leaves the board for the town.
    case sendToTown = "send-to-town"
    /// Coins collected from a cottage or the Town Hall's gift.
    case coins
    /// A building is finished.
    case buildingFinished = "building-finished"
    /// The new town level card opens.
    case newLevel = "new-level"
    /// A button press.
    case button
    /// A sheet opens.
    case sheetOpen = "sheet-open"
    /// A sheet closes.
    case sheetClose = "sheet-close"

    /// The file type of every sound: Core Audio files (IMA4, mono, 44.1 kHz), which iOS plays without decoding Ogg.
    static let fileExtension = "caf"

    /// The merge sound for a new piece of `tier`, rising with the tier (phase 5 spec section 4.3). Tiers below 2 use
    /// merge-2 and tiers above 6 use merge-6, so a longer chain later still plays a sound.
    static func merge(tier: Int) -> SoundName {
        switch min(max(tier, 2), 6) {
        case 2: return .merge2
        case 3: return .merge3
        case 4: return .merge4
        case 5: return .merge5
        default: return .merge6
        }
    }
}
```

- [ ] **Step 4: Run the tests and see the bundle checks fail**

Run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/BundledSoundsTests 2>&1 | tail -30
```

Expected: the build succeeds and 4 of the 7 tests fail. Under "Failing tests:" the tail lists:
- `BundledSoundsTests.testEachMergeSoundIsPitchedUpByItsStep()` once
- `BundledSoundsTests.testEverySoundIsBundled()` 14 times, one per missing sound, such as "Missing sound: generator-tap.caf"
- `BundledSoundsTests.testEverySoundOpensAndIsShort()` once
- `BundledSoundsTests.testTheFourKenneyLicensesAreBundled()` 4 times

Then it prints `** TEST FAILED **`. The three SoundName tests pass: testEachMergeTierHasItsOwnSound, testMergeTiersOutsideTwoToSixUseTheNearestSound and testTheFileNamesMatchTheSoundList.

- [ ] **Step 5: Download the four Kenney packs**

The four zips were downloaded on 2026-12-13 and saved in `build/kenney-5a/` (interface-sounds.zip 834536 bytes, ui-audio.zip 411949, impact-sounds.zip 800850, music-jingles.zip 1239525). If `ls -l build/kenney-5a/*.zip` shows all four at those sizes, skip this step's download and go to Step 6. Otherwise download them. Downloads are untrusted data. They go into `build/kenney-5a/` in the repo: `build/` is gitignored and is not under `App/`, so nothing there is committed or bundled. Each pack is unzipped into its own new folder, and nothing from them is run.

Run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && mkdir -p build/kenney-5a && cd build/kenney-5a && for pack in interface-sounds ui-audio impact-sounds music-jingles; do
  curl -fsS -c jar.txt -b jar.txt -o /dev/null "https://kenney.nl/assets/$pack" &&
  hex="$(printf 'assets/%s' "$pack" | xxd -p | tr -d '\n')" &&
  url="$(curl -fsS -c jar.txt -b jar.txt "https://kenney.nl/download-link/$hex" | python3 -I -c 'import json, sys; print(json.load(sys.stdin)["url"])')" &&
  curl -fsSL -o "$pack.zip" "$url" || echo "FAILED: $pack"
done; ls -l *.zip
```

Expected: no `FAILED:` line, and four zips. The sizes seen on 2026-12-13 were 834536 bytes for interface-sounds, 411949 for ui-audio, 800850 for impact-sounds and 1239525 for music-jingles. A different size is fine if Step 6 passes.

If any `FAILED:` line or `403` shows, do not change curl's user agent or headers to get past it. Stop and ask Flynn to download the four packs in his browser from these pages:
- https://kenney.nl/assets/interface-sounds
- https://kenney.nl/assets/ui-audio
- https://kenney.nl/assets/impact-sounds
- https://kenney.nl/assets/music-jingles

He saves each zip into `/Users/flynnkavanaugh/Documents/GitHub/mergevale/build/kenney-5a/` under the names `interface-sounds.zip`, `ui-audio.zip`, `impact-sounds.zip` and `music-jingles.zip`. Then go on to Step 6.

- [ ] **Step 6: Check and unzip the packs**

Run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale/build/kenney-5a && for pack in interface-sounds ui-audio impact-sounds music-jingles; do
  unzip -tq "$pack.zip" && mkdir -p "$pack" && unzip -oq "$pack.zip" -d "$pack" || echo "BAD ZIP: $pack"
done; ls */License.txt "music-jingles/Audio/Pizzicato jingles/jingles_PIZZI04.ogg" interface-sounds/Audio/pluck_002.ogg ui-audio/Audio/click3.ogg impact-sounds/Audio/impactMetal_light_001.ogg
```

Expected:
- four lines of the form `No errors detected in compressed data of interface-sounds.zip.`
- no `BAD ZIP:` line
- the `ls` lists the four `License.txt` files and the four sample .ogg files with no "No such file" error

On a `BAD ZIP:` line, ask Flynn to download that pack again (fallback in Step 5).

- [ ] **Step 7: Convert the sounds and copy the licenses**

This is one command, so the shell variables carry through. It makes 14 IMA4 mono 44.1 kHz .caf files. merge-3 to merge-6 are raised 2, 4, 5 and 7 semitones (rate 2^(n/12)). The four license files are copied under their D16 names.

Run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && command -v ffmpeg afconvert && W=build/kenney-5a && OUT=App/Resources/Sounds && mkdir -p "$OUT" && while IFS='|' read -r name source rate; do
  if [ "$rate" = "1" ]; then
    ffmpeg -v error -y -i "$W/$source" -ac 1 -ar 44100 -c:a pcm_s16le "$W/tmp.wav"
  else
    ffmpeg -v error -y -i "$W/$source" -af "asetrate=44100*$rate,aresample=44100" -ac 1 -ar 44100 -c:a pcm_s16le "$W/tmp.wav"
  fi
  afconvert -f caff -d ima4 "$W/tmp.wav" "$OUT/$name.caf"
done <<'LIST'
generator-tap|interface-sounds/Audio/drop_002.ogg|1
merge-2|interface-sounds/Audio/pluck_002.ogg|1
merge-3|interface-sounds/Audio/pluck_002.ogg|1.122462
merge-4|interface-sounds/Audio/pluck_002.ogg|1.259921
merge-5|interface-sounds/Audio/pluck_002.ogg|1.334840
merge-6|interface-sounds/Audio/pluck_002.ogg|1.498307
refused|interface-sounds/Audio/error_004.ogg|1
send-to-town|interface-sounds/Audio/maximize_006.ogg|1
coins|impact-sounds/Audio/impactMetal_light_001.ogg|1
building-finished|music-jingles/Audio/Pizzicato jingles/jingles_PIZZI04.ogg|1
new-level|music-jingles/Audio/Pizzicato jingles/jingles_PIZZI07.ogg|1
button|ui-audio/Audio/click3.ogg|1
sheet-open|interface-sounds/Audio/open_002.ogg|1
sheet-close|interface-sounds/Audio/close_002.ogg|1
LIST
cp "$W/interface-sounds/License.txt" "$OUT/Kenney-InterfaceSounds-License.txt" && cp "$W/ui-audio/License.txt" "$OUT/Kenney-UIAudio-License.txt" && cp "$W/impact-sounds/License.txt" "$OUT/Kenney-ImpactSounds-License.txt" && cp "$W/music-jingles/License.txt" "$OUT/Kenney-MusicJingles-License.txt" && ls "$OUT" | wc -l && du -ch "$OUT"/*.caf | tail -1 && afinfo "$OUT/new-level.caf" | grep -E "Data format|estimated duration"
```

Expected:
- the paths `/opt/homebrew/bin/ffmpeg` and `/usr/bin/afconvert`
- no ffmpeg or afconvert error
- `18` (14 .caf plus 4 .txt)
- `176K	total`
- for new-level, `1 ch, 44100 Hz, ima4` and an estimated duration of about 1.32 sec

- [ ] **Step 8: Write SOURCES.md**

Create `App/Resources/Sounds/SOURCES.md`. ffprobe on 2026-12-13 confirmed what it says: every original is Ogg Vorbis at 44.1 kHz; maximize_006, open_002 and close_002 are mono and the other seven are stereo. If Step 5 ran on a later day, change "2026-12-13" in the first line under "The files" to that day.

```markdown
# Where the sounds came from

Every sound effect in this folder comes from one of Kenney's free sound packs, released under Creative Commons Zero
(CC0 1.0, https://creativecommons.org/publicdomain/zero/1.0/): commercial use is allowed and no credit is needed. Each
pack's own license text is kept here, renamed so the four files do not collide at the top of the app bundle:

- Kenney-InterfaceSounds-License.txt: Interface Sounds 1.0, https://kenney.nl/assets/interface-sounds
- Kenney-UIAudio-License.txt: UI Audio (its license text calls it "UI SFX Set"), https://kenney.nl/assets/ui-audio
- Kenney-ImpactSounds-License.txt: Impact Sounds 1.0, https://kenney.nl/assets/impact-sounds
- Kenney-MusicJingles-License.txt: Music Jingles, https://kenney.nl/assets/music-jingles

The game does not use the Kenney logo and does not suggest that Kenney endorses it (phase 5 spec section 9.3).

## The files

Downloaded from kenney.nl on 2026-12-13. Every original is an Ogg Vorbis file at 44.1 kHz, which iOS does not play, so
each one was changed the same way: mixed down to mono (all but the three marked "already mono" were stereo), kept at
44.1 kHz, and saved as an IMA4 Core Audio file (.caf). The merge files were also raised in pitch with ffmpeg's asetrate
filter, which plays the sound faster and so also makes it shorter by the same factor.

- generator-tap.caf: Interface Sounds, Audio/drop_002.ogg
- merge-2.caf: Interface Sounds, Audio/pluck_002.ogg, pitch unchanged
- merge-3.caf: Interface Sounds, Audio/pluck_002.ogg, raised 2 semitones (rate times 1.122462)
- merge-4.caf: Interface Sounds, Audio/pluck_002.ogg, raised 4 semitones (rate times 1.259921)
- merge-5.caf: Interface Sounds, Audio/pluck_002.ogg, raised 5 semitones (rate times 1.334840)
- merge-6.caf: Interface Sounds, Audio/pluck_002.ogg, raised 7 semitones (rate times 1.498307)
- refused.caf: Interface Sounds, Audio/error_004.ogg
- send-to-town.caf: Interface Sounds, Audio/maximize_006.ogg (already mono)
- coins.caf: Impact Sounds, Audio/impactMetal_light_001.ogg
- building-finished.caf: Music Jingles, Audio/Pizzicato jingles/jingles_PIZZI04.ogg
- new-level.caf: Music Jingles, Audio/Pizzicato jingles/jingles_PIZZI07.ogg
- button.caf: UI Audio, Audio/click3.ogg
- sheet-open.caf: Interface Sounds, Audio/open_002.ogg (already mono)
- sheet-close.caf: Interface Sounds, Audio/close_002.ogg (already mono)

The sounds were picked by file name and length, not by ear. A listening pass on the phone may swap some; any swap
updates this list.

## How each file was made

    ffmpeg -v error -y -i <original>.ogg -ac 1 -ar 44100 -c:a pcm_s16le tmp.wav
    afconvert -f caff -d ima4 tmp.wav <name>.caf

For merge-3 to merge-6, the ffmpeg line also has `-af "asetrate=44100*<rate>,aresample=44100"` with the rate listed
above (2 to the power of semitones / 12).

This file stays in the repo and is left out of the app (`project.yml` excludes it); the .caf and license files are
bundled.
```

- [ ] **Step 9: Keep SOURCES.md out of the app, and list the switches in the privacy comment**

In `project.yml`, replace lines 26-29:

```yaml
    sources:
      - path: App
        excludes:
          - Info.plist
```

with:

```yaml
    sources:
      - path: App
        excludes:
          - Info.plist
          # Where each sound came from: kept beside the sounds in the repo, left out of the app.
          - Resources/Sounds/SOURCES.md
```

In `App/Resources/PrivacyInfo.xcprivacy`, replace lines 7-8 (only the comment changes; no new reason, since PrivacyManifestTests asserts exactly `["CA92.1"]`):

```xml
     and timers), and it keeps its last readings and the notes card's answer in the app's own settings (UserDefaults,
     reason CA92.1: read and written only by the app). -->
```

with:

```xml
     and timers), and it keeps its last readings, the notes card's answer and the Settings sheet's sound effects, music and
     haptics switches in the app's own settings (UserDefaults, reason CA92.1: read and written only by the app). -->
```

- [ ] **Step 10: Regenerate, check the bundle list, and run the tests**

Run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate && grep -c '\.caf in Resources' Mergevale.xcodeproj/project.pbxproj; grep -c 'License.txt in Resources' Mergevale.xcodeproj/project.pbxproj; grep -c 'SOURCES.md' Mergevale.xcodeproj/project.pbxproj
```

Expected: `28`, `8` and `0`. Each bundled file appears twice in the project (its build file and the Resources phase), so this means 14 sounds and 4 licenses are in the app and SOURCES.md is not.

Then run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/BundledSoundsTests -only-testing:MergevaleTests/PrivacyManifestTests 2>&1 | tail -30
```

Expected: `** TEST SUCCEEDED **`, with 10 tests run: BundledSoundsTests 7 and PrivacyManifestTests 3.

- [ ] **Step 11: Commit**

The four packs in `build/kenney-5a/` stay out of git (`build/` is ignored). `App/Info.plist` and `Mergevale.xcodeproj` are not staged.

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Feel/SoundName.swift AppTests/BundledSoundsTests.swift project.yml App/Resources/PrivacyInfo.xcprivacy App/Resources/Sounds/SOURCES.md App/Resources/Sounds/Kenney-InterfaceSounds-License.txt App/Resources/Sounds/Kenney-UIAudio-License.txt App/Resources/Sounds/Kenney-ImpactSounds-License.txt App/Resources/Sounds/Kenney-MusicJingles-License.txt App/Resources/Sounds/generator-tap.caf App/Resources/Sounds/merge-2.caf App/Resources/Sounds/merge-3.caf App/Resources/Sounds/merge-4.caf App/Resources/Sounds/merge-5.caf App/Resources/Sounds/merge-6.caf App/Resources/Sounds/refused.caf App/Resources/Sounds/send-to-town.caf App/Resources/Sounds/coins.caf App/Resources/Sounds/building-finished.caf App/Resources/Sounds/new-level.caf App/Resources/Sounds/button.caf App/Resources/Sounds/sheet-open.caf App/Resources/Sounds/sheet-close.caf && git status --short && git commit -m "App: the Kenney CC0 sounds (14 effects, rising merge pitches) with their licenses and sources" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```

Expected: `git status --short` shows exactly these 24 paths staged (`A ` for the new ones, `M ` for `project.yml` and `PrivacyInfo.xcprivacy`) and nothing else; then the commit is made.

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


### Task 8: Haptic and motion mapping

**Files:**
- Create: `App/Feel/FeelHaptic.swift`
- Modify: `App/Feel/FeelMapping.swift` (Task 7's file: append `FeelMotion` at the end of the file)
- Test: `AppTests/FeelMappingTests.swift` (Task 7's file: add `import SwiftUI` at the top; append the classes `FeelHapticTests` and `FeelMotionTests` at the end of the file)

- [ ] **Step 1: Write the failing haptic tests**

At the top of `AppTests/FeelMappingTests.swift`, replace Task 7's three import lines (`import MergevaleCore`, `import XCTest`, `@testable import Mergevale`) so the imports read exactly as follows; the tests need `import SwiftUI` for `.warning` and `.success`.

```swift
import MergevaleCore
import SwiftUI
import XCTest
@testable import Mergevale
```

Then append this class at the end of the file, after the closing brace of Task 7's `FeelMappingTests`:

```swift

/// The haptics of phase 5 spec section 4.2: a light tap for a merge, a medium one for a merge to tier 5 or 6, success
/// for a finished building, a warning for a refused tap, the strongest of a batch, and nothing for the other moments.
@MainActor
final class FeelHapticTests: XCTestCase {
    private let a = Coord(0, 0)
    private let b = Coord(1, 0)

    /// A merge into a piece of `tier`, by pick then tap unless `byDrag`.
    private func merge(tier: Int, byDrag: Bool = false) -> FeelEvent {
        .merged(from: a, into: b, item: Item(chain: .lumber, tier: tier), isNewDiscovery: false, byDrag: byDrag)
    }

    // MARK: One feel

    func testAMergeToTierTwoThreeOrFourIsALightTap() {
        for tier in 2...4 {
            XCTAssertEqual(FeelHaptic.kind(of: merge(tier: tier)), .lightTap, "tier \(tier)")
        }
    }

    func testAMergeToTierFiveOrSixIsAMediumTap() {
        XCTAssertEqual(FeelHaptic.kind(of: merge(tier: 5)), .mediumTap)
        XCTAssertEqual(FeelHaptic.kind(of: merge(tier: 6)), .mediumTap)
    }

    func testAMergeByDragFeelsTheSameAsAMergeByTap() {
        XCTAssertEqual(FeelHaptic.kind(of: merge(tier: 3, byDrag: true)), .lightTap)
        XCTAssertEqual(FeelHaptic.kind(of: merge(tier: 5, byDrag: true)), .mediumTap)
    }

    func testEveryRefusedTapIsAWarning() {
        for reason in [RefusedTap.boardFull, .outOfEnergy, .clockHolds] {
            XCTAssertEqual(FeelHaptic.kind(of: .refused(at: a, reason: reason)), .warning, "\(reason)")
        }
    }

    func testAFinishedBuildingIsASuccess() {
        XCTAssertEqual(FeelHaptic.kind(of: .buildingFinished(id: 3)), .success)
    }

    func testSpawnsSendsLandingsCoinsAndEnergyStartingHaveNoHaptic() {
        let quiet: [FeelEvent] = [
            .spawned(from: a, to: b, item: Item(chain: .lumber, tier: 1)),
            .sentToTown(from: a, item: Item(chain: .lumber, tier: 6)),
            .generatorLanded(chain: .stone, at: b),
            .coinsCollected(amount: 10, source: .building(id: 2)),
            .coinsCollected(amount: 25, source: .gift(buildingID: nil)),
            .energyStarted,
        ]
        for event in quiet {
            XCTAssertNil(FeelHaptic.kind(of: event), "\(event)")
        }
        XCTAssertNil(FeelHaptic.feedback(for: quiet))
    }

    // MARK: A batch

    func testAnEmptyBatchHasNoHaptic() {
        XCTAssertNil(FeelHaptic.strongest(in: []))
        XCTAssertNil(FeelHaptic.feedback(for: []))
    }

    func testABatchPlaysItsStrongestHaptic() {
        XCTAssertEqual(FeelHaptic.strongest(in: [.energyStarted, merge(tier: 3)]), .lightTap)
        XCTAssertEqual(FeelHaptic.strongest(in: [merge(tier: 2), merge(tier: 5)]), .mediumTap)
        XCTAssertEqual(FeelHaptic.strongest(in: [merge(tier: 6), .refused(at: a, reason: .boardFull)]), .warning)
        XCTAssertEqual(
            FeelHaptic.strongest(in: [.refused(at: a, reason: .outOfEnergy), .buildingFinished(id: 3), merge(tier: 6)]),
            .success
        )
    }

    // MARK: System feedback

    func testFeedbackIsTheSystemFeedbackOfTheStrongestKind() {
        XCTAssertEqual(FeelHaptic.feedback(for: [merge(tier: 3)]), FeelHaptic.Kind.lightTap.feedback)
        XCTAssertEqual(FeelHaptic.feedback(for: [merge(tier: 6)]), FeelHaptic.Kind.mediumTap.feedback)
        XCTAssertEqual(FeelHaptic.feedback(for: [.refused(at: a, reason: .outOfEnergy)]), .warning)
        XCTAssertEqual(FeelHaptic.feedback(for: [merge(tier: 3), .buildingFinished(id: 1)]), .success)
    }

    func testEachKindHasItsOwnSystemFeedback() {
        let all = FeelHaptic.Kind.allCases.map(\.feedback)
        for i in all.indices {
            for j in all.indices where i < j {
                XCTAssertNotEqual(all[i], all[j], "\(FeelHaptic.Kind.allCases[i]) and \(FeelHaptic.Kind.allCases[j])")
            }
        }
    }
}
```

- [ ] **Step 2: Run the haptic tests and see them fail**

Run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/FeelHapticTests 2>&1 | tail -30
```

Expected: the test target does not build. The tail lists `Cannot find 'FeelHaptic' in scope` several times, mixed with follow-on errors such as `Type 'Equatable' has no member 'lightTap'`. Then come `Testing cancelled because the build failed.`, `** TEST FAILED **`, and `The following build commands failed:` naming `FeelMappingTests.swift`.

- [ ] **Step 3: Write `FeelHaptic`**

Create `App/Feel/FeelHaptic.swift`:

```swift
import MergevaleCore
import SwiftUI

/// Which haptic a batch of feels plays (phase 5 spec section 4.2). Pure, so it is tested without a view. Kept apart from
/// `FeelMapping.swift` because `SensoryFeedback` comes from SwiftUI.
enum FeelHaptic {
    /// The haptics the game plays, weakest first, so the strongest of a batch is the largest.
    enum Kind: Comparable, CaseIterable, Sendable {
        /// A merge to tier 2, 3 or 4.
        case lightTap
        /// A merge to tier 5 or 6.
        case mediumTap
        /// A refused generator or basket tap (the spec's soft warning).
        case warning
        /// A finished building. The new town level card plays it too (`FeelDirector.levelMomentShown()`), and a
        /// delivered order will in 5B.
        case success

        /// The system feedback for this kind. The two taps differ in intensity as well as weight: on the iOS 27.2
        /// simulator every `SensoryFeedback.Weight` compares equal (checked 2026-12-13), so the weight alone may not
        /// tell them apart.
        var feedback: SensoryFeedback {
            switch self {
            case .lightTap:
                return .impact(weight: .light, intensity: 0.7)
            case .mediumTap:
                return .impact(weight: .medium, intensity: 1.0)
            case .warning:
                return .warning
            case .success:
                return .success
            }
        }
    }

    /// The lowest merged tier that plays the medium tap instead of the light one.
    static let mediumTapTier = 5

    /// The haptic one feel asks for, nil when it has none: spawns, sends, landings, coins and energy starting are felt
    /// through sound and motion only.
    static func kind(of event: FeelEvent) -> Kind? {
        switch event {
        case .merged(_, _, let item, _, _):
            return item.tier >= mediumTapTier ? .mediumTap : .lightTap
        case .refused:
            return .warning
        case .buildingFinished:
            return .success
        case .spawned, .sentToTown, .generatorLanded, .coinsCollected, .energyStarted:
            return nil
        }
    }

    /// The strongest haptic among `events`, nil when none asks for one. One action can log several feels, and
    /// `sensoryFeedback` plays once per change, so a batch plays only its strongest.
    static func strongest(in events: [FeelEvent]) -> Kind? {
        events.compactMap { kind(of: $0) }.max()
    }

    /// The system feedback for the strongest haptic among `events`, nil when there is none (an empty batch, or only
    /// moments without a haptic).
    static func feedback(for events: [FeelEvent]) -> SensoryFeedback? {
        strongest(in: events)?.feedback
    }
}
```

- [ ] **Step 4: Regenerate the project and see the haptic tests pass**

The new source file needs the project regenerated first. Run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/FeelHapticTests 2>&1 | tail -30
```

Expected: near the end, `Test Suite 'FeelHapticTests' passed` and `Executed 10 tests, with 0 failures (0 unexpected)`, then `** TEST SUCCEEDED **`.

- [ ] **Step 5: Commit the haptics**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Feel/FeelHaptic.swift AppTests/FeelMappingTests.swift && git commit -m "App: a haptic for each feel, the strongest of a batch" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```

- [ ] **Step 6: Write the failing motion tests**

Append this class at the end of `AppTests/FeelMappingTests.swift`, after the closing brace of `FeelHapticTests`:

```swift

/// The motion table of phase 5 spec section 4.1, row by row (the full motion and the Reduce Motion one for each moment),
/// and the size of the merge pop.
@MainActor
final class FeelMotionTests: XCTestCase {
    /// The full and the Reduce Motion version of `moment`.
    private func row(_ moment: FeelMotion.Moment) -> (full: FeelMotion.Motion, reduced: FeelMotion.Motion) {
        (FeelMotion.motion(for: moment, reduceMotion: false), FeelMotion.motion(for: moment, reduceMotion: true))
    }

    // MARK: The table

    func testAGeneratorTapArcsAndSquashesOrFadesInWithReduceMotion() {
        XCTAssertEqual(row(.generatorTap).full, .arcAndSquash)
        XCTAssertEqual(row(.generatorTap).reduced, .fadeIn)
    }

    func testARefusedTapShakesOrStaysStillWithReduceMotion() {
        XCTAssertEqual(row(.refusedTap).full, .shake)
        XCTAssertEqual(row(.refusedTap).reduced, FeelMotion.Motion.none)
    }

    func testAMergePullsAndPopsOrFadesInWithReduceMotion() {
        XCTAssertEqual(row(.merge).full, .pullAndPop)
        XCTAssertEqual(row(.merge).reduced, .fadeIn)
    }

    func testSendToTownFliesToTheTabOrFadesOutWithTheBadgeWithReduceMotion() {
        XCTAssertEqual(row(.sendToTown).full, .flyToTab)
        XCTAssertEqual(row(.sendToTown).reduced, .fadeOutWithBadge)
    }

    func testCollectingCoinsFliesThemAndRollsTheCountOrChangesItAtOnceWithReduceMotion() {
        XCTAssertEqual(row(.collectCoins).full, .coinFlightAndRoll)
        XCTAssertEqual(row(.collectCoins).reduced, .instantCount)
    }

    func testEnergyRefilledPulsesOrStaysStillWithReduceMotion() {
        XCTAssertEqual(row(.energyRefilled).full, .pulse)
        XCTAssertEqual(row(.energyRefilled).reduced, FeelMotion.Motion.none)
    }

    func testABuildingFinishedPuffsAndSettlesOrFadesWithReduceMotion() {
        XCTAssertEqual(row(.buildingFinished).full, .puffAndSettle)
        XCTAssertEqual(row(.buildingFinished).reduced, .fade)
    }

    func testANewTownLevelShowsTheCardWithConfettiOrWithoutWithReduceMotion() {
        XCTAssertEqual(row(.newLevel).full, .cardWithConfetti)
        XCTAssertEqual(row(.newLevel).reduced, .card)
    }

    func testTheIdleNudgeWigglesOrStaysStillWithReduceMotion() {
        XCTAssertEqual(row(.idleNudge).full, .wiggle)
        XCTAssertEqual(row(.idleNudge).reduced, FeelMotion.Motion.none)
    }

    func testEveryMomentMovesInFullAndChangesWithReduceMotion() {
        XCTAssertEqual(FeelMotion.Moment.allCases.count, 9, "one row per moment of the spec 4.1 table")
        for moment in FeelMotion.Moment.allCases {
            XCTAssertNotEqual(row(moment).full, FeelMotion.Motion.none, "\(moment)")
            XCTAssertNotEqual(row(moment).full, row(moment).reduced, "\(moment)")
        }
    }

    // MARK: The merge pop

    func testTheMergePopPeaksAtOnePointTwoForTierFour() {
        XCTAssertEqual(FeelMotion.mergePop(tier: 2), 1.16, accuracy: 0.0001)
        XCTAssertEqual(FeelMotion.mergePop(tier: 4), 1.20, accuracy: 0.0001)
        XCTAssertEqual(FeelMotion.mergePop(tier: 6), 1.24, accuracy: 0.0001)
    }

    func testAHigherTierPopsBigger() {
        for tier in 2...5 {
            XCTAssertGreaterThan(FeelMotion.mergePop(tier: tier + 1), FeelMotion.mergePop(tier: tier), "tier \(tier)")
        }
    }
}
```

- [ ] **Step 7: Run the motion tests and see them fail**

Run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/FeelMotionTests 2>&1 | tail -30
```

Expected: the test target does not build. The tail lists `Cannot find 'FeelMotion' in scope` several times, mixed with follow-on errors such as `Type 'Equatable' has no member 'wiggle'`. Then come `Testing cancelled because the build failed.`, `** TEST FAILED **`, and `The following build commands failed:` naming `FeelMappingTests.swift`.

- [ ] **Step 8: Write `FeelMotion`**

Check the top of `App/Feel/FeelMapping.swift`. Task 7 starts it with `import Foundation` and then `import MergevaleCore`. `CGFloat` comes from Foundation, so if `import Foundation` is missing, add it as the first line. Then append at the end of the file, after the closing brace of `FeelSound`:

```swift

/// Which motion each moment plays, in full and with Reduce Motion on (phase 5 spec section 4.1). Pure, so the table is
/// tested row by row without a view. The Board, Town and level card views ask it instead of deciding on their own.
enum FeelMotion {
    /// The moments of the spec 4.1 table.
    enum Moment: CaseIterable {
        /// A generator or bread basket tap dropped a piece.
        case generatorTap
        /// A generator or bread basket tap was refused.
        case refusedTap
        /// Two pieces merged.
        case merge
        /// A top tier piece went to the town.
        case sendToTown
        /// Coins came in from a cottage bubble or the Town Hall gift (orders in 5B).
        case collectCoins
        /// A new town level refilled the energy.
        case energyRefilled
        /// A town building finished.
        case buildingFinished
        /// The town reached a new level.
        case newLevel
        /// Ten seconds passed without a touch.
        case idleNudge
    }

    /// The motions the views know how to play.
    enum Motion: Equatable {
        /// The piece arcs from the generator to its cell, and the generator squashes a little.
        case arcAndSquash
        /// The piece fades in where it lands.
        case fadeIn
        /// The generator shakes once.
        case shake
        /// No motion. The banner tells it, as before phase 5.
        case none
        /// Both pieces pull together and the new piece pops with a small sparkle, bigger for a higher tier
        /// (`mergePop(tier:)`).
        case pullAndPop
        /// The piece flies toward the Town tab, which gets a number badge (phase 5 decision D8: the system tab bar
        /// cannot bounce, so the bounce waits for the 5C tab bar).
        case flyToTab
        /// The piece fades out and the Town tab gets its number badge.
        case fadeOutWithBadge
        /// Coins fly to the coin count, which rolls up.
        case coinFlightAndRoll
        /// The coin count changes at once.
        case instantCount
        /// The energy count pulses.
        case pulse
        /// A dust puff, and the building settles in.
        case puffAndSettle
        /// A plain fade.
        case fade
        /// The full screen level card with a short burst of confetti.
        case cardWithConfetti
        /// The same card without confetti.
        case card
        /// Two pieces that can merge wiggle once.
        case wiggle
    }

    /// The motion for `moment`: the spec 4.1 table's Full column, or its Reduce Motion column when `reduceMotion` is on.
    static func motion(for moment: Moment, reduceMotion: Bool) -> Motion {
        switch moment {
        case .generatorTap:
            return reduceMotion ? .fadeIn : .arcAndSquash
        case .refusedTap:
            return reduceMotion ? .none : .shake
        case .merge:
            return reduceMotion ? .fadeIn : .pullAndPop
        case .sendToTown:
            return reduceMotion ? .fadeOutWithBadge : .flyToTab
        case .collectCoins:
            return reduceMotion ? .instantCount : .coinFlightAndRoll
        case .energyRefilled:
            return reduceMotion ? .none : .pulse
        case .buildingFinished:
            return reduceMotion ? .fade : .puffAndSettle
        case .newLevel:
            return reduceMotion ? .card : .cardWithConfetti
        case .idleNudge:
            return reduceMotion ? .none : .wiggle
        }
    }

    /// The new piece's peak scale in a merge pop: 1.12 plus 0.02 for each tier, so a tier 4 piece peaks at 1.2 (the
    /// spec's "1.0 to 1.2 to 1.0") and a higher tier pops bigger (1.16 for tier 2, 1.24 for tier 6).
    static func mergePop(tier: Int) -> CGFloat {
        1.12 + 0.02 * CGFloat(tier)
    }
}
```

- [ ] **Step 9: See the motion tests pass, with Task 7's tests still passing**

Run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/FeelMappingTests -only-testing:MergevaleTests/FeelHapticTests -only-testing:MergevaleTests/FeelMotionTests 2>&1 | tail -30
```

Expected: the tail ends with `Test Suite 'FeelMotionTests' passed` and `Executed 12 tests, with 0 failures (0 unexpected)`. After that comes `Test Suite 'Selected tests' passed` with `Executed N tests, with 0 failures (0 unexpected)`, where N is 37 (15 FeelMappingTests from Task 7, 10 FeelHapticTests, 12 FeelMotionTests). Then `** TEST SUCCEEDED **`. The haptic and Task 7 suite lines scroll above the last 30 lines; a failure in either would show as a failure count above 0 in the totals.

- [ ] **Step 10: Commit the motion table**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Feel/FeelMapping.swift AppTests/FeelMappingTests.swift && git commit -m "App: the motion table for each moment, full and Reduce Motion" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```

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


### Task 10: BoardGeometry, the board's cell math in one testable place

The flights and pops of Task 11 need the center of any cell, but today the cell side, the gap, the centers and the drop cell lookup are private to `BoardView` (lines 17 and 95 to 124). This task moves them, unchanged, into `enum BoardGeometry` (contract) and points `BoardView` at it. Nothing on screen changes.

**Files:**
- Create: `App/Views/BoardGeometry.swift`
- Modify: `App/Views/BoardView.swift` (line 17 `gap`; line 25 the side; line 79 the drop cell; lines 91 to 124 the position and the private math)
- Test: `AppTests/BoardGeometryTests.swift` (new)

- [ ] **Step 1: Write the failing test**

Create `AppTests/BoardGeometryTests.swift`:

```swift
import MergevaleCore
import XCTest
@testable import Mergevale

/// The board's cell math, moved out of `BoardView` unchanged so the phase 5 flights and pops can find any cell's center
/// (spec section 4.1). A 46 point side is what a 361 point wide grid gets.
@MainActor
final class BoardGeometryTests: XCTestCase {
    func testTheCellSideIsTheLargestWholeSquareThatFitsTheWidth() {
        // (361 - 6 gaps of 6) / 7 = 46.4, so 46; the height alone would allow 61.
        XCTAssertEqual(BoardGeometry.side(for: CGSize(width: 361, height: 600)), 46)
    }

    func testTheCellSideFollowsTheHeightWhenTheHeightIsTighter() {
        // (400 - 8 gaps of 6) / 9 = 39.1, so 39; the width alone would allow 52.
        XCTAssertEqual(BoardGeometry.side(for: CGSize(width: 400, height: 400)), 39)
    }

    func testTheCellSideIsNeverLessThanOnePoint() {
        XCTAssertEqual(BoardGeometry.side(for: CGSize(width: 10, height: 10)), 1)
    }

    func testCellCentersStepByTheSideAndTheGap() {
        XCTAssertEqual(BoardGeometry.center(Coord(0, 0), side: 46), CGPoint(x: 23, y: 23))
        XCTAssertEqual(BoardGeometry.center(Coord(1, 2), side: 46), CGPoint(x: 75, y: 127))
        XCTAssertEqual(BoardGeometry.center(Coord(6, 8), side: 46), CGPoint(x: 335, y: 439))
    }

    func testAPointInsideACellGivesThatCell() {
        XCTAssertEqual(BoardGeometry.coord(at: CGPoint(x: 53, y: 149), side: 46), Coord(1, 2))
        XCTAssertEqual(BoardGeometry.coord(at: CGPoint(x: 0, y: 0), side: 46), Coord(0, 0))
        XCTAssertEqual(BoardGeometry.coord(at: CGPoint(x: 46, y: 46), side: 46), Coord(0, 0), "the far edge still counts")
    }

    func testEveryCellCenterGivesBackItsCell() {
        for c in Board.allCoords {
            XCTAssertEqual(BoardGeometry.coord(at: BoardGeometry.center(c, side: 46), side: 46), c)
        }
    }

    func testAPointInTheGapBetweenTwoCellsGivesNoCell() {
        XCTAssertNil(BoardGeometry.coord(at: CGPoint(x: 46.5, y: 23), side: 46), "just past the far edge of column 0")
        XCTAssertNil(BoardGeometry.coord(at: CGPoint(x: 49, y: 23), side: 46), "between columns 0 and 1")
        XCTAssertNil(BoardGeometry.coord(at: CGPoint(x: 23, y: 101), side: 46), "between rows 1 and 2")
    }

    func testAPointOutsideTheBoardGivesNoCell() {
        XCTAssertNil(BoardGeometry.coord(at: CGPoint(x: -1, y: 23), side: 46))
        XCTAssertNil(BoardGeometry.coord(at: CGPoint(x: 23, y: -0.5), side: 46))
        XCTAssertNil(BoardGeometry.coord(at: CGPoint(x: 370, y: 23), side: 46), "where an eighth column would be")
        XCTAssertNil(BoardGeometry.coord(at: CGPoint(x: 23, y: 480), side: 46), "where a tenth row would be")
    }
}
```

- [ ] **Step 2: Run it and see it fail**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/BoardGeometryTests 2>&1 | tail -30
```

Expected: the test target does not build. The tail lists `Cannot find 'BoardGeometry' in scope` once per use, then `Testing cancelled because the build failed.`, `** TEST FAILED **` and `The following build commands failed:` naming `BoardGeometryTests.swift`.

- [ ] **Step 3: Write BoardGeometry**

Create `App/Views/BoardGeometry.swift`. The math is the same as `BoardView`'s private `cellSide(for:)`, `center(_:_:)`, `coord(at:side:)` and `index(at:side:)`, line for line:

```swift
import MergevaleCore
import SwiftUI

/// Where the board's cells sit, as pure math the board view and the tests share. The flights and pops of phase 5 (spec
/// section 4.1) need the center of any cell, so the math lives here instead of inside `BoardView`. Cells are squares of
/// `side` points with `gap` points between them, laid out from the top left of the "board" coordinate space.
enum BoardGeometry {
    /// Space between two cells, in points.
    static let gap: CGFloat = 6

    /// The largest whole point square cell for which all 7 by 9 cells and their gaps fit both the width and the height of
    /// `size`, and never less than 1. `size` is the room for the grid alone: the banner and the tray padding are already
    /// taken off.
    static func side(for size: CGSize) -> CGFloat {
        let byWidth = (size.width - gap * CGFloat(Board.width - 1)) / CGFloat(Board.width)
        let byHeight = (size.height - gap * CGFloat(Board.height - 1)) / CGFloat(Board.height)
        return max(1, floor(min(byWidth, byHeight)))
    }

    /// The center of cell `c` in board space.
    static func center(_ c: Coord, side: CGFloat) -> CGPoint {
        CGPoint(x: middle(of: c.x, side: side), y: middle(of: c.y, side: side))
    }

    /// The cell under a point in board space. Nil outside the board or in the gap between two cells. A point exactly on a
    /// cell's far edge still counts as that cell.
    static func coord(at point: CGPoint, side: CGFloat) -> Coord? {
        guard let x = index(at: point.x, side: side), let y = index(at: point.y, side: side) else { return nil }
        let c = Coord(x, y)
        return Board.contains(c) ? c : nil
    }

    /// The middle of column or row `index`, measured from the board's top left.
    private static func middle(of index: Int, side: CGFloat) -> CGFloat {
        CGFloat(index) * (side + gap) + side / 2
    }

    /// The column or row under one coordinate, nil when it falls in a gap or before the board.
    private static func index(at value: CGFloat, side: CGFloat) -> Int? {
        guard value >= 0 else { return nil }
        let step = side + gap
        let i = Int(floor(value / step))
        return value - CGFloat(i) * step <= side ? i : nil
    }
}
```

- [ ] **Step 4: Run it and see it pass**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/BoardGeometryTests 2>&1 | tail -30
```

Expected: `Executed 8 tests, with 0 failures` and `** TEST SUCCEEDED **`.

- [ ] **Step 5: Point BoardView at BoardGeometry**

In `App/Views/BoardView.swift`, make four edits.

Replace (lines 16 to 18):

```swift
    @GestureState private var drag: DragInfo?
    private let gap: CGFloat = 6
    private let bannerGap: CGFloat = 8
```

with:

```swift
    @GestureState private var drag: DragInfo?
    private let bannerGap: CGFloat = 8
```

Replace (line 25):

```swift
            let side = cellSide(for: CGSize(
```

with:

```swift
            let side = BoardGeometry.side(for: CGSize(
```

Replace (line 79):

```swift
                        guard model.state.board[c] != nil, let target = coord(at: value.location, side: side) else { return }
```

with:

```swift
                        guard model.state.board[c] != nil,
                              let target = BoardGeometry.coord(at: value.location, side: side) else { return }
```

Replace everything from line 91 to the end of the file:

```swift
            .position(x: center(c.x, side), y: center(c.y, side))
            .zIndex(dragged ? 1 : 0)
    }

    /// The largest square cell that fits both the width and the height.
    private func cellSide(for size: CGSize) -> CGFloat {
        let byWidth = (size.width - gap * CGFloat(Board.width - 1)) / CGFloat(Board.width)
        let byHeight = (size.height - gap * CGFloat(Board.height - 1)) / CGFloat(Board.height)
        return max(1, floor(min(byWidth, byHeight)))
    }

    private func length(_ count: Int, _ side: CGFloat) -> CGFloat {
        CGFloat(count) * side + CGFloat(count - 1) * gap
    }

    private func center(_ index: Int, _ side: CGFloat) -> CGFloat {
        CGFloat(index) * (side + gap) + side / 2
    }

    /// The cell under a point in board space. Nil outside the board or in the gap between two cells.
    private func coord(at point: CGPoint, side: CGFloat) -> Coord? {
        guard let x = index(at: point.x, side: side), let y = index(at: point.y, side: side) else { return nil }
        let c = Coord(x, y)
        return Board.contains(c) ? c : nil
    }

    /// The column or row under one coordinate, nil when it falls in a gap or before the board.
    private func index(at value: CGFloat, side: CGFloat) -> Int? {
        guard value >= 0 else { return nil }
        let step = side + gap
        let i = Int(floor(value / step))
        return value - CGFloat(i) * step <= side ? i : nil
    }
}
```

with:

```swift
            .position(BoardGeometry.center(c, side: side))
            .zIndex(dragged ? 1 : 0)
    }

    /// The length of `count` cells of `side` points and the gaps between them.
    private func length(_ count: Int, _ side: CGFloat) -> CGFloat {
        CGFloat(count) * side + CGFloat(count - 1) * BoardGeometry.gap
    }
}
```

- [ ] **Step 6: Run the whole app suite**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test 2>&1 | tail -30
```

Expected: `** TEST SUCCEEDED **` with 0 failures; the count is the count after Task 9 plus the 8 new tests. The board looks the same: the same `side`, centers and drop cells as before, now from one place.

- [ ] **Step 7: Commit**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Views/BoardGeometry.swift App/Views/BoardView.swift AppTests/BoardGeometryTests.swift && git commit -m "App: board cell math moves into BoardGeometry" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```

### Task 11: Board motion

The board plays its four moments from spec 4.1, each with its Reduce Motion version taken from `FeelMotion` (Task 8): a generator tap (the piece arcs in and the generator squashes; reduced: the piece fades in), a refused tap (the generator shakes once; reduced: nothing, the banner as today), a merge (by tap, copies of the two lower pieces pull together, then the new piece pops to `FeelMotion.mergePop(tier:)` with a sparkle; by drag, only the pop and the sparkle; reduced: the new piece fades in) and send to town (a copy flies off and fades; reduced: it fades out where it was). A basket's last piece lands in the basket's own cell (`from == to`), so it pops in place.

How it works: a pure planner, `BoardMotion.plan(for:after:side:reduceMotion:)`, turns the feels past the view's cursor into a `BoardMotionPlan`: a `CellMotion` per moving cell and a list of `BoardGhost`s (piece copies and sparkles drawn over the cells). `BoardView` keeps `@State` cursor, `visible`, `motions` and `ghosts`. Each cell is wrapped in a `KeyframeAnimator` keyed on its motion's id, which hands `CellView` a `PiecePose` for the picture and badge only. The tile, its border, its tap area and its accessibility element never move, the picture takes no taps, and no `.animation(_:value:)` is tied to board state. A cell's motion is removed just after it ends, so a cell is drawn above the others only while its piece flies. The animator's value starts and ends at 1, which is the rest pose, so a motion that is missed, cut short or replaced leaves the piece simply showing. Ghosts never take taps, are hidden from VoiceOver and are removed after `BoardMotion.longestSeconds`. The board state changes at once as it does today; motion only draws on top.

Send to town, choice: the copy flies inside the board's own coordinate space toward `BoardMotion.townward(side:)` (half a cell below the board, three quarters across, which is the Town tab's side of the bar) and fades on the way. It does not fly in a RootView overlay. Why: an overlay would need the grid's global frame passed up to RootView through a new observable or preference, and RootView is already changed by Tasks 9, 13, 14 and 16. The end point is an estimate either way (D8: there is no tab bar frame API, and the iOS 26 floating bar sits elsewhere). The copy fades out before it reaches the bar, so a board-local flight looks the same with no new plumbing. The Town tab badge that says where the piece went is Task 14's.

**Files:**
- Create: `App/Feel/BoardMotion.swift` (`CellMotion`, `PiecePose`, `View.piecePose(_:)`, `BoardGhost`, `BoardMotionPlan`, `BoardMotion`)
- Create: `App/Views/Sparkle.swift`
- Create: `App/Views/BoardGhostView.swift`
- Modify: `App/Views/CellView.swift` (lines 8 to 12 the stored properties; lines 62 to 64 the end of `picture`, which also stops taking taps; lines 76 to 77 the end of `badge`)
- Modify: `App/Views/BoardView.swift` (the whole file, as Task 10 left it)
- Test: `AppTests/BoardMotionTests.swift` (new)

- [ ] **Step 1: Write the failing test**

Create `AppTests/BoardMotionTests.swift`:

```swift
import MergevaleCore
import XCTest
@testable import Mergevale

/// The board's motion plans (phase 5 spec section 4.1, and section 10's "Reduce Motion versions of each moment"): which
/// cells move and how for each board feel, with full motion and with Reduce Motion, and that every motion ends with the
/// piece at rest. Cells are 46 points, so the centers of two neighbors are 52 points apart.
@MainActor
final class BoardMotionTests: XCTestCase {
    private let side: CGFloat = 46
    private let toolShed = Coord(2, 8)
    private let twig = Item(chain: .lumber, tier: 1)
    private let boardStack = Item(chain: .lumber, tier: 3)
    private let beam = Item(chain: .lumber, tier: 4)
    private let wall = Item(chain: .lumber, tier: 6)

    /// The plan for `events`, numbered from 1, with the cursor at 0.
    private func plan(_ events: [FeelEvent], reduceMotion: Bool = false) -> BoardMotionPlan {
        BoardMotion.plan(for: feels(events), after: 0, side: side, reduceMotion: reduceMotion)
    }

    /// `events` as feels numbered from 1.
    private func feels(_ events: [FeelEvent]) -> [Feel] {
        events.enumerated().map { Feel(id: $0.offset + 1, event: $0.element) }
    }

    // MARK: Generator tap

    func testAGeneratorTapFliesThePieceInFromTheGeneratorAndSquashesTheGenerator() {
        let p = plan([.spawned(from: toolShed, to: Coord(1, 7), item: twig)])
        XCTAssertEqual(p.cells, [
            Coord(1, 7): CellMotion(id: 1, kind: .arrive(from: CGSize(width: 52, height: 52))),
            toolShed: CellMotion(id: 1, kind: .squash),
        ])
        XCTAssertEqual(p.ghosts, [])
    }

    func testWithReduceMotionASpawnedPieceOnlyFadesIn() {
        let p = plan([.spawned(from: toolShed, to: Coord(1, 7), item: twig)], reduceMotion: true)
        XCTAssertEqual(p.cells, [Coord(1, 7): CellMotion(id: 1, kind: .fadeIn)])
        XCTAssertEqual(p.ghosts, [])
    }

    func testABasketsLastPieceLandsInTheBasketsOwnCellAndPopsInPlace() {
        let flour = Item(chain: .bakery, tier: 2)
        let p = plan([.spawned(from: Coord(3, 3), to: Coord(3, 3), item: flour)])
        XCTAssertEqual(p.cells, [Coord(3, 3): CellMotion(id: 1, kind: .pop(peak: FeelMotion.mergePop(tier: 2), delay: 0))])
        XCTAssertEqual(p.ghosts, [])
    }

    // MARK: Refused tap

    func testARefusedTapShakesTheGeneratorAndWithReduceMotionNothingMoves() {
        for reason in [RefusedTap.boardFull, .outOfEnergy, .clockHolds] {
            XCTAssertEqual(plan([.refused(at: toolShed, reason: reason)]).cells, [toolShed: CellMotion(id: 1, kind: .shake)])
            XCTAssertTrue(plan([.refused(at: toolShed, reason: reason)], reduceMotion: true).isEmpty, "the banner alone tells it")
        }
    }

    // MARK: Merge

    func testATapMergePullsTwoCopiesOfTheLowerPieceTogetherThenPopsWithASparkle() {
        let p = plan([.merged(from: Coord(1, 1), into: Coord(3, 1), item: beam, isNewDiscovery: false, byDrag: false)])
        XCTAssertEqual(p.cells, [
            Coord(3, 1): CellMotion(id: 1, kind: .pop(peak: FeelMotion.mergePop(tier: 4), delay: BoardMotion.pullSeconds)),
        ])
        // The centers are (75, 75) and (179, 75); the copies meet a quarter of the way from the target to the source.
        let source = CGPoint(x: 75, y: 75)
        let target = CGPoint(x: 179, y: 75)
        let meet = CGPoint(x: 153, y: 75)
        let pull = BoardMotion.pullSeconds
        XCTAssertEqual(p.ghosts.map(\.kind), [
            .piece(item: boardStack, from: source, to: meet, seconds: pull, endScale: 1, fades: false),
            .piece(item: boardStack, from: target, to: meet, seconds: pull, endScale: 1, fades: false),
            .sparkle(at: target, tier: 4, delay: pull),
        ])
        XCTAssertEqual(Set(p.ghosts.map(\.id)).count, 3, "each ghost has its own id")
    }

    func testADragMergeOnlyPopsWithASparkleSinceTheFingerBroughtThePieceOver() {
        let p = plan([.merged(from: Coord(1, 1), into: Coord(3, 1), item: beam, isNewDiscovery: true, byDrag: true)])
        XCTAssertEqual(p.cells, [Coord(3, 1): CellMotion(id: 1, kind: .pop(peak: FeelMotion.mergePop(tier: 4), delay: 0))])
        XCTAssertEqual(p.ghosts.map(\.kind), [.sparkle(at: CGPoint(x: 179, y: 75), tier: 4, delay: 0)])
    }

    func testWithReduceMotionAMergedPieceOnlyFadesIn() {
        for byDrag in [false, true] {
            let merged = FeelEvent.merged(from: Coord(1, 1), into: Coord(3, 1), item: beam, isNewDiscovery: false, byDrag: byDrag)
            let p = plan([merged], reduceMotion: true)
            XCTAssertEqual(p.cells, [Coord(3, 1): CellMotion(id: 1, kind: .fadeIn)])
            XCTAssertEqual(p.ghosts, [])
        }
    }

    // MARK: Send to town

    func testASentPieceFliesOffTowardTheTownTabShrinkingAndFading() {
        let p = plan([.sentToTown(from: Coord(1, 1), item: wall)])
        XCTAssertEqual(p.cells, [:])
        XCTAssertEqual(p.ghosts.map(\.kind), [
            .piece(
                item: wall, from: CGPoint(x: 75, y: 75), to: CGPoint(x: 268.5, y: 485),
                seconds: BoardMotion.flySeconds, endScale: 0.4, fades: true
            ),
        ])
    }

    func testWithReduceMotionASentPieceFadesOutWhereItWas() {
        let p = plan([.sentToTown(from: Coord(1, 1), item: wall)], reduceMotion: true)
        XCTAssertEqual(p.cells, [:])
        XCTAssertEqual(p.ghosts.map(\.kind), [
            .piece(
                item: wall, from: CGPoint(x: 75, y: 75), to: CGPoint(x: 75, y: 75),
                seconds: BoardMotion.fadeSeconds, endScale: 1, fades: true
            ),
        ])
    }

    func testTheTownwardPointIsOnTheTownTabsSideJustBelowTheBoard() {
        // The board is 7 * 46 + 6 * 6 = 358 points wide and 9 * 46 + 8 * 6 = 462 points tall.
        XCTAssertEqual(BoardMotion.townward(side: side), CGPoint(x: 268.5, y: 485))
    }

    // MARK: Other feels and the cursor

    func testTownMomentsAndGeneratorLandingsMoveNothingOnTheBoard() {
        let p = plan([
            .generatorLanded(chain: .stone, at: Coord(0, 0)),
            .coinsCollected(amount: 20, source: .building(id: 1)),
            .buildingFinished(id: 1),
            .energyStarted,
        ])
        XCTAssertTrue(p.isEmpty)
    }

    func testFeelsAtOrBeforeTheCursorDoNotPlayAgain() {
        let log = feels([.refused(at: toolShed, reason: .boardFull), .refused(at: Coord(0, 0), reason: .boardFull)])
        XCTAssertEqual(
            BoardMotion.plan(for: log, after: 1, side: side, reduceMotion: false).cells,
            [Coord(0, 0): CellMotion(id: 2, kind: .shake)]
        )
        XCTAssertTrue(BoardMotion.plan(for: log, after: 2, side: side, reduceMotion: false).isEmpty)
    }

    func testALaterFeelReplacesAnEarlierMotionInTheSameCell() {
        let p = plan([
            .spawned(from: toolShed, to: Coord(1, 7), item: twig),
            .refused(at: toolShed, reason: .boardFull),
        ])
        XCTAssertEqual(p.cells[toolShed], CellMotion(id: 2, kind: .shake))
        XCTAssertEqual(p.cells[Coord(1, 7)]?.id, 1)
    }

    // MARK: Poses

    func testEveryCellMotionEndsWithThePieceAtRest() {
        let kinds: [CellMotion.Kind] = [
            .arrive(from: CGSize(width: 52, height: 52)), .squash, .shake, .pop(peak: 1.2, delay: 0.16), .fadeIn,
        ]
        for kind in kinds {
            XCTAssertEqual(kind.pose(at: 1), .still, "\(kind)")
        }
    }

    func testAnArrivingPieceStartsSmallOnTheGeneratorAndOnlyItsCellIsRaised() {
        let arrive = CellMotion.Kind.arrive(from: CGSize(width: 52, height: 52))
        XCTAssertEqual(arrive.pose(at: 0), PiecePose(offset: CGSize(width: 52, height: 52), scaleX: 0.4, scaleY: 0.4))
        XCTAssertTrue(arrive.raisesCell)
        XCTAssertFalse(CellMotion.Kind.squash.raisesCell)
        XCTAssertFalse(CellMotion.Kind.pop(peak: 1.2, delay: 0).raisesCell)
    }

    func testAPopAfterAPullHidesTheNewPieceUntilTheCopiesMeetThenPeaksHalfwayThroughThePop() {
        let pop = CellMotion.Kind.pop(peak: 1.2, delay: BoardMotion.pullSeconds)
        XCTAssertEqual(pop.duration, BoardMotion.pullSeconds + BoardMotion.popSeconds, accuracy: 0.0001)
        XCTAssertEqual(pop.pose(at: 0).opacity, 0)
        let halfway = pop.pose(at: (BoardMotion.pullSeconds + BoardMotion.popSeconds / 2) / pop.duration)
        XCTAssertEqual(halfway.opacity, 1)
        XCTAssertEqual(halfway.scaleX, 1.2, accuracy: 0.001)
    }

    func testWithReduceMotionAPieceFadesInFromNothing() {
        XCTAssertEqual(CellMotion.Kind.fadeIn.pose(at: 0).opacity, 0)
        XCTAssertEqual(CellMotion.Kind.fadeIn.pose(at: 0.5).opacity, 0.5)
    }

    func testAPieceCopyStartsWhereItLeftAndIsGoneOnceItArrives() {
        let flight = BoardGhost.Kind.piece(
            item: wall, from: CGPoint(x: 75, y: 75), to: CGPoint(x: 268.5, y: 485), seconds: 0.45, endScale: 0.4, fades: true
        )
        XCTAssertEqual(flight.piecePose(at: 0), .still)
        XCTAssertEqual(flight.piecePose(at: 1).opacity, 0)
        let pull = BoardGhost.Kind.piece(
            item: boardStack, from: CGPoint(x: 75, y: 75), to: CGPoint(x: 153, y: 75), seconds: 0.16, endScale: 1, fades: false
        )
        XCTAssertEqual(pull.piecePose(at: 0.99).opacity, 1, "a pulling copy stays solid until it meets the other")
        XCTAssertEqual(pull.piecePose(at: 1).opacity, 0)
    }
}
```

- [ ] **Step 2: Run it and see it fail**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/BoardMotionTests 2>&1 | tail -30
```

Expected: the test target does not build. The tail lists `Cannot find 'CellMotion' in scope`, `Cannot find 'BoardMotion' in scope`, `Cannot find 'BoardGhost' in scope` and `Cannot find 'PiecePose' in scope`, then `Testing cancelled because the build failed.`, `** TEST FAILED **` and `The following build commands failed:` naming `BoardMotionTests.swift`.

- [ ] **Step 3: Write the planner**

Create `App/Feel/BoardMotion.swift`:

```swift
import MergevaleCore
import SwiftUI

/// How a piece moves inside its cell for one board moment (phase 5 spec section 4.1). The tile, its border and its tap
/// area stay where they are; only the picture and its badge move. Every kind ends with the piece at rest, so a motion
/// that is cut short, or never starts, leaves the piece simply showing.
struct CellMotion: Equatable, Sendable {
    /// The feel that started it. A new id plays the motion again, even when the kind is the same.
    let id: Int
    /// How the piece moves.
    let kind: Kind

    /// The kinds of cell motion.
    enum Kind: Equatable, Sendable {
        /// The piece flies in from `from` away (the generator's center minus this cell's center) along an arc, growing
        /// from small to full size.
        case arrive(from: CGSize)
        /// The generator squashes a little as it drops a piece.
        case squash
        /// The generator shakes once: the tap was refused.
        case shake
        /// The piece stays hidden for `delay` seconds while the two merging copies pull together, then pops up to `peak`
        /// times its size and back.
        case pop(peak: CGFloat, delay: Double)
        /// The piece fades in: the Reduce Motion version of a spawn or a merge.
        case fadeIn
    }
}

/// A piece's offset, scale and opacity at one moment of a motion.
struct PiecePose: Equatable, Sendable {
    /// How far the piece is from its place, in points.
    var offset: CGSize = .zero
    /// The piece's width as a share of its size at rest.
    var scaleX: CGFloat = 1
    /// The piece's height as a share of its size at rest.
    var scaleY: CGFloat = 1
    /// How much of the piece shows, from 0 (none) to 1.
    var opacity: Double = 1

    /// The piece in place at full size.
    static let still = PiecePose()
}

extension View {
    /// Squashes, moves and fades this picture by `pose`, around its own center.
    func piecePose(_ pose: PiecePose) -> some View {
        scaleEffect(x: pose.scaleX, y: pose.scaleY)
            .offset(pose.offset)
            .opacity(pose.opacity)
    }
}

extension CellMotion.Kind {
    /// How long the motion runs, in seconds.
    var duration: Double {
        switch self {
        case .arrive: return BoardMotion.arriveSeconds
        case .squash: return BoardMotion.squashSeconds
        case .shake: return BoardMotion.shakeSeconds
        case .pop(_, let delay): return delay + BoardMotion.popSeconds
        case .fadeIn: return BoardMotion.fadeSeconds
        }
    }

    /// True for a piece that flies over other cells, so its cell is drawn above them.
    var raisesCell: Bool {
        if case .arrive = self { return true }
        return false
    }

    /// Where the piece is when `progress` of the motion has run: 0 at the start, 1 (or more) at the end, where every kind
    /// is at rest.
    func pose(at progress: Double) -> PiecePose {
        guard progress < 1 else { return .still }
        let t = CGFloat(max(0, progress))
        switch self {
        case .arrive(let from):
            let eased = 1 - (1 - t) * (1 - t)
            let lift = BoardMotion.arcLift(for: from)
            let scale = 0.4 + 0.6 * eased
            return PiecePose(
                offset: CGSize(width: from.width * (1 - eased), height: from.height * (1 - eased) - lift * 4 * t * (1 - t)),
                scaleX: scale,
                scaleY: scale
            )
        case .squash:
            let amount = sin(CGFloat.pi * t)
            return PiecePose(scaleX: 1 + 0.08 * amount, scaleY: 1 - 0.1 * amount)
        case .shake:
            return PiecePose(offset: CGSize(width: 7 * sin(t * 6 * CGFloat.pi) * (1 - t), height: 0))
        case .pop(let peak, let delay):
            let seconds = t * CGFloat(duration)
            guard seconds >= CGFloat(delay) else { return PiecePose(opacity: 0) }
            let u = min(1, (seconds - CGFloat(delay)) / CGFloat(BoardMotion.popSeconds))
            let scale = 1 + (peak - 1) * sin(CGFloat.pi * u)
            return PiecePose(scaleX: scale, scaleY: scale)
        case .fadeIn:
            return PiecePose(opacity: Double(t))
        }
    }
}

/// A short lived picture drawn above the cells for one moment: a copy of a piece that moves and then goes, or a sparkle.
/// It is drawn from the feel itself, because the board has already changed when the view sees the feel.
struct BoardGhost: Equatable, Identifiable, Sendable {
    /// The feel that made a ghost and its place among that feel's ghosts, so every ghost has its own id.
    struct Key: Hashable, Sendable {
        /// The feel's id.
        let feel: Int
        /// 0 for the feel's first ghost, 1 for its second, and so on.
        let slot: Int
    }

    /// Which feel made it, and which of that feel's ghosts it is.
    let id: Key
    /// What it draws and how it moves.
    let kind: Kind

    /// The kinds of ghost.
    enum Kind: Equatable, Sendable {
        /// A copy of `item` going from `from` to `to` (board points) in `seconds`, shrinking to `endScale` and fading on the
        /// way when `fades` is true. It is gone once it gets there.
        case piece(item: Item, from: CGPoint, to: CGPoint, seconds: Double, endScale: CGFloat, fades: Bool)
        /// A small burst of sparkles at `at` for a merge to `tier`, starting after `delay` seconds.
        case sparkle(at: CGPoint, tier: Int, delay: Double)
    }
}

extension BoardGhost.Kind {
    /// How long the ghost waits before it starts, in seconds.
    var delay: Double {
        switch self {
        case .piece: return 0
        case .sparkle(_, _, let delay): return delay
        }
    }

    /// How long the ghost runs once it starts, in seconds.
    var seconds: Double {
        switch self {
        case .piece(_, _, _, let seconds, _, _): return seconds
        case .sparkle: return BoardMotion.sparkleSeconds
        }
    }

    /// For a piece copy: how far it has moved from its start, its size and how much of it shows when `progress` (0 to 1)
    /// of its run has played. It shrinks toward its end size, fades on the way when it fades, and is gone once it gets
    /// there. The easing comes from the animation's timing curve. A sparkle draws itself from the progress, so it gets
    /// the rest pose.
    func piecePose(at progress: Double) -> PiecePose {
        guard case .piece(_, let from, let to, _, let endScale, let fades) = self else { return .still }
        guard progress < 1 else { return PiecePose(opacity: 0) }
        let t = CGFloat(max(0, progress))
        let scale = 1 + (endScale - 1) * t
        return PiecePose(
            offset: CGSize(width: (to.x - from.x) * t, height: (to.y - from.y) * t),
            scaleX: scale,
            scaleY: scale,
            opacity: fades ? Double(1 - t) : 1
        )
    }
}

/// The motion for a batch of feels: the cells that move and the ghosts to draw over them.
struct BoardMotionPlan: Equatable {
    /// The motion of each cell that moves.
    var cells: [Coord: CellMotion] = [:]
    /// The copies and sparkles to draw over the cells, in order.
    var ghosts: [BoardGhost] = []

    /// True when nothing on the board moves.
    var isEmpty: Bool { cells.isEmpty && ghosts.isEmpty }
}

/// Turns the game's feels into board motion (phase 5 spec section 4.1), as pure math the tests can check. The full or the
/// Reduce Motion version of each moment comes from `FeelMotion`. The board view keeps a cursor and hands over the feels
/// past it; the model and the board state never wait for any of this.
enum BoardMotion {
    /// A spawned piece's flight from the generator to its cell, in seconds.
    static let arriveSeconds: Double = 0.32
    /// The generator's squash as it drops a piece.
    static let squashSeconds: Double = 0.24
    /// The refused generator's shake.
    static let shakeSeconds: Double = 0.36
    /// The two copies of a tap merge pulling together, before the new piece pops.
    static let pullSeconds: Double = 0.16
    /// The new piece's pop, after any pull.
    static let popSeconds: Double = 0.3
    /// Every Reduce Motion fade, in or out.
    static let fadeSeconds: Double = 0.2
    /// A piece sent to the town flying off the board.
    static let flySeconds: Double = 0.45
    /// The sparkle burst over a merged piece.
    static let sparkleSeconds: Double = 0.45
    /// Longer than any motion above with its delay, after which the view removes the ghosts.
    static let longestSeconds: Double = 0.8
    /// How far the target's copy in a tap merge moves toward the moving one, as a share of the distance between them, so
    /// both pieces pull together (spec 4.1).
    static let meetShare: CGFloat = 0.25

    /// The motion for the feels past `cursor`, in order; a later feel replaces an earlier one's motion in the same cell.
    /// `side` is the cell side in points.
    static func plan(for feels: [Feel], after cursor: Int, side: CGFloat, reduceMotion: Bool) -> BoardMotionPlan {
        var plan = BoardMotionPlan()
        for feel in feels where feel.id > cursor {
            add(feel, to: &plan, side: side, reduceMotion: reduceMotion)
        }
        return plan
    }

    /// Where a piece sent to the town heads: half a cell past the board's bottom edge, three quarters of the way across,
    /// which is the Town tab's side of the two tab bar. An estimate, since the system tab bar gives no position (phase 5A
    /// decision D8); the piece fades out before it gets there.
    static func townward(side: CGFloat) -> CGPoint {
        let corner = BoardGeometry.center(Coord(Board.width - 1, Board.height - 1), side: side)
        return CGPoint(x: (corner.x + side / 2) * 0.75, y: corner.y + side)
    }

    /// How far a piece arriving at `to` starts from its cell: the center of `from` minus the center of `to`.
    static func offset(from: Coord, to: Coord, side: CGFloat) -> CGSize {
        let start = BoardGeometry.center(from, side: side)
        let end = BoardGeometry.center(to, side: side)
        return CGSize(width: start.x - end.x, height: start.y - end.y)
    }

    /// How high a flying piece arcs above the straight line: more for a longer flight, from 24 to 90 points.
    static func arcLift(for offset: CGSize) -> CGFloat {
        min(max(hypot(offset.width, offset.height) * 0.3, 24), 90)
    }

    /// Adds one feel's motion to `plan`. Town feels and generator landings move nothing on the board: spec 4.1 gives a
    /// landing no motion, and the town's moments play on the Town tab.
    private static func add(_ feel: Feel, to plan: inout BoardMotionPlan, side: CGFloat, reduceMotion: Bool) {
        let id = feel.id
        switch feel.event {
        case .spawned(let from, let to, let item):
            switch FeelMotion.motion(for: .generatorTap, reduceMotion: reduceMotion) {
            case .arcAndSquash where from == to:
                // A bread basket's last piece lands in the basket's own cell: nothing to fly, so it pops in place.
                plan.cells[to] = CellMotion(id: id, kind: .pop(peak: FeelMotion.mergePop(tier: item.tier), delay: 0))
            case .arcAndSquash:
                plan.cells[to] = CellMotion(id: id, kind: .arrive(from: offset(from: from, to: to, side: side)))
                plan.cells[from] = CellMotion(id: id, kind: .squash)
            case .fadeIn:
                plan.cells[to] = CellMotion(id: id, kind: .fadeIn)
            default:
                break
            }
        case .refused(let at, _):
            if FeelMotion.motion(for: .refusedTap, reduceMotion: reduceMotion) == .shake {
                plan.cells[at] = CellMotion(id: id, kind: .shake)
            }
        case .merged(let from, let into, let item, _, let byDrag):
            switch FeelMotion.motion(for: .merge, reduceMotion: reduceMotion) {
            case .pullAndPop:
                addMerge(id: id, from: from, into: into, item: item, byDrag: byDrag, to: &plan, side: side)
            case .fadeIn:
                plan.cells[into] = CellMotion(id: id, kind: .fadeIn)
            default:
                break
            }
        case .sentToTown(let from, let item):
            let start = BoardGeometry.center(from, side: side)
            switch FeelMotion.motion(for: .sendToTown, reduceMotion: reduceMotion) {
            case .flyToTab:
                let flight = BoardGhost.Kind.piece(
                    item: item, from: start, to: townward(side: side), seconds: flySeconds, endScale: 0.4, fades: true
                )
                plan.ghosts.append(BoardGhost(id: BoardGhost.Key(feel: id, slot: 0), kind: flight))
            case .fadeOutWithBadge:
                let fade = BoardGhost.Kind.piece(
                    item: item, from: start, to: start, seconds: fadeSeconds, endScale: 1, fades: true
                )
                plan.ghosts.append(BoardGhost(id: BoardGhost.Key(feel: id, slot: 0), kind: fade))
            default:
                break
            }
        case .generatorLanded, .coinsCollected, .buildingFinished, .energyStarted:
            break
        }
    }

    /// A full motion merge. By tap, copies of the two lower pieces pull together, then the new piece pops with a sparkle.
    /// By drag, the finger already brought the piece over the target, so the new piece only pops.
    private static func addMerge(
        id: Int, from: Coord, into: Coord, item: Item, byDrag: Bool, to plan: inout BoardMotionPlan, side: CGFloat
    ) {
        let peak = FeelMotion.mergePop(tier: item.tier)
        let target = BoardGeometry.center(into, side: side)
        guard !byDrag, from != into, item.tier > 1 else {
            plan.cells[into] = CellMotion(id: id, kind: .pop(peak: peak, delay: 0))
            plan.ghosts.append(
                BoardGhost(id: BoardGhost.Key(feel: id, slot: 0), kind: .sparkle(at: target, tier: item.tier, delay: 0))
            )
            return
        }
        let source = BoardGeometry.center(from, side: side)
        let meet = CGPoint(x: target.x + (source.x - target.x) * meetShare, y: target.y + (source.y - target.y) * meetShare)
        let lower = Item(chain: item.chain, tier: item.tier - 1)
        plan.cells[into] = CellMotion(id: id, kind: .pop(peak: peak, delay: pullSeconds))
        plan.ghosts += [
            BoardGhost(
                id: BoardGhost.Key(feel: id, slot: 0),
                kind: .piece(item: lower, from: source, to: meet, seconds: pullSeconds, endScale: 1, fades: false)
            ),
            BoardGhost(
                id: BoardGhost.Key(feel: id, slot: 1),
                kind: .piece(item: lower, from: target, to: meet, seconds: pullSeconds, endScale: 1, fades: false)
            ),
            BoardGhost(id: BoardGhost.Key(feel: id, slot: 2), kind: .sparkle(at: target, tier: item.tier, delay: pullSeconds)),
        ]
    }
}
```

- [ ] **Step 4: Run it and see it pass**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/BoardMotionTests 2>&1 | tail -30
```

Expected: `Executed 18 tests, with 0 failures` and `** TEST SUCCEEDED **`.

- [ ] **Step 5: Commit the planner**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Feel/BoardMotion.swift AppTests/BoardMotionTests.swift && git commit -m "App: board motion plans for each board feel, full and Reduce Motion" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```

- [ ] **Step 6: Add the sparkle and the ghost view**

Create `App/Views/Sparkle.swift`:

```swift
import SwiftUI

/// A small burst of sparkles over a piece that was just merged (phase 5 spec section 4.1): a few gold and orange stars fly
/// out from the middle of the cell, grow, then shrink and fade. A higher tier sends them a little farther. Decorative:
/// hidden from VoiceOver and never takes a tap.
struct Sparkle: View {
    /// The tier of the merged piece.
    let tier: Int
    /// The cell side, in points.
    let side: CGFloat
    /// How far the burst has run: 0 at the start, where nothing shows yet, and 1 at the end, where it is gone.
    let progress: Double

    /// How many stars one burst has.
    static let count = 6

    var body: some View {
        let reach = Self.reach(tier: tier, side: side) * CGFloat(min(max(progress, 0), 1))
        ZStack {
            ForEach(0..<Self.count, id: \.self) { i in
                let angle = Self.angle(of: i)
                Image(systemName: "sparkle")
                    .font(.system(size: side * 0.24, weight: .bold))
                    .foregroundStyle(i.isMultiple(of: 2) ? Palette.topBorder : Palette.selection)
                    .scaleEffect(Self.starScale(at: progress))
                    .offset(x: cos(angle) * reach, y: sin(angle) * reach)
            }
        }
        .opacity(Self.opacity(at: progress))
        .frame(width: side, height: side)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    /// The direction of star `i`, in radians: spread evenly around the circle and turned a little, so no star points
    /// straight up.
    static func angle(of i: Int) -> CGFloat {
        CGFloat(i) / CGFloat(count) * 2 * .pi + 0.35
    }

    /// How far the stars fly from the middle of the cell: just past its edge, a little farther for a higher tier.
    static func reach(tier: Int, side: CGFloat) -> CGFloat {
        side * (0.42 + 0.03 * CGFloat(tier))
    }

    /// A star's size at `progress`: nothing at the start and the end, full size halfway.
    static func starScale(at progress: Double) -> CGFloat {
        CGFloat(sin(Double.pi * min(max(progress, 0), 1)))
    }

    /// How much of the burst shows at `progress`: all of it for the first half, then less until nothing at the end.
    static func opacity(at progress: Double) -> Double {
        progress < 0.5 ? 1 : max(0, 2 - 2 * progress)
    }
}
```

Create `App/Views/BoardGhostView.swift`:

```swift
import MergevaleCore
import SwiftUI

/// One short lived picture over the board's cells (phase 5 spec section 4.1): a copy of a piece sliding from one point to
/// another, or a sparkle burst. It plays once, from the moment it appears, and `BoardView` removes it after
/// `BoardMotion.longestSeconds`. Decorative: hidden from VoiceOver and never takes a tap, so play goes on under it.
struct BoardGhostView: View {
    /// What to draw and how it moves.
    let ghost: BoardGhost
    /// The cell side, in points.
    let side: CGFloat

    /// Turns true once on appear, which starts the one run.
    @State private var started = false

    var body: some View {
        KeyframeAnimator(initialValue: 0.0, trigger: started) { progress in
            picture(at: progress)
        } keyframes: { _ in
            KeyframeTrack {
                LinearKeyframe(0.0, duration: ghost.kind.delay)
                LinearKeyframe(1.0, duration: ghost.kind.seconds, timingCurve: .easeOut)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear { started = true }
    }

    /// The ghost when `progress` of its run has played.
    @ViewBuilder private func picture(at progress: Double) -> some View {
        switch ghost.kind {
        case .piece(let item, let from, _, _, _, _):
            Image(decorative: ArtNames.item(item))
                .resizable()
                .scaledToFit()
                .frame(width: side * CellView.artShare, height: side * CellView.artShare)
                .piecePose(ghost.kind.piecePose(at: progress))
                .position(from)
        case .sparkle(let at, let tier, _):
            Sparkle(tier: tier, side: side, progress: progress)
                .position(at)
        }
    }
}
```

- [ ] **Step 7: Give CellView a pose for its picture and badge**

In `App/Views/CellView.swift`, make three edits. The memberwise initializer keeps working for callers that pass no pose, since the new property has a default.

Replace (lines 8 to 12):

```swift
    let occupant: Occupant?
    let isSelected: Bool
    /// What a basket tap would give; only a basket's label reads it. It is the next part's chain at tier 2, and nil
    /// when no blueprint is waiting.
    let basketGives: Item?
```

with:

```swift
    let occupant: Occupant?
    let isSelected: Bool
    /// What a basket tap would give; only a basket's label reads it. It is the next part's chain at tier 2, and nil
    /// when no blueprint is waiting.
    let basketGives: Item?
    /// Where the picture and its badge are during a board moment (phase 5 spec section 4.1). The tile, its border, its
    /// tap area and its VoiceOver element never move. At rest unless the board is playing a moment.
    var pose: PiecePose = .still
```

Replace (lines 62 to 64, the end of `picture`):

```swift
            .frame(width: side * Self.artShare, height: side * Self.artShare)
            .frame(width: side, height: side)
    }
```

with:

```swift
            .frame(width: side * Self.artShare, height: side * Self.artShare)
            .frame(width: side, height: side)
            .piecePose(pose)
            // A picture flying in over other cells must never catch their taps; the tile under it takes the cell's own.
            .allowsHitTesting(false)
    }
```

Replace (lines 76 to 77, in `badge`):

```swift
            .frame(width: side, height: side, alignment: .bottomTrailing)
            .accessibilityHidden(true)
```

with:

```swift
            .frame(width: side, height: side, alignment: .bottomTrailing)
            .piecePose(pose)
            .accessibilityHidden(true)
```

- [ ] **Step 8: Play the motion in BoardView**

Replace the whole of `App/Views/BoardView.swift` (as Task 10 left it) with:

```swift
import MergevaleCore
import SwiftUI

/// The 7 by 9 board, with the notice banner just above it. Pieces move by drag, or by tapping one cell and then
/// another. A generator or a bread basket spawns on a tap, so it is picked up with a long press or the VoiceOver action
/// "Pick up to move" instead (so no move needs dragging).
///
/// The board's moments move its pieces (phase 5 spec section 4.1): a spawned piece arcs in from its generator, a refused
/// generator shakes, a merge pulls together and pops with a sparkle, and a piece sent to the town flies off toward the
/// Town tab. Each has its Reduce Motion version. The board state has already changed when a moment plays and the motion
/// is drawn on top of it, so a moment that is missed or cut short leaves the piece simply showing, and no motion ever
/// holds up a tap.
struct BoardView: View {
    let model: GameModel

    private struct DragInfo: Equatable {
        let from: Coord
        var offset: CGSize
    }

    /// Resets by itself when the gesture ends or is cancelled (a call, the app leaving), so a piece never stays lifted.
    @GestureState private var drag: DragInfo?
    private let bannerGap: CGFloat = 8
    /// Space between the grid and the edge of the tray.
    private let trayPadding: CGFloat = 8

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// True while the board is on screen. The tab view keeps this view alive behind the Town tab, where its moments must
    /// not play unseen (phase 5A decision D18).
    @State private var visible = false
    /// The id of the last feel this view has handled. It jumps to the newest feel on appear, so moments from before (at
    /// launch, or while the Town tab showed) never replay (phase 5A decision D2).
    @State private var cursor = 0
    /// The motion each cell is playing. A motion is removed once it has run, so a cell raised for a flight drops back to
    /// the others' level before the next piece flies across it.
    @State private var motions: [Coord: CellMotion] = [:]
    /// The piece copies and sparkles drawn over the cells, each removed once it has played.
    @State private var ghosts: [BoardGhost] = []

    var body: some View {
        GeometryReader { geo in
            let trayInset = trayPadding * 2
            let side = BoardGeometry.side(for: CGSize(
                width: geo.size.width - trayInset,
                height: geo.size.height - NoticeBanner.height - bannerGap - trayInset
            ))
            VStack(spacing: bannerGap) {
                NoticeBanner(notice: model.notice) { id in
                    model.dismissNotice(id: id)
                }
                .frame(height: NoticeBanner.height)
                // Drawn over the grid, so a banner taller than its room (centered on it) shows over the top row instead of
                // under it. One and two line banners sit as before.
                .zIndex(1)
                grid(side: side)
                    .padding(trayPadding)
                    .background { FrostedPanel(cornerRadius: 22) }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .onAppear {
            visible = true
            cursor = model.feels.last?.id ?? cursor
        }
        .onDisappear {
            visible = false
        }
    }

    private func grid(side: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(Board.allCoords, id: \.self) { c in
                cell(c, side: side)
            }
            // Above every cell, the dragged one included.
            ForEach(ghosts) { ghost in
                BoardGhostView(ghost: ghost, side: side)
                    .zIndex(4)
            }
        }
        .frame(width: length(Board.width, side), height: length(Board.height, side), alignment: .topLeading)
        .coordinateSpace(name: "board")
        // Every feel past the cursor plays, so the feels of one action (a merge and a landing) or of two quick actions
        // in one update all count.
        .onChange(of: model.feels.last?.id) {
            play(side: side)
        }
    }

    /// What a bread basket would drop now: the next part's chain at tier 2. Nil with no blueprint waiting.
    private var basketGives: Item? {
        model.state.nextNeededPart.map { Item(chain: $0.chain, tier: 2) }
    }

    private func cell(_ c: Coord, side: CGFloat) -> some View {
        let dragged = drag?.from == c
        let motion = motions[c]
        // Read here, not inside the animator, which redraws the cell on every frame of a motion.
        let occupant = model.state.board[c]
        let isSelected = model.selected == c
        let gives = basketGives
        return KeyframeAnimator(initialValue: 1.0, trigger: motion?.id) { progress in
            CellView(
                occupant: occupant,
                isSelected: isSelected,
                basketGives: gives,
                pose: motion?.kind.pose(at: progress) ?? .still
            )
        } keyframes: { _ in
            // From the start of the motion to its end. Progress 1 is the piece at rest, and a cell with no motion draws its
            // piece at rest whatever the progress, so a run cut short, never started or cleared leaves the piece showing.
            KeyframeTrack {
                MoveKeyframe(0.0)
                LinearKeyframe(1.0, duration: motion?.kind.duration ?? 0)
            }
        }
        .frame(width: side, height: side)
        .scaleEffect(dragged ? 1.1 : 1)
        .offset(dragged ? (drag?.offset ?? .zero) : .zero)
        .onTapGesture {
            model.tapCell(c)
        }
        .onLongPressGesture(minimumDuration: 0.4) {
            model.pick(c)
        }
        .gesture(
            DragGesture(minimumDistance: 6, coordinateSpace: .named("board"))
                .updating($drag) { value, state, _ in
                    guard model.state.board[c] != nil else { return }
                    state = DragInfo(from: c, offset: value.translation)
                }
                .onEnded { value in
                    guard model.state.board[c] != nil,
                          let target = BoardGeometry.coord(at: value.location, side: side) else { return }
                    model.drop(from: c, to: target)
                }
        )
        .accessibilityAction(named: "Pick up to move") {
            model.pick(c)
        }
        .accessibilityActions {
            if case .item(let item)? = model.state.board[c], item.isTopTier {
                Button("Send to town") { model.sendToTown(from: c) }
            }
        }
        .position(BoardGeometry.center(c, side: side))
        // The dragged piece above all, then a piece flying in from its generator above the cells it crosses.
        .zIndex(dragged ? 3 : (motion?.kind.raisesCell == true ? 2 : 0))
    }

    /// Plays the feels past the cursor and moves the cursor to the newest. Off screen it only moves the cursor, so nothing
    /// plays late when the board comes back.
    private func play(side: CGFloat) {
        let feels = model.feels
        guard let newest = feels.last?.id, newest > cursor else { return }
        let after = cursor
        cursor = newest
        guard visible else { return }
        let plan = BoardMotion.plan(for: feels, after: after, side: side, reduceMotion: reduceMotion)
        motions.merge(plan.cells) { _, new in new }
        for (c, motion) in plan.cells {
            Task {
                // A little past the motion's end. A cell whose motion was replaced meanwhile keeps the newer one.
                try? await Task.sleep(for: .seconds(motion.kind.duration + 0.05))
                if motions[c]?.id == motion.id {
                    motions[c] = nil
                }
            }
        }
        guard !plan.ghosts.isEmpty else { return }
        ghosts += plan.ghosts
        let played = Set(plan.ghosts.map(\.id))
        Task {
            try? await Task.sleep(for: .seconds(BoardMotion.longestSeconds))
            ghosts.removeAll { played.contains($0.id) }
        }
    }

    /// The length of `count` cells of `side` points and the gaps between them.
    private func length(_ count: Int, _ side: CGFloat) -> CGFloat {
        CGFloat(count) * side + CGFloat(count - 1) * BoardGeometry.gap
    }
}
```

What changed from Task 10's file: the doc comment's second paragraph; the `reduceMotion`, `visible`, `cursor`, `motions` and `ghosts` properties; `onAppear` and `onDisappear` on the GeometryReader; the ghost layer and the `onChange` in `grid`; the `KeyframeAnimator` around `CellView` in `cell`, with the dragged cell's zIndex raised from 1 to 3 so a piece flying in (zIndex 2) never covers it; and the new `play(side:)`, which removes each cell's motion just after it ends (so a cell is raised only while its piece flies) and each ghost after `BoardMotion.longestSeconds`. The gestures, the VoiceOver actions and the layout are unchanged. Task 15's idle nudge keeps its own `visible` flag and does not read this one.

- [ ] **Step 9: Build and run the whole app suite**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test 2>&1 | tail -30
```

Expected: `** TEST SUCCEEDED **` with 0 failures. No existing test changes: no test builds a `CellView`, and no model code changed.

- [ ] **Step 10: Manual check on the spare simulator**

Build, install and open the app on the spare iPhone 17e only (never 60D753E3):

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' -derivedDataPath /Users/flynnkavanaugh/Documents/GitHub/mergevale/build/dd-5a build 2>&1 | tail -3
xcrun simctl boot E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED 2>/dev/null; open -a Simulator --args -CurrentDeviceUDID E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED
xcrun simctl install E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED /Users/flynnkavanaugh/Documents/GitHub/mergevale/build/dd-5a/Build/Products/Debug-iphonesimulator/Mergevale.app
xcrun simctl launch E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale
```

Expected: `** BUILD SUCCEEDED **`, then the app opens on the Board tab. Start a new game (the New game icon in the header, then Start over) and look at each of these:

1. At rest: every piece sits centered in its tile at full size, nothing faded. Nothing plays on launch.
2. Generator tap: tap the Tool shed. The new piece leaves the shed small, arcs up and lands in its cell at full size; the shed's picture squashes a little. The flying piece passes over the cells in its way, never under them.
3. Rapid taps: tap the Tool shed about eight times fast. Every tap spawns (none ignored), each piece arcs in, and when the taps stop no piece is left small, faded or off center.
4. Tap merge: tap one Twig, then the other. Two Twig copies pull toward each other, then a Plank pops (grows about a fifth and settles) in the second cell with a few gold and orange sparkles. The first cell is empty at once.
5. Drag merge: drag one piece onto an equal one. Only the pop and the sparkles play; the dragged piece does not snap back. Merge up to a higher tier (Beam, Frame): the pop is a little bigger.
6. Drag during a flight: tap a generator and at once drag the arriving piece. The drag picks it up and follows the finger, and the dragged piece draws above every other cell.
7. Refused tap: fill the board (or run out of energy) and tap a generator. Its picture shakes sideways once and the banner shows as before; the tile and its border stay put.
8. Send to town: get a top tier piece (merge up, or buy tier 4 pieces in the Shop on the Town tab and merge them), pick it and press Send to town. A copy flies down toward the right (the Town tab's side), shrinks and fades. The cell is empty at once.
9. Tab switch: spawn and merge a few times, switch to the Town tab, collect coins or wait, then come back to the Board tab. Nothing replays on return.
10. VoiceOver (Settings > Accessibility > VoiceOver on the simulator): focus moves cell by cell as before and never lands on a flying copy or a sparkle.
11. Reduce Motion: in the simulator's own Settings app, Accessibility > Motion > Reduce Motion on, then back to Mergevale. A spawned piece fades in (no arc, no squash); a refused tap does not shake (the banner still shows); a merged piece fades in (no pull, pop or sparkle) for both tap and drag; a sent piece fades out in its cell. Turn Reduce Motion off again afterwards.

Not checkable here: how smooth it feels on a real phone (Flynn's device test in Task 17), and the sounds and haptics that go with each moment (Task 9, RootView).

- [ ] **Step 11: Commit**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Views/Sparkle.swift App/Views/BoardGhostView.swift App/Views/CellView.swift App/Views/BoardView.swift && git commit -m "App: board moments move (spawn arc, refused shake, merge pull and pop, send to town flight)" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```

### Task 12: Town motion (coins fly to a rolling count, buildings settle with a dust puff, the energy count pulses)

Coin flights and dust puffs are driven from the model's feel log (`model.feels`, decision D2): TownView keeps its own cursor, set to the newest id whenever it starts playing, and plays `.coinsCollected` and `.buildingFinished` only while it is "live" (on screen and the app in front). So nothing replays after a tab switch, at launch, or after time away (D9). A finish held under the Shop (D3) plays its puff and settle when the Shop closes, on a building already drawn finished under the sheet; that is intended. The town's first cottage goes straight from blueprint to finished (0 seconds), so it changes from the blueprint view to the picture: with full motion it still settles with a puff, and with Reduce Motion it swaps with no fade, which spec 4.1 allows ("a crossfade or no movement"). The energy pulse lives on the Board tab, but the level card usually closes on the Town tab, so `EnergyCount` remembers the last `model.energyPulse` it played and plays a waiting one when it is next on screen. Every Reduce Motion choice goes through `FeelMotion.motion(for:reduceMotion:)` (Task 8). Sounds and haptics stay in RootView (Task 9); nothing here plays a sound. Line numbers are from branch phase-5; Tasks 1 to 11 do not touch these files.

**Files:**
- Create: `App/Views/DustPuff.swift`
- Modify: `App/Views/TownView.swift` (lines 11-12 state; 17 grid call; 28-37 body modifiers; 50-51 coin count; 133-135 new Feel section after `tile(at:gridFrame:tileSide:)`, plus two private types at the end of the file)
- Modify: `App/Views/TownGridView.swift` (lines 6-8 properties; 81-94 the build state switch; 101-102 settle and puff after the frame)
- Modify: `App/Views/CoinCount.swift` (whole file, 27 lines)
- Modify: `App/Views/EnergyCount.swift` (lines 4-5 doc comment; 6-25 state, pulse and helper)
- Test: `AppTests/ViewTextTests.swift` (append inside the class, after line 210)

- [ ] **Step 1: Write the failing tests.** In `AppTests/ViewTextTests.swift`, the class ends today with:

```swift
        XCTAssertNil(TownView.tile(at: CGPoint(x: 100, y: 200), gridFrame: frame, tileSide: 0))
    }
}
```

Replace those three lines with:

```swift
        XCTAssertNil(TownView.tile(at: CGPoint(x: 100, y: 200), gridFrame: frame, tileSide: 0))
    }

    // MARK: Coin flight (phase 5 spec section 4.1)

    func testTheBubblePointIsTheMiddleOfTheBubbleOverACottage() {
        // A 2 by 2 cottage at (2, 3) on the grid above (tiles from (40, 130)): its footprint's middle is
        // x 40 + 3 * 44 = 172. Its top edge is y 130 + 3 * 44 = 262; the bubble's 44 point frame is raised 0.55 of a
        // tile (24.2) above that, so the bubble's middle is 262 - 24.2 + 22 = 259.8.
        let cottage = Building(id: 1, kind: .cottage, origin: Coord(2, 3))
        let p = TownView.bubblePoint(for: cottage, gridFrame: frame, tileSide: 44)
        XCTAssertEqual(p.x, 172, accuracy: 0.001)
        XCTAssertEqual(p.y, 259.8, accuracy: 0.001)
    }

    func testTheBubblePointIsCenteredOverAOneTileOvenAndAThreeTileTownHall() {
        let oven = TownView.bubblePoint(
            for: Building(id: 1, kind: .oven, origin: Coord(5, 0)), gridFrame: frame, tileSide: 44
        )
        XCTAssertEqual(oven.x, 40 + 5.5 * 44, accuracy: 0.001)
        XCTAssertEqual(oven.y, 130 - 24.2 + 22, accuracy: 0.001)
        let hall = TownView.bubblePoint(
            for: Building(id: 2, kind: .townhall, origin: Coord(0, 6)), gridFrame: frame, tileSide: 44
        )
        XCTAssertEqual(hall.x, 40 + 1.5 * 44, accuracy: 0.001)
        XCTAssertEqual(hall.y, 130 + 6 * 44 - 24.2 + 22, accuracy: 0.001)
    }

    func testCoinsFlyFromTheCollectedCottageAndAGiftFromTheTownHall() {
        var town = GameState.newGame().town
        town.buildings.append(Building(id: 1, kind: .cottage, origin: Coord(0, 0)))
        town.buildings.append(Building(id: 2, kind: .townhall, origin: Coord(4, 0)))
        XCTAssertEqual(TownView.building(for: .building(id: 1), in: town)?.kind, .cottage)
        XCTAssertEqual(TownView.building(for: .gift(buildingID: 2), in: town)?.kind, .townhall)
        XCTAssertNil(
            TownView.building(for: .gift(buildingID: nil), in: town), "a gift with no Town Hall flies from nowhere"
        )
        XCTAssertNil(TownView.building(for: .building(id: 9), in: town), "a building that is gone")
    }

    func testTheTownCoinCountRollsUpOnlyForARiseWithMotionOn() {
        XCTAssertTrue(CoinCount.rollsUp(from: 100, to: 120, rollDelay: 0.5, reduceMotion: false))
        XCTAssertFalse(
            CoinCount.rollsUp(from: 120, to: 100, rollDelay: 0.5, reduceMotion: false), "a spend changes at once"
        )
        XCTAssertFalse(CoinCount.rollsUp(from: 100, to: 100, rollDelay: 0.5, reduceMotion: false))
        XCTAssertFalse(
            CoinCount.rollsUp(from: 100, to: 120, rollDelay: nil, reduceMotion: false), "the Board header and the Shop"
        )
        XCTAssertFalse(
            CoinCount.rollsUp(from: 100, to: 120, rollDelay: 0.5, reduceMotion: true),
            "Reduce Motion: the count changes at once"
        )
    }
}
```

- [ ] **Step 2: Run the tests and see them fail.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/ViewTextTests 2>&1 | tail -30
```

Expected: the test target does not compile, with `error: type 'TownView' has no member 'bubblePoint'`, `error: type 'TownView' has no member 'building'` and `error: type 'CoinCount' has no member 'rollsUp'`, then `** TEST FAILED **`.

- [ ] **Step 3: Add the three pure functions.** In `App/Views/TownView.swift`, the type ends today (lines 133-135) with:

```swift
        return Coord(Int(floor((point.x - left) / tileSide)), Int(floor((point.y - top) / tileSide)))
    }
}
```

Replace those three lines with:

```swift
        return Coord(Int(floor((point.x - left) / tileSide)), Int(floor((point.y - top) / tileSide)))
    }

    // MARK: Feel (phase 5 spec section 4.1)

    /// The middle of the collect bubble over building `b`, in the "town" space: centered over the footprint, with the
    /// bubble's 44 point frame raised 0.55 of a tile above the building's top edge, as TownGridView draws it. The grid
    /// is centered in its frame, with the same insets as `tile(at:gridFrame:tileSide:)`.
    static func bubblePoint(for b: Building, gridFrame: CGRect, tileSide: CGFloat) -> CGPoint {
        let left = gridFrame.minX + (gridFrame.width - tileSide * CGFloat(Town.width)) / 2
        let top = gridFrame.minY + (gridFrame.height - tileSide * CGFloat(Town.height)) / 2
        return CGPoint(
            x: left + (CGFloat(b.origin.x) + CGFloat(b.spec.width) / 2) * tileSide,
            y: top + CGFloat(b.origin.y) * tileSide - tileSide * 0.55 + 22
        )
    }

    /// The building coins came from: the cottage whose bubble was collected, or the Town Hall for the gift. Nil for a
    /// gift with no Town Hall or a building that is gone, and then no coins fly.
    static func building(for source: CoinSource, in town: Town) -> Building? {
        switch source {
        case .building(let id): town.building(id: id)
        case .gift(let id): id.flatMap { town.building(id: $0) }
        }
    }
}
```

In `App/Views/CoinCount.swift`, the type ends today (lines 24-27) with:

```swift
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(coins) coins")
    }
}
```

Replace those four lines with:

```swift
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(coins) coins")
    }

    /// True when a change from `old` to `new` coins rolls up after the flight (phase 5 spec section 4.1): only a rise,
    /// only where coins fly to this count (`rollDelay` set), and not with Reduce Motion, where the count changes at
    /// once. A spend always changes at once.
    static func rollsUp(from old: Int, to new: Int, rollDelay: Double?, reduceMotion: Bool) -> Bool {
        rollDelay != nil && new > old
            && FeelMotion.motion(for: .collectCoins, reduceMotion: reduceMotion) == .coinFlightAndRoll
    }
}
```

- [ ] **Step 4: Run the tests and see them pass.** Same command as Step 2. Expected: `Executed 24 tests, with 0 failures (0 unexpected)` and `** TEST SUCCEEDED **`.

- [ ] **Step 5: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Views/TownView.swift App/Views/CoinCount.swift AppTests/ViewTextTests.swift && git commit -m "Town motion: bubble point, coin source and roll rule, with tests" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```

- [ ] **Step 6: Make the town's coin count roll up.** Replace the whole of `App/Views/CoinCount.swift` with the file below. `rollDelay` defaults to nil, so `ContentView` (line 24) and `ShopSheet` (line 46) keep calling `CoinCount(coins:)` and keep today's behavior exactly: no content transition, every change at once. The accessibility label stays on the real total.

```swift
import SwiftUI

/// The coin total in a header: the coin picture and the number, on a small light pill so it reads over the sky. Where
/// coins fly to it (the town header, phase 5 spec section 4.1) a rise rolls up as they land; everywhere else, and with
/// Reduce Motion, the number changes at once, as before phase 5.
struct CoinCount: View {
    let coins: Int
    /// Seconds a rise waits before it rolls up, so the digits turn as the flying coins land. Nil (the Board header and
    /// the Shop) shows every change at once, with no roll.
    var rollDelay: Double? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The number still on show while a rise waits for its coins to land; nil while the count shows `coins`.
    @State private var lagging: Int? = nil
    /// The wait before the roll, cancelled when the total changes again.
    @State private var roll: Task<Void, Never>? = nil

    var body: some View {
        HStack(spacing: 5) {
            Image(decorative: ArtNames.coin)
                .resizable()
                .scaledToFit()
                .frame(width: 24, height: 24)
            number(lagging ?? coins)
        }
        .padding(.vertical, 4)
        .padding(.leading, 5)
        .padding(.trailing, 10)
        .background(Capsule().fill(Palette.panelTint(reduceTransparency: true)))
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .accessibilityElement(children: .ignore)
        // VoiceOver always reads the real total, never the number still waiting to roll.
        .accessibilityLabel("\(coins) coins")
        .onChange(of: coins) { old, new in
            roll?.cancel()
            let from = lagging ?? old
            guard Self.rollsUp(from: from, to: new, rollDelay: rollDelay, reduceMotion: reduceMotion),
                  let rollDelay else {
                lagging = nil
                return
            }
            // Two quick collects: the number from before the first stays up, so one roll covers both.
            lagging = from
            roll = Task {
                try? await Task.sleep(for: .seconds(rollDelay))
                guard !Task.isCancelled else { return }
                withAnimation(.snappy(duration: 0.45)) { lagging = nil }
            }
        }
    }

    /// The number on the pill. Its digits roll only where a rise rolls up (`rollDelay` set, Reduce Motion off);
    /// anywhere else it is the plain text it was before phase 5, with no content transition of its own.
    @ViewBuilder private func number(_ shown: Int) -> some View {
        let text = Text("\(shown)")
            .font(Typeface.scaled(Typeface.bold, size: 17, relativeTo: .headline))
            .foregroundStyle(Palette.ink)
            .monospacedDigit()
            .lineLimit(1)
        if rollDelay != nil && !reduceMotion {
            text.contentTransition(.numericText(value: Double(shown)))
        } else {
            text
        }
    }

    /// True when a change from `old` to `new` coins rolls up after the flight (phase 5 spec section 4.1): only a rise,
    /// only where coins fly to this count (`rollDelay` set), and not with Reduce Motion, where the count changes at
    /// once. A spend always changes at once.
    static func rollsUp(from old: Int, to new: Int, rollDelay: Double?, reduceMotion: Bool) -> Bool {
        rollDelay != nil && new > old
            && FeelMotion.motion(for: .collectCoins, reduceMotion: reduceMotion) == .coinFlightAndRoll
    }
}
```

- [ ] **Step 7: Create the dust puff and regenerate the project.** Create `App/Views/DustPuff.swift`:

```swift
import SwiftUI

/// A puff of dust at the foot of a building that just finished (phase 5 spec section 4.1): five soft clouds that grow
/// outward and fade in under a second. Decorative: hidden from VoiceOver, takes no taps. The town screen shows it only
/// with Reduce Motion off, and takes it away when it is done.
struct DustPuff: View {
    /// The building's footprint width, so the puff spans its front edge.
    let width: CGFloat
    /// How long the puff lasts.
    static let seconds: Double = 0.7
    /// Where each cloud sits along the front edge (0 is the left end, 1 the right) and how wide it grows, as a share of
    /// `width`. The middle ones are the biggest.
    private static let clouds: [(place: CGFloat, size: CGFloat)] = [
        (0.1, 0.3), (0.3, 0.4), (0.5, 0.46), (0.7, 0.4), (0.9, 0.3),
    ]
    @State private var spread = false

    var body: some View {
        ZStack {
            ForEach(Self.clouds.indices, id: \.self) { i in
                let cloud = Self.clouds[i]
                Circle()
                    .fill(Palette.paper)
                    .frame(width: width * cloud.size, height: width * cloud.size)
                    .scaleEffect(spread ? 1 : 0.35)
                    .offset(x: (cloud.place - 0.5) * width * (spread ? 1.3 : 0.8), y: spread ? -width * 0.1 : 0)
                    .opacity(spread ? 0 : 0.9)
            }
        }
        .frame(width: width, height: width * 0.4)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear {
            withAnimation(.easeOut(duration: Self.seconds)) { spread = true }
        }
    }
}
```

Then run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate
```

Expected: `Created project at /Users/flynnkavanaugh/Documents/GitHub/mergevale/Mergevale.xcodeproj`.

- [ ] **Step 8: TownView state, the coin count's frame, the flight layer and the live switch.** In `App/Views/TownView.swift`:

Lines 11-12 today:

```swift
    @State private var tileSide: CGFloat = 44
    @Environment(\.dynamicTypeSize) private var typeSize
```

become:

```swift
    @State private var tileSide: CGFloat = 44
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    /// The coin count's frame in the "town" space, where flying coins land.
    @State private var coinFrame: CGRect = .zero
    /// Coins in the air, one entry per collect, so two quick collects both fly (phase 5 spec section 4.1).
    @State private var flights: [CoinFlight] = []
    /// Numbers the flights, so each has its own id.
    @State private var flightCount = 0
    /// How many times each building (by id) has settled in; it only grows, so a change always plays once.
    @State private var settles: [Int: Int] = [:]
    /// The buildings (by id) whose dust puff is showing.
    @State private var puffing: Set<Int> = []
    /// The newest entry of the model's feel log this screen has handled (phase 5 decision D2).
    @State private var feelCursor = 0
    /// True while the Town tab is on screen.
    @State private var onScreen = false
    /// True while the town is on screen and the app is in front. Only then do coins fly and buildings settle; what
    /// happened before (while the Board tab showed, while the app was away, at launch) is skipped, not replayed
    /// (phase 5 decisions D2 and D9).
    @State private var live = false
```

Line 17 today:

```swift
            TownGridView(model: model, tileSide: $tileSide)
```

becomes:

```swift
            TownGridView(model: model, tileSide: $tileSide, settles: settles, puffing: puffing)
```

Lines 28-37 today:

```swift
        .padding()
        .coordinateSpace(name: "town")
        .background { SceneBackground(scene: model.scene) }
        .sheet(isPresented: $showingShop) {
            ShopSheet(model: model)
                .presentationDetents([.medium, .large])
        }
        // Catch-up news that comes while the Shop covers the town waits for it to close.
        .onChange(of: showingShop) { _, open in model.setCovered(open) }
    }
```

become:

```swift
        .padding()
        // Inside the "town" space, so the flights' points (bubble and coin count, both measured there) line up.
        .overlay { coinFlights }
        .coordinateSpace(name: "town")
        .background { SceneBackground(scene: model.scene) }
        .sheet(isPresented: $showingShop) {
            ShopSheet(model: model)
                .presentationDetents([.medium, .large])
        }
        // Catch-up news that comes while the Shop covers the town waits for it to close.
        .onChange(of: showingShop) { _, open in model.setCovered(open) }
        // Coins fly and buildings settle only for what happens while the town is on screen (phase 5 decision D9).
        .onAppear {
            onScreen = true
            startLive()
        }
        .onDisappear {
            onScreen = false
            live = false
            // Nothing half played waits for the next visit.
            flights.removeAll()
            puffing.removeAll()
        }
        .onChange(of: model.feels.last?.id) { playNewFeels() }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else {
                live = false
                return
            }
            // Started on the next turn of the main actor, after RootView's catch-up for the same change has run, so
            // builds that ended while the app was away just appear finished (decision D9).
            Task { if onScreen { startLive() } }
        }
    }
```

Lines 50-51 today (in `header`):

```swift
            CoinCount(coins: model.state.coins)
                .layoutPriority(1)
```

become:

```swift
            CoinCount(coins: model.state.coins, rollDelay: Self.coinFlightSeconds)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("town")) } action: { coinFrame = $0 }
                .layoutPriority(1)
```

- [ ] **Step 9: TownView's feel functions and the flying coin.** In `App/Views/TownView.swift`, the Feel section from Step 3 ends with:

```swift
        case .gift(let id): id.flatMap { town.building(id: $0) }
        }
    }
}
```

Replace those four lines with:

```swift
        case .gift(let id): id.flatMap { town.building(id: $0) }
        }
    }

    /// How long a coin takes from the bubble to the count. The count's roll waits this long, so it turns as they land.
    static let coinFlightSeconds: Double = 0.5
    /// Coins in one flight. They leave one after another.
    static let coinsPerFlight = 3

    /// Plays feels from now on: everything already in the log is skipped, never replayed (phase 5 decision D2).
    private func startLive() {
        feelCursor = model.feels.last?.id ?? feelCursor
        live = true
    }

    /// Plays the feels newer than the cursor: coins fly for a collect, and a finished building settles in with a dust
    /// puff. Sounds and haptics are not here; RootView plays them once for both screens (decision D2).
    private func playNewFeels() {
        guard live else { return }
        let fresh = model.feels.filter { $0.id > feelCursor }
        feelCursor = model.feels.last?.id ?? feelCursor
        for feel in fresh {
            switch feel.event {
            case .coinsCollected(_, let source):
                flyCoins(from: source)
            case .buildingFinished(let id):
                settle(id)
            default:
                break
            }
        }
    }

    /// Sends coins from the bubble they came from to the coin count. Nothing with Reduce Motion (the count then changes
    /// at once), with no building to start from, or before the count has been measured.
    private func flyCoins(from source: CoinSource) {
        guard FeelMotion.motion(for: .collectCoins, reduceMotion: reduceMotion) == .coinFlightAndRoll,
              let b = Self.building(for: source, in: model.state.town),
              coinFrame != .zero else { return }
        flightCount += 1
        flights.append(CoinFlight(
            id: flightCount,
            from: Self.bubblePoint(for: b, gridFrame: gridFrame, tileSide: tileSide),
            // The coin picture in the pill: 5 points of padding plus half its 24 point width from the left edge.
            to: CGPoint(x: coinFrame.minX + 17, y: coinFrame.midY)
        ))
    }

    /// Lets building `id` settle in with a dust puff. With Reduce Motion there is neither: the grid's fade from the
    /// faded picture to the finished one is the whole moment.
    private func settle(_ id: Int) {
        guard FeelMotion.motion(for: .buildingFinished, reduceMotion: reduceMotion) == .puffAndSettle else { return }
        settles[id, default: 0] += 1
        puffing.insert(id)
        Task {
            try? await Task.sleep(for: .seconds(DustPuff.seconds + 0.1))
            puffing.remove(id)
        }
    }

    /// The coins in the air, over the whole town screen. Their points are in the "town" space; the layer's own place in
    /// that space is taken off, so they land where they should wherever the layer sits.
    private var coinFlights: some View {
        GeometryReader { proxy in
            let origin = proxy.frame(in: .named("town")).origin
            ForEach(flights) { flight in
                ForEach(0..<Self.coinsPerFlight, id: \.self) { i in
                    FlyingCoin(
                        from: CGPoint(x: flight.from.x - origin.x, y: flight.from.y - origin.y),
                        to: CGPoint(x: flight.to.x - origin.x, y: flight.to.y - origin.y),
                        delay: Double(i) * 0.07,
                        isLast: i == Self.coinsPerFlight - 1
                    ) {
                        flights.removeAll { $0.id == flight.id }
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Coins on their way from a collect bubble to the coin count, both points in the "town" space.
private struct CoinFlight: Identifiable, Equatable {
    let id: Int
    let from: CGPoint
    let to: CGPoint
}

/// One coin flying from a collect bubble to the coin count (phase 5 spec section 4.1). Across and up move on different
/// curves (slow then fast across, fast then slow up), so the coin rises first and swings into the count. Decorative:
/// hidden from VoiceOver, takes no taps.
private struct FlyingCoin: View {
    let from: CGPoint
    let to: CGPoint
    /// Seconds before this coin leaves, so the coins of one collect go one after another.
    let delay: Double
    /// True for the last coin of a collect: its landing ends the flight.
    let isLast: Bool
    /// Called when the last coin lands.
    let onLanded: () -> Void
    @State private var across: CGFloat = 0
    @State private var up: CGFloat = 0

    var body: some View {
        Image(decorative: ArtNames.coin)
            .resizable()
            .scaledToFit()
            .frame(width: 22, height: 22)
            .position(from)
            .offset(x: across)
            .offset(y: up)
            .onAppear {
                withAnimation(.easeIn(duration: TownView.coinFlightSeconds).delay(delay)) {
                    across = to.x - from.x
                }
                withAnimation(.easeOut(duration: TownView.coinFlightSeconds).delay(delay)) {
                    up = to.y - from.y
                } completion: {
                    if isLast { onLanded() }
                }
            }
    }
}
```

- [ ] **Step 10: TownGridView: one picture for all built states, the settle and the dust puff.** In `App/Views/TownGridView.swift`:

Lines 6-8 today:

```swift
    let model: GameModel
    @Binding var tileSide: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
```

become:

```swift
    let model: GameModel
    @Binding var tileSide: CGFloat
    /// How many times each building (by id) has settled in after finishing while the town was on screen (phase 5 spec
    /// section 4.1). The town screen keeps the count; a change plays the settle once.
    let settles: [Int: Int]
    /// The buildings (by id) whose dust puff is showing.
    let puffing: Set<Int>
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
```

Lines 81-94 today:

```swift
            switch b.buildState {
            case .finished:
                finishedPicture(b, width: w)
            case .blueprint:
                BlueprintView(building: b, side: side, footprintWidth: w)
                    .frame(width: w, height: h)
            case .waitingForBuilder, .beingBuilt:
                // What is coming, faded, inside the blueprint's dashed outline. The picture sits exactly where the finished
                // one will.
                BlueprintOutline()
                    .frame(width: w, height: h)
                finishedPicture(b, width: w)
                    .opacity(0.5)
            }
```

become:

```swift
            switch b.buildState {
            case .blueprint:
                BlueprintView(building: b, side: side, footprintWidth: w)
                    .frame(width: w, height: h)
            case .waitingForBuilder, .beingBuilt, .finished:
                // What is coming, faded, inside the blueprint's dashed outline; once finished, no outline and the
                // picture at full strength. One picture for all three, so a finish fades from one look to the other
                // instead of swapping views (the Reduce Motion version of the moment, phase 5 spec section 4.1).
                BlueprintOutline()
                    .frame(width: w, height: h)
                    .opacity(b.isFinished ? 0 : 1)
                    .animation(.easeInOut(duration: 0.3), value: b.isFinished)
                finishedPicture(b, width: w)
                    .opacity(b.isFinished ? 1 : 0.5)
                    .animation(.easeInOut(duration: 0.3), value: b.isFinished)
            }
```

Lines 101-102 today:

```swift
        .frame(width: w, height: h, alignment: .bottom)
        .overlay(alignment: compact ? .bottomTrailing : .bottom) {
```

become (the settle sits before the bubble overlays and before `.offset` and `.position`, so bubbles do not scale and the front edge stays planted):

```swift
        .frame(width: w, height: h, alignment: .bottom)
        // A building that just finished while the town was on screen grows a little and springs back onto its tile
        // (phase 5 spec section 4.1). The trigger only grows, so each finish plays once and nothing plays on a redraw.
        .keyframeAnimator(initialValue: 1.0, trigger: settles[b.id] ?? 0) { content, scale in
            content.scaleEffect(scale, anchor: .bottom)
        } keyframes: { _ in
            SpringKeyframe(1.08, duration: 0.15)
            SpringKeyframe(1.0, duration: 0.4)
        }
        .overlay(alignment: .bottom) {
            if puffing.contains(b.id) {
                // Dust at the building's feet as it settles. The town screen never starts one with Reduce Motion on.
                DustPuff(width: w)
                    .id(settles[b.id] ?? 0)
                    .offset(y: side * 0.15)
            }
        }
        .overlay(alignment: compact ? .bottomTrailing : .bottom) {
```

- [ ] **Step 11: EnergyCount pulse after a refill.** In `App/Views/EnergyCount.swift`:

Lines 4-5 today:

```swift
/// until energy is on. A tap says how long until it is full. It redraws every few seconds, since energy comes back with
/// time, and reads the clock without changing the game.
```

become:

```swift
/// until energy is on. A tap says how long until it is full. It redraws every few seconds, since energy comes back with
/// time, and reads the clock without changing the game. After a refill it pulses once (phase 5 spec section 4.1).
```

Lines 6-25 today:

```swift
struct EnergyCount: View {
    let model: GameModel

    var body: some View {
        // Checked outside the timeline, so before energy is on there is no view at all and the header keeps its spacing.
        if model.state.energy != nil {
            TimelineView(.periodic(from: .now, by: 5)) { _ in
                if let reading = model.energyNow() {
                    Button {
                        model.tapEnergy()
                    } label: {
                        pill(reading)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(EnergyText.spoken(reading))
                    .accessibilityHint("Says when energy is full")
                }
            }
        }
    }
```

become (the pulse follows `model.energyPulse`, but through a local trigger, so a pulse from a card closed on the Town tab plays when the Board is next on screen instead of unseen):

```swift
struct EnergyCount: View {
    let model: GameModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The last `GameModel.energyPulse` this count has taken care of. The model's counter grows when the New town
    /// level card closes after a refill (phase 5 decision D5), which is usually on the Town tab: the pulse then waits
    /// and plays when this count is next on screen.
    @State private var playedPulse = 0
    /// The pulse's trigger: each change plays it once.
    @State private var pulse = 0
    /// True while the Board tab, and so this count, is on screen.
    @State private var onScreen = false

    var body: some View {
        // Checked outside the timeline, so before energy is on there is no view at all and the header keeps its spacing.
        if model.state.energy != nil {
            TimelineView(.periodic(from: .now, by: 5)) { _ in
                if let reading = model.energyNow() {
                    Button {
                        model.tapEnergy()
                    } label: {
                        pill(reading)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(EnergyText.spoken(reading))
                    .accessibilityHint("Says when energy is full")
                }
            }
            // Outside the timeline's closure, so its redraw every 5 seconds never restarts the pulse. A scale takes no
            // layout room, so the header keeps its spacing.
            .keyframeAnimator(initialValue: 1.0, trigger: pulse) { content, scale in
                content.scaleEffect(scale)
            } keyframes: { _ in
                SpringKeyframe(1.18, duration: 0.18)
                SpringKeyframe(1.0, duration: 0.3)
            }
            .onAppear {
                onScreen = true
                playWaitingPulse()
            }
            .onDisappear { onScreen = false }
            .onChange(of: model.energyPulse) {
                if onScreen { playWaitingPulse() }
            }
        }
    }

    /// Plays the energy pulse once for refills not shown yet (phase 5 spec section 4.1), a moment after the level card
    /// has faded. With Reduce Motion there is no pulse: the number changing to 100 says it.
    private func playWaitingPulse() {
        guard model.energyPulse > playedPulse else { return }
        playedPulse = model.energyPulse
        guard FeelMotion.motion(for: .energyRefilled, reduceMotion: reduceMotion) == .pulse else { return }
        Task {
            try? await Task.sleep(for: .seconds(0.3))
            pulse += 1
        }
    }
```

(`pill(_:)` below stays as it is.)

- [ ] **Step 12: Build and run every app test.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test 2>&1 | tail -30
```

Expected: `** TEST SUCCEEDED **` with 0 failures. Record the test count for the phase report. No existing test changes: `TownGridView` is built only by `TownView`, and `CoinCount(coins:)` still compiles through the defaulted `rollDelay`.

- [ ] **Step 13: Manual check on the spare simulator (iPhone 17e, E4EC7AA6 only; never 60D753E3).** Seed a save with a throwaway hosted test that is never committed. Create `AppTests/SeedTownMotionCheck.swift`:

```swift
import MergevaleCore
import XCTest
@testable import Mergevale

/// Throwaway, never committed: writes a save for the Task 12 check into the app's own folder on the spare simulator.
/// Two finished cottages with full coin bubbles, a finished Town Hall with today's gift, energy at 50, and a Warehouse
/// that finishes 3 minutes after this runs. Two cottages are 4 points, so the town stays at level 1 and no level card
/// opens (the card's Continue button comes in Task 13).
final class SeedTownMotionCheck: XCTestCase {
    func testWriteTheTownMotionCheckSave() throws {
        let now = Date()
        func allParts(_ kind: BuildingKind) -> [Item] {
            Catalog.building(kind).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
        }
        func finished(_ id: Int, _ kind: BuildingKind, at origin: Coord) -> Building {
            var b = Building(id: id, kind: kind, origin: origin)
            b.parts = allParts(kind)
            b.isFinished = true
            b.earningSince = now
            b.bubble = b.spec.bubbleCap
            return b
        }
        var warehouse = Building(id: 4, kind: .warehouse, origin: Coord(4, 7))
        warehouse.parts = allParts(.warehouse)
        warehouse.buildEndsAt = now.addingTimeInterval(180)
        var g = GameState.newGame()
        g.town.roads.formUnion([Coord(3, 4), Coord(3, 5), Coord(3, 6)])
        g.town.buildings = [
            finished(1, .cottage, at: Coord(1, 7)),
            finished(2, .cottage, at: Coord(1, 4)),
            finished(3, .townhall, at: Coord(5, 0)),
            warehouse,
        ]
        g.town.nextBuildingID = 5
        g.coins = 40
        g.energy = Energy(points: 50, countedSince: now)
        let url = GameModel.defaultSaveURL()
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(g).write(to: url)
    }
}
```

Seed and open (the uninstall gives a fresh game clock; an error that the app is not installed is fine):

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcrun simctl boot E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED 2>/dev/null; xcrun simctl uninstall E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale; xcodegen generate && open -a Simulator --args -CurrentDeviceUDID E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED
```

Then the reseed command, used now and every time a step below says "reseed" (it rewrites the save with full bubbles, today's gift and a fresh 3 minute Warehouse timer, then opens the app):

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/SeedTownMotionCheck 2>&1 | tail -5 && xcrun simctl launch E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale
```

Expected: `** TEST SUCCEEDED **`, then the app opens on the Board. If the Town tab does not show the seeded town (two cottages with coin bubbles, a Town Hall with its gift, a Warehouse with a time chip), run `xcrun simctl terminate E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale` and the reseed command again. To look at the motion frame by frame afterwards, record in a background shell with `xcrun simctl io E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED recordVideo --codec h264 <scratchpad>/task12.mov` and stop it with `kill -INT <its pid>`. With Reduce Motion off, check:

1. Tap the Town tab, then Board, then Town, then Board, then Town: nothing moves. Now tap the lower cottage's coin bubble (the cottage at column 2, row 8). Three coins leave the bubble one after another, rise, and swing into the coin picture in the header in about half a second; the header number rolls up as they land; "+N" still rises over the cottage. If no coins fly after the tab switches, the town's `onAppear` did not start it playing again (`startLive`): report it.
2. Tap Board, then Town: nothing replays (no coins fly, the number does not roll again). On the Board, the header count shows the new total with no roll.
3. Tap the Town Hall's Gift bubble: coins fly from the Town Hall and the count rolls up by 25.
4. Stay on the Town tab until the Warehouse's chip runs out: the dashed outline fades, the picture comes to full strength, the Warehouse grows a little and springs back onto its tiles, and dust spreads from its front edge. Tap Board, then Town: nothing replays.
5. Reseed. Tap the Town tab, then both cottages' bubbles quickly, one after the other: two flights, and the number ends on 40 plus both bubbles.
6. In the same game, open the Shop (it opens at half height) before the Warehouse's timer runs out, and close it after: the settle and the puff play as the Shop closes, on a Warehouse already drawn finished under the sheet (held, decision D3). If nothing plays, the sheet fired the town's `onDisappear`: report it, do not paper over it.
7. Reseed. Tap the Town tab, press Home (Device > Home), wait until the Warehouse's timer has run out, and reopen Mergevale from the home screen: the Warehouse just shows finished with its banner, with no puff (decision D9).
8. Open the Shop and buy a piece: the Shop's coin count and the town header drop at once, with no roll.
9. Turn Reduce Motion on (simulator Settings > Accessibility > Motion > Reduce Motion) and reseed. Collecting moves no coins and the count changes at once; "+N" fades in place; the Warehouse finish is only the fade, with no growth and no dust. Turn Reduce Motion off again.
10. Run `xcrun simctl ui E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED content_size extra-extra-extra-large`, reseed, collect: the coins still land on the coin picture. Then run `xcrun simctl ui E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED content_size large`.

Not checked in this step: the energy pulse needs the level card's Continue button (Task 13), so Task 14's manual check covers it. How smooth it feels on a real phone is for Task 17 on Flynn's device.

Then remove the throwaway seed and confirm it is gone:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && rm AppTests/SeedTownMotionCheck.swift && xcodegen generate && git status --short
```

Expected: `git status --short` lists only this task's modified files (`App/Views/TownView.swift`, `App/Views/TownGridView.swift`, `App/Views/CoinCount.swift`, `App/Views/EnergyCount.swift`) and `?? App/Views/DustPuff.swift`, and no seed file.

- [ ] **Step 14: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Views/TownView.swift App/Views/TownGridView.swift App/Views/CoinCount.swift App/Views/EnergyCount.swift App/Views/DustPuff.swift && git commit -m "Town motion: coins fly to a rolling count, finished buildings settle with a dust puff, energy pulses after a refill" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```

### Task 13: Level card

The full screen "Town level N" moment (spec 4.1, plan D4). Task 4 stores the moment in `model.levelMoment` and closes it with `model.closeLevelMoment()`. Task 9 plays the jingle and the success haptic from RootView. This task adds only the card, the confetti and the RootView overlay: no sound, no haptic and no model change.

**Files:**
- Create: `App/Views/Confetti.swift`
- Create: `App/Views/LevelUpCard.swift` (holds `LevelUpCard` and `LevelMomentLayer`)
- Modify: `App/Views/RootView.swift` (lines 17 to 18, the `accessibilityHidden` line; insert after line 27, the notes card's `.animation` line)
- Test: `AppTests/ViewTextTests.swift` (insert after line 182, the end of `testTheRoadButtonReadsWhatItBuysAndForHowMuch`)
- Test: `AppTests/ConfettiBurstTests.swift` (new)

- [ ] **Step 1: Write the failing tests**

In `AppTests/ViewTextTests.swift`, find:

```swift
    func testTheRoadButtonReadsWhatItBuysAndForHowMuch() {
        XCTAssertEqual(ShopSheet.roadBuyLabel, "Buy road tile, 5 coins")
    }
```

and replace it with:

```swift
    func testTheRoadButtonReadsWhatItBuysAndForHowMuch() {
        XCTAssertEqual(ShopSheet.roadBuyLabel, "Buy road tile, 5 coins")
    }

    // MARK: Level card

    func testTheLevelCardTitleNamesTheLevel() {
        XCTAssertEqual(LevelUpCard.title(level: 2), "Town level 2")
        XCTAssertEqual(LevelUpCard.title(level: 3), "Town level 3")
    }

    func testTheLevelCardClosesWithAContinueButton() {
        XCTAssertEqual(LevelUpCard.continueLabel, "Continue")
    }
```

Create `AppTests/ConfettiBurstTests.swift`:

```swift
import XCTest
@testable import Mergevale

/// The level card's confetti burst (phase 5 spec section 4.1): how long it lasts, how it fades and which way it flies.
@MainActor
final class ConfettiBurstTests: XCTestCase {
    func testTheBurstLastsOneAndAHalfSeconds() {
        XCTAssertEqual(ConfettiBurst.duration, 1.5)
        XCTAssertEqual(ConfettiBurst.pieces.count, ConfettiBurst.count)
    }

    func testThePiecesShowFullyThenFadeOverTheLastPartOfTheBurst() {
        XCTAssertEqual(ConfettiBurst.opacity(at: 0), 1)
        XCTAssertEqual(ConfettiBurst.opacity(at: 1.1), 1, accuracy: 0.0001)
        XCTAssertEqual(ConfettiBurst.opacity(at: 1.3), 0.5, accuracy: 0.0001)
        XCTAssertEqual(ConfettiBurst.opacity(at: 1.5), 0)
        XCTAssertEqual(ConfettiBurst.opacity(at: 3), 0)
    }

    func testEveryPieceIsThrownUpward() {
        for piece in ConfettiBurst.pieces {
            XCTAssertLessThan(piece.velocity.dy, 0)
        }
    }

    func testAPieceRisesThenFallsBack() {
        let piece = ConfettiBurst.pieces[0]
        let origin = CGPoint(x: 100, y: 300)
        XCTAssertEqual(piece.position(at: 0, from: origin), origin)
        XCTAssertLessThan(piece.position(at: 0.1, from: origin).y, origin.y)
        XCTAssertGreaterThan(
            piece.position(at: ConfettiBurst.duration, from: origin).y,
            piece.position(at: 0.3, from: origin).y
        )
    }
}
```

- [ ] **Step 2: Run the tests and see them fail**

Run:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/ViewTextTests -only-testing:MergevaleTests/ConfettiBurstTests 2>&1 | tail -30
```
Expected: the test build fails. The `Testing failed:` list shows `Cannot find 'LevelUpCard' in scope` and `Cannot find 'ConfettiBurst' in scope`, and the last line is `** TEST FAILED **`.

- [ ] **Step 3: Write the confetti**

Create `App/Views/Confetti.swift`:

```swift
import SwiftUI

/// The numbers behind the level card's confetti (phase 5 spec section 4.1): a burst of 1.5 seconds, thrown up from the
/// middle of the screen, falling back and fading out over its last 0.4 seconds. Each piece is worked out from its index
/// instead of at random, so the view can be rebuilt at any moment without the pieces jumping.
enum ConfettiBurst {
    /// How long one burst lasts, in seconds.
    static let duration: TimeInterval = 1.5
    /// The last part of the burst, in seconds, over which the pieces fade out.
    static let fadeTime: TimeInterval = 0.4
    /// How fast the pieces fall back, in points per second per second.
    static let gravity: Double = 900
    /// Pieces in one burst.
    static let count = 40
    /// The colors of the pieces, all from the palette.
    static let colors: [Color] = [
        Palette.bannerTop, Palette.bannerBottom, Palette.selection, Palette.topBorder, Palette.newGame, Palette.topFillTop,
    ]
    /// Every piece of the burst.
    static let pieces: [Piece] = (0..<count).map(Piece.init(index:))

    /// How strongly the pieces are drawn `t` seconds into the burst: fully, then fading over the last `fadeTime` seconds,
    /// and not at all from `duration` on.
    static func opacity(at t: TimeInterval) -> Double {
        min(1, max(0, (duration - t) / fadeTime))
    }

    /// One piece of paper: which way and how fast it is thrown, how fast it spins, its size and its color.
    struct Piece: Sendable {
        let velocity: CGVector
        let spin: Double
        let size: CGSize
        let color: Color

        /// Piece `index` of the burst. The directions fan out upward, about 70 degrees either side of straight up, in an
        /// order that mixes left and right; the speeds, spins, sizes and colors vary with the index.
        init(index: Int) {
            let spread = Double((index * 7) % ConfettiBurst.count) / Double(ConfettiBurst.count - 1) - 0.5
            let angle = -Double.pi / 2 + spread * 2.4
            let speed = 320 + Double((index * 37) % 200)
            velocity = CGVector(dx: cos(angle) * speed, dy: sin(angle) * speed)
            spin = (index.isMultiple(of: 2) ? 1 : -1) * (4 + Double(index % 5))
            size = CGSize(width: 7 + 2 * Double(index % 3), height: 4 + 2 * Double(index % 2))
            color = ConfettiBurst.colors[index % ConfettiBurst.colors.count]
        }

        /// Where the piece is `t` seconds after it left `origin`.
        func position(at t: TimeInterval, from origin: CGPoint) -> CGPoint {
            CGPoint(
                x: origin.x + velocity.dx * t,
                y: origin.y + velocity.dy * t + 0.5 * ConfettiBurst.gravity * t * t
            )
        }
    }
}

/// A short burst of confetti over the level card (phase 5 spec section 4.1). Decoration only: VoiceOver skips it, it
/// never takes a tap, and the card leaves it out with Reduce Motion. The timeline stops once the burst is over, so it
/// does not redraw every frame while the card stays open.
struct Confetti: View {
    /// When the burst started: when this view first appeared.
    @State private var start = Date()
    /// True once the burst is over and nothing is drawn any more.
    @State private var finished = false

    var body: some View {
        ZStack {
            if !finished {
                TimelineView(.animation) { timeline in
                    let t = timeline.date.timeIntervalSince(start)
                    Canvas { context, size in
                        draw(in: &context, size: size, at: t)
                    }
                }
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
        .task {
            try? await Task.sleep(for: .seconds(ConfettiBurst.duration))
            guard !Task.isCancelled else { return }
            finished = true
        }
    }

    /// Draws every piece `t` seconds into the burst, thrown from a point in the middle of the screen, a little above the
    /// center.
    private func draw(in context: inout GraphicsContext, size: CGSize, at t: TimeInterval) {
        let alpha = ConfettiBurst.opacity(at: t)
        guard alpha > 0 else { return }
        context.opacity = alpha
        let origin = CGPoint(x: size.width / 2, y: size.height * 0.4)
        for piece in ConfettiBurst.pieces {
            let point = piece.position(at: t, from: origin)
            var paper = context
            paper.translateBy(x: point.x, y: point.y)
            paper.rotate(by: .radians(piece.spin * t))
            let rect = CGRect(
                x: -piece.size.width / 2,
                y: -piece.size.height / 2,
                width: piece.size.width,
                height: piece.size.height
            )
            paper.fill(Path(rect), with: .color(piece.color))
        }
    }
}
```

- [ ] **Step 4: Write the level card**

Create `App/Views/LevelUpCard.swift`:

```swift
import SwiftUI

/// The new town level card (phase 5 spec section 4.1, phase 5A plan D4): the level number, what the level brought, and a
/// short burst of confetti. With Reduce Motion it is the same card with no confetti and no grow. It covers both screens
/// and the tab bar like the notes card, and the model counts it as a cover, so the "Town level N!" banner waits until it
/// closes. Continue, a tap anywhere once it has been up for half a second, or the VoiceOver escape gesture closes it. The
/// level jingle and the success haptic play from `RootView`, not here. The text grows with the reader's text size; when
/// the card is taller than the screen it scrolls.
struct LevelUpCard: View {
    let moment: LevelMoment
    /// Closes the card: `LevelMomentLayer` passes `GameModel.closeLevelMoment()`.
    let onClose: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AccessibilityFocusState private var titleFocused: Bool
    /// False for the first half second, so a tap that was already on its way to the board does not close the card unseen.
    @State private var acceptsTaps = false
    /// True once the card has asked to close, so a second tap while it fades out does not ask again.
    @State private var closing = false
    /// False until the card is on screen. With full motion the panel grows from 85 percent as it turns true.
    @State private var shown = false

    /// The title: "Town level 2".
    static func title(level: Int) -> String {
        "Town level \(level)"
    }

    /// The button that closes the card.
    static let continueLabel = "Continue"
    /// How long the card ignores taps after it appears.
    static let tapDelay: Duration = .milliseconds(500)
    /// When VoiceOver moves to the title: once the card has faded in, since a move set at once is often lost.
    static let focusDelay: Duration = .milliseconds(400)

    var body: some View {
        ZStack {
            // Dims the game and takes the taps meant for it. Once taps are taken, a tap here closes the card.
            Color.black.opacity(0.35)
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture { closeIfReady() }
                .accessibilityHidden(true)
            ViewThatFits(in: .vertical) {
                card
                ScrollView { card }
            }
            .frame(maxWidth: 420)
            .padding(24)
            .scaleEffect(shown || reduceMotion ? 1 : 0.85)
            // Drawn over the card, but it takes no taps, so Continue and the card still work under it.
            if FeelMotion.motion(for: .newLevel, reduceMotion: reduceMotion) == .cardWithConfetti {
                Confetti()
                    .ignoresSafeArea()
            }
        }
        .onAppear {
            withAnimation(.spring(duration: 0.35, bounce: 0.3)) { shown = true }
        }
        .task {
            try? await Task.sleep(for: Self.focusDelay)
            guard !Task.isCancelled else { return }
            titleFocused = true
        }
        .task {
            try? await Task.sleep(for: Self.tapDelay)
            guard !Task.isCancelled else { return }
            acceptsTaps = true
        }
    }

    private var card: some View {
        VStack(spacing: 14) {
            Image(systemName: "house.fill")
                .font(.system(size: 30, weight: .bold))
                .foregroundStyle(Palette.newGame)
                .accessibilityHidden(true)
            Text(Self.title(level: moment.level))
                .font(Typeface.scaled(Typeface.extraBold, size: 34, relativeTo: .largeTitle))
                .foregroundStyle(Palette.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused($titleFocused)
            ForEach(Array(moment.lines.enumerated()), id: \.offset) { _, line in
                Text(line)
                    .font(Typeface.scaled(Typeface.text, size: 17, relativeTo: .body))
                    .foregroundStyle(Palette.ink)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Button {
                closeIfReady()
            } label: {
                Text(Self.continueLabel)
                    .font(Typeface.scaled(Typeface.bold, size: 17, relativeTo: .headline))
                    .foregroundStyle(Palette.ink)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(LinearGradient(colors: [Palette.bannerTop, Palette.bannerBottom], startPoint: .top, endPoint: .bottom))
                            .shadow(color: .black.opacity(0.2), radius: 4, y: 3)
                    )
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
        }
        .padding(20)
        .background { FrostedPanel(cornerRadius: 20) }
        // A tap on the card itself closes it too; the Continue button keeps its own tap.
        .contentShape(Rectangle())
        .onTapGesture { closeIfReady() }
        // The text stops growing two sizes into the accessibility sizes, so the title still fits a phone's width in a
        // line or two. The card scrolls past that.
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        // VoiceOver stays inside the card until it is closed; the escape gesture (a two finger scrub) closes it.
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape) { closeIfReady() }
    }

    /// Closes the card once it has been up for half a second. An earlier tap does nothing, and so does a second one.
    private func closeIfReady() {
        guard acceptsTaps, !closing else { return }
        closing = true
        onClose()
    }
}

/// Shows `GameModel.levelMoment` as the level card over both screens and the tab bar (phase 5 spec section 4.1). It is a
/// view of its own so the fade belongs to the card alone and never animates the board or town change that reached the
/// level in the same update. A new moment (a level held under a cover, shown once the cover closes) gets a fresh card, so
/// its half second wait, VoiceOver focus and confetti start again.
struct LevelMomentLayer: View {
    let model: GameModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if let moment = model.levelMoment {
                LevelUpCard(moment: moment) { model.closeLevelMoment() }
                    .id(moment.id)
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: reduceMotion ? 0.15 : 0.2), value: model.levelMoment?.id)
    }
}
```

- [ ] **Step 5: Run the tests and see them pass**

Run:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/ViewTextTests -only-testing:MergevaleTests/ConfettiBurstTests 2>&1 | tail -30
```
Expected: `** TEST SUCCEEDED **`, with `Executed 4 tests, with 0 failures` for ConfettiBurstTests and 0 failures for ViewTextTests.

- [ ] **Step 6: Put the card over both tabs in RootView**

In `App/Views/RootView.swift`, find:

```swift
        // While the notes card asks, VoiceOver cannot reach the screens or the tab bar behind it.
        .accessibilityHidden(model.isAskingAboutNotes)
```

and replace it with:

```swift
        // While the notes card asks or the level card shows, VoiceOver cannot reach the screens or the tab bar behind it.
        .accessibilityHidden(model.isAskingAboutNotes || model.levelMoment != nil)
```

Then find:

```swift
        .animation(.easeOut(duration: 0.2), value: model.isAskingAboutNotes)
```

and replace it with:

```swift
        .animation(.easeOut(duration: 0.2), value: model.isAskingAboutNotes)
        // The new town level card covers both screens and the tab bar until it is closed (phase 5 spec section 4.1). The
        // model never shows it and the notes card at the same time: each one counts as a cover for the other.
        .overlay { LevelMomentLayer(model: model) }
```

The overlay goes after `.accessibilityHidden`, so VoiceOver can still reach the card itself, as it can the notes card.

- [ ] **Step 7: Run the whole app suite**

Run:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test 2>&1 | tail -30
```
Expected: `** TEST SUCCEEDED **` and 0 failures. Write down the executed test count for the Task 17 report.

- [ ] **Step 8: Manual check on the spare simulator**

Spare iPhone 17e only (E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED). Never 60D753E3.

First make a throwaway seed (never committed). It is a level 1 save with one finished cottage and a Park bed in storage, written to the app's own save file on the spare simulator. Placing the Park bed then reaches level 2 at once: 2 residents plus 5 Charm is 7 points, and level 2 starts at 6. Create `AppTests/ZZLevelSeedTemp.swift`:

```swift
import MergevaleCore
import XCTest
@testable import Mergevale

/// Throwaway, never committed: writes a level 1 save with one finished cottage and a Park bed in storage to the app's own
/// save file on the spare simulator, so placing the Park bed reaches town level 2 at once.
@MainActor
final class ZZLevelSeedTemp: XCTestCase {
    func testWriteTheLevelSeed() throws {
        var g = GameState.newGame()
        var cottage = Building(id: 1, kind: .cottage, origin: Coord(0, 0))
        cottage.parts = Catalog.building(.cottage).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
        cottage.isFinished = true
        g.town.buildings.append(cottage)
        g.town.nextBuildingID = 2
        g.catchUp(now: Date())
        g.storage = [Item(chain: .garden, tier: 6)]
        let url = GameModel.defaultSaveURL()
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(g).write(to: url, options: .atomic)
        XCTAssertEqual(g.townLevel.level, 1)
        XCTAssertEqual(g.townLevel.points, 2)
    }
}
```

Seed and open the app (this also installs the current build on the spare simulator):
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/ZZLevelSeedTemp 2>&1 | tail -5 && open -a Simulator && xcrun simctl terminate E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale; xcrun simctl launch E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale
```
Expected: `** TEST SUCCEEDED **`, then `com.dunewaterstudio.mergevale:` and a process number, and Mergevale open on the spare simulator.

Pass 1, full motion, default text size. Look at:
1. Town tab: one cottage, a Park bed in storage, "Level 1 · 2 of 6".
2. Tap the Park bed in storage, then an empty grass tile away from the cottage (the bottom right corner works). The card fades in over both tabs and the tab bar, and the panel grows from slightly smaller with a small spring. Confetti bursts up from the middle, falls and fades within about 1.5 seconds. Nothing keeps moving after that.
3. The card reads "Town level 2" in large extra bold type, then the lines from Task 4 ("Energy refilled.", "The Warehouse blueprint is free to build.", "The Flower basket has arrived."), then a gold Continue button.
4. The level jingle plays once (Task 9; Mac sound on). The simulator gives no haptic.
5. A tap within the first half second does nothing. After that, a tap on the dimmed area closes the card. Re-run the seed command, place the Park bed again and close with Continue. Do it once more and close with a tap on the card's text.
6. After the card closes, the "Town level 2! Energy refilled. ..." banner shows on the Town tab (held by Task 4) and the level line reads "Level 2 · 7 of 16". The energy pulse (Task 12) plays in the Board header, which is not on screen here, so it belongs to the Task 12 and Task 17 checks.
7. While the card shows, taps on storage, the tab bar or the board behind it do nothing.

Pass 2, Reduce Motion: on the spare simulator open the Settings app > Accessibility > Motion and turn Reduce Motion on. Re-run the seed command and place the Park bed. The same card fades in with no grow and no confetti, and the jingle still plays. Turn Reduce Motion off again.

Pass 3, largest text: run `xcrun simctl ui E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED content_size accessibility-extra-extra-extra-large`, re-run the seed command and place the Park bed. The text stops growing at the second accessibility size and lines wrap without cutting off. The card scrolls when it is taller than the screen, and Continue can be reached by scrolling. Put the size back with `xcrun simctl ui E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED content_size large`.

Accessibility Inspector (Xcode > Open Developer Tool > Accessibility Inspector, target the spare simulator) with the card up: the title has the Header trait, Continue is a Button, the confetti and the house icon are not listed, and nothing behind the card is listed.

Not checkable here: VoiceOver moving to the title after 400 ms and the two finger scrub closing the card (the simulator has no VoiceOver). List both as not verified in the Task 17 report unless they are checked on a device.

Remove the seed before committing:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && rm AppTests/ZZLevelSeedTemp.swift && xcodegen generate && git status --short
```
Expected: `ZZLevelSeedTemp.swift` is not listed. The list shows only `App/Views/RootView.swift`, `AppTests/ViewTextTests.swift`, `App/Views/Confetti.swift`, `App/Views/LevelUpCard.swift` and `AppTests/ConfettiBurstTests.swift`.

- [ ] **Step 9: Commit**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Views/Confetti.swift App/Views/LevelUpCard.swift App/Views/RootView.swift AppTests/ViewTextTests.swift AppTests/ConfettiBurstTests.swift && git commit -m "Level card: full screen new town level moment with confetti" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```

### Task 14: Town tab badge

The Town tab shows how many pieces were sent from the board since the town was last open (`model.unseenSentCount`, Task 2), and opening the tab calls `model.townSeen()` (decision D8). It uses the iOS 17 tab API: `TabView(selection:)`, `.tabItem`, `.tag` and `View.badge(_: Int)`, which SwiftUI hides at 0. Line numbers are from branch phase-5. Tasks 9 and 13 add properties and modifiers to `RootView` before this task, but do not change the lines quoted here. If an earlier task added arguments to `ContentView(...)` or `TownView(...)`, keep them; only the lines shown change. Note for Task 16: the `ContentView(model: model)` and `TownView(model: model)` lines stay as they are, but the two `.tabItem` lines change (they read `RootTab.board.title` and `RootTab.town.title`) and gain `.tag` lines, plus `.badge` on the Town tab. An edit that quotes the old `.tabItem` lines must quote the new ones.

**Files:**
- Modify: `App/Views/RootView.swift` (line 8 state; lines 11-16 the TabView; after the last line of the file, the new `RootTab` enum)
- Test: `AppTests/ViewTextTests.swift` (append inside the class, after its last test; Tasks 12 and 13 added tests there)
- Test: `AppTests/GameModelFeelTests.swift` (append inside the class, after its last test; the file is Task 2's)

- [ ] **Step 1: Write the failing test for the tabs.** In `AppTests/ViewTextTests.swift`, add this inside `ViewTextTests`, after the last test (just before the class's closing brace, the file's last line):

```swift

    // MARK: Tabs (phase 5 decision D8)

    func testTheTabsAreTheBoardThenTheTownWithTheirNamesAndIcons() {
        XCTAssertEqual(RootTab.allCases, [.board, .town])
        XCTAssertEqual(RootTab.allCases.map(\.title), ["Board", "Town"])
        XCTAssertEqual(RootTab.allCases.map(\.systemImage), ["square.grid.3x3.fill", "house.fill"])
    }
```

- [ ] **Step 2: Run it and see it fail.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/ViewTextTests/testTheTabsAreTheBoardThenTheTownWithTheirNamesAndIcons 2>&1 | tail -30
```

Expected: `error: cannot find 'RootTab' in scope`, then `** TEST FAILED **`.

- [ ] **Step 3: Add `RootTab`.** At the end of `App/Views/RootView.swift`, after the closing brace of the `HapticBeat` struct that Task 9 added (the file's last line), add:

```swift

/// The two tabs of the bar at the bottom (spec section 6), so RootView knows which one is on screen: opening the Town
/// tab clears its badge (phase 5 decision D8).
enum RootTab: Hashable, CaseIterable {
    case board
    case town

    /// The tab's name under its icon.
    var title: String {
        switch self {
        case .board: "Board"
        case .town: "Town"
        }
    }

    /// The tab's SF Symbol.
    var systemImage: String {
        switch self {
        case .board: "square.grid.3x3.fill"
        case .town: "house.fill"
        }
    }
}
```

- [ ] **Step 4: Run it and see it pass.** Same command as Step 2. Expected: `Executed 1 test, with 0 failures (0 unexpected)` and `** TEST SUCCEEDED **`.

- [ ] **Step 5: Pin the badge count after a look.** Task 2 already built `townSeen()` and tested that a look clears two sends. This test adds what the badge also relies on: a second look with nothing sent changes nothing, and the next send counts from 1 again. It passes on its first run; that is expected, because nothing in this task changes the model. In `AppTests/GameModelFeelTests.swift`, add this inside `GameModelFeelTests`, after the last test (just before the class's closing brace, the file's last line). It uses Task 2's `makeModel(_:)` helper from that file:

```swift

    // MARK: Town tab badge (Task 14)

    func testAfterTheTownIsSeenALookWithNothingSentKeepsNoBadgeAndTheNextSendShowsOne() throws {
        let timberWall = Item(chain: .lumber, tier: 6)
        var g = GameState.newGame()
        g.board[Coord(0, 1)] = .item(timberWall)
        g.board[Coord(1, 1)] = .item(timberWall)
        let model = try makeModel(g)
        model.sendToTown(from: Coord(0, 1))
        model.townSeen()
        XCTAssertEqual(model.unseenSentCount, 0, "opening the town clears the badge")
        model.townSeen()
        XCTAssertEqual(model.unseenSentCount, 0, "a second look with nothing sent changes nothing")
        model.sendToTown(from: Coord(1, 1))
        XCTAssertEqual(model.unseenSentCount, 1, "the next piece sent shows a badge of 1, not 2")
    }
```

Run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/GameModelFeelTests/testAfterTheTownIsSeenALookWithNothingSentKeepsNoBadgeAndTheNextSendShowsOne 2>&1 | tail -30
```

Expected: `Executed 1 test, with 0 failures (0 unexpected)` and `** TEST SUCCEEDED **`. If it does not compile because `makeModel(_:)`, `unseenSentCount` or `townSeen()` is missing, Task 2 is not done as the contract says: stop and finish Task 2 first.

- [ ] **Step 6: Wire the tab selection, the badge and the look.** In `App/Views/RootView.swift`:

Line 8 at the start of 5A (line 14 after Tasks 9 and 13):

```swift
    @Environment(\.scenePhase) private var scenePhase
```

becomes:

```swift
    @Environment(\.scenePhase) private var scenePhase
    /// The tab on screen. The app always opens on the Board.
    @State private var tab: RootTab = .board
```

Lines 11-16 at the start of 5A (lines 17 to 22 after Tasks 9 and 13; the start of `body`):

```swift
        TabView {
            ContentView(model: model)
                .tabItem { Label("Board", systemImage: "square.grid.3x3.fill") }
            TownView(model: model)
                .tabItem { Label("Town", systemImage: "house.fill") }
        }
```

become (the modifiers that follow the closing brace, from phase 4 and Tasks 9 and 13, stay as they are):

```swift
        TabView(selection: $tab) {
            ContentView(model: model)
                .tabItem { Label(RootTab.board.title, systemImage: RootTab.board.systemImage) }
                .tag(RootTab.board)
            TownView(model: model)
                .tabItem { Label(RootTab.town.title, systemImage: RootTab.town.systemImage) }
                .tag(RootTab.town)
                // The pieces sent from the board since the town was last open (phase 5 decision D8). SwiftUI shows no
                // badge for 0.
                .badge(model.unseenSentCount)
        }
        // Opening the Town tab clears its badge.
        .onChange(of: tab) { _, shown in
            if shown == .town {
                model.townSeen()
            }
        }
```

The app always opens on the Board, so a change of `tab` covers every time the town comes on screen. A piece can only be sent from the Board (the hint panel's button or the VoiceOver action on a board cell), so the count never grows while the town is showing.

- [ ] **Step 7: Build and run every app test.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test 2>&1 | tail -30
```

Expected: `** TEST SUCCEEDED **` with 0 failures. Record the count.

- [ ] **Step 8: Manual check on the spare simulator (iPhone 17e, E4EC7AA6 only; never 60D753E3).** This step also checks Task 12's energy pulse, which needs Task 13's level card. Create the throwaway, never committed, `AppTests/SeedTask14Check.swift`:

```swift
import MergevaleCore
import XCTest
@testable import Mergevale

/// Throwaway, never committed: writes saves for the Task 14 check into the app's own folder on the spare simulator.
final class SeedTask14Check: XCTestCase {
    /// A new game with three Timber walls (top tier) in the second row, ready to send to the town.
    func testWriteTheBadgeSave() throws {
        var g = GameState.newGame()
        for x in 0..<3 {
            g.board[Coord(x, 1)] = .item(Item(chain: .lumber, tier: 6))
        }
        try write(g)
    }

    /// Two finished cottages (4 points, level 1), energy at 50, and a third cottage that finishes 90 seconds after this
    /// runs: 6 points, so the town reaches level 2, the energy refills and the level card opens (Task 13).
    func testWriteTheLevelPulseSave() throws {
        let now = Date()
        let parts = Catalog.building(.cottage).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
        func cottage(_ id: Int, at origin: Coord, finished: Bool) -> Building {
            var b = Building(id: id, kind: .cottage, origin: origin)
            b.parts = parts
            if finished {
                b.isFinished = true
                b.earningSince = now
            } else {
                b.buildEndsAt = now.addingTimeInterval(90)
            }
            return b
        }
        var g = GameState.newGame()
        g.town.roads.formUnion([Coord(3, 4), Coord(3, 5), Coord(3, 6)])
        g.town.buildings = [
            cottage(1, at: Coord(1, 7), finished: true),
            cottage(2, at: Coord(1, 4), finished: true),
            cottage(3, at: Coord(4, 7), finished: false),
        ]
        g.town.nextBuildingID = 4
        g.energy = Energy(points: 50, countedSince: now)
        try write(g)
    }

    /// Writes `g` where the app reads its save.
    private func write(_ g: GameState) throws {
        let url = GameModel.defaultSaveURL()
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(g).write(to: url)
    }
}
```

Open the spare simulator and write the badge save (each seed run rewrites the save, then the app opens):

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcrun simctl boot E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED 2>/dev/null; xcodegen generate && open -a Simulator --args -CurrentDeviceUDID E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/SeedTask14Check/testWriteTheBadgeSave 2>&1 | tail -5 && xcrun simctl launch E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale
```

Expected: `** TEST SUCCEEDED **`, then the app opens on the Board with three Timber walls in the second row. Check:

1. Tap the first wall (row 2, column 1): the hint panel offers "Send to town"; tap it. The Town tab shows a badge with 1.
2. Send the second wall the same way: the badge shows 2.
3. Tap the Town tab: the badge is gone. Tap Board: still no badge.
4. Send the third wall: the badge shows 1 again. Tap Town: gone.
5. Turn Reduce Motion on (simulator Settings > Accessibility > Motion > Reduce Motion), run the badge seed command again, send one wall: the badge still shows 1 (decision D8: both modes raise it). Leave Reduce Motion on for step 9.
6. Run `xcrun simctl ui E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED content_size extra-extra-extra-large` and look at the badge: it does not hide the tab's icon or name. Then run `xcrun simctl ui E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED content_size large`.

Then the energy pulse (Task 12) with the level save. Turn Reduce Motion off first, then run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/SeedTask14Check/testWriteTheLevelPulseSave 2>&1 | tail -5 && xcrun simctl launch E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale
```

7. Tap the Town tab and wait until the third cottage's chip runs out (about 90 seconds after the seed): the Town level 2 card opens. The cottage's settle and dust play once, either behind the card as it opens or right after Continue (both follow decision D3).
8. Tap Continue on the Town tab, then tap Board: a moment after the Board shows, the energy count (now 100) grows a little and springs back, once. Tap Town, then Board: no second pulse.
9. Turn Reduce Motion on, run the level seed command again and repeat 7 and 8: the cottage's finish is only the fade (no growth, no dust), and on the Board the energy count reads 100 with no pulse. Turn Reduce Motion off again.
10. Optional, with VoiceOver on: the Town tab reads its badge count (the wording is the system's).

Not checkable here: the iOS 17 tab bar's badge look (the spare simulator runs iOS 27.2).

Then remove the throwaway seed:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && rm AppTests/SeedTask14Check.swift && xcodegen generate && git status --short
```

Expected: only `App/Views/RootView.swift`, `AppTests/ViewTextTests.swift` and `AppTests/GameModelFeelTests.swift` are listed, and no seed file.

- [ ] **Step 9: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Views/RootView.swift AppTests/ViewTextTests.swift AppTests/GameModelFeelTests.swift && git commit -m "Town tab badge for pieces sent from the board, cleared when the town opens" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```

### Task 15: Idle nudge

After 10 seconds of wall time with no touch on the board screen, the first two pieces that can merge (Task 1's `Board.firstMergeablePair()`) wiggle once (spec 3 and 4.1, plan D11). The model counts touches. A view modifier waits, checks and hands the pair to BoardView, which turns those two cells a little either way and back. The nudge is off with Reduce Motion. It is skipped while something covers the screen, while a piece is picked, during a drag, while the Town tab shows and while the app is in the background.

**Files:**
- Modify: `App/Model/GameModel.swift` (insert after line 29, `isAskingAboutNotes`; first line of `tapCell` at 121 to 122, `pick` at 152 to 153, `drop` at 158 to 159, `newGame` at 163 to 164; insert before line 173, the doc comment of `setCovered`; `sendSelectedToTown` at 219 to 220; `tapEnergy` at 567 to 568) Line numbers here are from the start of 5A; after Tasks 2 to 4 they are about: tapCell 148, pick 189, drop 195, newGame 200, the setCovered doc comment 218, sendSelectedToTown 290, tapEnergy 701. Match by the quoted text.
- Create: `App/Feel/IdleNudge.swift` (holds `IdleNudge` and `IdleNudgeTimer`)
- Modify: `App/Views/BoardView.swift` (Task 11's version of the file, matched by text: insert after the `drag` state; insert after the end of the `GeometryReader`; insert after the cell's `.frame(width: side, height: side)`; replace the drag's `.onEnded` block)
- Test: `AppTests/GameModelTouchTests.swift` (new)
- Test: `AppTests/IdleNudgeTests.swift` (new)

- [ ] **Step 1: Write the failing model tests**

Create `AppTests/GameModelTouchTests.swift`:

```swift
import MergevaleCore
import XCTest
@testable import Mergevale

/// The touches the idle nudge counts (phase 5 spec section 3, phase 5A plan D11): every board action and every board touch
/// that changes nothing starts the 10 second wait again.
@MainActor
final class GameModelTouchTests: XCTestCase {
    private var folder: URL!
    private let wall = Item(chain: .lumber, tier: 6)

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: folder)
    }

    /// A model that starts from `state`, saved where a real game saves.
    private func makeModel(_ state: GameState = GameState.newGame()) throws -> GameModel {
        let url = folder.appendingPathComponent("save.json")
        try JSONEncoder().encode(state).write(to: url)
        return GameModel(saveURL: url)
    }

    func testNoTouchIsCountedWhenTheGameOpens() throws {
        let model = try makeModel()
        XCTAssertEqual(model.touchCount, 0)
    }

    func testNoteTouchCountsOneMoreTouch() throws {
        let model = try makeModel()
        model.noteTouch()
        model.noteTouch()
        XCTAssertEqual(model.touchCount, 2)
    }

    func testANewGameCountsAsATouch() throws {
        let model = try makeModel()
        model.newGame()
        XCTAssertEqual(model.touchCount, 1)
    }

    func testATapOnAnEmptyCellCountsAsATouchThoughItChangesNothing() throws {
        let model = try makeModel()
        model.tapCell(Coord(0, 0))
        XCTAssertEqual(model.touchCount, 1)
        XCTAssertNil(model.selected)
    }

    func testPickingAndMovingByTapEachCountATouch() throws {
        let model = try makeModel()
        model.tapCell(Coord(2, 4))
        model.tapCell(Coord(4, 4))
        XCTAssertEqual(model.touchCount, 2)
        model.pick(Coord(4, 4))
        XCTAssertEqual(model.touchCount, 3)
        model.pick(Coord(0, 0))
        XCTAssertEqual(model.touchCount, 4, "a long press on an empty cell still counts")
    }

    func testADropCountsATouch() throws {
        let model = try makeModel()
        model.drop(from: Coord(2, 4), to: Coord(4, 4))
        XCTAssertEqual(model.touchCount, 1)
    }

    func testATapOnAGeneratorCountsATouch() throws {
        let model = try makeModel()
        model.tapCell(GameState.toolShedStart)
        XCTAssertEqual(model.touchCount, 1)
    }

    func testATapOnTheEnergyCountCountsATouchEvenBeforeEnergyIsOn() throws {
        let model = try makeModel()
        model.tapEnergy()
        XCTAssertEqual(model.touchCount, 1)
    }

    func testSendingAPieceToTheTownCountsATouch() throws {
        var g = GameState.newGame()
        g.board[Coord(1, 1)] = .item(wall)
        let model = try makeModel(g)
        model.tapCell(Coord(1, 1))
        model.sendSelectedToTown()
        XCTAssertEqual(model.touchCount, 2)
        XCTAssertEqual(model.state.storage, [wall])
    }
}
```

- [ ] **Step 2: Run the model tests and see them fail**

Run:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/GameModelTouchTests 2>&1 | tail -30
```
Expected: the test build fails. The `Testing failed:` list shows `Value of type 'GameModel' has no member 'touchCount'` and `Value of type 'GameModel' has no member 'noteTouch'`, and the last line is `** TEST FAILED **`.

- [ ] **Step 3: Count touches in the model**

Eight edits in `App/Model/GameModel.swift`. Each quoted text occurs once. Tasks 2 to 4 changed the code around some of them but not these lines.

Find:

```swift
    /// True while the game's own card asks whether to send notes (phase 4 spec section 5.2).
    private(set) var isAskingAboutNotes = false
```

Replace with:

```swift
    /// True while the game's own card asks whether to send notes (phase 4 spec section 5.2).
    private(set) var isAskingAboutNotes = false
    /// Touches on the board screen so far, for the idle nudge (phase 5 spec section 3, phase 5A plan D11). Every board
    /// action counts one, and so does a board touch that reaches no action; the board waits 10 seconds after the latest
    /// before two pieces that can merge wiggle. Not saved.
    private(set) var touchCount = 0
```

Find:

```swift
    func tapCell(_ c: Coord) {
        if let from = selected {
```

Replace with:

```swift
    func tapCell(_ c: Coord) {
        noteTouch()
        if let from = selected {
```

Find:

```swift
    func pick(_ c: Coord) {
        guard state.board[c] != nil else { return }
```

Replace with:

```swift
    func pick(_ c: Coord) {
        noteTouch()
        guard state.board[c] != nil else { return }
```

Find:

```swift
    func drop(from a: Coord, to b: Coord) {
        selected = nil
```

Replace with:

```swift
    func drop(from a: Coord, to b: Coord) {
        noteTouch()
        selected = nil
```

Find:

```swift
    func newGame() {
        state = GameState.newGame()
```

Replace with:

```swift
    func newGame() {
        noteTouch()
        state = GameState.newGame()
```

Find:

```swift
    /// Called by the views when a sheet or dialog opens over the screen (`true`) and when it closes (`false`). Closing tells
```

Replace with:

```swift
    /// Counts a touch on the board screen, so the idle nudge waits 10 seconds again (phase 5 spec section 3, phase 5A plan
    /// D11). The board actions call it themselves; the board view calls it for a touch that reaches no action, like a drag
    /// that ends in a gap.
    func noteTouch() {
        touchCount += 1
    }

    /// Called by the views when a sheet or dialog opens over the screen (`true`) and when it closes (`false`). Closing tells
```

Find:

```swift
    func sendSelectedToTown() {
        guard let c = selected else { return }
```

Replace with:

```swift
    func sendSelectedToTown() {
        noteTouch()
        guard let c = selected else { return }
```

(`sendToTown(from:)`, the VoiceOver action, calls `sendSelectedToTown()`, so it counts too.)

Find:

```swift
    func tapEnergy() {
        guard let reading = energyNow() else { return }
```

Replace with:

```swift
    func tapEnergy() {
        noteTouch()
        guard let reading = energyNow() else { return }
```

- [ ] **Step 4: Run the model tests and see them pass**

Run:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/GameModelTouchTests 2>&1 | tail -30
```
Expected: `Executed 9 tests, with 0 failures` and `** TEST SUCCEEDED **`.

- [ ] **Step 5: Commit the model part**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Model/GameModel.swift AppTests/GameModelTouchTests.swift && git commit -m "Idle nudge: count board touches in the model" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```

- [ ] **Step 6: Write the failing nudge rule tests**

Create `AppTests/IdleNudgeTests.swift`:

```swift
import MergevaleCore
import XCTest
@testable import Mergevale

/// When the idle nudge may wiggle two pieces (phase 5 spec section 3 and section 4.1, phase 5A plan D11).
@MainActor
final class IdleNudgeTests: XCTestCase {
    /// The board on screen, the app in front, full motion, nothing covering it and nothing picked or dragged.
    private let idle = IdleNudge.Conditions(
        touches: 3, motion: .wiggle, boardOnScreen: true, appActive: true, covered: false, picked: false, dragging: false
    )

    func testTheNudgeWaitsTenSecondsAndWigglesSixDegreesForHalfASecond() {
        XCTAssertEqual(IdleNudge.delay, .seconds(10))
        XCTAssertEqual(IdleNudge.peakDegrees, 6)
        XCTAssertEqual(IdleNudge.wiggleSeconds, 0.5)
    }

    func testAnIdleBoardOnScreenMayWiggle() {
        XCTAssertTrue(idle.allowWiggle)
    }

    func testReduceMotionTurnsTheNudgeOff() {
        var c = idle
        c.motion = FeelMotion.motion(for: .idleNudge, reduceMotion: true)
        XCTAssertFalse(c.allowWiggle)
        c.motion = FeelMotion.motion(for: .idleNudge, reduceMotion: false)
        XCTAssertTrue(c.allowWiggle, "full motion is the wiggle")
    }

    func testNoWiggleWhileTheTownTabShowsOrTheAppIsAway() {
        var offScreen = idle
        offScreen.boardOnScreen = false
        XCTAssertFalse(offScreen.allowWiggle)
        var away = idle
        away.appActive = false
        XCTAssertFalse(away.allowWiggle)
    }

    func testNoWiggleUnderACoverWhileAPieceIsPickedOrDuringADrag() {
        var covered = idle
        covered.covered = true
        XCTAssertFalse(covered.allowWiggle)
        var picked = idle
        picked.picked = true
        XCTAssertFalse(picked.allowWiggle)
        var dragging = idle
        dragging.dragging = true
        XCTAssertFalse(dragging.allowWiggle)
    }

    func testANewTouchMakesNewConditionsSoTheWaitStartsAgain() {
        var touched = idle
        touched.touches += 1
        XCTAssertNotEqual(touched, idle)
    }
}
```

- [ ] **Step 7: Run the nudge rule tests and see them fail**

Run:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/IdleNudgeTests 2>&1 | tail -30
```
Expected: the test build fails. The `Testing failed:` list shows `Cannot find 'IdleNudge' in scope`, and the last line is `** TEST FAILED **`.

- [ ] **Step 8: Write the nudge rules and the timer**

Create `App/Feel/IdleNudge.swift`:

```swift
import MergevaleCore
import SwiftUI

/// The rules of the idle nudge (phase 5 spec section 3 and the table in section 4.1, phase 5A plan D11): after 10 seconds
/// of wall time with no touch on the board screen, the first two pieces that can merge wiggle once. The next touch starts
/// a new wait, so it plays once per idle stretch. Kept out of the view so the tests can check when it may play.
enum IdleNudge {
    /// How long the board waits after the latest touch. Wall time, never the game clock, which holds after a restart.
    static let delay: Duration = .seconds(10)
    /// The furthest a wiggling piece turns either way, in degrees.
    static let peakDegrees: Double = 6
    /// How long one wiggle lasts, in seconds.
    static let wiggleSeconds: Double = 0.5

    /// What decides whether the board may wiggle, read when a wait starts. A change in any of them starts the wait again,
    /// so they hold for the whole wait and are still true when it ends.
    struct Conditions: Equatable {
        /// Touches the model has counted (`GameModel.touchCount`).
        var touches: Int
        /// The idle nudge's motion for the Reduce Motion setting: `.wiggle`, or `.none` with Reduce Motion on.
        var motion: FeelMotion.Motion
        /// True while the board is on screen: the Board tab shows.
        var boardOnScreen: Bool
        /// True while the app is in front.
        var appActive: Bool
        /// True while a sheet, a dialog, the notes card or the level card covers the screen.
        var covered: Bool
        /// True while a piece is picked.
        var picked: Bool
        /// True while a piece is being dragged.
        var dragging: Bool

        /// True when a wiggle may play: full motion, the board on screen, the app in front, nothing covering the screen, no
        /// piece picked and no drag under way.
        var allowWiggle: Bool {
            motion == .wiggle && boardOnScreen && appActive && !covered && !picked && !dragging
        }
    }
}

/// Runs the idle nudge's wait for the board (phase 5A plan D11). The wait starts again whenever the conditions change: a
/// touch the model counts, a drag starting or ending, the board coming on screen, the app coming to the front, a cover
/// opening or closing, a pick, or Reduce Motion. When the wait ends, the pair is found on the board as it is then, since
/// pieces may have moved meanwhile.
struct IdleNudgeTimer: ViewModifier {
    let model: GameModel
    /// True while a piece is being dragged.
    let dragging: Bool
    /// Called with the two cells to wiggle.
    let onNudge: (MergeablePair) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    /// True while the board is on screen. The tab bar keeps the board alive while the Town tab shows, and says so through
    /// onAppear and onDisappear (phase 5A plan D18).
    @State private var visible = false

    func body(content: Content) -> some View {
        let conditions = IdleNudge.Conditions(
            touches: model.touchCount,
            motion: FeelMotion.motion(for: .idleNudge, reduceMotion: reduceMotion),
            boardOnScreen: visible,
            appActive: scenePhase == .active,
            covered: model.isScreenCovered,
            picked: model.selected != nil,
            dragging: dragging
        )
        return content
            .onAppear { visible = true }
            .onDisappear { visible = false }
            .task(id: conditions) {
                guard conditions.allowWiggle else { return }
                try? await Task.sleep(for: IdleNudge.delay)
                guard !Task.isCancelled, let pair = model.state.board.firstMergeablePair() else { return }
                onNudge(pair)
            }
    }
}
```

- [ ] **Step 9: Run the nudge rule tests and see them pass**

Run:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/IdleNudgeTests 2>&1 | tail -30
```
Expected: `Executed 6 tests, with 0 failures` and `** TEST SUCCEEDED **`.

- [ ] **Step 10: Wiggle the pair on the board**

Four edits in `App/Views/BoardView.swift`. First check the anchors are still there after Task 11:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && grep -c "@GestureState private var drag: DragInfo?" App/Views/BoardView.swift; grep -c "\.frame(width: geo.size.width, height: geo.size.height)" App/Views/BoardView.swift; grep -c "^        \.frame(width: side, height: side)$" App/Views/BoardView.swift; grep -c "^                \.onEnded { value in$" App/Views/BoardView.swift; grep -c "let target = BoardGeometry.coord(at: value.location, side: side) else { return }" App/Views/BoardView.swift
```
Expected: `1` five times. These greps check the leading spaces too, so a `1` means the Find blocks below match Task 11's file exactly. If Task 11 changed one of these lines, apply that edit at the same place in the new code:
- the state goes next to `drag`;
- the modifier goes right after the `GeometryReader`'s closing brace;
- the wiggle goes right after the cell's `.frame(width: side, height: side)`, outside Task 11's keyframe animator;
- the `noteTouch()` call goes in the branch of the drag's `onEnded` that returns without a drop.

Find:

```swift
    /// Resets by itself when the gesture ends or is cancelled (a call, the app leaving), so a piece never stays lifted.
    @GestureState private var drag: DragInfo?
```

Replace with:

```swift
    /// Resets by itself when the gesture ends or is cancelled (a call, the app leaving), so a piece never stays lifted.
    @GestureState private var drag: DragInfo?
    /// How many times each cell has wiggled for the idle nudge (phase 5A plan D11). A cell's count is its wiggle's
    /// trigger and only goes up, so each nudge plays once and a redraw never plays it again.
    @State private var wiggles: [Coord: Int] = [:]
```

Find:

```swift
            .frame(width: geo.size.width, height: geo.size.height)
        }
```

Replace with:

```swift
            .frame(width: geo.size.width, height: geo.size.height)
        }
        // After 10 seconds with no touch, the first two pieces that can merge wiggle once (phase 5 spec section 3).
        .modifier(IdleNudgeTimer(model: model, dragging: drag != nil) { pair in
            wiggles[pair.first, default: 0] += 1
            wiggles[pair.second, default: 0] += 1
        })
```

Find:

```swift
        .frame(width: side, height: side)
```

Replace with:

```swift
        .frame(width: side, height: side)
        // The idle nudge's wiggle: the cell turns a little either way and back, in half a second. Taps and drags work
        // as usual while it plays.
        .keyframeAnimator(initialValue: 0.0, trigger: wiggles[c, default: 0]) { content, degrees in
            content.rotationEffect(.degrees(degrees))
        } keyframes: { _ in
            KeyframeTrack {
                CubicKeyframe(IdleNudge.peakDegrees, duration: IdleNudge.wiggleSeconds * 0.2)
                CubicKeyframe(-IdleNudge.peakDegrees, duration: IdleNudge.wiggleSeconds * 0.25)
                CubicKeyframe(IdleNudge.peakDegrees * 0.5, duration: IdleNudge.wiggleSeconds * 0.2)
                CubicKeyframe(-IdleNudge.peakDegrees * 0.25, duration: IdleNudge.wiggleSeconds * 0.15)
                CubicKeyframe(0, duration: IdleNudge.wiggleSeconds * 0.2)
            }
        }
```

Find:

```swift
                .onEnded { value in
                    guard model.state.board[c] != nil,
                          let target = BoardGeometry.coord(at: value.location, side: side) else { return }
                    model.drop(from: c, to: target)
                }
```

Replace with:

```swift
                .onEnded { value in
                    guard model.state.board[c] != nil,
                          let target = BoardGeometry.coord(at: value.location, side: side) else {
                        // A drag from an empty cell, or one that ends in a gap or off the board, moves nothing, but it
                        // is still a touch, so the idle nudge waits again.
                        model.noteTouch()
                        return
                    }
                    model.drop(from: c, to: target)
                }
```

A tap, a long press and a drop already count through `tapCell`, `pick` and `drop`, so the tap and long press closures stay as they are. The trigger only ever goes up, so the wiggle never plays on appear or when the board redraws. There is no broad `.animation(_:value:)`.

- [ ] **Step 11: Run the whole app suite**

Run:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test 2>&1 | tail -30
```
Expected: `** TEST SUCCEEDED **` and 0 failures, with 15 more tests than after Task 14 (9 in GameModelTouchTests, 6 in IdleNudgeTests). No existing test changes.

- [ ] **Step 12: Manual check on the spare simulator**

Spare iPhone 17e only (E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED). Never 60D753E3. The suite run in Step 11 installed the current build. Open it:
```bash
open -a Simulator && xcrun simctl terminate E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale; xcrun simctl launch E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale
```
Expected: `com.dunewaterstudio.mergevale:` and a process number.

Look at, on the Board tab:
1. Tap New game (the arrow in the header; Task 16 later moves it into Settings) and confirm Start over. Touch nothing. About 10 seconds later the two Twigs (fifth row, third and fifth columns) each turn a little left and right once, in about half a second, and sit still. Wait 20 more seconds: no second wiggle.
2. Tap an empty cell. About 10 seconds later the Twigs wiggle again.
3. Tap a Twig to pick it and wait 15 seconds: no wiggle while it is picked. Tap the same Twig again to drop the pick: about 10 seconds later they wiggle.
4. Press and drag a Twig, then hold it still for 15 seconds: no wiggle. Let go over a gap between cells: the piece goes back, and about 10 seconds later they wiggle.
5. Tap New game and leave the Start over question open for 15 seconds: no wiggle under it. Tap Cancel: about 10 seconds later they wiggle.
6. Switch to the Town tab for 15 seconds, then back to Board: the wiggle comes about 10 seconds after coming back, not at once.
7. Tap a wiggling Twig, or start dragging it in the middle of a wiggle: the tap and the drag work as usual.
8. Merge the two Twigs: with no pair left, nothing wiggles. Tap the Tool shed a few times: 10 seconds after the last tap, the first pair in reading order (top row first, left to right) wiggles.
9. Turn Reduce Motion on (Settings app > Accessibility > Motion), come back and wait 20 seconds: nothing wiggles. Turn it off again.

- [ ] **Step 13: Commit**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Feel/IdleNudge.swift App/Views/BoardView.swift AppTests/IdleNudgeTests.swift && git commit -m "Idle nudge: wiggle the first mergeable pair after 10 seconds idle" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```


### Task 16: Settings sheet, press feel and sounds on buttons

**Files:**
- Create: `App/Feel/ViewSounds.swift`, `App/Feel/PressFeel.swift`, `App/Views/SettingsSheet.swift`
- Modify (line numbers are from today's files; Tasks 2 to 15 move some of them, so match the quoted text):
  - `App/Model/Notifications.swift`: 12-13 and 19-21 (the `NoteCenter` protocol), 62-70 (the end of `SystemNoteCenter`)
  - `App/Model/GameModel.swift`: insert before 604 (the doc comment of `plannedNotes()`)
  - `App/Views/ContentView.swift`: 3-5, 9-13, 26-41, 48-57
  - `App/Views/RootView.swift`: 12, 14, 23, 37-38, 49-54, 68 (Tasks 9, 13 and 14 edit this file before Task 16)
  - `App/Views/TownView.swift`: 6-8, 23, 32, 35-36, 58-61 (Task 12 edits this file before Task 16)
  - `App/Views/ShopSheet.swift`: 6-7, 136-145, 155-157
  - `App/Views/TownToolRow.swift`: 6-8, 34-35, 134-135
  - `App/Views/NotesAskCard.swift`: 6-7, 50-51, 63-66, 73-76
  - `App/Views/BoardHintPanel.swift`: 54-55
  - `App/Views/LevelUpCard.swift`: the Continue button's `.buttonStyle(.plain)` (Task 13's file)
  - `App/Views/Palette.swift`: 12
- Test:
  - Create `AppTests/ViewSoundsTests.swift`
  - Modify `AppTests/GameModelNotesTests.swift`: 1-3, 23-25, insert before 257
  - Modify `AppTests/ViewTextTests.swift`: insert before 184 (`// MARK: Drop point`)

Order: Steps 1 to 6 add `ViewSounds` and `PressFeel`; Steps 7 to 12 the notes status; Steps 13 to 17 the sheet; Steps 18 to 29 wire everything in one commit, so every commit compiles.

- [ ] **Step 1: Write the failing test for `ViewSounds` and `PressFeel`.** Create `AppTests/ViewSoundsTests.swift`:

```swift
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
```

- [ ] **Step 2: Run it and see it fail.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/ViewSoundsTests 2>&1 | tail -30
```

Expected: the test build fails with `ViewSoundsTests.swift:21:25: error: cannot find type 'ViewSounds' in scope` (and the same for `PressFeel`), ending in `** TEST FAILED **`.

- [ ] **Step 3: Create `App/Feel/ViewSounds.swift`.**

```swift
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

    /// Plays the music loop while the app is in front (`inFront`) and the Music switch is on, and stops it otherwise
    /// (phase 5 spec section 4.3). With no loop in the app (5A, contract D10) it does nothing at all, so the audio
    /// session is never set up for music that does not exist.
    func updateMusic(inFront: Bool) {
        guard player.hasMusic else { return }
        player.setMusic(playing: inFront && settings.music)
    }
}
```

- [ ] **Step 4: Create `App/Feel/PressFeel.swift`.**

```swift
import SwiftUI

/// The press feel of the game's own buttons (phase 5 spec section 4.3, contract D12): the button shrinks to 96 percent
/// while a finger is on it and springs back when it lifts. With Reduce Motion it stays still. The label is otherwise
/// drawn as it is, like the plain style. No sound plays here: a press dragged off the button and let go does not tap
/// it, so each action plays its own sound.
struct PressFeel: ButtonStyle {
    /// How far a pressed button shrinks.
    static let pressedScale: CGFloat = 0.96

    /// The button's scale: `pressedScale` while pressed, full size otherwise and always with Reduce Motion.
    static func scale(pressed: Bool, reduceMotion: Bool) -> CGFloat {
        pressed && !reduceMotion ? pressedScale : 1
    }

    func makeBody(configuration: Configuration) -> some View {
        PressFeelLabel(configuration: configuration)
    }
}

/// The pressed button's label, a view of its own so it can read Reduce Motion from the environment.
private struct PressFeelLabel: View {
    let configuration: ButtonStyleConfiguration
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        configuration.label
            .scaleEffect(PressFeel.scale(pressed: configuration.isPressed, reduceMotion: reduceMotion))
            .animation(reduceMotion ? nil : .spring(duration: 0.2, bounce: 0.4), value: configuration.isPressed)
    }
}
```

- [ ] **Step 5: Run it and see it pass.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/ViewSoundsTests 2>&1 | tail -30
```

Expected: `Executed 6 tests, with 0 failures` and `** TEST SUCCEEDED **`.

- [ ] **Step 6: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Feel/ViewSounds.swift App/Feel/PressFeel.swift AppTests/ViewSoundsTests.swift
git commit -m "App: button and sheet sounds behind the Sound effects switch, and the press feel" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```

- [ ] **Step 7: Write the failing tests for the notes row.** In `AppTests/GameModelNotesTests.swift`, three edits.

Imports (lines 1-3), before:

```swift
import MergevaleCore
import XCTest
@testable import Mergevale
```

after:

```swift
import MergevaleCore
import UserNotifications
import XCTest
@testable import Mergevale
```

The end of `FakeNotes` (lines 23-25), before:

```swift
        func scheduleIfAllowed(_ notes: [PlannedNote]) { scheduled.append(notes) }
        func removeAll() { removals += 1 }
    }
```

after:

```swift
        func scheduleIfAllowed(_ notes: [PlannedNote]) { scheduled.append(notes) }
        func removeAll() { removals += 1 }
        /// What `readStatus` answers, a moment later on the main actor as the system does.
        var status: NotesStatus = .asked
        func readStatus(then: @escaping @MainActor @Sendable (NotesStatus) -> Void) {
            let status = self.status
            Task { @MainActor in then(status) }
        }
    }
    /// Set by a callback the model calls on the main actor.
    @MainActor private final class Flag {
        var isSet = false
    }
```

Before `    func testTheCardAsksInTheSpecsWords() {` (line 257), insert:

```swift
    // MARK: The Settings row (phase 5 spec section 4.4, contract D19)

    func testTheSettingsRowReadsWhetherTheSystemWasEverAsked() async throws {
        let model = try makeModel(gameWithFirstCottage())
        notes.status = .neverAsked
        let before = await model.notesStatus()
        XCTAssertEqual(before, .neverAsked)
        notes.status = .asked
        let after = await model.notesStatus()
        XCTAssertEqual(after, .asked)
    }

    func testWithoutANoteCenterTheSettingsRowOnlyOpensTheSettingsApp() async throws {
        try JSONEncoder().encode(gameWithFirstCottage()).write(to: saveURL)
        let clock = self.clock
        let model = GameModel(saveURL: saveURL, clock: { clock.now })
        let status = await model.notesStatus()
        XCTAssertEqual(status, .asked)
        model.turnOnNotes {}
        XCTAssertNil(askedFlag, "nothing is asked and nothing is kept")
    }

    func testOnlyANotDeterminedAnswerCountsAsNeverAsked() {
        XCTAssertEqual(SystemNoteCenter.status(for: .notDetermined), .neverAsked)
        XCTAssertEqual(SystemNoteCenter.status(for: .denied), .asked)
        XCTAssertEqual(SystemNoteCenter.status(for: .authorized), .asked)
        XCTAssertEqual(SystemNoteCenter.status(for: .provisional), .asked)
    }

    func testTurnOnNotesShowsTheSystemPromptAndTheCardNeverAsksAfter() throws {
        let model = try makeModel(game(energy: 0, countedSecondsAgo: 28))
        model.turnOnNotes {}
        XCTAssertEqual(notes.systemAsks, 1)
        XCTAssertEqual(askedFlag, true)
        notes.answerSystem?()
        model.tapCell(GameState.toolShedStart)
        XCTAssertEqual(model.notice?.text, "Out of energy. 1 more in 1 min 32 s.")
        XCTAssertFalse(model.isAskingAboutNotes, "the card does not ask after the system has")
    }

    func testNewsWaitsForTheSystemPromptFromSettingsAndThenForTheSheet() throws {
        var g = game(energy: 50)
        let id = addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        if let i = g.town.buildings.firstIndex(where: { $0.id == id }) {
            g.town.buildings[i].buildEndsAt = clock.now.addingTimeInterval(30)
        }
        let model = try makeModel(g)
        let answered = Flag()
        model.setCovered(true)
        model.turnOnNotes { answered.isSet = true }
        clock.now = clock.now.addingTimeInterval(31)
        model.catchUp()
        XCTAssertNotEqual(model.notice?.text, "Cottage finished!", "the system prompt covers the screen")
        notes.answerSystem?()
        XCTAssertTrue(answered.isSet, "the row hears when the prompt is answered")
        XCTAssertNotEqual(model.notice?.text, "Cottage finished!", "the Settings sheet still covers the screen")
        model.setCovered(false)
        XCTAssertEqual(model.notice?.text, "Cottage finished!")
    }

```

- [ ] **Step 8: Run them and see them fail.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/GameModelNotesTests 2>&1 | tail -30
```

Expected: the test build fails with `GameModelNotesTests.swift:27:21: error: cannot find type 'NotesStatus' in scope`, ending in `** TEST FAILED **`.

- [ ] **Step 9: Add the status read to `App/Model/Notifications.swift`.** Three edits.

Before (lines 12-13):

```swift
/// Local notes (phase 4 spec section 5.2) behind a protocol, so tests use a fake.
protocol NoteCenter: AnyObject {
```

after:

```swift
/// Whether the system has shown its own prompt about notes yet, for the Settings sheet's notes row (phase 5 spec section
/// 4.4, contract D19).
enum NotesStatus: Equatable, Sendable {
    /// Never asked: the row says "Turn on notes" and shows the system's prompt.
    case neverAsked
    /// Asked before, whatever the answer: the row opens Mergevale's page in the Settings app, where the answer can change.
    case asked
}

/// Local notes (phase 4 spec section 5.2) behind a protocol, so tests use a fake.
protocol NoteCenter: AnyObject {
```

In the same protocol (lines 19-21), before:

```swift
    /// Removes every scheduled note and every note already shown.
    func removeAll()
}
```

after:

```swift
    /// Removes every scheduled note and every note already shown.
    func removeAll()
    /// Reads whether the system has asked about notes yet, then calls `then` on the main actor with the answer.
    func readStatus(then: @escaping @MainActor @Sendable (NotesStatus) -> Void)
}
```

The end of `SystemNoteCenter` (lines 62-70), before:

```swift
    func removeAll() {
        let center = self.center
        round.withLock { count in
            count += 1
            center.removeAllPendingNotificationRequests()
            center.removeAllDeliveredNotifications()
        }
    }
}
```

after:

```swift
    func removeAll() {
        let center = self.center
        round.withLock { count in
            count += 1
            center.removeAllPendingNotificationRequests()
            center.removeAllDeliveredNotifications()
        }
    }

    func readStatus(then: @escaping @MainActor @Sendable (NotesStatus) -> Void) {
        center.getNotificationSettings { settings in
            let status = Self.status(for: settings.authorizationStatus)
            Task { @MainActor in then(status) }
        }
    }

    /// The row's status for the system's answer: never asked only while it is not determined.
    static func status(for authorization: UNAuthorizationStatus) -> NotesStatus {
        authorization == .notDetermined ? .neverAsked : .asked
    }
}
```

- [ ] **Step 10: Add the two model methods to `App/Model/GameModel.swift`.** Before the line `    /// The notes to schedule when the app goes to the background (spec section 5.2): "Energy is full." when energy is on` (about line 781 once Tasks 2 to 15 are in, right after `answerNotesAsk(yes:)`), insert:

```swift
    /// Whether the system has asked about notes yet, for the Settings sheet's notes row (phase 5 spec section 4.4, contract
    /// D19). With no note center there is nothing to ask, so the row only opens the Settings app.
    func notesStatus() async -> NotesStatus {
        guard let notes else { return .asked }
        return await withCheckedContinuation { continuation in
            notes.readStatus { continuation.resume(returning: $0) }
        }
    }

    /// "Turn on notes" in the Settings sheet (contract D19): shows the system's prompt, as a yes on the notes card does,
    /// and keeps the card from asking later. The prompt covers the screen, so news that comes meanwhile waits for it (and
    /// for the sheet under it). `answered` runs once the prompt is answered, so the row can read the status again. With no
    /// note center it does nothing.
    func turnOnNotes(then answered: @escaping @MainActor @Sendable () -> Void) {
        guard let notes else { return }
        settings.set(true, forKey: Self.notesAskedKey)
        awaitingSystemAnswer = true
        updateCover()
        notes.askSystem { [weak self] in
            guard let self else { return }
            self.awaitingSystemAnswer = false
            self.updateCover()
            answered()
        }
    }

```

- [ ] **Step 11: Run them and see them pass.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/GameModelNotesTests 2>&1 | tail -30
```

Expected: `with 0 failures` and `** TEST SUCCEEDED **` (20 tests: 14 before, 1 from Task 4, plus these 5).

- [ ] **Step 12: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Model/Notifications.swift App/Model/GameModel.swift AppTests/GameModelNotesTests.swift
git commit -m "App: the notes status read and Turn on notes for the Settings sheet" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```

- [ ] **Step 13: Write the failing tests for the sheet's words.** In `AppTests/ViewTextTests.swift`, before `    // MARK: Drop point` (line 184), insert:

```swift
    // MARK: Settings

    func testTheSettingsSheetUsesTheseWords() {
        XCTAssertEqual(SettingsSheet.title, "Settings")
        XCTAssertEqual(SettingsSheet.soundEffects, "Sound effects")
        XCTAssertEqual(SettingsSheet.music, "Music")
        XCTAssertEqual(SettingsSheet.haptics, "Haptics")
        XCTAssertEqual(SettingsSheet.close, "Close")
    }

    func testStartOverInSettingsAsksTheSameQuestionAsTheOldNewGameButton() {
        XCTAssertEqual(SettingsSheet.startOver, "Start over")
        XCTAssertEqual(SettingsSheet.startOverQuestion, "Start over?")
        XCTAssertEqual(SettingsSheet.startOverMessage, "This clears the board, the town, storage and coins.")
        XCTAssertEqual(SettingsSheet.cancel, "Cancel")
    }

    func testTheNotesRowTurnsNotesOnUntilTheSystemHasAskedThenOpensTheSettingsApp() {
        XCTAssertEqual(SettingsSheet.notesRowTitle(.neverAsked), "Turn on notes")
        XCTAssertEqual(SettingsSheet.notesRowHint(.neverAsked), "Asks whether Mergevale may send notes")
        XCTAssertEqual(SettingsSheet.notesRowTitle(.asked), "Notification settings")
        XCTAssertEqual(SettingsSheet.notesRowHint(.asked), "Opens Mergevale in the Settings app")
    }

```

- [ ] **Step 14: Run them and see them fail.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/ViewTextTests 2>&1 | tail -30
```

Expected: the test build fails with `error: cannot find 'SettingsSheet' in scope`, ending in `** TEST FAILED **`.

- [ ] **Step 15: Create `App/Views/SettingsSheet.swift`.**

```swift
import SwiftUI

/// The Settings sheet (phase 5 spec section 4.4), opened by the gear in the board header: switches for Sound effects,
/// Music and Haptics, a row for notes, and Start over, which moved here from the header so the gear could take its
/// place (contract D7). The switches are kept in the phone's settings through `FeelSettings`, not in the save, so Start
/// over keeps them. The Music switch shows only once a music loop is in the app (contract D10). Like the Shop, the
/// title and Close stay put while the rows scroll.
struct SettingsSheet: View {
    let model: GameModel
    /// The player and the switches. The rows play the button sound through it.
    let sounds: ViewSounds
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    /// What the notes row offers, read from the system each time the sheet opens. Until the answer comes the row opens
    /// the Settings app.
    @State private var notesStatus: NotesStatus = .asked
    /// True while the Start over question is open. It does not call `setCovered`: the sheet already covers the screen,
    /// and that is one switch, so the question closing would uncover the open sheet (contract D17).
    @State private var confirmingStartOver = false

    static let title = "Settings"
    static let soundEffects = "Sound effects"
    static let music = "Music"
    static let haptics = "Haptics"
    static let close = "Close"
    static let startOver = "Start over"
    static let startOverQuestion = "Start over?"
    static let startOverMessage = "This clears the board, the town, storage and coins."
    static let cancel = "Cancel"

    /// The notes row's words: "Turn on notes" while the system has never asked, "Notification settings" after.
    static func notesRowTitle(_ status: NotesStatus) -> String {
        switch status {
        case .neverAsked: return "Turn on notes"
        case .asked: return "Notification settings"
        }
    }

    /// What VoiceOver adds after the notes row's words: what a tap on it does.
    static func notesRowHint(_ status: NotesStatus) -> String {
        switch status {
        case .neverAsked: return "Asks whether Mergevale may send notes"
        case .asked: return "Opens Mergevale in the Settings app"
        }
    }

    var body: some View {
        @Bindable var settings = sounds.settings
        VStack(alignment: .leading, spacing: 0) {
            header
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 8)
            ScrollView {
                VStack(alignment: .leading, spacing: 4) {
                    switchRow(Self.soundEffects, isOn: $settings.soundEffects)
                    if sounds.player.hasMusic {
                        switchRow(Self.music, isOn: $settings.music)
                    }
                    switchRow(Self.haptics, isOn: $settings.haptics)
                    Divider()
                        .padding(.vertical, 8)
                    notesRow
                    startOverRow
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
        }
        .background(Palette.paper)
        .tint(Palette.newGame)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        // On the sheet's own view: a question on the board's view would not show over the sheet.
        .confirmationDialog(Self.startOverQuestion, isPresented: $confirmingStartOver, titleVisibility: .visible) {
            Button(Self.startOver, role: .destructive) {
                model.newGame()
                dismiss()
            }
            Button(Self.cancel, role: .cancel) {}
        } message: {
            Text(Self.startOverMessage)
        }
        .task {
            notesStatus = await model.notesStatus()
        }
    }

    private var header: some View {
        HStack {
            Text(Self.title)
                .font(Typeface.scaled(Typeface.extraBold, size: 28, relativeTo: .title))
                .foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Button(Self.close) { dismiss() }
                .font(Typeface.scaled(Typeface.bold, size: 16, relativeTo: .callout))
                .foregroundStyle(Palette.newGame)
                .frame(minWidth: 44, minHeight: 44)
        }
    }

    /// One switch with its name. The whole row is at least 44 points tall.
    private func switchRow(_ title: String, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            Text(title)
                .font(Typeface.scaled(Typeface.bold, size: 17, relativeTo: .headline))
                .foregroundStyle(Palette.ink)
        }
        .frame(minHeight: 44)
    }

    /// "Turn on notes" shows the system's prompt and reads the status again once it is answered; "Notification
    /// settings" opens Mergevale's page in the Settings app.
    private var notesRow: some View {
        Button {
            sounds.play(.button)
            switch notesStatus {
            case .neverAsked:
                Task {
                    await withCheckedContinuation { continuation in
                        model.turnOnNotes { continuation.resume() }
                    }
                    notesStatus = await model.notesStatus()
                }
            case .asked:
                if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                    openURL(url)
                }
            }
        } label: {
            rowLabel(Self.notesRowTitle(notesStatus), systemImage: notesStatus == .neverAsked ? "bell.fill" : "arrow.up.forward.app")
        }
        .buttonStyle(PressFeel())
        .accessibilityHint(Self.notesRowHint(notesStatus))
    }

    /// Start over asks first, with the same question the board header asked before 5A.
    private var startOverRow: some View {
        Button(role: .destructive) {
            sounds.play(.button)
            confirmingStartOver = true
        } label: {
            rowLabel(Self.startOver, systemImage: "arrow.counterclockwise")
        }
        .buttonStyle(PressFeel())
        .accessibilityHint("Asks before starting over")
    }

    /// A tappable row: its words and an icon at the end, at least 44 points tall, tappable across its whole width.
    private func rowLabel(_ title: String, systemImage: String) -> some View {
        HStack {
            Text(title)
                .font(Typeface.scaled(Typeface.bold, size: 17, relativeTo: .headline))
                .foregroundStyle(Palette.newGame)
            Spacer(minLength: 8)
            Image(systemName: systemImage)
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(Palette.newGame)
                .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity, minHeight: 44)
        .contentShape(Rectangle())
    }
}
```

The rows' text uses `Palette.newGame` on `Palette.paper`, the pair the Shop's Close button already uses (about 7.3 to 1), so no new color and no new contrast test.

- [ ] **Step 16: Run them and see them pass.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/ViewTextTests 2>&1 | tail -30
```

Expected: `with 0 failures` and `** TEST SUCCEEDED **` (30 tests: 20 before 5A, 4 from Task 12, 2 from Task 13, 1 from Task 14, plus these 3).

- [ ] **Step 17: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Views/SettingsSheet.swift AppTests/ViewTextTests.swift
git commit -m "App: the Settings sheet with the feel switches, the notes row and Start over" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```

- [ ] **Step 18: Check the names Task 9 gave `RootView`.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && grep -nE "let (settings: FeelSettings|sound: SoundPlayer)" App/Views/RootView.swift
```

Expected: two lines, one for each property. If Task 9 used other names, use them in the `sounds` property of Step 20 and nowhere else.

- [ ] **Step 19: The gear and the Settings sheet in `App/Views/ContentView.swift`.** Four edits.

Before (lines 3-5):

```swift
struct ContentView: View {
    let model: GameModel
    @State private var confirmingNewGame = false
```

after:

```swift
struct ContentView: View {
    let model: GameModel
    /// The button and sheet sounds (phase 5 spec section 4.3).
    let sounds: ViewSounds
    /// True while the Settings sheet is open (phase 5 spec section 4.4).
    @State private var showingSettings = false
```

Before (lines 9-13):

```swift
            // The title and the counts stop growing at the largest standard text size and the New game icon never
            // grows, so the header never takes the board's room at the accessibility sizes. The hint below grows one
            // size further (see BoardHintPanel).
            // Only the title gives way: the energy count and the coins keep their full width, so they always show whole,
            // and the title shrinks to half size when the row is tight. New game is an icon to leave the room.
```

after:

```swift
            // The title and the counts stop growing at the largest standard text size and the Settings gear never
            // grows, so the header never takes the board's room at the accessibility sizes. The hint below grows one
            // size further (see BoardHintPanel).
            // Only the title gives way: the energy count and the coins keep their full width, so they always show whole,
            // and the title shrinks to half size when the row is tight. The gear took New game's 44 point slot, so the
            // row is as wide as before (contract D7); Start over is in the Settings sheet now.
```

Before (lines 26-41):

```swift
                Button {
                    confirmingNewGame = true
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(Palette.newGame)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("New game")
                .accessibilityHint("Asks before starting over")
                // The icon does not grow with the text size, so a long press shows its name large.
                .accessibilityShowsLargeContentViewer {
                    Label("New game", systemImage: "arrow.counterclockwise")
                }
```

after:

```swift
                Button {
                    showingSettings = true
                } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(Palette.newGame)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressFeel())
                .accessibilityLabel(SettingsSheet.title)
                .accessibilityHint("Sound, haptics, notes and Start over")
                // The icon does not grow with the text size, so a long press shows its name large.
                .accessibilityShowsLargeContentViewer {
                    Label(SettingsSheet.title, systemImage: "gearshape.fill")
                }
```

Before (lines 48-57):

```swift
        .confirmationDialog("Start over?", isPresented: $confirmingNewGame, titleVisibility: .visible) {
            Button("Start over", role: .destructive) {
                model.newGame()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This clears the board, the town, storage and coins.")
        }
        // Catch-up news that comes while the question is open waits for it to close.
        .onChange(of: confirmingNewGame) { _, open in model.setCovered(open) }
```

after:

```swift
        .sheet(isPresented: $showingSettings) {
            SettingsSheet(model: model, sounds: sounds)
                .presentationDetents([.medium, .large])
        }
        // Catch-up news that comes while Settings is open waits for it to close. Opening and closing each play their
        // sound; the gear itself plays none, so one tap is one sound (contract D12).
        .onChange(of: showingSettings) { _, open in
            model.setCovered(open)
            sounds.play(open ? .sheetOpen : .sheetClose)
        }
```

- [ ] **Step 20: Sounds and music in `App/Views/RootView.swift`.** Six edits; match the quoted text (Tasks 9, 13 and 14 added lines around it, such as `.tag` and `.badge` after the two screens; leave those as they are).

1. `            ContentView(model: model)` becomes `            ContentView(model: model, sounds: sounds)`.
2. `            TownView(model: model)` becomes `            TownView(model: model, sounds: sounds)`.
3. `                NotesAskCard(model: model)` becomes `                NotesAskCard(model: model, sounds: sounds)`.
4. Before:

```swift
        .onChange(of: scenePhase) { _, phase in
            switch phase {
```

after:

```swift
        .onChange(of: scenePhase) { _, phase in
            sounds.updateMusic(inFront: phase != .background)
            switch phase {
```

5. Before:

```swift
        // The first open does the same as coming back. Catching up twice finds nothing the second time, and the once a
        // minute limit stops a second web read when the scene also turns active.
        .task {
            model.appBecameActive()
```

after:

```swift
        // The Music switch starts or stops the loop at once (phase 5 spec section 4.4).
        .onChange(of: settings.music) {
            sounds.updateMusic(inFront: scenePhase != .background)
        }
        // Continue on the level card, a tap on it or the escape gesture closes it: one button sound (contract D12). A card
        // that gives way straight to the next one plays the level sound instead, from `FeelDirector`.
        .onChange(of: model.levelMoment?.id) { old, new in
            if old != nil, new == nil {
                sounds.play(.button)
            }
        }
        // The first open does the same as coming back. Catching up twice finds nothing the second time, and the once a
        // minute limit stops a second web read when the scene also turns active.
        .task {
            sounds.updateMusic(inFront: scenePhase != .background)
            model.appBecameActive()
```

6. Before:

```swift
    /// Reads the time from the web (at most once a minute, silent on failure). When a reading came in, the town catches up
```

after:

```swift
    /// The button and sheet sounds for the screens and cards: the app's one player with the Settings switches.
    private var sounds: ViewSounds {
        ViewSounds(player: sound, settings: settings)
    }

    /// Reads the time from the web (at most once a minute, silent on failure). When a reading came in, the town catches up
```

Music plays in the foreground and through `.inactive` (Control Center, an alert) and stops in the background. With no loop bundled (D10), `updateMusic` returns at once, so nothing touches the audio session (D15).

- [ ] **Step 21: Shop sounds in `App/Views/TownView.swift`.** Five edits.

Before (lines 6-8):

```swift
struct TownView: View {
    let model: GameModel
    @State private var showingShop = false
```

after:

```swift
struct TownView: View {
    let model: GameModel
    /// The button and sheet sounds (phase 5 spec section 4.3).
    let sounds: ViewSounds
    @State private var showingShop = false
```

`            TownToolRow(model: model)` becomes `            TownToolRow(model: model, sounds: sounds)`.

`            ShopSheet(model: model)` becomes `            ShopSheet(model: model, sounds: sounds)`.

Before (lines 35-36):

```swift
        // Catch-up news that comes while the Shop covers the town waits for it to close.
        .onChange(of: showingShop) { _, open in model.setCovered(open) }
```

after:

```swift
        // Catch-up news that comes while the Shop covers the town waits for it to close. Opening and closing each play
        // their sound; the Shop button itself plays none, so one tap is one sound (contract D12).
        .onChange(of: showingShop) { _, open in
            model.setCovered(open)
            sounds.play(open ? .sheetOpen : .sheetClose)
        }
```

Before (lines 58-61, the Shop button):

```swift
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
```

after:

```swift
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressFeel())
```

- [ ] **Step 22: The buy sound in `App/Views/ShopSheet.swift`.** Three edits.

Before (lines 6-7):

```swift
struct ShopSheet: View {
    let model: GameModel
```

after:

```swift
struct ShopSheet: View {
    let model: GameModel
    /// The button sound for every buy (phase 5 spec section 4.3).
    let sounds: ViewSounds
```

Before (lines 136-145):

```swift
    /// The gold button. Off and dimmed when `enabled` is false. `label` is what VoiceOver reads when the words on the
    /// button alone do not say what it buys.
    private func buyButton(
        _ title: String,
        enabled: Bool,
        label: String? = nil,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
```

after:

```swift
    /// The gold button. Off and dimmed when `enabled` is false. `label` is what VoiceOver reads when the words on the
    /// button alone do not say what it buys. Every buy plays the button sound and nothing else (contract D12); an off
    /// button cannot be tapped, so it stays silent.
    private func buyButton(
        _ title: String,
        enabled: Bool,
        label: String? = nil,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            sounds.play(.button)
            action()
        } label: {
            Text(title)
```

Before (lines 155-157):

```swift
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.5)
```

after:

```swift
        .buttonStyle(PressFeel())
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.5)
```

- [ ] **Step 23: Build menu sounds in `App/Views/TownToolRow.swift`.** Three edits.

Before (lines 6-8):

```swift
struct TownToolRow: View {
    let model: GameModel
    @State private var choosingBuilding = false
```

after:

```swift
struct TownToolRow: View {
    let model: GameModel
    /// The menu sounds (phase 5 spec section 4.3).
    let sounds: ViewSounds
    @State private var choosingBuilding = false
```

Before (lines 34-35):

```swift
        // Catch-up news that comes while the Build menu is open waits for it to close.
        .onChange(of: choosingBuilding) { _, open in model.setCovered(open) }
```

after:

```swift
        // Catch-up news that comes while the Build menu is open waits for it to close. Opening and closing each play their
        // sound; Build and the menu's buttons play none of their own, so one tap is one sound (contract D12).
        .onChange(of: choosingBuilding) { _, open in
            model.setCovered(open)
            sounds.play(open ? .sheetOpen : .sheetClose)
        }
```

Before (lines 134-135, in `toolButton`):

```swift
        .buttonStyle(.plain)
        .disabled(!enabled)
```

after:

```swift
        .buttonStyle(PressFeel())
        .disabled(!enabled)
```

- [ ] **Step 24: Yes and Not now in `App/Views/NotesAskCard.swift`.** Four edits.

Before (lines 6-7):

```swift
struct NotesAskCard: View {
    let model: GameModel
```

after:

```swift
struct NotesAskCard: View {
    let model: GameModel
    /// The button sound for Yes and Not now (phase 5 spec section 4.3).
    let sounds: ViewSounds
```

Before (lines 50-51):

```swift
            Button {
                model.answerNotesAsk(yes: true)
```

after:

```swift
            Button {
                sounds.play(.button)
                model.answerNotesAsk(yes: true)
```

Before (lines 63-66):

```swift
            }
            .buttonStyle(.plain)
            Button {
                model.answerNotesAsk(yes: false)
```

after:

```swift
            }
            .buttonStyle(PressFeel())
            Button {
                sounds.play(.button)
                model.answerNotesAsk(yes: false)
```

Before (lines 73-76):

```swift
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
```

after:

```swift
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressFeel())
        }
```

- [ ] **Step 25: The press feel on Send to town and Continue, and the Palette comment.**

`App/Views/BoardHintPanel.swift`, before (lines 54-55):

```swift
            .buttonStyle(.plain)
            .layoutPriority(1)
```

after:

```swift
            // Its sound is the send to town sound from the feel log (Task 7), so the button plays none (contract D12).
            .buttonStyle(PressFeel())
            .layoutPriority(1)
```

`App/Views/LevelUpCard.swift` (Task 13): check, then swap the Continue button's style.

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && grep -c "buttonStyle(.plain)" App/Views/LevelUpCard.swift
```

Expected: `1`. Then:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && sed -i '' 's/\.buttonStyle(\.plain)/.buttonStyle(PressFeel())/' App/Views/LevelUpCard.swift && grep -n "buttonStyle" App/Views/LevelUpCard.swift
```

Expected: one line, `.buttonStyle(PressFeel())`.

`App/Views/Palette.swift`, line 12, `    /// The "New game" button icon.` becomes `    /// The Settings gear, the text buttons (Shop, Close, the Settings rows) and the tab bar's tint.`

- [ ] **Step 26: Build and run the whole app suite.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test 2>&1 | tail -30
```

Expected: `** TEST SUCCEEDED **` and `with 0 failures`. `BoardHintPanelTests` still builds `BoardHintPanel(model:)` unchanged, since the panel takes no sounds.

- [ ] **Step 27: Check nothing of the old New game button is left and each cover sounds.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && grep -rn "confirmingNewGame\|\"New game\"" App/ ; grep -rn "setCovered(open)" App/Views/ ; grep -rn "sheetOpen" App/Views/
```

Expected: no line for the first grep; three `setCovered(open)` lines (ContentView, TownView, TownToolRow), each next to a `sounds.play(open ? .sheetOpen : .sheetClose)` line in the third grep. SettingsSheet has no `setCovered` (D17).

- [ ] **Step 28: Manual check on the spare simulator.** While this plan was written, `simctl launch` on E4EC7AA6 (with the Simulator app closed) logged "Scene client is invalid" and the app quit within seconds; an unmodified 4B build did the same, so it is not this task's code, but the cause was not found. Opening the Simulator app first (below) is a guess at the fix. If a launch still quits within seconds, drive these checks with a throwaway UI test under `xcodebuild` as in 4A and 4B (never committed), which ran normally that day. The sheet was typechecked and unit tested but never seen on screen.

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' -derivedDataPath build/dd-5a build 2>&1 | tail -3
open -a Simulator --args -CurrentDeviceUDID E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED
xcrun simctl uninstall E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale
xcrun simctl install E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED /Users/flynnkavanaugh/Documents/GitHub/mergevale/build/dd-5a/Build/Products/Debug-iphonesimulator/Mergevale.app
xcrun simctl launch E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale
```

Expected: `** BUILD SUCCEEDED **`, then a process id from the launch. Look at, by hand or with a throwaway UI test as in 4A and 4B (never committed), saving screenshots with `xcrun simctl io E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED screenshot /Users/flynnkavanaugh/Documents/GitHub/mergevale/build/5a-shots/task16-<n>.png` (make the folder first with `mkdir -p`):
  - The board header: title, coins and the gear where the round arrow was, at the same 44 points, so the row looks as before apart from the icon. The gear shrinks a little while pressed.
  - Tap the gear: a half height sheet with "Settings" and Close, the Sound effects and Haptics switches (no Music switch), a line, "Turn on notes" with a bell (a fresh install has never been asked), and "Start over". Drag it up: it goes to full height.
  - "Turn on notes": the system's notes prompt shows over the sheet. Answer Don't Allow: the row now reads "Notification settings". Tap it: the Settings app opens on Mergevale's page. Record whether that page shows a Notifications row (the code map's open question).
  - Back in the game, "Start over": the question "Start over?" with "This clears the board, the town, storage and coins." over the sheet. Cancel: the question goes and the sheet stays. Start over again, then confirm: the sheet closes and the board is a new game.
  - Close and a swipe down both close the sheet.
  - Turn Sound effects off, then `xcrun simctl terminate E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale` and launch again: the switch is still off. Turn it back on.
  - Town tab: the Shop opens and closes; a buy button and the Shop button shrink while pressed; Build opens the menu, Cancel closes it.
  - `xcrun simctl ui E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED content_size extra-extra-extra-large`: the sheet's rows show whole, at least 44 points tall, and scroll at half height. Then `content_size large` again.
  - Sounds and haptics cannot be judged here (no ear, no Taptic Engine); they are on the Task 17 not verified list.

- [ ] **Step 29: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Views/ContentView.swift App/Views/RootView.swift App/Views/TownView.swift App/Views/ShopSheet.swift App/Views/TownToolRow.swift App/Views/NotesAskCard.swift App/Views/BoardHintPanel.swift App/Views/LevelUpCard.swift App/Views/Palette.swift
git commit -m "App: the gear opens Settings, Start over moves there, and buttons and sheets get their sounds and press feel" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```

### Task 17: Finish: version, full test run, walkthrough, docs and report

**Files:**
- Modify: `project.yml` (line 15, `MARKETING_VERSION`), `docs/HANDOFF.md` (section 3, lines 32-40), `docs/RELEASING.md` (line 5 the Status paragraph, lines 102-103, a new tester list and run log entry at line 109 `## Run log`), `README.md` (lines 88 and 96, which name the old Start over question and the round arrow)
- Throwaway, never committed (all under the gitignored `build/`): `build/seedpkg/` (a copy of the core package with one extra test file that writes the walkthrough save), `build/5a-*.log`, `build/5a-shots/`, `build/5a-docs-edit.py`, `build/walkthrough-save.json`

- [ ] **Step 1: Raise the version for the 5A tester build (next minor after 0.4.0).**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && grep -n "MARKETING_VERSION:\|CURRENT_PROJECT_VERSION:" project.yml
```

Expected: `15:    MARKETING_VERSION: 0.4.0` and `16:    CURRENT_PROJECT_VERSION: 1`. Then:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && sed -i '' 's/^    MARKETING_VERSION: 0\.4\.0$/    MARKETING_VERSION: 0.5.0/' project.yml && grep -n "MARKETING_VERSION:" project.yml && xcodegen generate
```

Expected: `15:    MARKETING_VERSION: 0.5.0`, then `Created project at ...`. `CURRENT_PROJECT_VERSION` stays 1: 0.5.0 is a new version, so build 1 is allowed.

- [ ] **Step 2: Run every core test and keep the log.**

```bash
mkdir -p /Users/flynnkavanaugh/Documents/GitHub/mergevale/build && cd /Users/flynnkavanaugh/Documents/GitHub/mergevale/Packages/MergevaleCore && swift test 2>&1 | tee /Users/flynnkavanaugh/Documents/GitHub/mergevale/build/5a-core-tests.log | tail -3
```

Expected: `Executed N tests, with 0 failures`, N above 273 (Task 1 added the pair finder tests).

- [ ] **Step 3: Run every app test and keep the log.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test 2>&1 | tee build/5a-app-tests.log | tail -5
```

Expected: `Executed M tests, with 0 failures` and `** TEST SUCCEEDED **`, M above 279.

- [ ] **Step 4: Read the two counts out of the logs.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && CORE=$(grep -Eo "Executed [0-9]+ tests?" build/5a-core-tests.log | tail -1 | grep -Eo "[0-9]+") && APP=$(grep -Eo "Executed [0-9]+ tests?" build/5a-app-tests.log | tail -1 | grep -Eo "[0-9]+") && echo "core $CORE app $APP"
```

Expected: `core N app M` with the numbers from Steps 2 and 3. Steps 12 and 15 use them.

- [ ] **Step 5: The owner's backup still reads, and the walkthrough save tool.** Copy the core package into `build/` (gitignored), so nothing is added to the repo:

```bash
rm -rf /Users/flynnkavanaugh/Documents/GitHub/mergevale/build/seedpkg && mkdir -p /Users/flynnkavanaugh/Documents/GitHub/mergevale/build/seedpkg/Tests/MergevaleCoreTests && cp -R /Users/flynnkavanaugh/Documents/GitHub/mergevale/Packages/MergevaleCore/Package.swift /Users/flynnkavanaugh/Documents/GitHub/mergevale/Packages/MergevaleCore/Sources /Users/flynnkavanaugh/Documents/GitHub/mergevale/build/seedpkg/
```

Create `build/seedpkg/Tests/MergevaleCoreTests/ZZWalkthroughSeed.swift`:

```swift
import Foundation
import MergevaleCore
import XCTest

/// Throwaway, never committed: writes the phase 5A walkthrough save to the path in MERGEVALE_SEED_OUT, and checks it.
final class ZZWalkthroughSeed: XCTestCase {
    func testWriteTheWalkthroughSave() throws {
        guard let out = ProcessInfo.processInfo.environment["MERGEVALE_SEED_OUT"] else {
            throw XCTSkip("set MERGEVALE_SEED_OUT to write the walkthrough save")
        }
        let now = Date()
        let cottageParts = Catalog.building(.cottage).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
        var g = GameState.newGame()
        // Two tier 5 Lumber pieces (they merge into a Timber wall to send to town) and two tier 2 Stone pieces.
        g.board[Coord(0, 0)] = .item(Item(chain: .lumber, tier: 5))
        g.board[Coord(1, 0)] = .item(Item(chain: .lumber, tier: 5))
        g.board[Coord(5, 0)] = .item(Item(chain: .stone, tier: 2))
        g.board[Coord(6, 0)] = .item(Item(chain: .stone, tier: 2))
        // The first cottage at (1, 6) finishes at once with 20 coins in its bubble; energy turns on, the Flour sack lands.
        g.storage = cottageParts
        guard case .placed = g.placeBlueprint(.cottage, at: Coord(1, 6)) else { return XCTFail("the first cottage did not fit") }
        for _ in 0..<4 { _ = g.addPart(fromStorage: 0, now: now) }
        g.catchUp(now: now)
        // A second cottage at (4, 6), finishing 5 minutes from now, so it finishes while the Town tab is on screen.
        g.storage = cottageParts
        guard case .placed(let second) = g.placeBlueprint(.cottage, at: Coord(4, 6)) else { return XCTFail("the second cottage did not fit") }
        for _ in 0..<4 { _ = g.addPart(fromStorage: 0, now: now) }
        guard let i = g.town.buildings.firstIndex(where: { $0.id == second }) else { return XCTFail("no second cottage") }
        g.town.buildings[i].buildEndsAt = now.addingTimeInterval(300)
        // A Park bed in storage: on grass it adds 5 Charm to the first cottage's 2 residents, so town level 2.
        g.storage = [Item(chain: .garden, tier: 6)]
        // 4 energy: four generator taps, then the fifth is refused.
        g.energy = Energy(points: 4, countedSince: now)

        // The save works as the walkthrough needs.
        XCTAssertEqual(g.townLevel.level, 1)
        var collecting = g
        XCTAssertEqual(collecting.collect(from: 1, now: now), .collected(20))
        var placing = g
        guard case .decorPlaced(_, let news) = placing.placeProducer(fromStorage: 0, at: Coord(0, 9), now: now) else {
            return XCTFail("the Park bed did not go on grass")
        }
        XCTAssertEqual(news.levels, [2])
        let data = try JSONEncoder().encode(g)
        XCTAssertEqual(try JSONDecoder().decode(GameState.self, from: data), g)
        try data.write(to: URL(fileURLWithPath: out))
    }
}

/// Throwaway, never committed: the owner's backup save (path in MERGEVALE_BACKUP) still reads (phase 5 spec section 7).
final class ZZOwnersBackup: XCTestCase {
    func testTheOwnersBackupStillReads() throws {
        guard let path = ProcessInfo.processInfo.environment["MERGEVALE_BACKUP"] else {
            throw XCTSkip("set MERGEVALE_BACKUP to the backup's path")
        }
        let g = try JSONDecoder().decode(GameState.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
        XCTAssertEqual(g.version, GameState.currentVersion)
        XCTAssertNil(g.energy, "the backup has no finished cottage, so energy is off")
    }
}
```

Run the backup check:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale/build/seedpkg && MERGEVALE_BACKUP=/Users/flynnkavanaugh/Documents/GitHub/mergevale/build/saves/flynn-iphone17-save-2026-12-12.json swift test --filter ZZOwnersBackup 2>&1 | tail -3
```

Expected: `Executed 1 test, with 0 failures`. (Both throwaway tests were run against today's core while this plan was written and passed; the seed's Park bed reached level 2 on tile (0, 9).)

- [ ] **Step 6: The App Store compliance scan (spec section 11).**

```bash
bash ~/.claude/hooks/app-store-compliance-guard.sh /Users/flynnkavanaugh/Documents/GitHub/mergevale 2>&1 | tail -20
```

Expected: 0 critical. Record the high and medium findings and the rule pack line for the report.

- [ ] **Step 6b: Whole branch review (spec section 11).** Run the superpowers:requesting-code-review skill on `git diff phase-5...phase-5a`. Fix every important finding in its own commit (tests first, as in the tasks), rerun Steps 2 to 4 after the last fix, and list the rest in the Step 15 report.

- [ ] **Step 7: Set up the walkthrough on the spare iPhone 17e only.** Never boot, install on, erase or name any other simulator; Flynn's iPhone 17 with his save is off limits.

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' -derivedDataPath build/dd-5a build 2>&1 | tail -3
open -a Simulator --args -CurrentDeviceUDID E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED
xcrun simctl ui E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED content_size large
mkdir -p /Users/flynnkavanaugh/Documents/GitHub/mergevale/build/5a-shots
```

Expected: `** BUILD SUCCEEDED **` and the Simulator app showing the iPhone 17e (E4EC7AA6). In that simulator's Settings app, Accessibility, Motion: Reduce Motion is off. Drive each pass by hand or with a throwaway UI test as in 4A and 4B (never committed). If a `simctl launch` quits within seconds (seen while this plan was written, cause not found; see Task 16 Step 28), use the throwaway UI test. Take a screenshot at each point named below with `xcrun simctl io E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED screenshot /Users/flynnkavanaugh/Documents/GitHub/mergevale/build/5a-shots/<pass>-<n>.png`.

- [ ] **Step 8: Pass A, a new game with full motion.**

```bash
xcrun simctl uninstall E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale
xcrun simctl install E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED /Users/flynnkavanaugh/Documents/GitHub/mergevale/build/dd-5a/Build/Products/Debug-iphonesimulator/Mergevale.app
xcrun simctl launch E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale
```

A fresh install starts a new game. Look at:
  - The header: title, coins and the gear (no energy count before the first cottage).
  - Tap the Tool shed 5 times: each piece arcs from the generator to its cell while the generator squashes.
  - Drag one of the two starting Twigs onto the other: the new piece pops with a sparkle. Pick two equal pieces with taps: they pull together, then the pop.
  - Settings: Sound effects and Haptics switches, no Music switch, "Turn on notes", Start over. Start over, confirm: the sheet closes and the board is new.

- [ ] **Step 9: Pass B, the seeded save with full motion.** Write the save right before launching: its second cottage finishes 5 minutes after the save is written.

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale/build/seedpkg && MERGEVALE_SEED_OUT=/Users/flynnkavanaugh/Documents/GitHub/mergevale/build/walkthrough-save.json swift test --filter ZZWalkthroughSeed 2>&1 | tail -2
xcrun simctl terminate E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale
C=$(xcrun simctl get_app_container E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale data) && mkdir -p "$C/Library/Application Support" && cp /Users/flynnkavanaugh/Documents/GitHub/mergevale/build/walkthrough-save.json "$C/Library/Application Support/mergevale-save.json"
xcrun simctl launch E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale
```

Expected: `Executed 1 test, with 0 failures` (`terminate` may say there was nothing to terminate), then a process id. The save goes to `Library/Application Support/mergevale-save.json` in the data container (`GameModel.defaultSaveURL()`). Look at, in this order:
  - Board: the energy count reads 4, the coins 0, two tier 5 Lumber pieces top left and two tier 2 Stone pieces top right.
  - Leave the board alone for 10 seconds: two pieces that can merge wiggle once. Touch the board and wait again: one more wiggle, not a stream.
  - Merge the two tier 5 Lumber pieces by taps: pull, a bigger pop, "Timber wall is ready for the town." Pick it, Send to town: a copy flies down and to the right, past the board's bottom edge toward the Town tab's side, shrinks and fades; the Town tab shows a 1 badge.
  - Tap the Tool shed 4 times (arcs), then a fifth time: the Tool shed shakes once, "Out of energy. 1 more in ..." shows and the notes card opens (first time). Not now closes it.
  - Merge the two Stone pieces by drag: a pop, no pull.
  - Town tab: the badge is gone. Tap the first cottage's coin bubble: coins fly to the coin count, which rolls up to 20.
  - Stay on the Town tab until the second cottage's chip reaches 0: a dust puff, the cottage settles in, then "Cottage finished!". If it finished before you reached the Town tab (it then just shows finished, D9), run Step 9's four commands again and go straight to the Town tab.
  - Tap the Park bed in storage, then the grass tile at the bottom left: the level card "Town level 2" with "Energy refilled.", the Warehouse line and the Flower basket line, with confetti. A tap within the first half second does nothing. Continue closes it and the "Town level 2!" banner shows. Open the Board tab: the energy count pulses once.
  - Shop: opens and closes; a buy button shrinks while pressed. Build: the menu opens and closes.

- [ ] **Step 10: Pass C, Reduce Motion.** In the simulator's Settings app, Accessibility, Motion, turn Reduce Motion on. Then repeat Step 9's four commands (a fresh save, so the cottage timer starts again) and the same list. Look for the Reduce Motion column of spec section 4.1 instead:
  - A generator tap: the piece fades in, no arc, no squash; a refused tap: no shake, the banner as before.
  - A merge: the new piece fades in, no pull, no pop, no sparkle.
  - Send to town: the piece fades out where it was and the Town tab gets the badge.
  - Coins: the count changes at once, no flying coins.
  - The finished cottage fades in, no puff; no energy pulse when you next open the Board tab.
  - The level card has no confetti and does not grow in.
  - No idle wiggle after 10 seconds; buttons do not shrink when pressed.
  Turn Reduce Motion off again afterwards.

- [ ] **Step 11: Pass D, large text.** With the app on the board, run `xcrun simctl ui E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED content_size extra-extra-extra-large`, then `content_size accessibility-extra-extra-extra-large`, and at each size look at: the header (the counts whole, the gear 44 points, the title not cut to "Merg..."), the Settings sheet (rows whole, scrolls at half height), the level card from a fresh Step 9 save (scrolls rather than cuts off). Then `xcrun simctl ui E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED content_size large`. Last, a short VoiceOver pass with the Accessibility Inspector (Xcode, Open Developer Tool, Accessibility Inspector, target the simulator): the gear reads "Settings", each Settings row reads its name and on or off, the level card's title is read first when it opens and Continue is reachable, and the confetti, dust puff and sparkle are not read at all.

- [ ] **Step 12: Update the docs with the counts.** Create `build/5a-docs-edit.py`:

```python
import os

core, app, day = os.environ["CORE"], os.environ["APP"], os.environ["DAY"]
assert core.isdigit() and app.isdigit(), "CORE and APP must be the counts from Task 17 Step 4"
assert len(day) == 10, "DAY must be today's date from date +%F"


def edit(path, pairs):
    text = open(path).read()
    for old, new in pairs:
        assert text.count(old) == 1, (path, old[:70])
        text = text.replace(old, new)
    open(path, "w").write(text)


edit("docs/HANDOFF.md", [
    ("## 3. Current state (2026-12-13)\n\n",
     "## 3. Current state (2026-12-13)\n\n"
     "- Phase 5A (feel and sound): built on `phase-5a`, cut from `phase-5`, not pushed. Motion for every moment in spec "
     "section 4.1 with its Reduce Motion version, haptics, Kenney sound effects, the Settings sheet behind the gear (Start "
     "over moved into it), and the Town tab badge. No music loop yet (the ElevenLabs batch needs Flynn's yes), so the "
     "Music switch is hidden. Waiting for Flynn's review; push, merge and the TestFlight upload each need his yes.\n"),
    ("- Tests: core 273 and app 279, all passing on the Mac. GitHub Actions runs the core tests (`core-tests`).",
     f"- Tests: core {core} and app {app} on `phase-5a`, all passing on the Mac (core 273 and app 279 on `main`). GitHub "
     "Actions runs the core tests (`core-tests`); it has not run on `phase-5a`, which is not pushed."),
    ("- Version in `project.yml`: `MARKETING_VERSION` 0.4.0, `CURRENT_PROJECT_VERSION` 1. The next upload must raise the build number.",
     "- Version in `project.yml` on `phase-5a`: `MARKETING_VERSION` 0.5.0, `CURRENT_PROJECT_VERSION` 1 (a new version, "
     "so build 1 is allowed). Not archived or uploaded."),
])

edit("docs/RELEASING.md", [
    ("The earlier 0.1.0 (1) archive from `phase-2a-town` and 0.2.0 (1) archive from `phase-2b` were never uploaded (see the run log).",
     "The earlier 0.1.0 (1) archive from `phase-2a-town` and 0.2.0 (1) archive from `phase-2b` were never uploaded (see the run log). "
     "0.5.0 (1) (phase 5A, feel and sound) is built on `phase-5a`, not archived; archiving and uploading it each need Flynn's yes."),
    ("- New game is now the round arrow at the top right; it still asks before starting over.",
     "- Start over is in Settings (the gear at the top right of the board, from 0.5.0); it still asks before starting over."),
    ("Not now does not ask again, also after New game.",
     "Not now does not ask again, also after Start over."),
    ("\n## Run log\n\n",
     "\nOn the 0.5.0 build (phase 5A), also try:\n\n"
     "- Tap a generator: the piece arcs to its cell and the generator squashes. Merge two pieces: they pull together and the "
     "new one pops with a sparkle, bigger for higher tiers. Each has its sound, and a merge to tier 5 or 6 a stronger tap.\n"
     "- Tap a generator with no energy or a full board: it shakes once, with a soft warning buzz.\n"
     "- Send a top tier piece to the town: it flies toward the Town tab, which shows a number until you open it.\n"
     "- Collect a cottage's coins: they fly to the coin count, which rolls up. Watch a build finish on the Town tab: a dust puff.\n"
     "- Reach a new town level: a card with the level and what it brought, and confetti; Continue closes it, and the energy "
     "count on the board pulses the next time you open it.\n"
     "- Leave the board alone for 10 seconds: two pieces that can merge wiggle once.\n"
     "- The gear opens Settings: Sound effects, Haptics, notes, Start over. Turn each switch off and check it stays off after "
     "closing the app. The phone's silent switch mutes the game, and music from another app keeps playing.\n"
     "- Turn on Reduce Motion (Settings, Accessibility, Motion): pieces fade instead of flying, nothing shakes or wiggles, "
     "the level card has no confetti.\n"
     "\n## Run log\n\n"
     f"{day} (branch `phase-5a`, 0.5.0 (1), not archived):\n"
     f"- Core {core} tests and app {app} tests, 0 failures, on the spare iPhone 17e simulator (E4EC7AA6).\n"
     "- Walkthrough on the spare iPhone 17e from a fresh install and from a seeded save, at the large, xxxLarge and largest "
     "accessibility text sizes, with Reduce Motion off and on (phase 5A plan, Task 17). Sound by ear and haptics need a real "
     "phone and were not checked.\n\n"),
])
edit("README.md", [
    ("while the Shop, the Build menu or the Start over question is open waits until it closes.",
     "while the Shop, the Build menu or the Settings sheet is open waits until it closes."),
    ("To make room, New game is now a round arrow icon (VoiceOver still reads \"New game\", and it still asks first).",
     "To make room, New game became a round arrow icon; since 5A the Settings gear has that spot and Start over is in "
     "Settings (it still asks first)."),
])
print("docs updated: core", core, "app", app, "on", day)
```

Run it with the counts from Step 4:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && CORE=$(grep -Eo "Executed [0-9]+ tests?" build/5a-core-tests.log | tail -1 | grep -Eo "[0-9]+") APP=$(grep -Eo "Executed [0-9]+ tests?" build/5a-app-tests.log | tail -1 | grep -Eo "[0-9]+") DAY=$(date +%F) python3 build/5a-docs-edit.py
```

Expected: `docs updated: core N app M on <today's date>` with Step 4's numbers. The script was dry run on copies of today's docs while this plan was written; every quoted line matched once. If a walkthrough item in Steps 8 to 11 did not look as listed, add one line per problem to the new run log entry in `docs/RELEASING.md`, in plain words, before committing.

- [ ] **Step 13: No dashes slipped into the docs.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && grep -n "$(printf '\xe2\x80\x94')\|$(printf '\xe2\x80\x93')" docs/HANDOFF.md docs/RELEASING.md README.md project.yml; echo "exit $?"
```

Expected: no lines, then `exit 1`.

- [ ] **Step 14: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add project.yml docs/HANDOFF.md docs/RELEASING.md README.md
git commit -m "Docs: phase 5A checks; version 0.5.0 (1)" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
git status --short
```

Expected: the commit, then `git status --short` prints nothing (`build/` is ignored, so `build/seedpkg`, the logs and the screenshots never show and are never staged).

- [ ] **Step 15: The phase report, then stop.** List the files with:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git diff --stat phase-5...phase-5a | tail -60 && git log --oneline phase-5..phase-5a
```

Write the report in chat in plain language (no markdown tables), in this order:
  1. What changed: every moment in spec section 4.1 with its Reduce Motion version; haptics through `sensoryFeedback` behind the Haptics switch; 14 Kenney CC0 sounds (5 merge pitches) with their licenses and SOURCES.md; the Settings sheet behind the gear (Sound effects, Haptics, the notes row, Start over); the Town tab badge; the level card; the idle nudge; version 0.5.0 (1).
  2. Files: the list from the command above.
  3. How it was verified: core and app counts from Step 4 (against core 273 and app 279 before 5A), the owner's backup read, the compliance scan result, the whole branch review result (Step 6b), and what Steps 8 to 11 showed, with the screenshot folder `build/5a-shots/`.
  4. Changes from the spec, each with its decision number: the gear took New game's place and Start over moved into Settings (D7); a number badge instead of a dot and no tab bounce (D8); the dust puff only for finishes seen live (D9); no music loop and the Music switch hidden (D10); a clock-hold refusal shakes too (D6); the level card holds the level banner (D4); one sound per tap, so the gear, Shop, Build and Send to town make their cover or feel sound and no button sound (D12).
  5. Known limits and not verified: a banner an action shows while the level card is up can time out before the card closes (accepted for 5A; the level banner itself always waits); haptics on a real phone; every sound by ear, and the silent switch muting it; where the Town tab really sits on iOS 26 (the send to town flight aims at an estimated point); GitHub Actions (not pushed); VoiceOver start to finish; a phone narrower than the 17e; the music loop (none yet).
  6. What is next, each needing Flynn's yes: his review of 5A; the ElevenLabs music batch after a balance check; pushing `phase-5a` and opening the PR; archiving and uploading 0.5.0 (1) to TestFlight for internal testers.

Then stop and wait for Flynn. No push, no PR, no archive and no TestFlight upload without his yes.

## Carried to the 5B plan

- Collect coins from an order (spec 4.1), the success haptic for a delivered order (4.2) and the order delivered sound (4.3, D13): orders arrive in 5B.
- VoiceOver through a scene and an order (spec section 10).
- The music loop (spec 4.3) and the Music switch (4.4), once the ElevenLabs batch is approved (D10).

## Appendix A: notes from writing the plan

Eight writers drafted the tasks against the real code; one reviewer then checked names, anchors, tests, safety and spec coverage, and its fixes are applied above (Task 3's quotes of Task 2, the test counts in Tasks 3 and 4, Task 15's indentation after Task 11, Task 17's energy pulse, whole branch review and VoiceOver check, Task 1 Step 0). The writers' notes on where they went past the contract are kept here.

### Notes from writing Tasks 1 and 2

- Task 2 declares only `feels`, `feelCount`, `emit(_:)`, `unseenSentCount`, `townSeen()`, the new `report(_:from:byDrag:)` and `landWaitingGenerators()`, and the `newGame()` clears for those. `heldFeels`, `emit(caughtUp:)` and `isScreenCovered` come in Task 3, and `levelMoment`, `heldLevel`, `levelCount` and `energyPulse` in Task 4. Each of those tasks adds its own `newGame()` clear, so no name is declared twice.
- the contract says only that `landWaitingGenerators()` "returns the landings as well as the text". Task 2 makes it `-> (landings: [GeneratorLanding], text: String?)` and adds `private static func landedFeels(_ landings: [GeneratorLanding]) -> [FeelEvent]`. Nothing yet emits `.generatorLanded` for the landings a catch-up finds (`MilestoneNews.landed`, such as the Flour sack with the first cottage). Task 3 can use `landedFeels` for those if the plan wants them.
- Tasks 3 and 14 append to `AppTests/GameModelFeelTests.swift`. It already defines `clock` (a `Clock` with `now` and `holds`), `saveURL`, `makeModel(_:)`, `state(_:discovered:)`, `fullBoard(_:discovered:)`, `gameWithNoEnergy()`, `events(_:)`, `onlySpawn(_:)` and the items `twig`, `plank`, `frame`, `wall`, `foundation`, `roof` and `pebble`. It also holds `testSeeingTheTownClearsTheSentCount`, so Task 14 need not add that test. After Task 2, `newGame()` ends with `feels = []`, `unseenSentCount = 0`, `save()`, so later before snippets must match that ending.
- Task 1 gives `MergeablePair` a public `init(first:second:)`, as `GeneratorLanding` has, so tests and app code can build one. Task 2 adds `static let feelLogSize = 32` to `GameModel`. The contract's `firstMergeablePair()` takes no `excluding:` parameter. The code map suggests one, but it is not needed because the nudge never runs while a cell is picked (D11).

### Notes from writing Tasks 3 and 4

- Task 3 also logs `generatorLanded` for a milestone's new generator that lands at once (the Flour sack with the first cottage, the Flower basket at level 2), not only for one that waited, so every generator that appears on the board is in the log. The contract leaves this open; Task 3 widens the case's doc comment in `App/Feel/FeelEvent.swift` to match. FeelSound gives it no cue (Task 7), so nothing plays for it.
- D4's list of exactly 10 assertions is confirmed by running the whole app suite after Task 4's model change: those 10 fail and nothing else does. Each test closes the card before its first read of `notice`, which sits above the listed line in GameModelGardenTests (a `.kind` check on line 173) and GameModelBakeryTests (a `.kind` check on line 424); GameModelEnergyTests reads the text on line 140, and GameModelBuildTests line 570 reads a model named `first`.
- two cases the contract leaves open are fixed in Task 4. A level found while another cover is up waits in `heldLevel`, and a second level found under the same cover joins it (one card for the highest level, each line once), as two levels in one catch-up do. A level reached while a card is already showing (RootView's build-end task keeps catching up under the card) gets its own card after the first one closes, so a card never changes under the player. `energyPulse` is never reset, not even by `newGame()`, so EnergyCount (Task 12) never pulses because of a reset.
- D4 moves only the two news paths (`putPart`, `putProducer`) to `tell`. A banner an action shows for itself under the level card (for example "The cottage is being built. Ready in 15 min.") still goes through `show`, as banners shown under a sheet do today. In the app it can time out under the card, and then only the held news is told after the card closes. The model tests have no banner timer, so they cannot see this; the orchestrator may decide whether that matters for 5A.
- Task 4 adds its notes card test to AppTests/GameModelNotesTests.swift, so it uses that file's `FakeNotes`; a second NoteCenter fake would stop compiling when Task 16 adds `readStatus(then:)` to the protocol. Task 16 updates `FakeNotes` in that file as planned.

### Notes from writing Tasks 5 to 7

- kenney.nl now refuses plain curl. On the evening of 2026-12-13, `https://kenney.nl/assets/<pack>` answered `403 Forbidden`, although the same requests worked earlier that day. Task 6 Step 5 keeps the plain curl recipe from 5a-tasks.md and adds a fallback: if curl is refused, Flynn downloads the four zips in his browser. The plan does not change curl's user agent or headers to get past the block; that is Flynn's call. What was checked: the conversion in Step 7 was run under zsh on zips downloaded earlier on 2026-12-13, and its 18 files matched, byte for byte, the files that passed BundledSoundsTests on the spare iPhone 17e. What was not checked: the download itself after the 403.
- SystemSoundPlayer differs from "preloaded" in the contract. It makes all 42 players (14 sounds x 3) on first use, which reads every file, but it does not call `prepareToPlay()` on each one. On the spare simulator, making them took about 30 ms and preparing them took about 0.35 s on the main thread, which would make the first tap hitch. Each player now prepares itself the first time it plays. These timings are from the simulator only; no device was measured. The ambient category is set once per app run (a static flag), so the extra players made in tests do not set it again while the session is on.
- SoundPlayer does not read FeelSettings, because the contract's `SystemSoundPlayer()` takes no arguments. FeelDirector (Task 9) gates the cues. Task 16's direct calls must check the switch first: `play(.button)`, `play(.sheetOpen)` and `play(.sheetClose)` check `settings.soundEffects`, and `setMusic(playing: true)` checks `settings.music`.
- these tasks add a few names and files beyond 5a-tasks.md:

The names and files Tasks 6 and 7 add beyond the starting contract:
- `SoundName.fileExtension` ("caf")
- `FeelSound.cue(for:)` and `FeelSound.mergeSounds`
- on SystemSoundPlayer: `init(bundle:)` (default `.main`), `prepare()`, `nextPlayer(for:)`, `isPrepared`, `poolSize`, `musicName`, `musicExtension` and `musicVolume`
- a new test file, `AppTests/SystemSoundPlayerTests.swift`
- one `project.yml` exclude, so `SOURCES.md` stays in the repo but out of the app. A generated project was checked: 14 .caf and 4 license files are in Copy Bundle Resources and SOURCES.md is not.

### Notes from writing Tasks 8 and 9

- `FeelHaptic.feedback(for:) -> SensoryFeedback?` is kept, and Task 8 adds `FeelHaptic.Kind` (`lightTap`, `mediumTap`, `warning`, `success`, Comparable, weakest first), `FeelHaptic.kind(of:)`, `FeelHaptic.strongest(in:)` and `FeelHaptic.mediumTapTier`. Why: on the spare simulator (iOS 27.2 runtime, Xcode 27.2), a small program run on 2026-12-13 showed `SensoryFeedback.Weight.light == .medium == .heavy`, so `.impact(weight: .light)` and `.impact(weight: .medium)` compare equal. Tests therefore check the plain `Kind`. The two taps also differ by intensity: light is `.impact(weight: .light, intensity: 0.7)`, medium is `.impact(weight: .medium, intensity: 1.0)`, so medium stays stronger even if the device ignores the weight. How they feel on a real phone is not verified (Task 17).
- where the files go. `FeelHaptic` lives in its own file, `App/Feel/FeelHaptic.swift`, because it imports SwiftUI. `FeelMotion` is appended to Task 7's `App/Feel/FeelMapping.swift`; its `CGFloat` needs `import Foundation`, which Task 7's file already has. The tests go at the end of Task 7's `AppTests/FeelMappingTests.swift` as two new classes, `FeelHapticTests` and `FeelMotionTests`. They have their own helpers, so they rely on nothing in Task 7's class, and `import SwiftUI` is added at the top of that file.
- names fixed by Task 9 for the tasks after it (13, 14 and 16 edit these files later and should start from this text). `RootView(model:gameClock:settings:sound:director:)` with `let settings: FeelSettings`, `let sound: SoundPlayer`, `let director: FeelDirector`, a private `@State var haptic: HapticBeat?`, a private `playHaptic(_:)` and a file-private `struct HapticBeat`. `MergevaleApp` keeps `@State private var feelSettings: FeelSettings`, `sound: SystemSoundPlayer` and `director: FeelDirector`. `FeelDirector` exposes `private(set) var cursor: Int?`. Only tests call `startCursor(at:)`: the app's one director starts at nil, so the launch catch-up plays once. The level card's `.onChange` uses `initial: true`, so a card the init catch-up already put up still plays its jingle.
- Task 9 assumes Task 4 calls `recordLevels` before `emit(caughtUp:)` on every news path. The level card is a cover, so the feels found along with a level wait under it: the new-level jingle plays when the card shows, and the building-finished jingle plays when it closes, never both at once. If Task 4 orders these the other way, both jingles play together. Listen for this in Task 17.

### Notes from writing Tasks 10 and 11

- Task 11 adds names that are not in the contract. In `App/Feel/BoardMotion.swift`: `CellMotion`, `PiecePose` (with `View.piecePose(_:)`), `BoardGhost`, `BoardMotionPlan` and `BoardMotion`; in `App/Views/BoardGhostView.swift`: `BoardGhostView`. `CellView` gains `var pose: PiecePose = .still` (a default, so its memberwise init still works). BoardView's `@State private var visible` (set in onAppear and onDisappear) is the flag Task 15 reads.
- Task 11 relies on Task 2 as Writer A wrote it: `newGame()` empties `feels` but never resets the id counter, so BoardView sets its cursor with `model.feels.last?.id ?? cursor` and never resets it to 0. Generator landings and the town feels move nothing on the board.
- Task 11's planner and `BoardMotionTests` depend on four `FeelMotion.motion(for:reduceMotion:)` rows from Task 8, full / reduced: generator tap `.arcAndSquash` / `.fadeIn`; refused tap `.shake` / `.none`; merge `.pullAndPop` / `.fadeIn`; send to town `.flyToTab` / `.fadeOutWithBadge`. If Task 8 maps any of these to another case, those tests fail and that moment plays nothing on the board.
- both tasks were run in a scratch clone of phase-5 with Writer A's Tasks 1 and 2 applied and a stand-in `FeelMotion` for Task 8 with exactly those rows: app tests 298 to 324, 0 failures, no warnings, no existing test changed. A throwaway render test (not in the plan) drew BoardView in a window: spawn, tap merge, drag merge, send to town and a refused tap each moved mid motion and then matched a fresh board of the same state pixel for pixel, and with six quick generator taps the last flight drew above the earlier landings. The Reduce Motion versions were checked only by the planner tests, not rendered.

### Notes from writing Tasks 13 and 15

- D18 gives the board a `@State visible` flag that Task 11 adds to BoardView. Task 15 does not read it. The idle nudge keeps its own `visible` inside a new `IdleNudgeTimer` view modifier (App/Feel/IdleNudge.swift), so it works however Task 11 named or placed its flag. The two never clash because they live in different types.
- the task list keys the nudge on `.task(id: model.touchCount)`. Task 15 keys it on `IdleNudge.Conditions` instead. That struct holds `model.touchCount` together with the drag, the cover (`model.isScreenCovered`), the pick, Reduce Motion, whether the board is on screen and whether the app is in front. Any change restarts the 10 second wait, so a drag starting, a cover closing or the app coming back also starts a new wait, and nothing checked when the wait ends can be out of date. `touchCount` and `noteTouch()` keep exactly the names the task list gives them.
- line numbers. GameModel.swift numbers are from phase-5 at 8d4114e, before Task 2. Tasks 2 to 4 move them, so find each edit by its quoted text (each quoted text occurs once). BoardView.swift numbers are from the Task 10 version, and Task 11 moves them. RootView.swift numbers are from phase-5, and Task 9 may move them.
- both tasks were run in a scratch clone of phase-5 with Task 1's pair finder, Task 10's BoardGeometry and stubs for LevelMoment, FeelMotion (the full spec 4.1 table), `levelMoment`, `closeLevelMoment()` and `isScreenCovered`. The whole app suite passed: 300 tests, 0 failures (279 before plus the 21 new ones here). A scratch build with a stubbed moment showed the card on the spare iPhone 17e as designed (title, three lines, gold Continue, confetti gone after the burst). The wiggle was not seen on screen, because another writer's test run started on the same simulator during the recording. This install may have disturbed that run, so it should be re-run if it failed.

### Notes from writing Tasks 16 and 17

- Task 9 is assumed to give `RootView` the properties `let settings: FeelSettings` and `let sound: SoundPlayer` (the labels of `FeelDirector(sound:settings:)`); the contract does not name them. Task 16 reads them in one place only, the `sounds` computed property it adds to `RootView`, and its Step 18 checks the names first.
- the contract gates sounds only inside `FeelDirector`, and `SystemSoundPlayer()` takes no settings, so a button sound played straight on the player would ignore the Sound effects switch. Task 16 adds `ViewSounds` (App/Feel/ViewSounds.swift: the player plus `FeelSettings`, with `play(_:)` and `updateMusic(inFront:)`) and passes it to the views as a `let`, like `model`.
- D12 says one tap makes one sound. The gear, the Shop button and Build each open a cover whose `onChange` plays `.sheetOpen` (and `.sheetClose` when it closes), and Send to town already sounds through its `.sentToTown` feel (Task 7). Playing `.button` on those four as well would make two sounds for one tap, so they get `PressFeel` and no `.button`. `.button` plays at: a Shop buy, the notes card's Yes and Not now, the level card closing, and the Settings sheet's notes and Start over rows.
- D19's `NoteCenter.readStatus(then:)` answers with a new app enum `NotesStatus` (`.neverAsked`, `.asked`) instead of `UNAuthorizationStatus`, so `GameModel` (Foundation only) never has to import UserNotifications. `SystemNoteCenter.status(for:)` maps the system's value and is tested.
- Task 13's `LevelUpCard` is assumed to have exactly one `.buttonStyle(.plain)` (on Continue) and to close through `model.closeLevelMoment()`. Task 16 swaps that one style for `PressFeel()` after a grep shows the count is 1. The Continue sound plays from `RootView` when `model.levelMoment` turns nil, so it covers Continue, a tap on the card and the escape gesture without depending on how the card is built.
