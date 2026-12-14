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

