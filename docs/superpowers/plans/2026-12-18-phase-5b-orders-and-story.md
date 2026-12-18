# Phase 5B, Orders and Story: Implementation Plan

> **For agentic workers:** this repo runs one task per session by `docs/sessions/procedures/build.md`, which replaces the usual sub-skills. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give Mergevale a reason for every merge: villagers with order cards, Tansy's poster as the Goal card, 15 short story scenes for chapter 1, and a tutorial led by Tansy (phase 5 spec section 5).

**Architecture:** The rules live in `MergevaleCore` and are read from the saved game, never from events: which poster line is true, what the goal is, which scene is due, the tutorial's step, which orders come next. So closing the app never loses a scene. `GameModel` looks after every action (`endAction()`), shows one cover at a time and holds good news behind it. All spoken words sit in one JSON file. Views draw the card row, the poster sheet, the scenes, the delivery flight and the pointing hand; the last two read where things are from marked places (`Spot`).

**Tech Stack:** Swift 5 language mode, SwiftUI on iOS 17+, XcodeGen, XCTest, the MergevaleCore Swift package (safe on Linux, no UI imports), Kenney CC0 sounds converted with ffmpeg and afconvert, Python 3 with Pillow (`build/venv`) for the draft art catalog.

**Spec:** `docs/superpowers/specs/2026-12-13-phase-5-polish-and-story-design.md` (sections 2.2, 3, 4.1, 5, 7, 8, 10, 11). **Cast and approved lines:** `docs/story/chapter-1-cast-poster.md`.

**Status (2026-12-18):** written in step 5B-P1. All code below was written, compiled and tested in a scratch copy first, one commit per task, and then copied into this file by a script, so each block is the tested text. Review, split and step files are step 5B-P2.

---

## Before you start

How a build session runs a task:
- The code in this plan is finished and tested, so it is put in by a script instead of being typed again: `python3 tools/session/plan_code.py <task file> --tests` writes the task's test files, `--code` the rest, `--check` only says whether everything fits. It writes nothing unless every block fits. This takes the place of sending the task to Codex in `procedures/build.md` section 2. Use Codex only when a block no longer fits because the code changed after 2026-12-18, or when a test fails.
- If a block does not fit: stop and look at why. Never force a block in by hand without reading both sides. Fix the task file too and say so in the log.
- The diff check of `build.md` section 3 becomes: `git diff --stat` shows only the files in the task's Files list.
- Tasks run in order; each builds on the ones before it.

Commands (use exactly):
- Work folder: `/Users/flynnkavanaugh/Documents/GitHub/mergevale`, branch `phase-5b` (it already exists, made from `main` at d8de11c).
- Regenerate the project after adding or removing files: `xcodegen generate -q`
- Core tests: `cd Packages/MergevaleCore && swift test --filter <Class>` (all: `swift test`)
- App tests, only on the spare iPhone 17e simulator: `xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/<Class> 2>&1 | tail -30` (all: leave out `-only-testing`). Below this is written as "app tests `<Class>`".
- The simulator whose id starts with 60D753E3 holds Flynn's own save: never boot it, install on it, erase it or name it in a command.
- Commit: stage by explicit path, never `git add -A` or `.`; never commit `Mergevale.xcodeproj`, `App/Info.plist` or anything in `build/`. End each message with the attribution lines your own session's harness gives.

Expected counts: before Task 1, core 282 and app 469 (STATE, 2026-12-18). Each task gives its own numbers after it. They are the numbers of the scratch runs. A different count is a finding, not a pass.

Code style: `///` doc comments in plain sentences that cite the spec section; no file headers; no em dashes or en dashes anywhere; U.S. spelling; `import MergevaleCore`, then `import SwiftUI`; `GameModel` imports only Foundation, Observation and MergevaleCore; fonts through `Typeface`, colors through `Palette`; decorative views get `.accessibilityHidden(true)` and `.allowsHitTesting(false)`; Reduce Motion through `@Environment(\.accessibilityReduceMotion)`; test names are full sentences.

## Decisions

The recommended option was taken for each (Flynn's standing rule, 2026-12-14). Items marked "beyond the spec" or "differs" are small changes to the approved spec.

D1. The story has a switch. Orders, scenes and the tutorial run only after `GameModel.beginStory()`. RootView calls it, from Task 10 on, when the screens are up. So no task before it leaves a build with a scene that nothing can draw, and the tests that never call it see the game as it was.
D2. One hook after every action. `endAction()` clears the catch-up text, refreshes the orders and looks for a due scene. It replaces nine `defer { catchUpText = nil }` lines in `GameModel`.
D3. Cover order (spec 5.2): the town level card, then due scenes one after another, then the notes card, then held sounds, news and banners, then villagers' lines. Good news that comes under a level card or a scene is held; bad news is not. `isCovered` counts a scene as a cover.
D4. Scenes: a scene counts as seen at its end or on Skip. None starts in the middle of a drag. The first one after an action fades in 0.45 s late, so the merge that caused it is seen. Taps wait 0.8 s on the first line, 0.25 s on later ones and 1.5 s on the bell's caption, so a quick double tap skips nothing. At most two villagers stand on stage.
D5. An order card shows the villager's head with the coins it pays, and the piece. Once the piece is on the board it gets a tick and the name gives way to a Hand over button (44 points of touch area). A tap anywhere else has the villager say the line in the banner. Wanted pieces glow on the board.
D6. The card row keeps the height of the old hint panel, so the board does not move. It was measured in an HTML mockup with the game's fonts and the longest real texts, then in SwiftUI (numbers in the Appendix): two order cards of 76 points, 8 point gaps, text that stops growing at `.xxLarge`. To fit two lines, some Goal card texts are shorter than in the spec (differs): "Town Hall blueprint: 300 coins, or free at level 3", "The Town Hall is being built: 3 h 12 min left", "5 points left. A cottage gives 2, a Park bed 5." under "Grow the town to level 3".
D7. The Goal card takes the whole row when no order is open and while a top piece is picked (then it offers Send to town, as the hint panel did). `GoalStep.send` is beyond the spec: a finished town piece still on the board has to be sent before it can be placed. A line that comes true stays ticked for 1.2 s, counted only while the card can be seen.
D8. After a delivery the card's place stays empty for 1 s, then the next order slides in.
D9. A villager's line uses the notice banner with their head, and stays 2 s longer than a notice of the same length. Several wait in a queue; a line whose order is gone is dropped.
D10. Save version 7 adds `story` and `orders`. An older save with a finished cottage gets the scenes it has passed marked as seen, no tutorial, and the one welcome back scene. An older save without one starts the story from the beginning. Orders are made at the app's first look, not while reading the save. An order in a save that breaks the rules is left out; it never sends the whole save away.
D11. The tutorial's line sits in the banner's place above the board, and in the tool row on the Town tab (in place of its instruction, only while nothing is picked), so it never covers the town grid. The hand points at nothing for "make a first town piece" (any way is right) and for the tab bar (its place cannot be measured). While the cottage waits for pieces, Tansy sends the player back to the board, and the Goal card names the next part.
D12. Reduce Motion: scenes hold still and crossfade, a handed over piece fades out in its cell, coins change at once, the hand holds still, cards fade instead of sliding.
D13. The art is drafts until Flynn approves it. Drafts stay in `build/art/` (git-ignored). A Mac that has them builds the app with them through an optional asset catalog; a clone or CI builds without them and shows simple stand-ins (a colored circle with the first letter, the daytime scene). No task waits for the approval. An archive for TestFlight leaves the drafts out until he approves (Task 16 writes this into `docs/RELEASING.md`). Each villager has one standing picture and three faces; the faces show in the line box, the standing picture does not change (differs: spec 5.2 does not say which).
D14. Sounds: two new files from packs the game already uses, "order delivered" and the bell. The music loop (MUS-01) is not part of this plan; the app picks up `music-loop.m4a` when it exists.
D15. The 5A review's leftovers (`docs/sessions/logs/5A-17.md`): items 1, 3 and 4 are fixed in Task 8, items 2 and 8 in Task 15. Items 5, 6 and 7 are carried (end of this file).
D16. The Claude Batch API: no task uses it. The text still to write was small (39 lines) and is in Task 5 already. Had it gone through a batch, it would have cost well under one cent to a few cents (batch prices per million tokens in and out, checked 2026-12-18: Haiku 5.5 0.05 and 0.25, Sonnet 5.5 1.00 and 5.00, Opus 5.5 2.00 and 10.00 dollars). A batch is worth it from hundreds of lines on, for example for chapter 2 and later.
D17. The town's name is read from one place, `TownName.current`, so the rename to Printwick (NM-02) changes one line. No story line names the game.
D18. Approved lines are used word for word. The new lines are listed in Task 5 and get their web and store check there, before they are committed.

## Shared names

Core (`Packages/MergevaleCore/Sources/MergevaleCore`):
- `PosterLine` (1 to 8, `text`), `GameState.isTrue(_:)`, `posterIsTrue`, `hasFinished(_:)` (Poster.swift, Task 1)
- `Villager` (`mavis`, `tansy`, `otto`, `ada`, `len`, `bryn`; `name`, `firstName`, `storyItem`, `orderChains`), `GameState.firstTopPiece`, `isInTown(_:)` (Story.swift, Task 1)
- `GoalStep`, `Goal(line:step:)`, `GameState.goal`; `Board.firstCell(of:)`, `Board.hasGenerator(_:)` (Task 2)
- `StoryScene` (15 cases in playing order), `TutorialStep` (7 cases), `StoryState(seen:hasTappedToolShed:hasMerged:)`, `GameState.dueScene`, `conditionHolds(for:)`, `markSeen(_:)`, `tutorialStep`, `moveStoryIn()` (Task 3)
- `Order(id:villager:item:coins:kind:)`, `OrderBook(open:nextID:delivered:)` with `slots` = 2 (Task 3); `GameState.refreshOrders(rng:)`, `deliver(_:) -> DeliverResult`, `topOrderTier`, `Economy.orderReward(tier:)` (Task 4)

App:
- `StoryText.chapter1` with `beats(for:in:)`, `line(for: Order)`, `goal(for: TutorialStep)`, `line(for:pieceMissing:)`, `lineInTown(for:pieceMissing:)` (Task 5)
- `SoundName.orderDelivered`, `.bell`, `FeelEvent.orderDelivered(from:item:slot:coins:)`, `FeelMotion.Moment.handOver` (Task 6)
- `GameModel`: `storyIsOn`, `beginStory()`, `handOver(_:)`, `tapOrder(_:)`, `nextOrder()`, `ordersWait`, `deliveryCount` (Task 7); `playingScene`, `advanceScene()`, `skipScene()`, `setDragging(_:)`, `closeWasLoud` (Task 8); `wantedCells`, `goalTimeLeft` (Task 12); `tutorialLine(onTownTab:)`, `tutorialBoardTarget`, `tutorialTownTarget` (Task 14)
- `Notice.Kind.villager(Villager)`, `Notice.spokenText` (Task 7); `ScenePlay` (Task 8); `ViewSounds.playCover(open:closeWasLoud:)` (Task 8)
- `StoryArt.has(_:)`, `VillagerHead`, `VillagerFigure`, `ArtNames.portrait`, `head`, `storyPlace`, `posterPaper`, `foldedPoster` (Task 9); `SceneMotion`, `SceneView`, `SceneLayer` (Task 10); `TownName`, `PosterSheet`, `Palette.trueTick` (Task 11)
- `GoalText`, `GoalCard`, `OrderCard`, `OrderRow` (Task 12); `Spot`, `SpotKey`, `.spot(_:)`, `CoinFlight`, `CoinFlightView`, `DeliveryMotion`, `DeliveryFlights` (Task 13); `TutorialGuide`, `HandMotion`, `TutorialSlot`, `TutorialHand` (Task 14)

## File map

- Task 1: The villagers and the poster's eight lines: `Packages/MergevaleCore/Sources/MergevaleCore/Poster.swift`, `Packages/MergevaleCore/Sources/MergevaleCore/Story.swift`
- Task 2: What the Goal card asks for: `Packages/MergevaleCore/Sources/MergevaleCore/Board.swift`, `Packages/MergevaleCore/Sources/MergevaleCore/Poster.swift`
- Task 3: Scenes, tutorial steps and orders in the save (version 7): `Packages/MergevaleCore/Sources/MergevaleCore/GameState.swift`, `Packages/MergevaleCore/Sources/MergevaleCore/Orders.swift`, `Packages/MergevaleCore/Sources/MergevaleCore/Story.swift`
- Task 4: Making and delivering orders: `Packages/MergevaleCore/Sources/MergevaleCore/Economy.swift`, `Packages/MergevaleCore/Sources/MergevaleCore/Orders.swift`
- Task 5: Chapter 1's words: check the new lines, then the text file and its loader: `App/Model/StoryText.swift`, `App/Resources/Story/chapter-1.json`
- Task 6: Two sounds and the delivery in the feel log: `App/Feel/BoardMotion.swift`, `App/Feel/FeelEvent.swift`, `App/Feel/FeelHaptic.swift`, `App/Feel/FeelMapping.swift`, `App/Feel/SoundName.swift`, `App/Resources/Sounds/SOURCES.md`, `App/Resources/Sounds/bell.caf`, `App/Resources/Sounds/order-delivered.caf`
- Task 7: The model: orders after every action, handing over, villagers' lines: `App/Model/GameModel.swift`, `App/Model/Notice.swift`, `App/Views/NoticeBanner.swift`, `App/Views/RootView.swift`
- Task 8: The model: scenes as a cover, and three leftovers from 5A: `App/Feel/ViewSounds.swift`, `App/Model/GameModel.swift`, `App/Model/ScenePlay.swift`, `App/Views/BoardView.swift`, `App/Views/ContentView.swift`, `App/Views/RootView.swift`, `App/Views/StorageRow.swift`, `App/Views/TownGridView.swift`, `App/Views/TownToolRow.swift`, `App/Views/TownView.swift`
- Task 9: Draft art in the build, portraits, and Len in the Shop: `App/Model/ArtNames.swift`, `App/Model/GameModel.swift`, `App/Views/NoticeBanner.swift`, `App/Views/Palette.swift`, `App/Views/ShopSheet.swift`, `App/Views/VillagerPortrait.swift`, `project.yml`, `tools/art/draft_catalog.py`
- Task 10: The scene view, and the story switched on: `App/Feel/SceneMotion.swift`, `App/Model/ScenePlay.swift`, `App/Views/RootView.swift`, `App/Views/SceneView.swift`
- Task 11: The whole poster as a sheet: `App/Model/TownName.swift`, `App/Views/ContentView.swift`, `App/Views/Palette.swift`, `App/Views/PosterSheet.swift`
- Task 12: The Goal card and the order cards above the board: `App/Model/GameModel.swift`, `App/Model/GoalText.swift`, `App/Views/BoardHintPanel.swift`, `App/Views/BoardView.swift`, `App/Views/CellView.swift`, `App/Views/ContentView.swift`, `App/Views/GoalCard.swift`, `App/Views/OrderCard.swift`, `App/Views/OrderRow.swift`
- Task 13: The delivery motion: `App/Feel/CoinFlight.swift`, `App/Feel/DeliveryMotion.swift`, `App/Views/BoardView.swift`, `App/Views/ContentView.swift`, `App/Views/OrderRow.swift`, `App/Views/Spot.swift`, `App/Views/TownView.swift`
- Task 14: Tansy's tutorial and the pointing hand: `App/Feel/HandMotion.swift`, `App/Model/GameModel.swift`, `App/Model/TutorialGuide.swift`, `App/Views/BoardView.swift`, `App/Views/ContentView.swift`, `App/Views/GoalCard.swift`, `App/Views/RootView.swift`, `App/Views/Spot.swift`, `App/Views/StorageRow.swift`, `App/Views/TownToolRow.swift`, `App/Views/TownView.swift`, `App/Views/TutorialViews.swift`
- Task 15: Small leftovers from the 5A review: `App/Feel/IdleNudge.swift`, `App/Views/SettingsSheet.swift`
- Task 16: Finish: version, full test run, walkthrough, docs and report: `project.yml`, `docs/HANDOFF.md`, `docs/RELEASING.md`, `README.md`

## Tasks

### Task 1: The villagers and the poster's eight lines

**Files:**
- Create: `Packages/MergevaleCore/Sources/MergevaleCore/Poster.swift`, `Packages/MergevaleCore/Sources/MergevaleCore/Story.swift`
- Create (tests): `Packages/MergevaleCore/Tests/MergevaleCoreTests/PosterTests.swift`

Two new core files. `Poster.swift` has Tansy's eight lines and works out from the town whether each is true (spec 5.3: never saved). `Story.swift` has the six villagers, who they are, which piece their story order asks for, which chains their filler orders come from, and when each is in town. Nothing in the app uses them yet.

- [ ] **Step 0: The branch is there and clean.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git status -sb | head -3 && git merge-base --is-ancestor d8de11c HEAD && echo "made from main"
```

Expected: `## phase-5b` (it may name a remote), no changed files, then `made from main`.

- [ ] **Step 1: The tests first.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-01-the-villagers-and-the-poster-s.md --tests`

**Create `Packages/MergevaleCore/Tests/MergevaleCoreTests/PosterTests.swift`:**

```swift
import MergevaleCore
import XCTest

/// The villagers and the poster's lines (phase 5 spec section 5.3).
final class PosterTests: XCTestCase {
    /// A finished building of `kind`. Only the kind matters here, so every one sits on the same tile.
    private func finished(_ kind: BuildingKind, id: Int) -> Building {
        var b = Building(id: id, kind: kind, origin: Coord(0, 0))
        b.isFinished = true
        return b
    }

    private func game(_ kinds: [BuildingKind], discovered: Set<Item> = []) -> GameState {
        let buildings = kinds.enumerated().map { finished($0.element, id: $0.offset + 1) }
        return GameState(discovered: discovered, town: Town(buildings: buildings, nextBuildingID: kinds.count + 1))
    }

    private func trueLines(_ g: GameState) -> [Int] {
        PosterLine.allCases.filter(g.isTrue).map(\.rawValue)
    }

    func testEachLineIsTrueOnlyForItsOwnBuildings() {
        XCTAssertEqual(trueLines(game([])), [])
        XCTAssertEqual(trueLines(game([.cottage])), [1])
        XCTAssertEqual(trueLines(game([.cottage, .cottage])), [1, 2])
        XCTAssertEqual(trueLines(game([.cottage, .cottage, .cottage])), [1, 2, 4])
        XCTAssertEqual(trueLines(game([.oven])), [3])
        XCTAssertEqual(trueLines(game([.warehouse])), [6])
        XCTAssertEqual(trueLines(game([.townhall])), [7, 8])
        // One Park bed is 5 points, one short of level 2.
        XCTAssertEqual(trueLines(game([.parkbed])), [5])
    }

    func testAnUnfinishedBuildingKeepsNoLine() {
        var g = game([.cottage, .cottage])
        g.town.buildings[1].isFinished = false
        XCTAssertEqual(trueLines(g), [1])
    }

    func testThePosterIsTrueWithAllEightLinesEvenBelowLevel3() {
        let all = game([.cottage, .cottage, .cottage, .oven, .parkbed, .warehouse, .townhall])
        XCTAssertTrue(all.posterIsTrue)
        XCTAssertEqual(all.townLevel.points, 11, "the smallest town that keeps every line")
        XCTAssertEqual(all.townLevel.level, 2)
        XCTAssertFalse(game([.cottage, .cottage, .cottage, .oven, .warehouse, .townhall]).posterIsTrue)
    }

    func testVillagersArriveWithTheirMoments() {
        func inTown(_ g: GameState) -> [Villager] { Villager.allCases.filter(g.isInTown) }
        XCTAssertEqual(inTown(GameState.newGame()), [.mavis, .tansy])
        XCTAssertEqual(inTown(game([], discovered: [Item(chain: .stone, tier: 6)])), [.mavis, .tansy, .otto])
        XCTAssertEqual(inTown(game([.cottage])), [.mavis, .tansy, .ada])
        XCTAssertEqual(inTown(game([.cottage, .cottage])), [.mavis, .tansy, .ada, .len])
        XCTAssertEqual(inTown(game([.cottage, .cottage, .cottage])), [.mavis, .tansy, .ada, .len, .bryn])
    }

    func testTheFirstTopPieceGoesByChainOrder() {
        XCTAssertNil(game([], discovered: [Item(chain: .lumber, tier: 5)]).firstTopPiece)
        let roofThenStone: Set<Item> = [Item(chain: .roofing, tier: 6), Item(chain: .stone, tier: 6)]
        XCTAssertEqual(game([], discovered: roofThenStone).firstTopPiece, Item(chain: .stone, tier: 6))
    }

    func testStoryOrdersAskForTheSpecPieces() {
        let wanted = Villager.allCases.map { "\($0.firstName) \($0.storyItem.name)" }
        XCTAssertEqual(wanted, ["Mavis Plank", "Tansy Twig", "Otto Pebble", "Ada Wheat", "Len Board stack", "Bryn Bud"])
        for villager in Villager.allCases {
            XCTAssertTrue(villager.orderChains.contains(villager.storyItem.chain), "\(villager) orders from an own chain")
        }
    }
}
```

- [ ] **Step 2: See them fail.** `cd Packages/MergevaleCore && swift test --filter "PosterTests"`.

Expected: the build fails; one of the errors is `cannot find type 'PosterLine' in scope`.

- [ ] **Step 3: The code.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-01-the-villagers-and-the-poster-s.md --code`

**Create `Packages/MergevaleCore/Sources/MergevaleCore/Poster.swift`:**

```swift
/// The eight lines of Tansy's poster, in printed order (phase 5 spec section 5.3). Whether a line is true is worked out from
/// the town (`GameState.isTrue`), never saved. Finished buildings are never removed, so a true line stays true.
public enum PosterLine: Int, CaseIterable, Sendable {
    case bakersCottage = 1
    case shopCottage
    case bread
    case gardener
    case park
    case warehouse
    case townHall
    case bell

    /// The printed words.
    public var text: String {
        switch self {
        case .bakersCottage: return "A cottage for the baker"
        case .shopCottage: return "A roadside cottage for the shop"
        case .bread: return "The finest bread in three valleys"
        case .gardener: return "Room for a gardener"
        case .park: return "A park in flower"
        case .warehouse: return "A warehouse for town supplies"
        case .townHall: return "A town hall at the crossroads"
        case .bell: return "A bell you can hear from either road"
        }
    }
}

extension GameState {
    /// True when the town has a finished building of `kind`.
    public func hasFinished(_ kind: BuildingKind) -> Bool {
        town.buildings.contains { $0.kind == kind && $0.isFinished }
    }

    /// True when the town has kept the poster's `line` (phase 5 spec section 5.3).
    public func isTrue(_ line: PosterLine) -> Bool {
        switch line {
        case .bakersCottage: return finishedCottages >= 1
        case .shopCottage: return finishedCottages >= 2
        case .bread: return hasFinished(.oven)
        case .gardener: return townLevel.level >= 2
        case .park: return hasFinished(.parkbed)
        case .warehouse: return hasFinished(.warehouse)
        case .townHall, .bell: return hasFinished(.townhall)
        }
    }

    /// True when all eight lines are.
    public var posterIsTrue: Bool {
        PosterLine.allCases.allSatisfy(isTrue)
    }
}
```

**Create `Packages/MergevaleCore/Sources/MergevaleCore/Story.swift`:**

```swift
/// The six villagers of chapter 1 (phase 5 spec section 5.3), in the order their story orders come. Saved by raw value, so
/// a name here never changes once a tester build has it.
public enum Villager: String, Codable, CaseIterable, Sendable {
    case mavis
    case tansy
    case otto
    case ada
    case len
    case bryn

    /// The villager's full name.
    public var name: String {
        switch self {
        case .mavis: return "Mavis Trot"
        case .tansy: return "Tansy Platen"
        case .otto: return "Otto Brindle"
        case .ada: return "Ada Kett"
        case .len: return "Len Vale"
        case .bryn: return "Bryn Marlow"
        }
    }

    /// The name on a scene's lines and in sentences: "Mavis".
    public var firstName: String {
        String(name.prefix { $0 != " " })
    }

    /// The one piece this villager's story order asks for (the table in spec section 5.3).
    public var storyItem: Item {
        switch self {
        case .mavis: return Item(chain: .lumber, tier: 2)
        case .tansy: return Item(chain: .lumber, tier: 1)
        case .otto: return Item(chain: .stone, tier: 1)
        case .ada: return Item(chain: .bakery, tier: 1)
        case .len: return Item(chain: .lumber, tier: 3)
        case .bryn: return Item(chain: .garden, tier: 1)
        }
    }

    /// The chains this villager's filler orders come from.
    public var orderChains: [ChainID] {
        switch self {
        case .mavis, .tansy: return [.lumber]
        case .otto: return [.stone, .roofing]
        case .ada: return [.bakery]
        case .len: return [.lumber, .roofing]
        case .bryn: return [.garden]
        }
    }
}

extension GameState {
    /// A top piece this game has made: the first one in chain order (Lumber, Stone, Roofing, then the others), nil when none
    /// was made yet. Otto arrives with it, and Tansy's line names it (phase 5 spec sections 5.2 and 5.3).
    public var firstTopPiece: Item? {
        ChainID.allCases
            .map { Item(chain: $0, tier: Catalog.chain($0).topTier) }
            .first { discovered.contains($0) }
    }

    /// True when `villager` is in town (phase 5 spec section 5.3). Worked out from the game each time, never saved.
    public func isInTown(_ villager: Villager) -> Bool {
        switch villager {
        case .mavis, .tansy: return true
        case .otto: return firstTopPiece != nil
        case .ada: return finishedCottages >= 1
        case .len: return finishedCottages >= 2
        case .bryn: return townLevel.level >= 2
        }
    }
}
```

- [ ] **Step 4: The same tests pass.** Run Step 2's commands again.

Expected tests in each class, 0 failures: PosterTests 6.

- [ ] **Step 5: Everything passes.** All core tests and all app tests (they can run at the same time).

Expected: core 288, app 469, 0 failures.

- [ ] **Step 6: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git status --short
git add Packages/MergevaleCore/Sources/MergevaleCore/Poster.swift \
  Packages/MergevaleCore/Sources/MergevaleCore/Story.swift \
  Packages/MergevaleCore/Tests/MergevaleCoreTests/PosterTests.swift
git commit -m "Poster lines and villagers, read from the town"
git status --short
```

Expected: only the files of this task, then nothing. Add your harness's attribution lines to the commit.

### Task 2: What the Goal card asks for

**Files:**
- Create (tests): `Packages/MergevaleCore/Tests/MergevaleCoreTests/GoalTests.swift`
- Modify: `Packages/MergevaleCore/Sources/MergevaleCore/Board.swift`, `Packages/MergevaleCore/Sources/MergevaleCore/Poster.swift`

`GameState.goal` picks the poster line to show and what makes it true next, by the rules of spec 5.1 and 5.3: an open blueprint's own line first, then the first line in printed order that is not true, is not being built and can be worked on now; when nothing can be worked on, the line being built; with all eight true, the points left to level 3. `GoalStep.send` is beyond the spec (D7). The words come later, in Task 12.

- [ ] **Step 1: The tests first.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-02-what-the-goal-card-asks-for.md --tests`

**Create `Packages/MergevaleCore/Tests/MergevaleCoreTests/GoalTests.swift`:**

```swift
import Foundation
import MergevaleCore
import XCTest

/// What the Goal card asks for in each state of the town (phase 5 spec sections 5.1 and 5.3).
final class GoalTests: XCTestCase {
    private let t0 = Date(timeIntervalSinceReferenceDate: 800_000_000)
    private let wall = Item(chain: .lumber, tier: 6)
    private let foundation = Item(chain: .stone, tier: 6)
    private let oven = Item(chain: .bakery, tier: 6)
    private let bed = Item(chain: .garden, tier: 6)

    /// A new game with these finished buildings, its milestones handed out, so the generators and free blueprints match.
    private func game(_ kinds: BuildingKind...) -> GameState {
        game(kinds)
    }

    private func game(_ kinds: [BuildingKind]) -> GameState {
        var g = GameState.newGame()
        for kind in kinds { add(kind, finished: true, to: &g) }
        g.catchUp(now: t0)
        return g
    }

    /// Adds a building that is finished, or that has all its parts and is being built. Tiles do not matter to the goal.
    private func add(_ kind: BuildingKind, finished: Bool, to g: inout GameState) {
        var b = Building(id: g.town.nextBuildingID, kind: kind, origin: Coord(0, 0))
        b.isFinished = finished
        if !finished {
            b.parts = b.spec.parts.flatMap { Array(repeating: $0.item, count: $0.count) }
            b.buildEndsAt = t0.addingTimeInterval(600)
        }
        g.town.nextBuildingID += 1
        g.town.buildings.append(b)
    }

    func testANewGameAsksForTheFirstCottage() {
        XCTAssertEqual(game().goal, Goal(line: .bakersCottage, step: .putDown(.cottage, cottage: 1)))
    }

    func testAnOpenBlueprintNamesItsNextPart() {
        var g = game()
        g.town.buildings = [Building(id: 1, kind: .cottage, origin: Coord(0, 0))]
        XCTAssertEqual(g.goal, Goal(line: .bakersCottage, step: .make(wall)))
        g.board[Coord(0, 0)] = .item(foundation)
        XCTAssertEqual(g.goal.step, .send(foundation), "a part on the board goes before one to make")
        g.storage = [wall]
        XCTAssertEqual(g.goal.step, .putIn(wall, .cottage), "a part in storage goes before one on the board")
        g.town.buildings[0].parts = [wall, wall]
        XCTAssertEqual(g.goal.step, .send(foundation), "a stored part the blueprint has enough of does not count")
    }

    func testEachCottageBlueprintShowsItsOwnLine() {
        for (finished, line) in [(0, PosterLine.bakersCottage), (1, .shopCottage), (2, .gardener)] {
            var g = game(Array(repeating: .cottage, count: finished))
            g.town.buildings.append(Building(id: 9, kind: .cottage, origin: Coord(0, 0)))
            XCTAssertEqual(g.goal.line, line)
        }
        var fourth = game(.cottage, .cottage, .cottage)
        fourth.town.buildings.append(Building(id: 9, kind: .cottage, origin: Coord(0, 0)))
        XCTAssertEqual(fourth.goal, Goal(line: nil, step: .make(wall)), "a fourth cottage keeps no line")
    }

    func testACottageBeingBuiltLeavesTheNextOneItsOwnLine() {
        var g = game(.cottage)
        add(.cottage, finished: false, to: &g)
        g.town.buildings.append(Building(id: 9, kind: .cottage, origin: Coord(0, 0)))
        XCTAssertEqual(g.goal.line, .gardener)
    }

    func testTheWarehouseAndTownHallBlueprintsShowTheirLines() {
        for (kind, line) in [(BuildingKind.warehouse, PosterLine.warehouse), (.townhall, .townHall)] {
            var g = game(.cottage)
            g.town.buildings.append(Building(id: 9, kind: kind, origin: Coord(0, 0)))
            XCTAssertEqual(g.goal, Goal(line: line, step: .make(wall)))
        }
    }

    func testLinesComeInPrintedOrderPastTheOnesBeingBuilt() {
        var g = game(.cottage)
        XCTAssertEqual(g.goal, Goal(line: .shopCottage, step: .putDown(.cottage, cottage: 2)))
        add(.cottage, finished: false, to: &g)
        XCTAssertEqual(g.goal, Goal(line: .bread, step: .make(oven)), "line 2 is being built, so line 3 is next")
        g.board[Coord(0, 0)] = .item(oven)
        XCTAssertEqual(g.goal.step, .send(oven))
        g.storage = [oven]
        XCTAssertEqual(g.goal.step, .place(oven))
    }

    func testBreadWaitsForTheFlourSackOnTheBoard() {
        var g = game(.cottage, .cottage)
        for c in Board.allCoords where g.board[c] == .generator(Generator(chain: .bakery)) { g.board[c] = nil }
        g.pendingGenerators = [.bakery]
        XCTAssertEqual(g.goal, Goal(line: .gardener, step: .putDown(.cottage, cottage: 3)))
    }

    func testTheWarehouseIsBoughtBeforeLevel2AndFreeAfter() {
        var early = game(.cottage, .cottage, .oven)
        add(.cottage, finished: false, to: &early)
        XCTAssertEqual(early.goal, Goal(line: .warehouse, step: .getBlueprint(.warehouse, price: 120, freeAtLevel: 2)))
        let later = game(.cottage, .cottage, .cottage, .oven, .parkbed)
        XCTAssertEqual(later.goal, Goal(line: .warehouse, step: .putDown(.warehouse, cottage: nil)))
    }

    func testAParkBedComesFromTheFlowerBasket() {
        XCTAssertEqual(game(.cottage, .cottage, .cottage, .oven).goal, Goal(line: .park, step: .make(bed)))
    }

    func testTheTownHallIsBoughtAtLevel2AndFreeAtLevel3() {
        let level2 = game(.cottage, .cottage, .cottage, .oven, .parkbed, .warehouse)
        XCTAssertEqual(level2.goal, Goal(line: .townHall, step: .getBlueprint(.townhall, price: 300, freeAtLevel: 3)))
        let level3 = game(.cottage, .cottage, .cottage, .oven, .parkbed, .parkbed, .warehouse)
        XCTAssertEqual(level3.goal, Goal(line: .townHall, step: .putDown(.townhall, cottage: nil)))
    }

    func testWithOnlyBuildsLeftTheCardWaitsForTheFirstOne() {
        var g = game(.cottage, .cottage, .cottage, .oven, .parkbed, .warehouse)
        add(.townhall, finished: false, to: &g)
        XCTAssertEqual(g.goal, Goal(line: .townHall, step: .wait(.townhall, endsAt: t0.addingTimeInterval(600))))
        g.town.buildings[g.town.buildings.count - 1].buildEndsAt = nil
        XCTAssertEqual(g.goal.step, .wait(.townhall, endsAt: nil), "waiting for a builder")
    }

    func testAllLinesTrueShowsThePointsThenPlainCottages() {
        let level2 = game(.cottage, .cottage, .cottage, .oven, .parkbed, .warehouse, .townhall)
        XCTAssertEqual(level2.goal, Goal(line: nil, step: .reachTopLevel(points: 5)))
        let level3 = game(.cottage, .cottage, .cottage, .oven, .parkbed, .parkbed, .warehouse, .townhall)
        XCTAssertEqual(level3.goal, Goal(line: nil, step: .putDown(.cottage, cottage: nil)))
    }

    func testTheGoalNamesAPieceWhenOnlyAWaitingGeneratorIsLeft() {
        var g = game(.cottage, .cottage, .cottage, .parkbed, .warehouse, .townhall)
        for c in Board.allCoords where g.board[c] == .generator(Generator(chain: .bakery)) { g.board[c] = nil }
        g.pendingGenerators = [.bakery]
        XCTAssertEqual(g.goal, Goal(line: .bread, step: .make(oven)))
    }
}
```

- [ ] **Step 2: See them fail.** `cd Packages/MergevaleCore && swift test --filter "GoalTests"`.

Expected: the build fails; one of the errors is `value of type 'GameState' has no member 'goal'`.

- [ ] **Step 3: The code.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-02-what-the-goal-card-asks-for.md --code`

**Edit `Packages/MergevaleCore/Sources/MergevaleCore/Board.swift`:**

```diff
--- a/Packages/MergevaleCore/Sources/MergevaleCore/Board.swift
+++ b/Packages/MergevaleCore/Sources/MergevaleCore/Board.swift
@@ -177,3 +177,16 @@ extension Board {
         return nil
     }
 }
+
+extension Board {
+    /// The first cell, in reading order, that holds `item`; nil when none does. An order takes the piece from here (phase 5
+    /// spec section 5.1).
+    public func firstCell(of item: Item) -> Coord? {
+        Board.allCoords.first { self[$0] == .item(item) }
+    }
+
+    /// True when the generator of `chain` is on the board. One that still waits for a free cell does not count.
+    public func hasGenerator(_ chain: ChainID) -> Bool {
+        cells.contains(.generator(Generator(chain: chain)))
+    }
+}
```

**Edit `Packages/MergevaleCore/Sources/MergevaleCore/Poster.swift`:**

```diff
--- a/Packages/MergevaleCore/Sources/MergevaleCore/Poster.swift
+++ b/Packages/MergevaleCore/Sources/MergevaleCore/Poster.swift
@@ -1,3 +1,5 @@
+import Foundation
+
 /// The eight lines of Tansy's poster, in printed order (phase 5 spec section 5.3). Whether a line is true is worked out from
 /// the town (`GameState.isTrue`), never saved. Finished buildings are never removed, so a true line stays true.
 public enum PosterLine: Int, CaseIterable, Sendable {
@@ -49,3 +51,149 @@ extension GameState {
         PosterLine.allCases.allSatisfy(isTrue)
     }
 }
+
+/// What the Goal card asks for next (phase 5 spec sections 5.1 and 5.3). The app turns it into words.
+public enum GoalStep: Equatable, Sendable {
+    /// Make this town piece on the board.
+    case make(Item)
+    /// The piece is made and still on the board: send it to the town.
+    case send(Item)
+    /// The piece is in storage and the open blueprint of this kind takes it.
+    case putIn(Item, BuildingKind)
+    /// The Bakery oven or a Park bed is in storage: place it on the town.
+    case place(Item)
+    /// A blueprint the player has can go down. `cottage` is 1, 2 or 3 for the cottage that keeps a poster line, nil for any
+    /// other blueprint.
+    case putDown(BuildingKind, cottage: Int?)
+    /// A blueprint that must be bought for `price` coins or waits for town level `freeAtLevel`.
+    case getBlueprint(BuildingKind, price: Int, freeAtLevel: Int)
+    /// Nothing can be worked on until this building is finished. `endsAt` is nil while it waits for a builder.
+    case wait(BuildingKind, endsAt: Date?)
+    /// Every line is true, and the town needs this many more points for the top level.
+    case reachTopLevel(points: Int)
+}
+
+/// The Goal card: a line of the poster that is not true yet, and what makes it true next.
+public struct Goal: Equatable, Sendable {
+    /// Nil for a building that keeps no line (a fourth cottage), and once every line is true.
+    public let line: PosterLine?
+    public let step: GoalStep
+
+    public init(line: PosterLine?, step: GoalStep) {
+        self.line = line
+        self.step = step
+    }
+}
+
+extension GameState {
+    /// What the Goal card shows now (phase 5 spec section 5.3): the open blueprint's own line and next part; otherwise the
+    /// first line, in printed order, that can be worked on; otherwise the first line being built; and once every line is
+    /// true, the points to the top level, then a plain cottage.
+    public var goal: Goal {
+        if let blueprint = town.blueprint {
+            return Goal(line: line(keptBy: blueprint), step: nextPartStep(for: blueprint))
+        }
+        let open = PosterLine.allCases.filter { !isTrue($0) }
+        for line in open {
+            if let step = workableStep(for: line) { return Goal(line: line, step: step) }
+        }
+        for line in open {
+            if let building = buildingUnderWay(for: line) {
+                return Goal(line: line, step: .wait(building.kind, endsAt: building.buildEndsAt))
+            }
+        }
+        // Only a line whose generator still waits for a free cell is left.
+        if let line = open.first { return Goal(line: line, step: .make(GameState.piece(for: line))) }
+        if let needed = townLevel.nextLevelPoints {
+            return Goal(line: nil, step: .reachTopLevel(points: needed - townLevel.points))
+        }
+        return Goal(line: nil, step: .putDown(.cottage, cottage: nil))
+    }
+
+    /// Cottages whose parts are all in, finished or not. The next cottage is this many plus one.
+    private var cottagesStarted: Int {
+        town.buildings.filter { $0.kind == .cottage && ($0.isFinished || $0.hasAllParts) }.count
+    }
+
+    /// The line that cottage number `n` keeps: 1, 2 and 4 for the first three, none after that.
+    private static func line(ofCottage n: Int) -> PosterLine? {
+        switch n {
+        case 1: return .bakersCottage
+        case 2: return .shopCottage
+        case 3: return .gardener
+        default: return nil
+        }
+    }
+
+    /// The line an open blueprint will make true, nil for a cottage past the third.
+    private func line(keptBy blueprint: Building) -> PosterLine? {
+        switch blueprint.kind {
+        case .cottage: return GameState.line(ofCottage: cottagesStarted + 1).flatMap { isTrue($0) ? nil : $0 }
+        case .warehouse: return .warehouse
+        case .townhall: return .townHall
+        case .oven, .parkbed: return nil
+        }
+    }
+
+    /// The next part of an open blueprint: one already in storage first, then one waiting on the board, then the first
+    /// missing one to make. Parts go in the blueprint's own order.
+    private func nextPartStep(for blueprint: Building) -> GoalStep {
+        let missing = blueprint.spec.parts.map(\.item).filter { blueprint.stillNeeds($0) > 0 }
+        if let stored = missing.first(where: storage.contains) { return .putIn(stored, blueprint.kind) }
+        if let made = missing.first(where: { board.firstCell(of: $0) != nil }) { return .send(made) }
+        // A blueprint always misses a part; once it has them all it is not a blueprint any more.
+        return .make(missing.first ?? blueprint.spec.parts[0].item)
+    }
+
+    /// The town piece that keeps line 3 or line 5; a Timber wall, the cottage's first part, for the others.
+    private static func piece(for line: PosterLine) -> Item {
+        switch line {
+        case .bread: return Item(chain: .bakery, tier: 6)
+        case .park: return Item(chain: .garden, tier: 6)
+        default: return Item(chain: .lumber, tier: 6)
+        }
+    }
+
+    /// What to do for `line` now, nil when it cannot be worked on: its building is already being built, its generator is
+    /// not on the board, or the town's level is too low.
+    private func workableStep(for line: PosterLine) -> GoalStep? {
+        switch line {
+        case .bakersCottage: return cottagesStarted < 1 ? .putDown(.cottage, cottage: 1) : nil
+        case .shopCottage: return cottagesStarted < 2 ? .putDown(.cottage, cottage: 2) : nil
+        case .gardener: return cottagesStarted < 3 ? .putDown(.cottage, cottage: 3) : nil
+        case .bread, .park:
+            let piece = GameState.piece(for: line)
+            guard board.hasGenerator(piece.chain) else { return nil }
+            if storage.contains(piece) { return .place(piece) }
+            return board.firstCell(of: piece) == nil ? .make(piece) : .send(piece)
+        case .warehouse: return blueprintStep(.warehouse)
+        case .townHall, .bell:
+            return townLevel.level >= Economy.townHallBuyableFromLevel ? blueprintStep(.townhall) : nil
+        }
+    }
+
+    /// Put blueprint `kind` down, or how to get it first. Nil when the town already has it.
+    private func blueprintStep(_ kind: BuildingKind) -> GoalStep? {
+        switch blueprintStatus(kind) {
+        case .ready: return .putDown(kind, cottage: nil)
+        case .toGet(let price, let levelNeeded, _, _):
+            return .getBlueprint(kind, price: price, freeAtLevel: levelNeeded)
+        case .alreadyInTown, .notABlueprint: return nil
+        }
+    }
+
+    /// The building that will make `line` true and has all its parts. For a cottage line it is the cottage with the lowest
+    /// id that is not finished.
+    private func buildingUnderWay(for line: PosterLine) -> Building? {
+        let kind: BuildingKind
+        switch line {
+        case .bakersCottage, .shopCottage, .gardener: kind = .cottage
+        case .warehouse: kind = .warehouse
+        case .townHall, .bell: kind = .townhall
+        case .bread, .park: return nil
+        }
+        return town.buildings
+            .filter { $0.kind == kind && !$0.isFinished && $0.hasAllParts }
+            .min { $0.id < $1.id }
+    }
+}
```

- [ ] **Step 4: The same tests pass.** Run Step 2's commands again.

Expected tests in each class, 0 failures: GoalTests 13.

- [ ] **Step 5: Everything passes.** All core tests and all app tests (they can run at the same time).

Expected: core 301, app 469, 0 failures.

- [ ] **Step 6: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git status --short
git add Packages/MergevaleCore/Sources/MergevaleCore/Board.swift \
  Packages/MergevaleCore/Sources/MergevaleCore/Poster.swift \
  Packages/MergevaleCore/Tests/MergevaleCoreTests/GoalTests.swift
git commit -m "The goal: which poster line, and what makes it true next"
git status --short
```

Expected: only the files of this task, then nothing. Add your harness's attribution lines to the commit.

### Task 3: Scenes, tutorial steps and orders in the save (version 7)

**Files:**
- Create: `Packages/MergevaleCore/Sources/MergevaleCore/Orders.swift`
- Create (tests): `Packages/MergevaleCore/Tests/MergevaleCoreTests/StoryTests.swift`
- Modify: `Packages/MergevaleCore/Sources/MergevaleCore/GameState.swift`, `Packages/MergevaleCore/Sources/MergevaleCore/Story.swift`
- Modify (tests): `AppTests/GameModelBuildTests.swift`, `Packages/MergevaleCore/Tests/MergevaleCoreTests/GameStateTownTests.swift`, `Packages/MergevaleCore/Tests/MergevaleCoreTests/SaveUpgradeTests.swift`

Each scene's condition and each tutorial step are read from the saved game. The save gains `story` and `orders` and its version goes to 7. Saves from before are moved in by `moveStoryIn()` (D10). The order types come here because the save needs them; the rules for making orders are Task 4. Two core tests and one app test that name the save version change from 6 to 7.

- [ ] **Step 1: The tests first.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-03-scenes-tutorial-steps-and-orders-in.md --tests`

**Edit `AppTests/GameModelBuildTests.swift`:**

```diff
--- a/AppTests/GameModelBuildTests.swift
+++ b/AppTests/GameModelBuildTests.swift
@@ -574,7 +574,7 @@ final class GameModelBuildTests: XCTestCase {
         let first = GameModel(saveURL: saveURL, clock: { clock.now })
         first.closeLevelMoment()
         XCTAssertEqual(first.notice?.text, "Town level 2! The Flower basket has arrived. Energy is on: each tap uses 1, and 1 comes back every 2 min.", "the Warehouse is owned already")
-        XCTAssertEqual(try saved().version, 6)
+        XCTAssertEqual(try saved().version, 7)
         XCTAssertEqual(try saved().levelReached, 2)
         let second = GameModel(saveURL: saveURL, clock: { clock.now })
         XCTAssertNil(second.notice, "told once")
```

**Edit `Packages/MergevaleCore/Tests/MergevaleCoreTests/GameStateTownTests.swift`:**

```diff
--- a/Packages/MergevaleCore/Tests/MergevaleCoreTests/GameStateTownTests.swift
+++ b/Packages/MergevaleCore/Tests/MergevaleCoreTests/GameStateTownTests.swift
@@ -68,7 +68,7 @@ final class GameStateTownTests: XCTestCase {
         XCTAssertEqual(game.coins, 0)
         XCTAssertTrue(game.pendingGenerators.isEmpty)
         XCTAssertEqual(game.version, GameState.currentVersion)
-        XCTAssertEqual(GameState.currentVersion, 6)
+        XCTAssertEqual(GameState.currentVersion, 7)
     }
 
     // MARK: Helpers for the town
```

**Edit `Packages/MergevaleCore/Tests/MergevaleCoreTests/SaveUpgradeTests.swift`:**

```diff
--- a/Packages/MergevaleCore/Tests/MergevaleCoreTests/SaveUpgradeTests.swift
+++ b/Packages/MergevaleCore/Tests/MergevaleCoreTests/SaveUpgradeTests.swift
@@ -31,7 +31,7 @@ final class SaveUpgradeTests: XCTestCase {
         XCTAssertTrue(game.storage.isEmpty)
         XCTAssertEqual(game.coins, 0)
         XCTAssertTrue(game.pendingGenerators.isEmpty)
-        XCTAssertEqual(game.version, 6)
+        XCTAssertEqual(game.version, 7)
     }
 
     func testClayPitTakesTheNearestEmptyCellWhenItsSpotIsTaken() throws {
@@ -132,7 +132,7 @@ final class SaveUpgradeTests: XCTestCase {
 
     func testA2ASaveLoadsUnchanged() throws {
         let game = try JSONDecoder().decode(GameState.self, from: phase2ASave())
-        XCTAssertEqual(game.version, 6)
+        XCTAssertEqual(game.version, 7)
         XCTAssertEqual(game.coins, 35)
         XCTAssertEqual(game.storage, [Item(chain: .roofing, tier: 6)])
         XCTAssertEqual(game.town.roads, [Coord(3, 7), Coord(3, 8), Coord(3, 9)])
@@ -230,8 +230,8 @@ final class SaveUpgradeTests: XCTestCase {
         game.town.nextBuildingID = 3
         let data = try json(of: game) { $0["version"] = 3 }
         let decoded = try JSONDecoder().decode(GameState.self, from: data)
-        XCTAssertEqual(decoded.version, 6)
-        XCTAssertEqual(GameState.currentVersion, 6)
+        XCTAssertEqual(decoded.version, 7)
+        XCTAssertEqual(GameState.currentVersion, 7)
         XCTAssertEqual(decoded.town.buildings, game.town.buildings)
         XCTAssertEqual(decoded.town.building(id: 1)?.buildState, .finished)
         XCTAssertEqual(decoded.town.building(id: 2)?.buildState, .blueprint)
@@ -355,7 +355,7 @@ final class SaveUpgradeTests: XCTestCase {
         g.energy = Energy(points: 42, countedSince: Date(timeIntervalSinceReferenceDate: 800_000_000))
         let back = try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(g))
         XCTAssertEqual(back.energy, g.energy)
-        XCTAssertEqual(back.version, 6)
+        XCTAssertEqual(back.version, 7)
 
         let version5 = try json(of: gameWithCottage()) { object in
             object["version"] = 5
@@ -441,7 +441,7 @@ final class SaveUpgradeTests: XCTestCase {
             $0["levelReached"] = nil
         }
         var decoded = try JSONDecoder().decode(GameState.self, from: data)
-        XCTAssertEqual(decoded.version, 6)
+        XCTAssertEqual(decoded.version, 7)
         XCTAssertEqual(decoded.levelReached, 1)
         XCTAssertFalse(decoded.hasGenerator(.garden), "reading a save hands out nothing")
         let news = decoded.catchUp(now: Date(timeIntervalSinceReferenceDate: 800_000_000))
@@ -458,7 +458,7 @@ final class SaveUpgradeTests: XCTestCase {
         XCTAssertEqual(try JSONDecoder().decode(GameState.self, from: data), game)
         let object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
         XCTAssertEqual(object["levelReached"] as? Int, 2)
-        XCTAssertEqual(object["version"] as? Int, 6)
+        XCTAssertEqual(object["version"] as? Int, 7)
     }
 
     func testASavedLevelOutsideTheLevelsIsHeldInRange() throws {
```

**Create `Packages/MergevaleCore/Tests/MergevaleCoreTests/StoryTests.swift`:**

```swift
import Foundation
import MergevaleCore
import XCTest

/// The scenes' conditions, the tutorial's steps and the story in the save (phase 5 spec sections 5.2 to 5.4 and 7).
final class StoryTests: XCTestCase {
    private let t0 = Date(timeIntervalSinceReferenceDate: 800_000_000)
    private let wall = Item(chain: .lumber, tier: 6)
    private let loaf = Item(chain: .bakery, tier: 4)

    private func building(_ kind: BuildingKind, id: Int, finished: Bool = true) -> Building {
        var b = Building(id: id, kind: kind, origin: Coord(0, 0))
        b.parts = b.spec.parts.flatMap { Array(repeating: $0.item, count: $0.count) }
        b.isFinished = finished
        if finished { b.earningSince = t0 } else { b.buildEndsAt = t0.addingTimeInterval(600) }
        return b
    }

    /// A game with these finished buildings and these being built, with nothing seen.
    private func game(_ finished: [BuildingKind], building underWay: [BuildingKind] = [], made: Set<Item> = []) -> GameState {
        var g = GameState.newGame()
        g.story.seen = []
        g.discovered.formUnion(made)
        for kind in finished { g.town.buildings.append(building(kind, id: g.town.buildings.count + 1)) }
        for kind in underWay { g.town.buildings.append(building(kind, id: g.town.buildings.count + 1, finished: false)) }
        g.town.nextBuildingID = g.town.buildings.count + 1
        return g
    }

    /// Plays every due scene, as the app does, and returns them in order.
    private func playAll(_ g: inout GameState) -> [StoryScene] {
        var played: [StoryScene] = []
        while let scene = g.dueScene {
            played.append(scene)
            g.markSeen(scene)
        }
        return played
    }

    // MARK: Scenes

    func testANewGameStartsWithTheArrivalAndPlaysItOnce() {
        var g = GameState.newGame()
        XCTAssertEqual(playAll(&g), [.arrival])
        XCTAssertNil(g.dueScene)
    }

    func testEachSceneIsDueForItsOwnTown() {
        let c = BuildingKind.cottage
        let cases: [(StoryScene, GameState, GameState)] = [
            (.firstTopPiece, game([], made: [wall]), game([])),
            (.bakerArrives, game([c]), game([])),
            (.secondCottageStarted, game([c], building: [c]), game([c, c])),
            (.shopkeeperArrives, game([c, c]), game([c], building: [c])),
            (.firstLoaf, game([c], made: [loaf]), game([c])),
            (.ovenPlaced, game([.oven]), game([c], made: [Item(chain: .bakery, tier: 6)])),
            (.gardenerArrives, game([c, c, c]), game([c, c])),
            (.firstParkBed, game([.parkbed]), game([c, c, c])),
            (.warehouseStarted, game([c], building: [.warehouse]), game([c, .warehouse])),
            (.townHallStarted, game([c, c, c], building: [.townhall]), game([c, c, c, .townhall])),
            (.bell, game([.townhall]), game([], building: [.townhall])),
        ]
        for (scene, holds, doesNot) in cases {
            XCTAssertTrue(holds.conditionHolds(for: scene), "\(scene)")
            XCTAssertFalse(doesNot.conditionHolds(for: scene), "\(scene)")
        }
    }

    func testAStartedBuildWhoseMomentPassedIsNotDue() {
        // The second cottage started and finished while the app was closed: only Len's scene is left.
        var g = game([.cottage], building: [.cottage])
        g.story.seen = [.welcomeBack, .arrival, .bakerArrives]
        var later = g
        later.catchUp(now: t0.addingTimeInterval(700))
        XCTAssertEqual(g.dueScene, .secondCottageStarted)
        XCTAssertEqual(later.dueScene, .shopkeeperArrives)
    }

    func testOnlyTheBellWaitsForTheFirstSixLinesAndLevel3() {
        let c = BuildingKind.cottage
        let six: [BuildingKind] = [c, c, c, .oven, .parkbed, .warehouse]
        XCTAssertFalse(game(six).conditionHolds(for: .onlyTheBell), "level 2")
        XCTAssertTrue(game(six + [.parkbed]).conditionHolds(for: .onlyTheBell))
        XCTAssertTrue(game(six + [.parkbed], building: [.townhall]).conditionHolds(for: .onlyTheBell))
        XCTAssertFalse(game(six + [.parkbed, .townhall]).conditionHolds(for: .onlyTheBell), "the bell rang")
        XCTAssertFalse(game([c, c, c, .parkbed, .parkbed, .warehouse]).conditionHolds(for: .onlyTheBell), "no oven")
    }

    func testTheEndingWaitsForEveryLineAndLevel3WhicheverComesLast() {
        let c = BuildingKind.cottage
        let all: [BuildingKind] = [c, c, c, .oven, .parkbed, .warehouse, .townhall]
        XCTAssertFalse(game(all).conditionHolds(for: .posterTrue), "every line, but level 2")
        XCTAssertTrue(game(all + [.parkbed]).conditionHolds(for: .posterTrue))
        // Each line coming last, at level 3: eight cottages alone reach it, so no bed is needed for the level.
        let manyCottages = Array(repeating: c, count: 8)
        for last in [BuildingKind.oven, .parkbed, .warehouse, .townhall] {
            let rest = manyCottages + [.oven, .parkbed, .warehouse, .townhall].filter { $0 != last }
            XCTAssertFalse(game(rest).conditionHolds(for: .posterTrue), "\(last) is missing")
            XCTAssertTrue(game(rest + [last]).conditionHolds(for: .posterTrue), "\(last) came last")
        }
    }

    func testTheBellAndTheEndingPlayOneAfterTheOther() {
        let c = BuildingKind.cottage
        var g = game([c, c, c, .oven, .parkbed, .parkbed, .warehouse, .townhall])
        g.story.seen = Set(StoryScene.allCases).subtracting([.bell, .posterTrue])
        XCTAssertEqual(playAll(&g), [.bell, .posterTrue])
    }

    // MARK: Tutorial

    func testTheTutorialFollowsThePlayer() {
        var rng = SeededRNG(seed: 1)
        var g = GameState.newGame()
        XCTAssertEqual(g.tutorialStep, .tapToolShed)
        g.tap(GameState.quarryCartStart, now: t0, rng: &rng)
        XCTAssertEqual(g.tutorialStep, .tapToolShed, "only the Tool shed ends the first step")
        g.tap(GameState.toolShedStart, now: t0, rng: &rng)
        XCTAssertEqual(g.tutorialStep, .mergeTwigs)
        g.move(from: Coord(2, 4), to: Coord(4, 4))
        XCTAssertEqual(g.tutorialStep, .handOverPlank)
    }

    func testAMergeBeforeTheFirstTapIsPassedOverLater() {
        var rng = SeededRNG(seed: 1)
        var g = GameState.newGame()
        g.move(from: Coord(2, 4), to: Coord(4, 4))
        XCTAssertEqual(g.tutorialStep, .tapToolShed)
        g.tap(GameState.toolShedStart, now: t0, rng: &rng)
        XCTAssertEqual(g.tutorialStep, .handOverPlank)
    }

    func testTheLastStepsFollowTheTown() {
        var g = GameState.newGame()
        g.story = StoryState(hasTappedToolShed: true, hasMerged: true)
        g.orders = OrderBook(delivered: [.mavis])
        XCTAssertEqual(g.tutorialStep, .makeTownPiece)
        g.discovered.insert(Item(chain: .roofing, tier: 6))
        XCTAssertEqual(g.tutorialStep, .sendToTown, "any top piece will do")
        g.storage = [wall]
        XCTAssertEqual(g.tutorialStep, .placeBlueprint)
        guard case .placed(let id) = g.placeBlueprint(.cottage, at: Coord(1, 6)) else { return XCTFail("no room") }
        XCTAssertEqual(g.tutorialStep, .fillBlueprint)
        _ = g.removeBlueprint(id)
        XCTAssertEqual(g.tutorialStep, .placeBlueprint, "a blueprint taken away has to go down again")
    }

    func testAFinishedCottageEndsTheTutorialWhateverWasSkipped() {
        XCTAssertNil(game([.cottage]).tutorialStep)
    }

    // MARK: Saves

    /// `g` as a version 6 save: no story and no orders.
    private func version6(_ g: GameState) throws -> GameState {
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(g)) as? [String: Any])
        object["version"] = 6
        object["story"] = nil
        object["orders"] = nil
        return try JSONDecoder().decode(GameState.self, from: JSONSerialization.data(withJSONObject: object))
    }

    func testTheStoryAndOrdersRoundTrip() throws {
        var g = game([.cottage])
        g.story = StoryState(seen: [.arrival, .bell], hasTappedToolShed: true, hasMerged: true)
        g.orders = OrderBook(
            open: [Order(id: 4, villager: .ada, item: Item(chain: .bakery, tier: 1), coins: 1, kind: .story)],
            nextID: 5,
            delivered: [.mavis, .tansy]
        )
        let back = try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(g))
        XCTAssertEqual(back, g)
        XCTAssertEqual(back.version, 7)
    }

    func testAVersion6TownIsWelcomedBackAndSkipsWhatItPassed() throws {
        var g = try version6(game([.cottage, .cottage], made: [wall]))
        XCTAssertNil(g.tutorialStep)
        XCTAssertEqual(g.orders, OrderBook(), "no story order counts as handed over")
        XCTAssertEqual(playAll(&g), [.welcomeBack])
    }

    func testAVersion6TownStillGetsTheScenesAhead() throws {
        var g = try version6(game([.cottage, .cottage], made: [wall]))
        g.markSeen(.welcomeBack)
        g.town.buildings.append(building(.cottage, id: 3))
        XCTAssertEqual(playAll(&g), [.gardenerArrives])
    }

    func testAFinishedOldTownGetsItsEndingAfterTheWelcomeBack() throws {
        let c = BuildingKind.cottage
        var g = try version6(game([c, c, c, .oven, .parkbed, .parkbed, .warehouse, .townhall], made: [wall, loaf]))
        XCTAssertEqual(playAll(&g), [.welcomeBack, .posterTrue])
    }

    func testAVersion6GameWithNoCottageStartsTheStoryAndPassesDoneSteps() throws {
        var fresh = try version6(GameState.newGame())
        XCTAssertEqual(fresh.tutorialStep, .tapToolShed)
        XCTAssertEqual(playAll(&fresh), [.arrival])

        var merged = GameState.newGame()
        merged.discovered = [Item(chain: .lumber, tier: 1), Item(chain: .lumber, tier: 2)]
        XCTAssertEqual(try version6(merged).story, StoryState(hasMerged: true), "the two starting Twigs merged")

        var further = merged
        further.discovered.insert(Item(chain: .stone, tier: 1))
        XCTAssertEqual(try version6(further).tutorialStep, .handOverPlank)
    }

    func testAStrangeOrderBookIsTidiedNotRefused() throws {
        var object = try XCTUnwrap(
            JSONSerialization.jsonObject(with: JSONEncoder().encode(GameState.newGame())) as? [String: Any]
        )
        func order(_ id: Int, tier: Int, coins: Int = 2) -> [String: Any] {
            ["id": id, "villager": "mavis", "item": ["chain": "lumber", "tier": tier], "coins": coins, "kind": "filler"]
        }
        object["orders"] = [
            "open": [order(3, tier: 6), order(7, tier: 2, coins: -5), order(7, tier: 3), order(8, tier: 4), order(9, tier: 5)],
            "nextID": -4,
            "delivered": ["tansy"],
        ] as [String: Any]
        let g = try JSONDecoder().decode(GameState.self, from: JSONSerialization.data(withJSONObject: object))
        XCTAssertEqual(g.orders.open.map(\.id), [7, 8], "no town piece, no second 7, and two at most")
        XCTAssertEqual(g.orders.open.first?.coins, 0)
        XCTAssertEqual(g.orders.nextID, 9)
        XCTAssertEqual(g.orders.delivered, [.tansy])
    }
}
```

- [ ] **Step 2: See them fail.** `xcodegen generate -q`, then `cd Packages/MergevaleCore && swift test --filter "GameStateTownTests|SaveUpgradeTests|StoryTests"` and app tests `GameModelBuildTests`.

Expected: the build fails; one of the errors is `cannot find type 'StoryScene' in scope`.

- [ ] **Step 3: The code.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-03-scenes-tutorial-steps-and-orders-in.md --code`

**Edit `Packages/MergevaleCore/Sources/MergevaleCore/GameState.swift`:**

```diff
--- a/Packages/MergevaleCore/Sources/MergevaleCore/GameState.swift
+++ b/Packages/MergevaleCore/Sources/MergevaleCore/GameState.swift
@@ -36,8 +36,8 @@ public struct GeneratorLanding: Equatable, Sendable {
 public struct GameState: Hashable, Codable, Sendable {
     /// The save format: 1 was phase 1 (written without this key), 2 was phase 2A (the town), 3 was phase 2B (bakery,
     /// blueprints, shop), 4 was phase 3A (build timers), 5 was phase 3B (town levels and the daily gift). 6 is phase 4A
-    /// (energy).
-    public static let currentVersion = 6
+    /// (energy), 7 is phase 5B (the orders and the story).
+    public static let currentVersion = 7
 
     public private(set) var version: Int
     public var board: Board
@@ -62,6 +62,10 @@ public struct GameState: Hashable, Codable, Sendable {
     /// Energy (phase 4 spec section 4.1). Nil until the town's first cottage is finished; generator taps are free until
     /// then.
     public var energy: Energy?
+    /// The scenes seen and the tutorial's progress (phase 5 spec section 7).
+    public var story: StoryState
+    /// The open orders and the story orders already handed over (phase 5 spec section 5.1).
+    public var orders: OrderBook
 
     public init(
         board: Board = Board(),
@@ -74,7 +78,9 @@ public struct GameState: Hashable, Codable, Sendable {
         shop: ShopLedger = ShopLedger(),
         levelReached: Int = 1,
         lastGiftDay: Int? = nil,
-        energy: Energy? = nil
+        energy: Energy? = nil,
+        story: StoryState = StoryState(),
+        orders: OrderBook = OrderBook()
     ) {
         version = GameState.currentVersion
         self.board = board
@@ -88,11 +94,13 @@ public struct GameState: Hashable, Codable, Sendable {
         self.levelReached = levelReached
         self.lastGiftDay = lastGiftDay
         self.energy = energy
+        self.story = story
+        self.orders = orders
     }
 
     private enum CodingKeys: String, CodingKey {
         case version, board, discovered, town, storage, coins, pendingGenerators, ownedBlueprints, shop, levelReached
-        case lastGiftDay, energy
+        case lastGiftDay, energy, story, orders
     }
 
     /// The most coins a save may hold. More reads as this many, and a negative count as 0: an amount is a number to
@@ -104,7 +112,8 @@ public struct GameState: Hashable, Codable, Sendable {
     /// version 5 has no `levelReached` and reads it as 1, so a town that already has the points hears its level news once,
     /// from the first catch-up. A saved level outside 1 to the top level is held in range. A save before version 6 has no
     /// energy and reads with energy off; the first catch-up turns it on when a cottage is finished. Energy with no
-    /// finished cottage cannot be read. Milestones (the Flour sack, the Flower basket, levels, blueprints) are not handed
+    /// finished cottage cannot be read. A save before version 7 has no story and no orders: it gets a story that
+    /// fits its town (`moveStoryIn`), and its orders are made by the app's first look at the game. Milestones (the Flour sack, the Flower basket, levels, blueprints) are not handed
     /// out here: the app runs `catchUp(now:)` after reading a save and shows what it finds.
     public init(from decoder: Decoder) throws {
         let container = try decoder.container(keyedBy: CodingKeys.self)
@@ -121,6 +130,8 @@ public struct GameState: Hashable, Codable, Sendable {
         levelReached = min(max(savedLevel, 1), TownLevel.topLevel)
         lastGiftDay = try container.decodeIfPresent(Int.self, forKey: .lastGiftDay)
         energy = try container.decodeIfPresent(Energy.self, forKey: .energy)
+        story = try container.decodeIfPresent(StoryState.self, forKey: .story) ?? StoryState()
+        orders = try container.decodeIfPresent(OrderBook.self, forKey: .orders) ?? OrderBook()
         version = GameState.currentVersion
         if energy != nil, finishedCottages == 0 {
             throw DecodingError.dataCorruptedError(
@@ -133,6 +144,9 @@ public struct GameState: Hashable, Codable, Sendable {
             pendingGenerators.append(.roofing)
             landPendingGenerators()
         }
+        if savedVersion < 7 {
+            moveStoryIn()
+        }
     }
 
     public func encode(to encoder: Encoder) throws {
@@ -149,6 +163,8 @@ public struct GameState: Hashable, Codable, Sendable {
         try container.encode(levelReached, forKey: .levelReached)
         try container.encodeIfPresent(lastGiftDay, forKey: .lastGiftDay)
         try container.encodeIfPresent(energy, forKey: .energy)
+        try container.encode(story, forKey: .story)
+        try container.encode(orders, forKey: .orders)
     }
 
     /// Where the starting generators sit: the bottom row, either side of the middle.
@@ -183,6 +199,7 @@ public struct GameState: Hashable, Codable, Sendable {
         if case .item(let first) = moving, case .item(let second) = target, first == second, let up = first.mergedUp {
             board[a] = nil
             board[b] = .item(up)
+            story.hasMerged = true
             let isNew = discovered.insert(up).inserted
             return .merged(into: b, item: up, isNewDiscovery: isNew)
         }
@@ -214,6 +231,7 @@ public struct GameState: Hashable, Codable, Sendable {
             let item = Item(chain: generator.chain, tier: rng.pickWeighted(weights) + 1)
             board[spot] = .item(item)
             discovered.insert(item)
+            if generator.chain == .lumber { story.hasTappedToolShed = true }
             return .spawned(at: spot, item: item)
         case .basket(let basket)?:
             let spot: Coord
```

**Create `Packages/MergevaleCore/Sources/MergevaleCore/Orders.swift`:**

```swift
/// One villager's wish for one board piece (phase 5 spec sections 3 and 5.1).
public struct Order: Hashable, Codable, Sendable, Identifiable {
    /// Which rules made the order.
    public enum Kind: String, Codable, Sendable {
        /// The villager's one fixed order of chapter 1.
        case story
        /// Made from the villager's own chains, once energy is on.
        case filler
    }

    /// Counts up for each order made in this game, so a card keeps its identity while it shows.
    public let id: Int
    public let villager: Villager
    /// The piece wanted, always below the top tier: orders never ask for a town piece.
    public let item: Item
    /// Coins paid when it is handed over.
    public let coins: Int
    public let kind: Kind

    public init(id: Int, villager: Villager, item: Item, coins: Int, kind: Kind) {
        self.id = id
        self.villager = villager
        self.item = item
        self.coins = coins
        self.kind = kind
    }
}

/// The open orders and who got their story order (phase 5 spec section 7).
public struct OrderBook: Hashable, Codable, Sendable {
    /// The most orders open at once: two cards beside the Goal card.
    public static let slots = 2
    /// The most coins a saved order may pay, and the highest order number a save may hold. Both are far past anything the
    /// game makes; they only keep a strange file from overflowing a sum.
    static let maxCoins = 1_000
    static let maxID = 1_000_000_000

    /// The cards, left to right.
    public internal(set) var open: [Order]
    /// The number the next order gets.
    public internal(set) var nextID: Int
    /// Villagers whose story order was handed over: their copy of the poster is ticked.
    public internal(set) var delivered: Set<Villager>

    public init(open: [Order] = [], nextID: Int = 1, delivered: Set<Villager> = []) {
        self.open = open
        self.nextID = nextID
        self.delivered = delivered
    }

    private enum CodingKeys: String, CodingKey {
        case open, nextID, delivered
    }

    /// Reads a saved book. Orders are made again whenever they do not fit the game, so a strange one is dropped instead of
    /// making the save unreadable: one that asks for a town piece, one with a number already used, and any past the two
    /// slots. A strange reward or next number is held in range.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        delivered = try container.decode(Set<Villager>.self, forKey: .delivered)
        var kept: [Order] = []
        for order in try container.decode([Order].self, forKey: .open)
        where kept.count < OrderBook.slots && !order.item.isTopTier && (1..<OrderBook.maxID).contains(order.id)
            && !kept.contains(where: { $0.id == order.id }) {
            kept.append(Order(
                id: order.id,
                villager: order.villager,
                item: order.item,
                coins: min(max(order.coins, 0), OrderBook.maxCoins),
                kind: order.kind
            ))
        }
        open = kept
        let saved = min(max(try container.decode(Int.self, forKey: .nextID), 1), OrderBook.maxID)
        nextID = max(saved, (kept.map(\.id).max() ?? 0) + 1)
    }
}
```

**Edit `Packages/MergevaleCore/Sources/MergevaleCore/Story.swift`:**

```diff
--- a/Packages/MergevaleCore/Sources/MergevaleCore/Story.swift
+++ b/Packages/MergevaleCore/Sources/MergevaleCore/Story.swift
@@ -69,3 +69,127 @@ extension GameState {
         }
     }
 }
+
+/// The scenes of chapter 1, in playing order (the table in phase 5 spec section 5.3). Saved by raw value, so a name here
+/// never changes once a tester build has it.
+public enum StoryScene: String, Codable, CaseIterable, Sendable {
+    case welcomeBack
+    case arrival
+    case firstTopPiece
+    case bakerArrives
+    case secondCottageStarted
+    case shopkeeperArrives
+    case firstLoaf
+    case ovenPlaced
+    case gardenerArrives
+    case firstParkBed
+    case warehouseStarted
+    case townHallStarted
+    case onlyTheBell
+    case bell
+    case posterTrue
+}
+
+/// The steps of Tansy's tutorial, in order (phase 5 spec section 5.4).
+public enum TutorialStep: String, CaseIterable, Sendable {
+    case tapToolShed
+    case mergeTwigs
+    case handOverPlank
+    case makeTownPiece
+    case sendToTown
+    case placeBlueprint
+    case fillBlueprint
+}
+
+/// What the save keeps of the story (phase 5 spec section 7): the scenes seen, and the two tutorial steps that cannot be
+/// read from the board or the town afterwards. Every other step is worked out (`GameState.tutorialStep`).
+public struct StoryState: Hashable, Codable, Sendable {
+    /// Scenes that ended or were skipped.
+    public var seen: Set<StoryScene>
+    /// The Tool shed has given a piece.
+    public var hasTappedToolShed: Bool
+    /// Two pieces have merged.
+    public var hasMerged: Bool
+
+    /// A new game's story. The welcome back is only for saves from before phase 5, so it counts as seen.
+    public init(seen: Set<StoryScene> = [.welcomeBack], hasTappedToolShed: Bool = false, hasMerged: Bool = false) {
+        self.seen = seen
+        self.hasTappedToolShed = hasTappedToolShed
+        self.hasMerged = hasMerged
+    }
+}
+
+extension GameState {
+    /// The scene to play now: the first one in playing order that was not seen and whose condition holds (phase 5 spec
+    /// section 5.2). It is read from the game, not from an event, so closing the app never loses a scene.
+    public var dueScene: StoryScene? {
+        StoryScene.allCases.first { !story.seen.contains($0) && conditionHolds(for: $0) }
+    }
+
+    /// The table's "Due when" column (phase 5 spec section 5.3), without whether the scene was seen.
+    public func conditionHolds(for scene: StoryScene) -> Bool {
+        switch scene {
+        case .welcomeBack: return finishedCottages >= 1
+        case .arrival: return true
+        case .firstTopPiece: return firstTopPiece != nil
+        case .bakerArrives: return finishedCottages >= 1
+        case .secondCottageStarted: return finishedCottages == 1 && isUnderWay(.cottage)
+        case .shopkeeperArrives: return finishedCottages >= 2
+        case .firstLoaf: return discovered.contains(Item(chain: .bakery, tier: 4))
+        case .ovenPlaced: return isTrue(.bread)
+        case .gardenerArrives: return isTrue(.gardener)
+        case .firstParkBed: return isTrue(.park)
+        case .warehouseStarted: return isUnderWay(.warehouse)
+        case .townHallStarted: return isUnderWay(.townhall)
+        case .onlyTheBell:
+            return isTopLevel && !isTrue(.townHall) && PosterLine.allCases.filter { $0.rawValue <= 6 }.allSatisfy(isTrue)
+        case .bell: return isTrue(.bell)
+        case .posterTrue: return isTopLevel && posterIsTrue
+        }
+    }
+
+    /// The scene ended or was skipped; it never plays again.
+    public mutating func markSeen(_ scene: StoryScene) {
+        story.seen.insert(scene)
+    }
+
+    /// The tutorial's current step: the first one not done (phase 5 spec section 5.4). Nil once a cottage is finished, which
+    /// ends the tutorial whatever was passed over.
+    public var tutorialStep: TutorialStep? {
+        finishedCottages >= 1 ? nil : TutorialStep.allCases.first { !isDone($0) }
+    }
+
+    private func isDone(_ step: TutorialStep) -> Bool {
+        switch step {
+        case .tapToolShed: return story.hasTappedToolShed
+        case .mergeTwigs: return story.hasMerged
+        case .handOverPlank: return orders.delivered.contains(.mavis)
+        case .makeTownPiece: return firstTopPiece != nil
+        case .sendToTown: return !storage.isEmpty || town.buildings.contains { !$0.parts.isEmpty }
+        case .placeBlueprint: return town.buildings.contains { $0.kind == .cottage }
+        // The finished cottage ends the tutorial itself.
+        case .fillBlueprint: return false
+        }
+    }
+
+    /// True when a building of `kind` has all its parts and is not finished.
+    private func isUnderWay(_ kind: BuildingKind) -> Bool {
+        town.buildings.contains { $0.kind == kind && !$0.isFinished && $0.hasAllParts }
+    }
+
+    private var isTopLevel: Bool { townLevel.level >= TownLevel.topLevel }
+
+    /// Starts the story in a save from before version 7 (phase 5 spec section 7). With a finished cottage, the scenes whose
+    /// condition already holds count as seen, except the welcome back and the ending, and the tutorial is over. Without
+    /// one, the story starts from the beginning and passes over the two saved tutorial steps the board shows were done.
+    mutating func moveStoryIn() {
+        story = StoryState()
+        // A new game has only a Twig. A second tier means a merge, or a lucky first drop, which teaches the same.
+        story.hasMerged = discovered.contains { $0.tier >= 2 }
+        let startingPieces: Set<Item> = [Item(chain: .lumber, tier: 1), Item(chain: .lumber, tier: 2)]
+        story.hasTappedToolShed = !discovered.isSubset(of: startingPieces)
+        guard finishedCottages >= 1 else { return }
+        let keptForLater: Set<StoryScene> = [.welcomeBack, .posterTrue]
+        story.seen = Set(StoryScene.allCases.filter { !keptForLater.contains($0) && conditionHolds(for: $0) })
+    }
+}
```

- [ ] **Step 4: The same tests pass.** Run Step 2's commands again.

Expected tests in each class, 0 failures: GameStateTownTests 26, SaveUpgradeTests 24, StoryTests 16, GameModelBuildTests 39.

- [ ] **Step 5: Everything passes.** All core tests and all app tests (they can run at the same time).

Expected: core 317, app 469, 0 failures.

- [ ] **Step 6: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git status --short
git add AppTests/GameModelBuildTests.swift \
  Packages/MergevaleCore/Sources/MergevaleCore/GameState.swift \
  Packages/MergevaleCore/Sources/MergevaleCore/Orders.swift \
  Packages/MergevaleCore/Sources/MergevaleCore/Story.swift \
  Packages/MergevaleCore/Tests/MergevaleCoreTests/GameStateTownTests.swift \
  Packages/MergevaleCore/Tests/MergevaleCoreTests/SaveUpgradeTests.swift \
  Packages/MergevaleCore/Tests/MergevaleCoreTests/StoryTests.swift
git commit -m "Save version 7: scenes seen, tutorial steps and orders"
git status --short
```

Expected: only the files of this task, then nothing. Add your harness's attribution lines to the commit.

### Task 4: Making and delivering orders

**Files:**
- Create (tests): `Packages/MergevaleCore/Tests/MergevaleCoreTests/OrderTests.swift`
- Modify: `Packages/MergevaleCore/Sources/MergevaleCore/Economy.swift`, `Packages/MergevaleCore/Sources/MergevaleCore/Orders.swift`

The rules of spec 3 and 5.1: at most two cards; open story orders first; filler orders only once energy is on, from a villager in town, for a chain whose generator is on the board, tier 2 up to 3, 4 or 5 by town level, with no two cards for the same piece or villager. The reward doubles with each tier (1, 2, 4, 8, 16). `refreshOrders` changes nothing and draws no random number when nothing has to change, so it can run after every action.

- [ ] **Step 1: The tests first.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-04-making-and-delivering-orders.md --tests`

**Create `Packages/MergevaleCore/Tests/MergevaleCoreTests/OrderTests.swift`:**

```swift
import Foundation
import MergevaleCore
import XCTest

/// Making, matching and handing over orders (phase 5 spec sections 3, 3.1 and 5.1).
final class OrderTests: XCTestCase {
    private let t0 = Date(timeIntervalSinceReferenceDate: 800_000_000)
    private let plank = Item(chain: .lumber, tier: 2)

    /// A game with this many finished cottages and its milestones handed out (energy, generators).
    private func game(cottages: Int, parkBeds: Int = 0, delivered: Set<Villager> = [], topPiece: Bool = true) -> GameState {
        var g = GameState.newGame()
        let kinds = Array(repeating: BuildingKind.cottage, count: cottages)
            + Array(repeating: BuildingKind.parkbed, count: parkBeds)
        for (i, kind) in kinds.enumerated() {
            var b = Building(id: i + 1, kind: kind, origin: Coord(0, 0))
            b.isFinished = true
            g.town.buildings.append(b)
        }
        g.town.nextBuildingID = kinds.count + 1
        if topPiece { g.discovered.insert(Item(chain: .lumber, tier: 6)) }
        g.orders = OrderBook(delivered: delivered)
        g.catchUp(now: t0)
        return g
    }

    private func refreshed(_ g: GameState, seed: UInt64 = 1) -> GameState {
        var copy = g
        var rng = SeededRNG(seed: seed)
        copy.refreshOrders(rng: &rng)
        return copy
    }

    private func cards(_ g: GameState) -> [String] {
        g.orders.open.map { "\($0.villager.firstName) \($0.item.name) \($0.coins) \($0.kind.rawValue)" }
    }

    // MARK: Story orders

    func testNoOrderBeforeTheFirstMergeThenMavisThenTansy() {
        var g = refreshed(GameState.newGame())
        XCTAssertEqual(cards(g), [])
        g.move(from: Coord(2, 4), to: Coord(4, 4))
        g = refreshed(g)
        XCTAssertEqual(cards(g), ["Mavis Plank 2 story"])
        XCTAssertEqual(g.deliver(g.orders.open[0].id), .delivered(
            Order(id: 1, villager: .mavis, item: plank, coins: 2, kind: .story), from: Coord(4, 4)
        ))
        XCTAssertEqual(g.coins, 2)
        XCTAssertNil(g.board[Coord(4, 4)])
        XCTAssertEqual(cards(g), [], "the next card comes with the next refresh")
        g = refreshed(g)
        XCTAssertEqual(cards(g), ["Tansy Twig 1 story"])
        XCTAssertEqual(g.orders.open[0].id, 2, "numbers are never used twice")
    }

    func testAnOldTownGetsItsStoryOrdersInTheVillagersOrder() {
        var g = refreshed(game(cottages: 3))
        XCTAssertEqual(cards(g), ["Mavis Plank 2 story", "Otto Pebble 1 story"])
        g.orders = OrderBook(delivered: [.mavis, .otto])
        XCTAssertEqual(cards(refreshed(g)), ["Tansy Twig 1 story", "Ada Wheat 1 story"])
        g.orders = OrderBook(delivered: [.mavis, .otto, .tansy, .ada])
        XCTAssertEqual(cards(refreshed(g)), ["Len Board stack 4 story", "Bryn Bud 1 story"])
    }

    func testAdaWaitsForTheFlourSackToLand() {
        var g = game(cottages: 1, delivered: [.mavis, .tansy, .otto])
        for c in Board.allCoords where g.board[c] == .generator(Generator(chain: .bakery)) { g.board[c] = nil }
        g.pendingGenerators = [.bakery]
        XCTAssertFalse(cards(refreshed(g)).contains("Ada Wheat 1 story"))
        g.landPendingGenerators()
        XCTAssertEqual(cards(refreshed(g)).first, "Ada Wheat 1 story")
    }

    func testAStoryOrderTakesTheFirstCardAndKeepsItsNumber() {
        let everyoneElse = Set(Villager.allCases).subtracting([.len])
        var g = refreshed(game(cottages: 1, delivered: everyoneElse))
        let fillers = g.orders.open
        XCTAssertEqual(fillers.map(\.kind), [.filler, .filler])
        var second = Building(id: 2, kind: .cottage, origin: Coord(2, 0))
        second.isFinished = true
        g.town.buildings.append(second)
        g = refreshed(g)
        XCTAssertEqual(g.orders.open.first?.villager, .len)
        XCTAssertEqual(g.orders.open.first?.kind, .story)
        let len = g.orders.open[0].id
        XCTAssertEqual(refreshed(g).orders.open.first?.id, len)
    }

    // MARK: Filler orders

    func testNoFillerOrderBeforeEnergy() {
        var g = GameState.newGame()
        g.orders = OrderBook(delivered: Set(Villager.allCases))
        XCTAssertEqual(refreshed(g).orders.open, [])
    }

    func testFillersKeepEveryRuleAtEachLevel() {
        for (cottages, beds, topTier) in [(1, 0, 3), (3, 0, 4), (3, 2, 5)] {
            let start = game(cottages: cottages, parkBeds: beds, delivered: Set(Villager.allCases))
            var tiers: Set<Int> = []
            var askers: Set<Villager> = []
            for seed in 1...200 {
                let g = refreshed(start, seed: UInt64(seed))
                let open = g.orders.open
                XCTAssertEqual(open.count, 2)
                XCTAssertNotEqual(open[0].villager, open[1].villager)
                XCTAssertNotEqual(open[0].item, open[1].item)
                for order in open {
                    XCTAssertEqual(order.kind, .filler)
                    XCTAssertTrue(g.isInTown(order.villager), "\(order.villager) is not in town")
                    XCTAssertTrue(order.villager.orderChains.contains(order.item.chain))
                    XCTAssertEqual(order.coins, 1 << (order.item.tier - 1))
                    tiers.insert(order.item.tier)
                    askers.insert(order.villager)
                }
            }
            XCTAssertEqual(tiers, Set(2...topTier), "\(cottages) cottages, \(beds) Park beds")
            XCTAssertEqual(askers, Set(Villager.allCases.filter(start.isInTown)), "everyone in town asks sometimes")
        }
    }

    func testARefreshWithNothingToChangeChangesNothing() {
        let g = refreshed(game(cottages: 3, delivered: Set(Villager.allCases)))
        var rng = SeededRNG(seed: 9)
        let before = rng.next()
        rng = SeededRNG(seed: 9)
        var again = g
        again.refreshOrders(rng: &rng)
        XCTAssertEqual(again, g)
        XCTAssertEqual(rng.next(), before, "no random number was drawn")
    }

    func testAFillerWithoutItsGeneratorIsSwapped() {
        var g = game(cottages: 1, delivered: Set(Villager.allCases))
        let loafless = Order(id: 1, villager: .ada, item: Item(chain: .bakery, tier: 2), coins: 2, kind: .filler)
        g.orders = OrderBook(open: [loafless], nextID: 2, delivered: Set(Villager.allCases))
        XCTAssertEqual(refreshed(g).orders.open.first, loafless)
        for c in Board.allCoords where g.board[c] == .generator(Generator(chain: .bakery)) { g.board[c] = nil }
        let swapped = refreshed(g).orders.open
        XCTAssertEqual(swapped.count, 2)
        XCTAssertFalse(swapped.contains { $0.item.chain == .bakery })
    }

    // MARK: Handing over

    func testHandingOverTakesTheFirstPieceInReadingOrderAndOnlyFromTheBoard() {
        var g = refreshed(game(cottages: 1))
        let mavis = g.orders.open[0]
        XCTAssertEqual(g.deliver(mavis.id), .pieceMissing)
        XCTAssertEqual(g.deliver(99), .noSuchOrder)
        g.board[Coord(5, 3)] = .item(plank)
        g.board[Coord(1, 5)] = .item(plank)
        XCTAssertEqual(g.deliver(mavis.id), .delivered(mavis, from: Coord(5, 3)), "the higher row goes first")
        XCTAssertEqual(g.board[Coord(1, 5)], .item(plank))
        XCTAssertTrue(g.orders.delivered.contains(.mavis))
        XCTAssertEqual(g.deliver(mavis.id), .noSuchOrder)
    }

    func testAFillerLeavesNoTickOnThePoster() {
        var g = refreshed(game(cottages: 1, delivered: [.mavis, .tansy, .otto, .ada]))
        let order = g.orders.open[0]
        XCTAssertEqual(order.kind, .filler)
        let before = g.orders.delivered
        g.board[Coord(0, 0)] = .item(order.item)
        XCTAssertEqual(g.deliver(order.id), .delivered(order, from: Coord(0, 0)))
        XCTAssertEqual(g.orders.delivered, before)
    }

    func testRewardsStayUnderTheShop() {
        XCTAssertEqual((1...5).map(Economy.orderReward), [1, 2, 4, 8, 16])
        for item in Shop.pieces {
            XCTAssertLessThan(Economy.orderReward(tier: item.tier), Shop.price(of: item, afterBuys: 0) ?? 0, item.name)
        }
    }
}
```

- [ ] **Step 2: See them fail.** `cd Packages/MergevaleCore && swift test --filter "OrderTests"`.

Expected: the build fails; one of the errors is `value of type 'GameState' has no member 'refreshOrders'`.

- [ ] **Step 3: The code.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-04-making-and-delivering-orders.md --code`

**Edit `Packages/MergevaleCore/Sources/MergevaleCore/Economy.swift`:**

```diff
--- a/Packages/MergevaleCore/Sources/MergevaleCore/Economy.swift
+++ b/Packages/MergevaleCore/Sources/MergevaleCore/Economy.swift
@@ -48,4 +48,10 @@ public enum Economy {
     public static let townHallBlueprintPrice = 300
     /// Coins in the Town Hall's daily gift. The gift also drops one bread basket.
     public static let giftCoins = 25
+
+    /// Coins for handing over a piece of `tier`: 1, 2, 4, 8 and 16 for tiers 1 to 5 (phase 5 spec section 3.1). Every order
+    /// so pays about the same for each generator tap, and well under the Shop's price for the same piece.
+    public static func orderReward(tier: Int) -> Int {
+        1 << (tier - 1)
+    }
 }
```

**Edit `Packages/MergevaleCore/Sources/MergevaleCore/Orders.swift`:**

```diff
--- a/Packages/MergevaleCore/Sources/MergevaleCore/Orders.swift
+++ b/Packages/MergevaleCore/Sources/MergevaleCore/Orders.swift
@@ -75,3 +75,96 @@ public struct OrderBook: Hashable, Codable, Sendable {
         nextID = max(saved, (kept.map(\.id).max() ?? 0) + 1)
     }
 }
+
+/// What handing over an order's piece did.
+public enum DeliverResult: Equatable, Sendable {
+    /// No open order has that number. Nothing changed.
+    case noSuchOrder
+    /// The wanted piece is not on the board. Nothing changed.
+    case pieceMissing
+    /// The piece left the board from `from` and its coins went to the total.
+    case delivered(Order, from: Coord)
+}
+
+extension GameState {
+    /// The highest tier a filler order may ask for: 3 at town level 1, 4 at level 2, 5 at level 3 (phase 5 spec section 3).
+    public var topOrderTier: Int {
+        min(townLevel.level, TownLevel.topLevel) + 2
+    }
+
+    /// Brings the cards up to date (phase 5 spec section 5.1): open story orders first, in the villagers' order, then the
+    /// filler orders already showing that still fit, then new ones made with `rng`. Filler orders need energy to be on.
+    /// Safe to call after every action; with nothing to change it changes nothing and draws no random number.
+    public mutating func refreshOrders(rng: inout SeededRNG) {
+        var cards: [Order] = []
+        for villager in openStoryOrders.prefix(OrderBook.slots) {
+            let shown = orders.open.first { $0.kind == .story && $0.villager == villager }
+            cards.append(shown ?? makeOrder(for: villager, item: villager.storyItem, kind: .story))
+        }
+        if energy != nil {
+            for old in orders.open where old.kind == .filler && cards.count < OrderBook.slots {
+                if canAsk(old.villager, for: old.item), fits(old.villager, old.item, beside: cards) { cards.append(old) }
+            }
+            while cards.count < OrderBook.slots, let new = makeFiller(beside: cards, rng: &rng) { cards.append(new) }
+        }
+        orders.open = cards
+    }
+
+    /// Hands over the piece order `id` wants: the first matching one on the board in reading order. Pieces in the town's
+    /// storage do not count. The order's card leaves; `refreshOrders` brings the next one.
+    public mutating func deliver(_ id: Int) -> DeliverResult {
+        guard let i = orders.open.firstIndex(where: { $0.id == id }) else { return .noSuchOrder }
+        let order = orders.open[i]
+        guard let spot = board.firstCell(of: order.item) else { return .pieceMissing }
+        board[spot] = nil
+        coins += order.coins
+        orders.open.remove(at: i)
+        if order.kind == .story { orders.delivered.insert(order.villager) }
+        return .delivered(order, from: spot)
+    }
+
+    /// Villagers whose story order is open, in the order the cards show them.
+    private var openStoryOrders: [Villager] {
+        Villager.allCases.filter { !orders.delivered.contains($0) && storyOrderOpens($0) }
+    }
+
+    /// When each story order opens (the table in spec section 5.3). Ada's and Bryn's wait for their generator to land.
+    private func storyOrderOpens(_ villager: Villager) -> Bool {
+        switch villager {
+        case .mavis: return story.hasMerged || finishedCottages >= 1
+        case .tansy: return orders.delivered.contains(.mavis)
+        case .otto, .ada, .len, .bryn:
+            return isInTown(villager) && board.hasGenerator(villager.storyItem.chain)
+        }
+    }
+
+    /// True when `villager` may have a filler order for `item`: in town, from an own chain whose generator is on the board.
+    private func canAsk(_ villager: Villager, for item: Item) -> Bool {
+        isInTown(villager) && villager.orderChains.contains(item.chain) && board.hasGenerator(item.chain)
+    }
+
+    /// No two cards ask for the same piece, and no two come from the same villager.
+    private func fits(_ villager: Villager, _ item: Item, beside cards: [Order]) -> Bool {
+        !cards.contains { $0.villager == villager || $0.item == item }
+    }
+
+    /// A new filler order: a villager picked evenly among those who can ask for something, then a piece picked evenly among
+    /// theirs. Nil when nobody can ask.
+    private mutating func makeFiller(beside cards: [Order], rng: inout SeededRNG) -> Order? {
+        let wishes = Villager.allCases.map { villager in
+            villager.orderChains
+                .flatMap { chain in (2...topOrderTier).map { Item(chain: chain, tier: $0) } }
+                .filter { canAsk(villager, for: $0) && fits(villager, $0, beside: cards) }
+        }
+        let able = Villager.allCases.indices.filter { !wishes[$0].isEmpty }
+        guard let who = rng.pick(able), let item = rng.pick(wishes[who]) else { return nil }
+        return makeOrder(for: Villager.allCases[who], item: item, kind: .filler)
+    }
+
+    private mutating func makeOrder(for villager: Villager, item: Item, kind: Order.Kind) -> Order {
+        let id = orders.nextID
+        // Past a billion orders the count stands still, as a saved one would.
+        orders.nextID = min(id + 1, OrderBook.maxID)
+        return Order(id: id, villager: villager, item: item, coins: Economy.orderReward(tier: item.tier), kind: kind)
+    }
+}
```

- [ ] **Step 4: The same tests pass.** Run Step 2's commands again.

Expected tests in each class, 0 failures: OrderTests 11.

- [ ] **Step 5: Everything passes.** All core tests and all app tests (they can run at the same time).

Expected: core 328, app 469, 0 failures.

- [ ] **Step 6: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git status --short
git add Packages/MergevaleCore/Sources/MergevaleCore/Economy.swift \
  Packages/MergevaleCore/Sources/MergevaleCore/Orders.swift \
  Packages/MergevaleCore/Tests/MergevaleCoreTests/OrderTests.swift
git commit -m "Orders: who asks for what, what it pays, handing over"
git status --short
```

Expected: only the files of this task, then nothing. Add your harness's attribution lines to the commit.

### Task 5: Chapter 1's words: check the new lines, then the text file and its loader

**Files:**
- Create: `App/Model/StoryText.swift`, `App/Resources/Story/chapter-1.json`, `docs/story/chapter-1-new-lines-check.md`
- Create (tests): `AppTests/StoryTextTests.swift`

Everything the villagers say, in one JSON file, and the type that reads it. Approved lines are word for word from `docs/story/chapter-1-cast-poster.md`. The rest is the "text still to write" of spec 5.3 (the closing scene, the welcome back, the tutorial, three filler lines for each villager). The spec asks for the same web and store check for these as for the approved lines, before they go in, so the check is Step 1 and the file is committed after it.

- [ ] **Step 1: Check the new lines on the web and in the stores.** Start two Haiku agents (`model: "haiku"`), one for lines 1 to 20 and one for lines 21 to 39 of this list, with this brief:

> Check lines written for a small iPhone game against what already exists. For each line: search the web for the exact line in quotes, and once for its most telling part with the words game, film or book. Skip the speakers' names; they were checked before. Use at most two searches a line, standard mode. Report only hits where the same sentence, or nearly the same one, is a known line from a game, film, book, song or ad, with the page's address and whether you opened the page or only saw the search snippet. Say how many lines you searched and which you skipped. An everyday phrase that many people say is not a hit. Never call a line original. Put nothing about the user, the project or the game's name in a search.

1. Tansy, welcomeBack: "There you are. The town kept your place."
2. Tansy, welcomeBack: "I put a poster up while you were out. Eight lines, and you've made some of them true already."
3. Tansy, welcomeBack: "Everyone has a copy now. They'll each want a word."
4. Caption, bell: "The bell rings."
5. Otto, posterTrue: "Then that's the last line. I've put my pencil away."
6. Tansy, posterTrue: "All eight. Nobody has ever read one back to me before."
7. Mavis, posterTrue: "One more reply. It came folded around another of yours."
8. Otto, posterTrue: "Someone has been at it with a pencil."
9. Tansy, posterTrue: "Ah. I may have printed a second valley."
10. Caption, the circled line on the second poster: "A footbridge at the crossing"
11. Mavis, order: "The inn down the road is one short."
12. Mavis, order: "I'll tie it on behind the mailbag."
13. Mavis, order: "Two replies asked after it."
14. Tansy, order: "The print cart squeaks on the left side."
15. Tansy, order: "I'm making a rack for the wet proofs."
16. Tansy, order: "I measured it twice this time."
17. Otto, order: "I've kept a line open for it."
18. Otto, order: "I'd like to check it against the last."
19. Otto, order: "No hurry. I've written down Tuesday."
20. Ada, order: "The next batch won't wait for me."
21. Ada, order: "Somebody finished the last one."
22. Ada, order: "I'll know by the smell if it's right."
23. Len, order: "A carter asked for it by name."
24. Len, order: "There's a gap on the second shelf."
25. Len, order: "I'll weigh it and pay you fair."
26. Bryn, order: "There's a bare patch by the path."
27. Bryn, order: "People slow down where something's growing."
28. Bryn, order: "The bees have been past twice."
29. Tansy, tutorial: "Tap the Tool shed. That's where our wood comes from."
30. Tansy, tutorial: "Drag a Twig onto its twin. Two alike make one better."
31. Tansy, tutorial: "Mavis is after a Plank. Hand it over and she'll pay you."
32. Tansy, tutorial: "Mavis is after a Plank. Tap the Tool shed and merge two Twigs."
33. Tansy, tutorial: "Keep putting twins together. The sixth size is a town piece."
34. Tansy, tutorial: "That one's for the town. Tap it, then Send to town."
35. Tansy, tutorial: "Open the Town tab and tap Build. The cottage goes first."
36. Tansy, tutorial: "Tap Build. The cottage goes first."
37. Tansy, tutorial: "That one goes in the cottage. Open the Town tab."
38. Tansy, tutorial: "Tap a piece below, then the cottage plan."
39. Tansy, tutorial: "A cottage takes four pieces. Make the next one."

Also run three store checks yourself or through one of the agents, for the lines a player could quote: "A footbridge at the crossing", "I may have printed a second valley" and "The town kept your place" in the App Store search API (`https://itunes.apple.com/search?entity=software&country=us&term=...`) and Steam's store search.

Write the result to `docs/story/chapter-1-new-lines-check.md`: the date, what was searched and how, each hit, what was done about it, and the sentence "No match found means only that: in the places listed." Keep it under 40 lines.

If a line is a known line from somewhere else, replace it with a new one in the same voice, of the same length or shorter, search that one too, and change it in the JSON block of Step 4 before that step puts the file in. Lines named in a test: the tests quote only approved lines, "Tap Build. The cottage goes first.", and later (Task 14) "Drag a Twig onto its twin. Two alike make one better.", "Open the Town tab and tap Build. The cottage goes first." and "A cottage takes four pieces. Make the next one."; change those tests with the line.

- [ ] **Step 2: The tests first.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-05-chapter-1-s-words-check-the.md --tests`

**Create `AppTests/StoryTextTests.swift`:**

```swift
import MergevaleCore
import XCTest
@testable import Mergevale

/// Chapter 1's text file has every line the story asks for, within the spec's limits (phase 5 spec sections 5.1 to 5.4).
final class StoryTextTests: XCTestCase {
    private let text = StoryText.chapter1

    private var everyLine: [String] {
        text.scenes.values.flatMap { $0.beats.map(\.text) }
            + text.orders.values.flatMap { [$0.story] + $0.fillers }
            + text.tutorial.values.flatMap { [$0.goal, $0.line, $0.lineInTown, $0.lineWhileMissing].compactMap { $0 } }
            + [text.secondPosterLine]
    }

    func testEverySceneHasItsLines() throws {
        XCTAssertEqual(Set(text.scenes.keys), Set(StoryScene.allCases.map(\.rawValue)))
        for scene in StoryScene.allCases {
            let written = try XCTUnwrap(text.scenes[scene.rawValue])
            let spoken = written.beats.filter { $0.who != nil }
            XCTAssertTrue((1...(scene == .posterTrue ? 8 : 3)).contains(spoken.count), "\(scene) has \(spoken.count) lines")
            for beat in spoken {
                XCTAssertTrue(written.cast.contains(try XCTUnwrap(beat.who)), "\(scene): a speaker is not on stage")
                XCTAssertNotNil(beat.face, "\(scene): \(beat.text)")
            }
        }
    }

    func testOnlyTheBellSceneRings() {
        let ringing = text.scenes.filter { $0.value.beats.contains { $0.bell == true } }.keys
        XCTAssertEqual(Array(ringing), ["bell"])
        XCTAssertEqual(text.scenes["bell"]?.beats.first { $0.bell == true }?.text, "The bell rings.")
        XCTAssertNil(text.scenes["bell"]?.beats.first { $0.bell == true }?.who, "a caption, so it works with the sound off")
    }

    func testEveryVillagerHasAStoryLineAndThreeFillers() throws {
        XCTAssertEqual(Set(text.orders.keys), Set(Villager.allCases.map(\.rawValue)))
        for villager in Villager.allCases {
            let lines = try XCTUnwrap(text.orders[villager.rawValue])
            XCTAssertEqual(lines.fillers.count, 3)
            for line in [lines.story] + lines.fillers {
                XCTAssertTrue(line.hasPrefix("One {piece}, please. "), line)
            }
        }
    }

    func testEveryTutorialStepHasItsWords() {
        XCTAssertEqual(Set(text.tutorial.keys), Set(TutorialStep.allCases.map(\.rawValue)))
        XCTAssertEqual(text.goal(for: .handOverPlank), "Hand Mavis her Plank")
        XCTAssertNotEqual(
            text.line(for: .handOverPlank, pieceMissing: true), text.line(for: .handOverPlank, pieceMissing: false)
        )
        XCTAssertEqual(
            text.line(for: .mergeTwigs, pieceMissing: true), text.line(for: .mergeTwigs, pieceMissing: false)
        )
        XCTAssertNil(text.goal(for: .fillBlueprint), "the Goal card names the next part itself")
        XCTAssertNil(text.lineInTown(for: .mergeTwigs, pieceMissing: false), "done on the board")
        XCTAssertEqual(text.lineInTown(for: .placeBlueprint, pieceMissing: false), "Tap Build. The cottage goes first.")
        XCTAssertEqual(
            text.lineInTown(for: .fillBlueprint, pieceMissing: true), text.line(for: .fillBlueprint, pieceMissing: true)
        )
    }

    func testLinesNameThePiece() {
        var g = GameState.newGame()
        g.discovered.insert(Item(chain: .stone, tier: 6))
        XCTAssertEqual(
            text.beats(for: .firstTopPiece, in: g).first?.text, "That Stone foundation goes straight to the cottage plan."
        )
        let story = Order(id: 1, villager: .mavis, item: Item(chain: .lumber, tier: 2), coins: 2, kind: .story)
        XCTAssertEqual(text.line(for: story), "One Plank, please. The innkeeper's reply shelf has given way again.")
        let lines = (3...5).map { id in
            text.line(for: Order(id: id, villager: .ada, item: Item(chain: .bakery, tier: 3), coins: 4, kind: .filler))
        }
        XCTAssertEqual(Set(lines).count, 3, "filler lines take turns")
        XCTAssertTrue(lines.allSatisfy { $0.hasPrefix("One Dough, please. ") })
    }

    /// No placeholder is left over, no dash longer than a hyphen, and no line names the game (spec section 2.2, item 9).
    func testEveryLineIsClean() {
        for line in everyLine {
            let filled = line.replacingOccurrences(of: "{piece}", with: "")
            XCTAssertFalse(filled.contains("{") || filled.contains("}"), line)
            XCTAssertFalse(line.contains("\u{2013}") || line.contains("\u{2014}"), line)
            XCTAssertFalse(line.localizedCaseInsensitiveContains("mergevale"), line)
            XCTAssertFalse(line.localizedCaseInsensitiveContains("printwick"), line)
            XCTAssertLessThanOrEqual(line.count, 100, line)
        }
    }
}
```

- [ ] **Step 3: See them fail.** `xcodegen generate -q`, then app tests `StoryTextTests`.

Expected: the build fails; one of the errors is `cannot find 'StoryText' in scope`.

- [ ] **Step 4: The code.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-05-chapter-1-s-words-check-the.md --code`

**Create `App/Model/StoryText.swift`:**

```swift
import Foundation
import MergevaleCore

/// Every word the villagers say in chapter 1, read from `App/Resources/Story/chapter-1.json`, so a line can change without
/// touching code (phase 5 spec section 8). The core decides when a scene plays; this file only says what is said.
/// `{piece}` in a line stands for a piece's name.
struct StoryText: Decodable, Equatable {
    /// The face a portrait wears while it speaks.
    enum Face: String, Codable, CaseIterable {
        case calm, happy, worried
    }

    /// The picture behind a scene.
    enum Place: String, Codable, CaseIterable {
        case meadow, townHall
    }

    /// Something shown in front of the portraits.
    enum Prop: String, Codable {
        /// Tansy's other poster, folded, with one line circled in pencil: the hook for chapter 2.
        case secondPoster
    }

    /// One tap's worth of a scene: a spoken line, or a caption when nobody speaks.
    struct Beat: Codable, Equatable {
        /// Nil for a caption.
        var who: Villager?
        var face: Face?
        var text: String
        /// True where the Town Hall bell sounds.
        var bell: Bool?
        var prop: Prop?
    }

    struct SceneText: Codable, Equatable {
        let place: Place
        /// The villagers on stage, in the order they stand.
        let cast: [Villager]
        let beats: [Beat]
    }

    struct OrderText: Codable, Equatable {
        let story: String
        let fillers: [String]
    }

    struct TutorialText: Codable, Equatable {
        /// The step in a few words, for the Goal card. Nil where the card's own next part says it better: which piece the
        /// cottage waits for.
        let goal: String?
        /// What Tansy says above the board.
        let line: String
        /// What she says on the Town tab, for the steps done there.
        let lineInTown: String?
        /// What she says while the piece the step needs is missing.
        let lineWhileMissing: String?
    }

    let scenes: [String: SceneText]
    /// The circled line on the second poster.
    let secondPosterLine: String
    let orders: [String: OrderText]
    let tutorial: [String: TutorialText]

    /// Chapter 1 from the app's bundle. `StoryTextTests` checks that it reads and has every line, so a build that passed its
    /// tests always has it.
    static let chapter1: StoryText = {
        guard let url = Bundle.main.url(forResource: "chapter-1", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let text = try? JSONDecoder().decode(StoryText.self, from: data) else {
            fatalError("chapter-1.json is missing or cannot be read")
        }
        return text
    }()

    /// The beats of `scene`, with the piece just made named in them.
    func beats(for scene: StoryScene, in state: GameState) -> [Beat] {
        let piece = state.firstTopPiece?.name ?? "piece"
        return (scenes[scene.rawValue]?.beats ?? []).map { beat in
            var named = beat
            named.text = beat.text.replacingOccurrences(of: "{piece}", with: piece)
            return named
        }
    }

    /// What the villager says with `order`. Filler lines take turns by the order's number, so one order always says the same.
    func line(for order: Order) -> String {
        guard let text = orders[order.villager.rawValue] else { return "One \(order.item.name), please." }
        let line = order.kind == .story || text.fillers.isEmpty ? text.story : text.fillers[order.id % text.fillers.count]
        return line.replacingOccurrences(of: "{piece}", with: order.item.name)
    }

    /// The tutorial step in a few words, for the Goal card. Nil where the card's own next part says it.
    func goal(for step: TutorialStep) -> String? {
        tutorial[step.rawValue]?.goal
    }

    /// What Tansy says above the board for `step`. `pieceMissing` is true while the piece the step needs is not there:
    /// Mavis's Plank, or a piece the cottage takes.
    func line(for step: TutorialStep, pieceMissing: Bool) -> String {
        guard let text = tutorial[step.rawValue] else { return "" }
        return pieceMissing ? text.lineWhileMissing ?? text.line : text.line
    }

    /// What she says on the Town tab, nil for a step that is done on the board.
    func lineInTown(for step: TutorialStep, pieceMissing: Bool) -> String? {
        guard let text = tutorial[step.rawValue], let line = text.lineInTown else { return nil }
        return pieceMissing ? text.lineWhileMissing ?? line : line
    }
}
```

**Create `App/Resources/Story/chapter-1.json`:**

```json
{
  "scenes": {
    "welcomeBack": {
      "place": "meadow",
      "cast": ["tansy"],
      "beats": [
        { "who": "tansy", "face": "happy", "text": "There you are. The town kept your place." },
        { "who": "tansy", "face": "calm", "text": "I put a poster up while you were out. Eight lines, and you've made some of them true already." },
        { "who": "tansy", "face": "happy", "text": "Everyone has a copy now. They'll each want a word." }
      ]
    },
    "arrival": {
      "place": "meadow",
      "cast": ["tansy", "mavis"],
      "beats": [
        { "who": "tansy", "face": "happy", "text": "I printed the town. You build it." },
        { "who": "mavis", "face": "calm", "text": "Oh, good. You're here. The baker's asked which turning." },
        { "who": "tansy", "face": "worried", "text": "This one. I'm quite sure now." }
      ]
    },
    "firstTopPiece": {
      "place": "meadow",
      "cast": ["tansy", "otto"],
      "beats": [
        { "who": "tansy", "face": "happy", "text": "That {piece} goes straight to the cottage plan." },
        { "who": "otto", "face": "calm", "text": "I came for the bell." }
      ]
    },
    "bakerArrives": {
      "place": "meadow",
      "cast": ["ada", "tansy"],
      "beats": [
        { "who": "ada", "face": "happy", "text": "A door and a place for the flour. That'll do." },
        { "who": "ada", "face": "calm", "text": "The finest bread in three valleys. I see you've left me room to improve." },
        { "who": "tansy", "face": "worried", "text": "The poster says a bakery. The poster is never wrong. Mostly." }
      ]
    },
    "secondCottageStarted": {
      "place": "meadow",
      "cast": ["otto", "tansy"],
      "beats": [
        { "who": "otto", "face": "calm", "text": "One site, one builder." },
        { "who": "tansy", "face": "happy", "text": "We can get pieces ready for the next one." }
      ]
    },
    "shopkeeperArrives": {
      "place": "meadow",
      "cast": ["len", "tansy"],
      "beats": [
        { "who": "len", "face": "calm", "text": "A cottage on the road earns coins. Off the road, folks walk right by." },
        { "who": "len", "face": "happy", "text": "I've brought the small scale. We can grow into the other one." }
      ]
    },
    "firstLoaf": {
      "place": "meadow",
      "cast": ["ada"],
      "beats": [
        { "who": "ada", "face": "happy", "text": "There's the first loaf." },
        { "who": "ada", "face": "calm", "text": "Put the first loaf here. The heel's yours." }
      ]
    },
    "ovenPlaced": {
      "place": "meadow",
      "cast": ["ada"],
      "beats": [
        { "who": "ada", "face": "happy", "text": "That's a good spot for the oven." }
      ]
    },
    "gardenerArrives": {
      "place": "meadow",
      "cast": ["bryn", "tansy"],
      "beats": [
        { "who": "bryn", "face": "happy", "text": "I brought my own basket." },
        { "who": "bryn", "face": "calm", "text": "I walked across the meadow twice. So has everybody else, by the look of it." }
      ]
    },
    "firstParkBed": {
      "place": "meadow",
      "cast": ["bryn"],
      "beats": [
        { "who": "bryn", "face": "calm", "text": "Leave that little gap by the path. I'd like a place to stand when we hear the bell." }
      ]
    },
    "warehouseStarted": {
      "place": "meadow",
      "cast": ["len", "otto"],
      "beats": [
        { "who": "len", "face": "worried", "text": "I've got things coming that need to stay dry." },
        { "who": "otto", "face": "calm", "text": "You'll have a roof in an hour." }
      ]
    },
    "townHallStarted": {
      "place": "meadow",
      "cast": ["otto", "tansy"],
      "beats": [
        { "who": "otto", "face": "calm", "text": "Four hours. I've got the bell on the last line." },
        { "who": "tansy", "face": "worried", "text": "I thought you'd put it first." },
        { "who": "otto", "face": "happy", "text": "I read from the top." }
      ]
    },
    "onlyTheBell": {
      "place": "meadow",
      "cast": ["tansy"],
      "beats": [
        { "who": "tansy", "face": "happy", "text": "Nearly there. Only the bell now." }
      ]
    },
    "bell": {
      "place": "townHall",
      "cast": ["otto", "mavis"],
      "beats": [
        { "who": "otto", "face": "calm", "text": "I've allowed a whole line for the bell." },
        { "text": "The bell rings.", "bell": true },
        { "who": "mavis", "face": "happy", "text": "I heard the bell coming up the road. I've brought your first gift." },
        { "who": "otto", "face": "happy", "text": "You take that site. I can mind this one." }
      ]
    },
    "posterTrue": {
      "place": "townHall",
      "cast": ["otto", "mavis", "tansy"],
      "beats": [
        { "who": "mavis", "face": "calm", "text": "I could hear the bell from the other road." },
        { "who": "otto", "face": "happy", "text": "Then that's the last line. I've put my pencil away." },
        { "who": "tansy", "face": "happy", "text": "All eight. Nobody has ever read one back to me before." },
        { "who": "mavis", "face": "calm", "text": "One more reply. It came folded around another of yours." },
        { "who": "otto", "face": "calm", "text": "Someone has been at it with a pencil.", "prop": "secondPoster" },
        { "who": "tansy", "face": "worried", "text": "Ah. I may have printed a second valley.", "prop": "secondPoster" },
        { "who": "tansy", "face": "happy", "text": "I left a little room at the bottom. I thought people might have things to add." }
      ]
    }
  },
  "secondPosterLine": "A footbridge at the crossing",
  "orders": {
    "mavis": {
      "story": "One {piece}, please. The innkeeper's reply shelf has given way again.",
      "fillers": [
        "One {piece}, please. The inn down the road is one short.",
        "One {piece}, please. I'll tie it on behind the mailbag.",
        "One {piece}, please. Two replies asked after it."
      ]
    },
    "tansy": {
      "story": "One {piece}, please. My proof keeps rolling shut.",
      "fillers": [
        "One {piece}, please. The print cart squeaks on the left side.",
        "One {piece}, please. I'm making a rack for the wet proofs.",
        "One {piece}, please. I measured it twice this time."
      ]
    },
    "otto": {
      "story": "One {piece}, please. I need a weight for this page.",
      "fillers": [
        "One {piece}, please. I've kept a line open for it.",
        "One {piece}, please. I'd like to check it against the last.",
        "One {piece}, please. No hurry. I've written down Tuesday."
      ]
    },
    "ada": {
      "story": "One {piece}, please. I'd like to see what we're starting with.",
      "fillers": [
        "One {piece}, please. The next batch won't wait for me.",
        "One {piece}, please. Somebody finished the last one.",
        "One {piece}, please. I'll know by the smell if it's right."
      ]
    },
    "len": {
      "story": "One {piece}, please. I could use a low shelf by the door.",
      "fillers": [
        "One {piece}, please. A carter asked for it by name.",
        "One {piece}, please. There's a gap on the second shelf.",
        "One {piece}, please. I'll weigh it and pay you fair."
      ]
    },
    "bryn": {
      "story": "One {piece}, please. I've found a sunny edge.",
      "fillers": [
        "One {piece}, please. There's a bare patch by the path.",
        "One {piece}, please. People slow down where something's growing.",
        "One {piece}, please. The bees have been past twice."
      ]
    }
  },
  "tutorial": {
    "tapToolShed": {
      "goal": "Tap the Tool shed",
      "line": "Tap the Tool shed. That's where our wood comes from."
    },
    "mergeTwigs": {
      "goal": "Drag two Twigs together",
      "line": "Drag a Twig onto its twin. Two alike make one better."
    },
    "handOverPlank": {
      "goal": "Hand Mavis her Plank",
      "line": "Mavis is after a Plank. Hand it over and she'll pay you.",
      "lineWhileMissing": "Mavis is after a Plank. Tap the Tool shed and merge two Twigs."
    },
    "makeTownPiece": {
      "goal": "Make a first town piece",
      "line": "Keep putting twins together. The sixth size is a town piece."
    },
    "sendToTown": {
      "goal": "Send it to the town",
      "line": "That one's for the town. Tap it, then Send to town."
    },
    "placeBlueprint": {
      "goal": "Put the cottage blueprint down",
      "line": "Open the Town tab and tap Build. The cottage goes first.",
      "lineInTown": "Tap Build. The cottage goes first."
    },
    "fillBlueprint": {
      "line": "That one goes in the cottage. Open the Town tab.",
      "lineInTown": "Tap a piece below, then the cottage plan.",
      "lineWhileMissing": "A cottage takes four pieces. Make the next one."
    }
  }
}
```

- [ ] **Step 5: The same tests pass.** Run Step 3's commands again.

Expected tests in each class, 0 failures: StoryTextTests 6.

- [ ] **Step 6: Everything passes.** All core tests and all app tests (they can run at the same time).

Expected: core 328, app 475, 0 failures.

- [ ] **Step 7: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git status --short
git add App/Model/StoryText.swift \
  App/Resources/Story/chapter-1.json \
  AppTests/StoryTextTests.swift \
  docs/story/chapter-1-new-lines-check.md
git commit -m "Chapter 1's lines and their loader; check of the new lines"
git status --short
```

Expected: only the files of this task, then nothing. Add your harness's attribution lines to the commit.

### Task 6: Two sounds and the delivery in the feel log

**Files:**
- Create: `App/Resources/Sounds/bell.caf`, `App/Resources/Sounds/order-delivered.caf`
- Modify: `App/Feel/BoardMotion.swift`, `App/Feel/FeelEvent.swift`, `App/Feel/FeelHaptic.swift`, `App/Feel/FeelMapping.swift`, `App/Feel/SoundName.swift`, `App/Resources/Sounds/SOURCES.md`
- Modify (tests): `AppTests/BundledSoundsTests.swift`, `AppTests/FeelMappingTests.swift`

The order delivered sound and the bell, from two of the Kenney packs the game already uses, and the new `FeelEvent.orderDelivered`. A delivery plays its own sound (so the Hand over button plays none) and the success haptic. Its motion, `handOver`, is in the motion table with both versions; Task 13 draws it. The bell has no event: the scene plays it at its caption (Task 10).

- [ ] **Step 1: Make the two sound files.** The originals are in `build/kenney-5a/` (git-ignored; if the folder is gone, download Interface Sounds and Impact Sounds again from the addresses in `App/Resources/Sounds/SOURCES.md`, each into its own new folder).

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && S=App/Resources/Sounds && W=build/kenney-5a && T=$(mktemp -d)
one() { SRC=$(find "$W/$1" -name "$2" | head -1); ffmpeg -v error -y -i "$SRC" -ac 1 -ar 44100 -c:a pcm_s16le "$T/tmp.wav" && afconvert -f caff -d ima4 "$T/tmp.wav" "$S/$3"; }
one interface-sounds confirmation_002.ogg order-delivered.caf
one impact-sounds impactBell_heavy_001.ogg bell.caf
for f in order-delivered bell; do afinfo "$S/$f.caf" | grep -E "estimated duration|Data format"; done
```

Expected: about 0.54 seconds for order-delivered and 1.74 for bell, both `1 ch, 44100 Hz, 'ima4'`.

- [ ] **Step 2: The tests first.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-06-two-sounds-and-the-delivery-in.md --tests`

**Edit `AppTests/BundledSoundsTests.swift`:**

```diff
--- a/AppTests/BundledSoundsTests.swift
+++ b/AppTests/BundledSoundsTests.swift
@@ -62,7 +62,7 @@ final class BundledSoundsTests: XCTestCase {
     func testTheFileNamesMatchTheSoundList() {
         XCTAssertEqual(SoundName.allCases.map(\.rawValue), [
             "generator-tap", "merge-2", "merge-3", "merge-4", "merge-5", "merge-6", "refused", "send-to-town", "coins",
-            "building-finished", "new-level", "button", "sheet-open", "sheet-close",
+            "order-delivered", "building-finished", "new-level", "button", "sheet-open", "sheet-close", "bell",
         ])
     }
 
```

**Edit `AppTests/FeelMappingTests.swift`:**

```diff
--- a/AppTests/FeelMappingTests.swift
+++ b/AppTests/FeelMappingTests.swift
@@ -72,6 +72,11 @@ final class FeelMappingTests: XCTestCase {
         XCTAssertEqual(FeelSound.cues(for: [.coinsCollected(amount: 25, source: .gift(buildingID: nil))]), [.coins])
     }
 
+    func testAHandedOverPiecePlaysTheOrderSoundAndNoCoinSound() {
+        let event = FeelEvent.orderDelivered(from: Coord(2, 2), item: Item(chain: .lumber, tier: 2), slot: 0, coins: 2)
+        XCTAssertEqual(FeelSound.cues(for: [event]), [.orderDelivered])
+    }
+
     func testABuildingFinishingPlaysTheJingle() {
         XCTAssertEqual(FeelSound.cues(for: [.buildingFinished(id: 4)]), [.buildingFinished])
     }
@@ -145,6 +150,11 @@ final class FeelHapticTests: XCTestCase {
         XCTAssertEqual(FeelHaptic.kind(of: .buildingFinished(id: 3)), .success)
     }
 
+    func testADeliveredOrderIsASuccess() {
+        let event = FeelEvent.orderDelivered(from: a, item: Item(chain: .lumber, tier: 2), slot: 1, coins: 2)
+        XCTAssertEqual(FeelHaptic.kind(of: event), .success)
+    }
+
     func testSpawnsSendsLandingsCoinsAndEnergyStartingHaveNoHaptic() {
         let quiet: [FeelEvent] = [
             .spawned(from: a, to: b, item: Item(chain: .lumber, tier: 1)),
@@ -232,6 +242,11 @@ final class FeelMotionTests: XCTestCase {
         XCTAssertEqual(row(.collectCoins).reduced, .instantCount)
     }
 
+    func testAHandedOverPieceFliesToTheCardOrFadesOutWithReduceMotion() {
+        XCTAssertEqual(row(.handOver).full, .flyToCard)
+        XCTAssertEqual(row(.handOver).reduced, .fadeOut)
+    }
+
     func testEnergyRefilledPulsesOrStaysStillWithReduceMotion() {
         XCTAssertEqual(row(.energyRefilled).full, .pulse)
         XCTAssertEqual(row(.energyRefilled).reduced, FeelMotion.Motion.none)
@@ -253,7 +268,7 @@ final class FeelMotionTests: XCTestCase {
     }
 
     func testEveryMomentMovesInFullAndChangesWithReduceMotion() {
-        XCTAssertEqual(FeelMotion.Moment.allCases.count, 9, "one row per moment of the spec 4.1 table")
+        XCTAssertEqual(FeelMotion.Moment.allCases.count, 10, "one per row of the spec 4.1 table, and the hand over")
         for moment in FeelMotion.Moment.allCases {
             XCTAssertNotEqual(row(moment).full, FeelMotion.Motion.none, "\(moment)")
             XCTAssertNotEqual(row(moment).full, row(moment).reduced, "\(moment)")
```

- [ ] **Step 3: See them fail.** `xcodegen generate -q`, then app tests `BundledSoundsTests`, `FeelMappingTests`.

Expected: the build fails; one of the errors is `type 'SoundName' has no member 'orderDelivered'`.

- [ ] **Step 4: The code.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-06-two-sounds-and-the-delivery-in.md --code`

**Edit `App/Feel/BoardMotion.swift`:**

```diff
--- a/App/Feel/BoardMotion.swift
+++ b/App/Feel/BoardMotion.swift
@@ -229,8 +229,9 @@ enum BoardMotion {
         min(max(hypot(offset.width, offset.height) * 0.3, 24), 90)
     }
 
-    /// Adds one feel's motion to `plan`. Town feels and generator landings move nothing on the board: spec 4.1 gives a
-    /// landing no motion, and the town's moments play on the Town tab.
+    /// Adds one feel's motion to `plan`. Town feels, generator landings and deliveries move nothing here: spec 4.1 gives a
+    /// landing no motion, the town's moments play on the Town tab, and a handed over piece flies off the board to its card,
+    /// which the board screen draws over both (`DeliveryFlights`).
     private static func add(_ feel: Feel, to plan: inout BoardMotionPlan, side: CGFloat, reduceMotion: Bool) {
         let id = feel.id
         switch feel.event {
@@ -276,7 +277,7 @@ enum BoardMotion {
             default:
                 break
             }
-        case .generatorLanded, .coinsCollected, .buildingFinished, .energyStarted:
+        case .generatorLanded, .coinsCollected, .orderDelivered, .buildingFinished, .energyStarted:
             break
         }
     }
```

**Edit `App/Feel/FeelEvent.swift`:**

```diff
--- a/App/Feel/FeelEvent.swift
+++ b/App/Feel/FeelEvent.swift
@@ -39,6 +39,9 @@ enum FeelEvent: Equatable, Sendable {
     case generatorLanded(chain: ChainID, at: Coord)
     /// `amount` coins went into the total.
     case coinsCollected(amount: Int, source: CoinSource)
+    /// The piece in `from` went to a villager for their order, which paid `coins` (phase 5 spec section 5.1). `slot` is the
+    /// place the order's card had in the row, 0 or 1, because the card has already gone when a view reads this.
+    case orderDelivered(from: Coord, item: Item, slot: Int, coins: Int)
     /// Building `id` finished.
     case buildingFinished(id: Int)
     /// Energy turned on with the first cottage (phase 4 spec section 4.1).
```

**Edit `App/Feel/FeelHaptic.swift`:**

```diff
--- a/App/Feel/FeelHaptic.swift
+++ b/App/Feel/FeelHaptic.swift
@@ -12,8 +12,8 @@ enum FeelHaptic {
         case mediumTap
         /// A refused generator or basket tap (the spec's soft warning).
         case warning
-        /// A finished building. The new town level card plays it too (`FeelDirector.levelMomentShown()`), and a
-        /// delivered order will in 5B.
+        /// A finished building or a delivered order. The new town level card plays it too
+        /// (`FeelDirector.levelMomentShown()`).
         case success
 
         /// The system feedback for this kind. The two taps differ in intensity as well as weight: on the iOS 27.2
@@ -44,7 +44,7 @@ enum FeelHaptic {
             return item.tier >= mediumTapTier ? .mediumTap : .lightTap
         case .refused:
             return .warning
-        case .buildingFinished:
+        case .buildingFinished, .orderDelivered:
             return .success
         case .spawned, .sentToTown, .generatorLanded, .coinsCollected, .energyStarted:
             return nil
```

**Edit `App/Feel/FeelMapping.swift`:**

```diff
--- a/App/Feel/FeelMapping.swift
+++ b/App/Feel/FeelMapping.swift
@@ -34,6 +34,8 @@ enum FeelSound {
             return .sendToTown
         case .coinsCollected:
             return .coins
+        case .orderDelivered:
+            return .orderDelivered
         case .buildingFinished:
             return .buildingFinished
         case .generatorLanded, .energyStarted:
@@ -50,7 +52,7 @@ enum FeelSound {
 /// Which motion each moment plays, in full and with Reduce Motion on (phase 5 spec section 4.1). Pure, so the table is
 /// tested row by row without a view. The Board, Town and level card views ask it instead of deciding on their own.
 enum FeelMotion {
-    /// The moments of the spec 4.1 table.
+    /// The moments of the spec 4.1 table, and handing a piece to a villager (phase 5 spec section 5.1).
     enum Moment: CaseIterable {
         /// A generator or bread basket tap dropped a piece.
         case generatorTap
@@ -60,8 +62,10 @@ enum FeelMotion {
         case merge
         /// A top tier piece went to the town.
         case sendToTown
-        /// Coins came in from a cottage bubble or the Town Hall gift (orders in 5B).
+        /// Coins came in from a cottage bubble, the Town Hall gift or an order.
         case collectCoins
+        /// A piece went to a villager for their order.
+        case handOver
         /// A new town level refilled the energy.
         case energyRefilled
         /// A town building finished.
@@ -90,6 +94,10 @@ enum FeelMotion {
         case flyToTab
         /// The piece fades out and the Town tab gets its number badge.
         case fadeOutWithBadge
+        /// The piece flies to the order's card and is gone when it gets there.
+        case flyToCard
+        /// The piece fades out where it was.
+        case fadeOut
         /// Coins fly to the coin count, which rolls up.
         case coinFlightAndRoll
         /// The coin count changes at once.
@@ -121,6 +129,8 @@ enum FeelMotion {
             return reduceMotion ? .fadeOutWithBadge : .flyToTab
         case .collectCoins:
             return reduceMotion ? .instantCount : .coinFlightAndRoll
+        case .handOver:
+            return reduceMotion ? .fadeOut : .flyToCard
         case .energyRefilled:
             return reduceMotion ? .none : .pulse
         case .buildingFinished:
```

**Edit `App/Feel/SoundName.swift`:**

```diff
--- a/App/Feel/SoundName.swift
+++ b/App/Feel/SoundName.swift
@@ -19,6 +19,8 @@ enum SoundName: String, CaseIterable, Sendable {
     case sendToTown = "send-to-town"
     /// Coins collected from a cottage or the Town Hall's gift.
     case coins
+    /// A piece is handed to a villager for an order.
+    case orderDelivered = "order-delivered"
     /// A building is finished.
     case buildingFinished = "building-finished"
     /// The new town level card opens.
@@ -29,6 +31,8 @@ enum SoundName: String, CaseIterable, Sendable {
     case sheetOpen = "sheet-open"
     /// A sheet closes.
     case sheetClose = "sheet-close"
+    /// The Town Hall bell, in the scene where it first rings (phase 5 spec section 5.3).
+    case bell
 
     /// The file type of every sound: Core Audio files (IMA4, mono, 44.1 kHz), which iOS plays without decoding Ogg.
     static let fileExtension = "caf"
```

**Edit `App/Resources/Sounds/SOURCES.md`:**

```diff
--- a/App/Resources/Sounds/SOURCES.md
+++ b/App/Resources/Sounds/SOURCES.md
@@ -14,7 +14,7 @@ The game does not use the Kenney logo and does not suggest that Kenney endorses
 ## The files
 
 Downloaded from kenney.nl on 2026-12-13. Every original is an Ogg Vorbis file at 44.1 kHz, which iOS does not play, so
-each one was changed the same way: mixed down to mono (all but the three marked "already mono" were stereo), kept at
+each one was changed the same way: mixed down to mono (all but the four marked "already mono" were stereo), kept at
 44.1 kHz, and saved as an IMA4 Core Audio file (.caf). The merge files were also raised in pitch with ffmpeg's asetrate
 filter, which plays the sound faster and so also makes it shorter by the same factor.
 
@@ -27,11 +27,13 @@ filter, which plays the sound faster and so also makes it shorter by the same fa
 - refused.caf: Interface Sounds, Audio/error_004.ogg
 - send-to-town.caf: Interface Sounds, Audio/maximize_006.ogg (already mono)
 - coins.caf: Impact Sounds, Audio/impactMetal_light_001.ogg
+- order-delivered.caf: Interface Sounds, Audio/confirmation_002.ogg (already mono)
 - building-finished.caf: Music Jingles, Audio/Pizzicato jingles/jingles_PIZZI04.ogg
 - new-level.caf: Music Jingles, Audio/Pizzicato jingles/jingles_PIZZI07.ogg
 - button.caf: UI Audio, Audio/click3.ogg
 - sheet-open.caf: Interface Sounds, Audio/open_002.ogg (already mono)
 - sheet-close.caf: Interface Sounds, Audio/close_002.ogg (already mono)
+- bell.caf: Impact Sounds, Audio/impactBell_heavy_001.ogg (the longest ring of the pack's five heavy bells, 1.7 seconds)
 
 The sounds were picked by file name and length, not by ear. A listening pass on the phone may swap some; any swap
 updates this list.
```

- [ ] **Step 5: The same tests pass.** Run Step 3's commands again.

Expected tests in each class, 0 failures: BundledSoundsTests 7, FeelMappingTests 40.

- [ ] **Step 6: Everything passes.** All core tests and all app tests (they can run at the same time).

Expected: core 328, app 478, 0 failures.

- [ ] **Step 7: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git status --short
git add App/Feel/BoardMotion.swift \
  App/Feel/FeelEvent.swift \
  App/Feel/FeelHaptic.swift \
  App/Feel/FeelMapping.swift \
  App/Feel/SoundName.swift \
  App/Resources/Sounds/SOURCES.md \
  App/Resources/Sounds/bell.caf \
  App/Resources/Sounds/order-delivered.caf \
  AppTests/BundledSoundsTests.swift \
  AppTests/FeelMappingTests.swift
git commit -m "Order delivered and bell sounds; a delivery in the feel log"
git status --short
```

Expected: only the files of this task, then nothing. Add your harness's attribution lines to the commit.

### Task 7: The model: orders after every action, handing over, villagers' lines

**Files:**
- Create (tests): `AppTests/GameModelOrderTests.swift`
- Modify: `App/Model/GameModel.swift`, `App/Model/Notice.swift`, `App/Views/NoticeBanner.swift`, `App/Views/RootView.swift`

`GameModel` gets the story switch (D1), the hook after every action (D2), handing over with the 1 second wait for the next card (D8), and the queue of villagers' lines in the banner (D9). RootView's announcement now uses `notice.spokenText`, so VoiceOver says who speaks, and it wakes the next order. Nothing turns the story on yet, so the game plays as before.

- [ ] **Step 1: The tests first.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-07-the-model-orders-after-every-action.md --tests`

**Create `AppTests/GameModelOrderTests.swift`:**

```swift
import MergevaleCore
import XCTest
@testable import Mergevale

/// Orders through the model (phase 5 spec sections 3 and 5.1): when they come, handing over, and the villagers' lines.
@MainActor
final class GameModelOrderTests: XCTestCase {
    private var folder: URL!
    private final class Clock {
        var now = Date(timeIntervalSince1970: 3_000_000)
        var holds = false
    }
    private let clock = Clock()
    private let twig = Item(chain: .lumber, tier: 1)
    private let plank = Item(chain: .lumber, tier: 2)
    private let mavisLine = "One Plank, please. The innkeeper's reply shelf has given way again."
    private let tansyLine = "One Twig, please. My proof keeps rolling shut."

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: folder)
    }

    // MARK: Helpers

    private var saveURL: URL { folder.appendingPathComponent("save.json") }

    /// A model on `state` with the story on, as RootView turns it on, and every scene already seen.
    private func makeModel(_ state: GameState) throws -> GameModel {
        var g = state
        g.story.seen = Set(StoryScene.allCases)
        try JSONEncoder().encode(g).write(to: saveURL)
        let clock = self.clock
        let model = GameModel(saveURL: saveURL, clock: { clock.now }, clockHolds: { clock.holds })
        model.beginStory()
        return model
    }

    private func saved() throws -> GameState {
        try JSONDecoder().decode(GameState.self, from: Data(contentsOf: saveURL))
    }

    /// A new game whose first merge is behind it, with Planks at (2, 4) and (4, 2).
    private func gameAfterFirstMerge() -> GameState {
        var g = GameState.newGame()
        g.story.hasMerged = true
        g.board[Coord(2, 4)] = .item(plank)
        g.board[Coord(4, 2)] = .item(plank)
        return g
    }

    /// Where the wanted piece of `order` went from, as the newest feel tells it.
    private func lastDelivery(_ model: GameModel) -> FeelEvent? {
        model.feels.last { if case .orderDelivered = $0.event { return true } else { return false } }?.event
    }

    // MARK: When orders come

    func testNoOrderComesBeforeTheStoryIsOn() throws {
        try JSONEncoder().encode(gameAfterFirstMerge()).write(to: saveURL)
        let model = GameModel(saveURL: saveURL)
        model.catchUp()
        XCTAssertTrue(model.state.orders.open.isEmpty)
        XCTAssertNil(model.notice)
        model.beginStory()
        XCTAssertEqual(model.state.orders.open.map(\.villager), [.mavis])
    }

    func testTheFirstMergeOpensMavissOrderAndSavesIt() throws {
        let model = try makeModel(.newGame())
        XCTAssertTrue(model.state.orders.open.isEmpty)
        let twigs = Board.allCoords.filter { model.state.board[$0] == .item(twig) }
        model.drop(from: twigs[0], to: twigs[1])
        XCTAssertEqual(model.state.orders.open.map(\.item), [plank])
        XCTAssertEqual(try saved().orders.open.map(\.villager), [.mavis])
    }

    func testAStoryOrdersLineWaitsForTheBannerThatIsUp() throws {
        let model = try makeModel(.newGame())
        let twigs = Board.allCoords.filter { model.state.board[$0] == .item(twig) }
        model.drop(from: twigs[0], to: twigs[1])
        XCTAssertEqual(model.notice?.text, "New piece: Plank!")
        model.dismissNotice(id: try XCTUnwrap(model.notice?.id))
        XCTAssertEqual(model.notice?.kind, .villager(.mavis))
        XCTAssertEqual(model.notice?.text, mavisLine)
        XCTAssertEqual(model.notice?.spokenText, "Mavis says: \(mavisLine)")
        model.dismissNotice(id: try XCTUnwrap(model.notice?.id))
        XCTAssertNil(model.notice, "a line shows once")
    }

    func testALineWaitsWhileASheetIsOpen() throws {
        var g = gameAfterFirstMerge()
        g.story.hasMerged = false
        let model = try makeModel(g)
        model.setCovered(true)
        model.drop(from: Coord(2, 4), to: Coord(4, 2))
        model.dismissNotice(id: try XCTUnwrap(model.notice?.id))
        XCTAssertNil(model.notice)
        model.setCovered(false)
        XCTAssertEqual(model.notice?.kind, .villager(.mavis))
    }

    // MARK: Handing over

    func testHandingOverPaysTakesTheFirstPieceAndSaves() throws {
        let model = try makeModel(gameAfterFirstMerge())
        let order = try XCTUnwrap(model.state.orders.open.first)
        model.handOver(order.id)
        XCTAssertNil(model.state.board[Coord(4, 2)], "the first in reading order: the smallest y")
        XCTAssertEqual(model.state.board[Coord(2, 4)], .item(plank))
        XCTAssertEqual(model.state.coins, 2)
        XCTAssertEqual(lastDelivery(model), .orderDelivered(from: Coord(4, 2), item: plank, slot: 0, coins: 2))
        XCTAssertEqual(try saved().orders.delivered, [.mavis])
        XCTAssertEqual(try saved().coins, 2)
    }

    func testTheNextOrderWaitsForItsSecond() throws {
        let model = try makeModel(gameAfterFirstMerge())
        model.handOver(try XCTUnwrap(model.state.orders.open.first).id)
        XCTAssertTrue(model.ordersWait)
        XCTAssertEqual(model.deliveryCount, 1)
        XCTAssertTrue(model.state.orders.open.isEmpty)
        model.catchUp()
        XCTAssertTrue(model.state.orders.open.isEmpty, "nothing else brings it sooner")
        model.nextOrder()
        XCTAssertFalse(model.ordersWait)
        XCTAssertEqual(model.state.orders.open.map(\.villager), [.tansy])
        XCTAssertEqual(model.notice?.text, tansyLine)
    }

    /// The card beside a delivery stays where it is until the next one comes.
    func testTheDeliveredCardsPlaceStaysEmpty() throws {
        var g = gameAfterFirstMerge()
        g.discovered.insert(Item(chain: .stone, tier: 6))
        g.board[Coord(0, 0)] = .item(Item(chain: .stone, tier: 1))
        let model = try makeModel(g)
        XCTAssertEqual(model.orderPlaces.map { $0?.villager }, [.mavis, .otto])
        model.handOver(try XCTUnwrap(model.state.orders.open.first).id)
        XCTAssertEqual(model.orderPlaces.map { $0?.villager }, [nil, .otto])
        model.handOver(try XCTUnwrap(model.state.orders.open.first).id)
        XCTAssertEqual(model.orderPlaces.map { $0?.villager }, [nil, nil])
        XCTAssertEqual(
            lastDelivery(model),
            .orderDelivered(from: Coord(0, 0), item: Item(chain: .stone, tier: 1), slot: 1, coins: 1)
        )
        model.nextOrder()
        XCTAssertEqual(model.orderPlaces.map { $0?.villager }, [.tansy])
    }

    func testAnOrderThatWaitedWhenTheAppClosedIsThereAtTheNextLaunch() throws {
        let model = try makeModel(gameAfterFirstMerge())
        model.handOver(try XCTUnwrap(model.state.orders.open.first).id)
        let next = GameModel(saveURL: saveURL)
        next.beginStory()
        XCTAssertEqual(next.state.orders.open.map(\.villager), [.tansy])
    }

    func testHandingOverEndsTheLineThatAskedForIt() throws {
        let model = try makeModel(gameAfterFirstMerge())
        XCTAssertEqual(model.notice?.kind, .villager(.mavis))
        model.handOver(try XCTUnwrap(model.state.orders.open.first).id)
        XCTAssertNil(model.notice)
    }

    func testHandingOverWithThePieceGoneDoesNothing() throws {
        var g = gameAfterFirstMerge()
        g.board[Coord(2, 4)] = nil
        g.board[Coord(4, 2)] = nil
        let model = try makeModel(g)
        model.handOver(try XCTUnwrap(model.state.orders.open.first).id)
        XCTAssertEqual(model.state.coins, 0)
        XCTAssertFalse(model.ordersWait)
        XCTAssertEqual(model.state.orders.open.count, 1)
        XCTAssertNil(lastDelivery(model))
    }

    func testHandingOverWorksWhileTheClockHolds() throws {
        let model = try makeModel(gameAfterFirstMerge())
        clock.holds = true
        model.handOver(try XCTUnwrap(model.state.orders.open.first).id)
        XCTAssertEqual(model.state.coins, 2)
    }

    func testHandingOverCountsAsATouchAndDropsThePick() throws {
        let model = try makeModel(gameAfterFirstMerge())
        model.tapCell(Coord(4, 2))
        let touches = model.touchCount
        model.handOver(try XCTUnwrap(model.state.orders.open.first).id)
        XCTAssertNil(model.selected)
        XCTAssertEqual(model.touchCount, touches + 1)
    }

    func testAGeneratorThatWaitedLandsInTheFreedCell() throws {
        var g = gameAfterFirstMerge()
        for c in Board.allCoords where g.board[c] == nil { g.board[c] = .item(Item(chain: .stone, tier: 2)) }
        g.pendingGenerators = [.bakery]
        let model = try makeModel(g)
        model.handOver(try XCTUnwrap(model.state.orders.open.first).id)
        XCTAssertTrue(model.state.board.hasGenerator(.bakery))
        XCTAssertEqual(model.notice?.text, "The Flour sack has arrived.")
    }

    // MARK: The cards

    func testTappingACardSaysItsLineAtOnce() throws {
        let model = try makeModel(gameAfterFirstMerge())
        model.dismissNotice(id: try XCTUnwrap(model.notice?.id))
        model.tapOrder(try XCTUnwrap(model.state.orders.open.first).id)
        XCTAssertEqual(model.notice?.kind, .villager(.mavis))
        XCTAssertEqual(model.notice?.text, mavisLine)
    }

    func testAFillerOrderComesWithoutABanner() throws {
        var g = gameAfterFirstMerge()
        // The first cottage turns energy on.
        g.storage = Catalog.building(.cottage).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
        _ = g.placeBlueprint(.cottage, at: Coord(1, 6))
        for _ in 0..<4 { _ = g.addPart(fromStorage: 0, now: clock.now) }
        XCTAssertNotNil(g.energy)
        g.orders = OrderBook(nextID: 7, delivered: Set(Villager.allCases))
        let model = try makeModel(g)
        XCTAssertEqual(model.state.orders.open.map(\.kind), [.filler, .filler])
        XCTAssertNil(model.notice)
    }

    func testStartOverBringsFreshOrders() throws {
        let model = try makeModel(gameAfterFirstMerge())
        model.handOver(try XCTUnwrap(model.state.orders.open.first).id)
        model.newGame()
        XCTAssertFalse(model.ordersWait)
        XCTAssertTrue(model.state.orders.open.isEmpty, "a new game opens with no order before the first merge")
        XCTAssertTrue(model.state.orders.delivered.isEmpty)
    }
}
```

- [ ] **Step 2: See them fail.** `xcodegen generate -q`, then app tests `GameModelOrderTests`.

Expected: the build fails; one of the errors is `value of type 'GameModel' has no member 'beginStory'`.

- [ ] **Step 3: The code.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-07-the-model-orders-after-every-action.md --code`

**Edit `App/Model/GameModel.swift`:**

```diff
--- a/App/Model/GameModel.swift
+++ b/App/Model/GameModel.swift
@@ -75,7 +75,7 @@ final class GameModel {
     @ObservationIgnored private var noticeCount = 0
     /// What the catch-up at the start of the action now running showed, nil when it found nothing. Any banner the action
     /// then shows follows this text (see `show`), so news that is told only once is never replaced. It is set by
-    /// `caughtUpNow()` and cleared when the action ends, so it never reaches a later, unrelated banner.
+    /// `caughtUpNow()` and cleared when the action ends (`endAction()`), so it never reaches a later, unrelated banner.
     @ObservationIgnored private var catchUpText: String?
     /// True while something covers the screen: the Shop sheet, the Build menu or the Start over question (the views say so
     /// through `setCovered`), the notes card, the system's prompt after it, or the level card (phase 5 decision D4). Every
@@ -97,6 +97,20 @@ final class GameModel {
     /// decision D11). Written only when it changes, so views are not woken for nothing.
     private(set) var isScreenCovered = false
 
+    /// True once the screens are up (`beginStory()`). Orders and scenes start only then, so nothing plays while the model is
+    /// being made, and a test that is not about them never meets one.
+    private(set) var storyIsOn = false
+    /// The places, counted from the left, whose order cards were just handed over. They stay empty until the next order comes
+    /// a second later, so the card beside them does not slide under the flying piece.
+    private var emptyPlaces: Set<Int> = []
+    /// How many orders were handed over since launch. RootView waits one second after each change, then calls `nextOrder()`.
+    private(set) var deliveryCount = 0
+    /// How long the next order waits after a delivery, in seconds.
+    static let nextOrderSeconds: Double = 1
+    /// Story orders that just arrived and whose line has not been in the banner yet, oldest first. Each line waits until no
+    /// other banner shows (phase 5 spec section 5.1).
+    @ObservationIgnored private var waitingLines: [Order] = []
+
     @ObservationIgnored private var rng: SeededRNG
     private let saveURL: URL
 
@@ -151,6 +165,7 @@ final class GameModel {
     /// piece and an item is picked.
     func tapCell(_ c: Coord) {
         noteTouch()
+        defer { endAction() }
         if let from = selected {
             selected = nil
             if from != c {
@@ -200,6 +215,7 @@ final class GameModel {
     /// The end of a drag from `a` to `b`.
     func drop(from a: Coord, to b: Coord) {
         noteTouch()
+        defer { endAction() }
         selected = nil
         report(state.move(from: a, to: b), from: a, byDrag: true)
     }
@@ -218,9 +234,12 @@ final class GameModel {
         levelMoment = nil
         heldLevel = nil
         unseenSentCount = 0
+        emptyPlaces = []
+        waitingLines = []
         // The level card no longer covers the screen. Nothing waits any more, so this only works out the cover again.
         updateCover()
         save()
+        endAction()
     }
 
     /// Counts a touch on the board screen, so the idle nudge waits 10 seconds again (phase 5 spec section 3, phase 5A plan
@@ -272,20 +291,120 @@ final class GameModel {
         let feelsThatWaited = heldFeels
         heldFeels = []
         emit(feelsThatWaited)
-        guard let text = heldNews else { return }
-        heldNews = nil
-        if let shown = notice, shown.id != noticeIDAtCover {
-            show(shown.kind, "\(text) \(shown.text)")
-        } else {
-            show(.townNews, text)
+        if let text = heldNews {
+            heldNews = nil
+            if let shown = notice, shown.id != noticeIDAtCover {
+                show(shown.kind, "\(text) \(shown.text)")
+            } else {
+                show(.townNews, text)
+            }
         }
+        showWaitingLine()
     }
 
-    /// Clears the notice `id` when it is still the one shown. A newer notice is left alone.
+    /// Clears the notice `id` when it is still the one shown. A newer notice is left alone. A villager's line that waited for
+    /// the banner comes next.
     func dismissNotice(id: Int) {
         if notice?.id == id {
             notice = nil
+            showWaitingLine()
+        }
+    }
+
+    // MARK: Orders
+
+    /// Turns the story on: the orders, the scenes and the tutorial (phase 5 spec sections 5.1 to 5.4). RootView calls it once
+    /// the screens are up.
+    func beginStory() {
+        guard !storyIsOn else { return }
+        storyIsOn = true
+        endAction()
+    }
+
+    /// Runs at the end of every action and catch-up. The text that a later banner of the same action would have followed is
+    /// used up, and once the story is on, the orders are brought up to date with what the action changed.
+    private func endAction() {
+        catchUpText = nil
+        guard storyIsOn else { return }
+        if !ordersWait {
+            refreshOrders()
+        }
+        showWaitingLine()
+    }
+
+    /// Makes the orders that are due (`GameState.refreshOrders`) and saves them. A story order that just opened puts its
+    /// villager's line in the queue for the banner; a filler order's line shows only when its card is tapped.
+    private func refreshOrders() {
+        var next = state
+        var orderRNG = rng
+        next.refreshOrders(rng: &orderRNG)
+        guard next != state else { return }
+        let before = state.orders.open
+        rng = orderRNG
+        state = next
+        waitingLines += next.orders.open.filter { $0.kind == .story && !before.contains($0) }
+        save()
+    }
+
+    /// Hands the first piece on the board that order `id` wants to its villager (phase 5 spec section 5.1): the coins go into
+    /// the total and the next order comes after a second. It works while the game clock holds too, since nothing in it
+    /// depends on the time. Nothing happens when the piece is not on the board.
+    func handOver(_ id: Int) {
+        noteTouch()
+        defer { endAction() }
+        guard let slot = orderPlaces.firstIndex(where: { $0?.id == id }),
+              case .delivered(let order, let from) = state.deliver(id) else { return }
+        selected = nil
+        // The villager has what the line asked for, so the line goes too.
+        waitingLines.removeAll { $0.id == id }
+        if notice?.kind == .villager(order.villager) {
+            notice = nil
         }
+        // The piece frees a cell, so a waiting generator may land.
+        let landed = landWaitingGenerators()
+        emit([.orderDelivered(from: from, item: order.item, slot: slot, coins: order.coins)]
+            + Self.landedFeels(landed.landings))
+        if let text = landed.text {
+            show(.townNews, text)
+        }
+        emptyPlaces.insert(slot)
+        deliveryCount += 1
+        save()
+    }
+
+    /// True for the second after a delivery, while the next order waits.
+    var ordersWait: Bool { !emptyPlaces.isEmpty }
+
+    /// The places of the order cards from left to right: an open order each, or nil for one that was just handed over.
+    var orderPlaces: [Order?] {
+        var places: [Order?] = state.orders.open
+        for place in emptyPlaces.sorted() { places.insert(nil, at: min(place, places.count)) }
+        return places
+    }
+
+    /// The second after a delivery is over: the next order slides in.
+    func nextOrder() {
+        guard ordersWait else { return }
+        emptyPlaces = []
+        endAction()
+    }
+
+    /// A tap on an order's card: its villager says their line in the banner.
+    func tapOrder(_ id: Int) {
+        noteTouch()
+        guard let order = state.orders.open.first(where: { $0.id == id }) else { return }
+        waitingLines.removeAll { $0.id == id }
+        show(.villager(order.villager), StoryText.chapter1.line(for: order))
+    }
+
+    /// Shows the oldest villager's line that waits, once no other banner shows and nothing covers the screen. A line whose
+    /// order has gone meanwhile is dropped.
+    private func showWaitingLine() {
+        guard notice == nil, !isCovered else { return }
+        waitingLines.removeAll { !state.orders.open.contains($0) }
+        guard !waitingLines.isEmpty else { return }
+        let order = waitingLines.removeFirst()
+        show(.villager(order.villager), StoryText.chapter1.line(for: order))
     }
 
     // MARK: Board to town
@@ -307,7 +426,7 @@ final class GameModel {
         guard let c = selected else { return }
         selected = nil
         // Storage room depends on a finished Warehouse, so a build that ended while the app was closed counts.
-        defer { catchUpText = nil }
+        defer { endAction() }
         caughtUpNow()
         switch state.sendToTown(from: c) {
         case .sent(let item):
@@ -468,7 +587,7 @@ final class GameModel {
     /// Starts choosing a place for blueprint `kind`, if the Build menu would offer it: owned, and not in the town yet. The
     /// town catches up first, because what the menu offers depends on the milestones reached.
     func startPlacing(_ kind: BuildingKind) {
-        defer { catchUpText = nil }
+        defer { endAction() }
         caughtUpNow()
         beginPlacing(kind)
     }
@@ -485,7 +604,7 @@ final class GameModel {
     func buyBlueprint(_ kind: BuildingKind) {
         // At the held time a build that ended since (and would make the blueprint free) is not counted yet.
         if refusedWhileClockHolds() { return }
-        defer { catchUpText = nil }
+        defer { endAction() }
         let ownedBefore = state.owns(kind)
         caughtUpNow()
         switch state.buyBlueprint(kind) {
@@ -536,7 +655,7 @@ final class GameModel {
     /// is reported and the tap works on the town as it is.
     func tapTownTile(_ c: Coord) {
         if refusedWhileClockHolds() { return }
-        defer { catchUpText = nil }
+        defer { endAction() }
         let now = caughtUpNow()
         switch townMode {
         case .road:
@@ -594,7 +713,7 @@ final class GameModel {
     /// The end of a drag of building `id` to a new top left tile.
     func dragBuilding(_ id: Int, to origin: Coord) {
         if refusedWhileClockHolds() { return }
-        defer { catchUpText = nil }
+        defer { endAction() }
         townMode = .idle
         moveBuilding(id, to: origin, now: caughtUpNow())
     }
@@ -602,7 +721,7 @@ final class GameModel {
     /// The end of a drag of the stored piece at `index` onto tile `c`.
     func dropPart(_ index: Int, on c: Coord) {
         if refusedWhileClockHolds() { return }
-        defer { catchUpText = nil }
+        defer { endAction() }
         townMode = .idle
         let now = caughtUpNow()
         if state.storage.indices.contains(index), Catalog.producerBuilding(for: state.storage[index]) != nil {
@@ -636,6 +755,7 @@ final class GameModel {
     /// milestones are handed out. What happened becomes one banner; the game is saved when anything changed. While a
     /// sheet, a dialog or the level card covers the screen the banner waits until it closes (see `setCovered`).
     func catchUp() {
+        defer { endAction() }
         guard let text = catchUp(at: clock()) else { return }
         if isCovered {
             heldNews = joinedOptional(heldNews, text)
@@ -828,7 +948,7 @@ final class GameModel {
     /// Buys shop piece `item` at today's price. It lands on the board in the empty cell nearest the middle.
     func buyPiece(_ item: Item) {
         if refusedWhileClockHolds() { return }
-        defer { catchUpText = nil }
+        defer { endAction() }
         let now = caughtUpNow()
         switch state.buyPiece(item, now: now, calendar: calendar) {
         case .bought:
@@ -857,7 +977,7 @@ final class GameModel {
         // A full bubble starts earning again from the moment it is emptied: emptied at the held time, it would fill again
         // at once when the hold ends. The tap still counts as used.
         if refusedWhileClockHolds() { return true }
-        defer { catchUpText = nil }
+        defer { endAction() }
         return collect(id, now: caughtUpNow())
     }
 
@@ -971,7 +1091,7 @@ final class GameModel {
     /// Collects the Town Hall's gift: 25 coins, and a bread basket on the board nearest the middle.
     func collectGift() {
         if refusedWhileClockHolds() { return }
-        defer { catchUpText = nil }
+        defer { endAction() }
         collectGift(now: caughtUpNow())
     }
 
```

**Edit `App/Model/Notice.swift`:**

```diff
--- a/App/Model/Notice.swift
+++ b/App/Model/Notice.swift
@@ -1,4 +1,5 @@
 import Foundation
+import MergevaleCore
 
 /// A short note above the board after something happened. It stays for `GameModel.noticeSeconds(for:)`, or until a newer
 /// one replaces it, so the next tap does not wipe it.
@@ -18,11 +19,13 @@ struct Notice: Equatable, Identifiable {
         case notAllowed
         /// What the energy count says when tapped (phase 4 spec section 4.2).
         case energy
+        /// What a villager says with their order, beside their portrait (phase 5 spec section 5.1).
+        case villager(Villager)
 
         /// Good news gets the gold banner; a problem gets the dark one.
         var isGoodNews: Bool {
             switch self {
-            case .readyForTown, .newPiece, .townNews, .energy: return true
+            case .readyForTown, .newPiece, .townNews, .energy, .villager: return true
             case .boardFull, .saveFailed, .notAllowed: return false
             }
         }
@@ -32,4 +35,12 @@ struct Notice: Equatable, Identifiable {
     let id: Int
     let kind: Kind
     let text: String
+
+    /// What VoiceOver reads: the text, after the speaker's name when a villager says it.
+    var spokenText: String {
+        if case .villager(let villager) = kind {
+            return "\(villager.firstName) says: \(text)"
+        }
+        return text
+    }
 }
```

**Edit `App/Views/NoticeBanner.swift`:**

```diff
--- a/App/Views/NoticeBanner.swift
+++ b/App/Views/NoticeBanner.swift
@@ -51,7 +51,7 @@ struct NoticeBanner: View {
             .background(background(good: good))
             // One element that reads the text, so the icon is not read out by its symbol name.
             .accessibilityElement(children: .ignore)
-            .accessibilityLabel(notice.text)
+            .accessibilityLabel(notice.spokenText)
             .accessibilityAddTraits(.isStaticText)
             .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
     }
@@ -90,6 +90,7 @@ struct NoticeBanner: View {
         case .townNews: return "house.fill"
         case .notAllowed: return "hand.raised.fill"
         case .energy: return "bolt.fill"
+        case .villager: return "quote.bubble.fill"
         }
     }
 }
```

**Edit `App/Views/RootView.swift`:**

```diff
--- a/App/Views/RootView.swift
+++ b/App/Views/RootView.swift
@@ -53,7 +53,7 @@ struct RootView: View {
         // was made, before any view existed (builds that ended while the app was closed).
         .onChange(of: model.notice?.id, initial: true) {
             if let notice = model.notice {
-                AccessibilityNotification.Announcement(notice.text).post()
+                AccessibilityNotification.Announcement(notice.spokenText).post()
             }
         }
         // Sounds and haptics for new moments come from here only (phase 5 decision D2): both tabs stay alive, so a tab
@@ -103,6 +103,13 @@ struct RootView: View {
             model.appBecameActive()
             await readWebTime()
         }
+        // The next order slides in one second after a delivery; another delivery meanwhile starts the second again.
+        .task(id: model.deliveryCount) {
+            guard model.ordersWait else { return }
+            try? await Task.sleep(for: .seconds(GameModel.nextOrderSeconds))
+            guard !Task.isCancelled else { return }
+            model.nextOrder()
+        }
         // Wakes at the next build end, counted in game time. A new end restarts the task. The loop covers a wake before the
         // end (game time stood still): it waits again. The wait is capped at a minute, because a web reading can move game
         // time forward without changing the end, and the build should not finish late on screen.
```

- [ ] **Step 4: The same tests pass.** Run Step 2's commands again.

Expected tests in each class, 0 failures: GameModelOrderTests 16.

- [ ] **Step 5: Everything passes.** All core tests and all app tests (they can run at the same time).

Expected: core 328, app 494, 0 failures.

- [ ] **Step 6: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git status --short
git add App/Model/GameModel.swift \
  App/Model/Notice.swift \
  App/Views/NoticeBanner.swift \
  App/Views/RootView.swift \
  AppTests/GameModelOrderTests.swift
git commit -m "Orders in the model: handing over, the next card, villagers' lines"
git status --short
```

Expected: only the files of this task, then nothing. Add your harness's attribution lines to the commit.

### Task 8: The model: scenes as a cover, and three leftovers from 5A

**Files:**
- Create: `App/Model/ScenePlay.swift`
- Create (tests): `AppTests/GameModelSceneTests.swift`
- Modify: `App/Feel/ViewSounds.swift`, `App/Model/GameModel.swift`, `App/Views/BoardView.swift`, `App/Views/ContentView.swift`, `App/Views/RootView.swift`, `App/Views/StorageRow.swift`, `App/Views/TownGridView.swift`, `App/Views/TownToolRow.swift`, `App/Views/TownView.swift`
- Modify (tests): `AppTests/GameModelLevelMomentTests.swift`, `AppTests/ViewSoundsTests.swift`

A due scene becomes a cover like the level card (D3, D4). `ScenePlay` holds the scene's lines and where it is. The same change fixes three leftovers of the 5A review: a banner is no longer swallowed under the level card (item 1), one tap no longer makes two sounds when closing a cover releases a jingle (item 3, `closeWasLoud`), and the energy count pulses only once it can be seen (item 4). The last one changes the numbers two existing tests expect (0, then 1 after the cover closes). The board, the town grid and storage say when a drag starts and ends.

- [ ] **Step 1: The tests first.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-08-the-model-scenes-as-a-cover.md --tests`

**Edit `AppTests/GameModelLevelMomentTests.swift`:**

```diff
--- a/AppTests/GameModelLevelMomentTests.swift
+++ b/AppTests/GameModelLevelMomentTests.swift
@@ -324,13 +324,13 @@ final class GameModelLevelMomentTests: XCTestCase {
         XCTAssertEqual(second.lines, ["Energy refilled.", "The Town Hall blueprint is free to build."])
         XCTAssertNotEqual(second.id, first.id)
         XCTAssertNil(model.notice, "the banner still waits")
-        XCTAssertEqual(model.energyPulse, 1)
+        XCTAssertEqual(model.energyPulse, 0, "the second card still covers the energy count")
         model.closeLevelMoment()
         XCTAssertEqual(
             model.notice?.text,
             "Cottage finished! Town level 2! Energy refilled. The Warehouse blueprint is free to build. The Flower basket has arrived. Town level 3! Energy refilled. The Town Hall blueprint is free to build."
         )
-        XCTAssertEqual(model.energyPulse, 2)
+        XCTAssertEqual(model.energyPulse, 1, "one pulse, once the count can be seen")
         XCTAssertFalse(model.isScreenCovered)
     }
 
```

**Create `AppTests/GameModelSceneTests.swift`:**

```swift
import MergevaleCore
import XCTest
@testable import Mergevale

/// Story scenes through the model (phase 5 spec section 5.2): when they start, what waits behind them, and the order of
/// everything that can cover the screen.
@MainActor
final class GameModelSceneTests: XCTestCase {
    private var folder: URL!
    private final class Clock {
        var now = Date(timeIntervalSince1970: 3_000_000)
    }
    /// A note center that answers nothing: these tests only look at whether the card asks.
    private final class QuietNotes: NoteCenter {
        func askSystem(then answered: @escaping @MainActor @Sendable () -> Void) {}
        func scheduleIfAllowed(_ notes: [PlannedNote]) {}
        func removeAll() {}
        func readStatus(then answer: @escaping @MainActor @Sendable (NotesStatus) -> Void) {}
    }
    private let clock = Clock()
    private let frame = Item(chain: .lumber, tier: 5)
    private let wall = Item(chain: .lumber, tier: 6)

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: folder)
    }

    // MARK: Helpers

    private var saveURL: URL { folder.appendingPathComponent("save.json") }

    /// A model on `state` with the story on. The scenes in `state` that were seen stay seen.
    private func makeModel(_ state: GameState, notes: NoteCenter? = nil) throws -> GameModel {
        try JSONEncoder().encode(state).write(to: saveURL)
        let clock = self.clock
        let model = GameModel(saveURL: saveURL, clock: { clock.now }, notes: notes)
        model.beginStory()
        return model
    }

    private func saved() throws -> GameState {
        try JSONDecoder().decode(GameState.self, from: Data(contentsOf: saveURL))
    }

    /// A new game that has seen every scene except `unseen`.
    private func game(unseen: Set<StoryScene>) -> GameState {
        var g = GameState.newGame()
        g.story.seen = Set(StoryScene.allCases).subtracting(unseen)
        return g
    }

    private func parts(_ kind: BuildingKind) -> [Item] {
        Catalog.building(kind).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
    }

    /// Puts a blueprint of `kind` at `origin` with its first `partsIn` parts in and the rest in storage.
    private func addBlueprint(_ kind: BuildingKind, at origin: Coord, partsIn: Int, to g: inout GameState) {
        g.storage = parts(kind)
        guard case .placed = g.placeBlueprint(kind, at: origin) else { return XCTFail("the blueprint did not fit") }
        for _ in 0..<partsIn { _ = g.addPart(fromStorage: 0, now: clock.now) }
    }

    /// Taps through the scene on screen to its end.
    private func finishScene(_ model: GameModel) {
        let scene = model.playingScene?.scene
        for _ in 0..<20 where model.playingScene?.scene == scene { model.advanceScene() }
    }

    // MARK: Playing a scene

    func testAFreshGameOpensWithTheArrivalScene() throws {
        let model = try makeModel(.newGame())
        XCTAssertEqual(model.playingScene?.scene, .arrival)
        XCTAssertEqual(model.playingScene?.beat.text, "I printed the town. You build it.")
        XCTAssertTrue(model.isScreenCovered)
    }

    func testNoSceneStartsBeforeTheStoryIsOn() throws {
        try JSONEncoder().encode(GameState.newGame()).write(to: saveURL)
        let model = GameModel(saveURL: saveURL)
        model.catchUp()
        XCTAssertNil(model.playingScene)
        XCTAssertFalse(model.isScreenCovered)
    }

    func testTapsGoThroughTheLinesAndTheEndCountsAsSeen() throws {
        let model = try makeModel(.newGame())
        model.advanceScene()
        XCTAssertEqual(model.playingScene?.index, 1)
        XCTAssertFalse(try saved().story.seen.contains(.arrival), "a scene cut short by closing the app plays again")
        model.advanceScene()
        XCTAssertEqual(model.playingScene?.isAtLastBeat, true)
        model.advanceScene()
        XCTAssertNil(model.playingScene)
        XCTAssertTrue(try saved().story.seen.contains(.arrival))
        XCTAssertFalse(model.isScreenCovered)
    }

    func testSkipEndsTheSceneAndCountsAsSeen() throws {
        let model = try makeModel(.newGame())
        model.skipScene()
        XCTAssertNil(model.playingScene)
        XCTAssertTrue(try saved().story.seen.contains(.arrival))
        model.catchUp()
        XCTAssertNil(model.playingScene, "each scene plays once")
    }

    func testScenesDueTogetherPlayOneAfterAnotherInTheTablesOrder() throws {
        var g = game(unseen: [.bakerArrives, .welcomeBack])
        addBlueprint(.cottage, at: Coord(1, 6), partsIn: 4, to: &g)
        let model = try makeModel(g)
        XCTAssertEqual(model.playingScene?.scene, .welcomeBack)
        finishScene(model)
        XCTAssertEqual(model.playingScene?.scene, .bakerArrives)
        finishScene(model)
        XCTAssertNil(model.playingScene)
    }

    func testTheFirstTopPieceIsNamedAndItsBannerComesAfterTheScene() throws {
        var g = game(unseen: [.firstTopPiece])
        g.board[Coord(1, 1)] = .item(frame)
        g.board[Coord(2, 1)] = .item(frame)
        let model = try makeModel(g)
        model.drop(from: Coord(1, 1), to: Coord(2, 1))
        XCTAssertEqual(model.playingScene?.beat.text, "That Timber wall goes straight to the cottage plan.")
        XCTAssertNil(model.notice, "it would time out behind the scene")
        finishScene(model)
        XCTAssertEqual(model.notice?.text, "Timber wall is ready for the town.")
    }

    // MARK: What a scene waits for

    func testASceneWaitsForADragToEnd() throws {
        var g = game(unseen: [.bakerArrives])
        addBlueprint(.cottage, at: Coord(1, 6), partsIn: 3, to: &g)
        let model = try makeModel(g)
        model.setDragging(true)
        model.dropPart(0, on: Coord(1, 6))
        XCTAssertTrue(model.state.town.buildings[0].isFinished)
        XCTAssertNil(model.playingScene)
        model.setDragging(false)
        XCTAssertEqual(model.playingScene?.scene, .bakerArrives)
    }

    func testASceneWaitsForASheetToClose() throws {
        var g = game(unseen: [.arrival])
        g.story.hasMerged = true
        try JSONEncoder().encode(g).write(to: saveURL)
        let model = GameModel(saveURL: saveURL)
        model.setCovered(true)
        model.beginStory()
        XCTAssertNil(model.playingScene)
        model.setCovered(false)
        XCTAssertEqual(model.playingScene?.scene, .arrival)
    }

    func testAVillagersLineGoesBackInTheQueueForAScene() throws {
        var g = game(unseen: [.firstTopPiece])
        g.story.hasMerged = true
        g.board[Coord(1, 1)] = .item(frame)
        g.board[Coord(2, 1)] = .item(frame)
        let model = try makeModel(g)
        XCTAssertEqual(model.notice?.kind, .villager(.mavis))
        g = model.state
        model.tapOrder(try XCTUnwrap(g.orders.open.first).id)
        model.setCovered(true)
        model.drop(from: Coord(1, 1), to: Coord(2, 1))
        model.tapOrder(try XCTUnwrap(g.orders.open.first).id)
        model.setCovered(false)
        XCTAssertEqual(model.playingScene?.scene, .firstTopPiece)
        XCTAssertNil(model.notice)
        finishScene(model)
        XCTAssertEqual(model.notice?.kind, .villager(.mavis))
    }

    // MARK: The order of everything

    /// The last part of the second cottage reaches no level, so this is the case of spec section 5.2: Otto's scene first,
    /// then the notes card, then the banner.
    func testTheSceneComesBeforeTheNotesCardAndTheBannerComesLast() throws {
        var g = game(unseen: [.secondCottageStarted])
        addBlueprint(.cottage, at: Coord(1, 6), partsIn: 4, to: &g)
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 3, to: &g)
        let model = try makeModel(g, notes: QuietNotes())
        model.tapStorage(0)
        model.tapTownTile(Coord(4, 6))
        XCTAssertEqual(model.playingScene?.scene, .secondCottageStarted)
        XCTAssertFalse(model.isAskingAboutNotes)
        finishScene(model)
        XCTAssertTrue(model.isAskingAboutNotes)
        XCTAssertNil(model.notice)
        model.answerNotesAsk(yes: false)
        XCTAssertFalse(model.isAskingAboutNotes)
        XCTAssertEqual(model.notice?.text, "The cottage is being built. Ready in 15 min.")
    }

    func testTheLevelCardComesBeforeTheScene() throws {
        var g = game(unseen: [.gardenerArrives])
        addBlueprint(.cottage, at: Coord(1, 6), partsIn: 4, to: &g)
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        clock.now += Catalog.building(.cottage).buildSeconds + 1
        g.catchUp(now: clock.now)
        addBlueprint(.cottage, at: Coord(0, 0), partsIn: 4, to: &g)
        let model = try makeModel(g)
        XCTAssertNil(model.playingScene)
        clock.now += Catalog.building(.cottage).buildSeconds + 1
        model.catchUp()
        XCTAssertEqual(model.levelMoment?.level, 2)
        XCTAssertNil(model.playingScene)
        let pulse = model.energyPulse
        model.closeLevelMoment()
        XCTAssertEqual(model.playingScene?.scene, .gardenerArrives)
        XCTAssertEqual(model.energyPulse, pulse, "the energy count is still covered")
        XCTAssertNil(model.notice)
        finishScene(model)
        XCTAssertEqual(model.energyPulse, pulse + 1)
        XCTAssertEqual(model.notice?.text.hasPrefix("Cottage finished! Town level 2!"), true)
    }

    func testClosingTheLevelCardOntoAHeldMomentIsLoud() throws {
        var g = game(unseen: [])
        addBlueprint(.cottage, at: Coord(1, 6), partsIn: 4, to: &g)
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        clock.now += Catalog.building(.cottage).buildSeconds + 1
        g.catchUp(now: clock.now)
        addBlueprint(.cottage, at: Coord(0, 0), partsIn: 4, to: &g)
        let model = try makeModel(g)
        model.setCovered(true)
        clock.now += Catalog.building(.cottage).buildSeconds + 1
        model.catchUp()
        model.setCovered(false)
        XCTAssertNotNil(model.levelMoment)
        XCTAssertTrue(model.closeWasLoud, "the level card's own jingle plays as the sheet closes")
        model.closeLevelMoment()
        XCTAssertTrue(model.closeWasLoud, "the finished cottage's jingle waited behind the card")
        model.setCovered(true)
        model.setCovered(false)
        XCTAssertFalse(model.closeWasLoud)
    }

    func testStartOverPlaysTheArrivalAgain() throws {
        let model = try makeModel(.newGame())
        finishScene(model)
        model.setCovered(true)
        model.newGame()
        XCTAssertNil(model.playingScene, "Settings is still open")
        model.setCovered(false)
        XCTAssertEqual(model.playingScene?.scene, .arrival)
    }
}
```

**Edit `AppTests/ViewSoundsTests.swift`:**

```diff
--- a/AppTests/ViewSoundsTests.swift
+++ b/AppTests/ViewSoundsTests.swift
@@ -27,6 +27,15 @@ final class ViewSoundsTests: XCTestCase {
         XCTAssertEqual(player.played, [.button, .sheetOpen, .sheetClose])
     }
 
+    func testASheetThatClosesOnAMomentWithItsOwnSoundStaysQuiet() {
+        sounds.playCover(open: true, closeWasLoud: true)
+        XCTAssertEqual(player.played, [.sheetOpen], "opening always sounds")
+        sounds.playCover(open: false, closeWasLoud: true)
+        XCTAssertEqual(player.played, [.sheetOpen])
+        sounds.playCover(open: false, closeWasLoud: false)
+        XCTAssertEqual(player.played, [.sheetOpen, .sheetClose])
+    }
+
     func testNothingPlaysWhileSoundEffectsIsOff() {
         settings.soundEffects = false
         sounds.play(.button)
```

- [ ] **Step 2: See them fail.** `xcodegen generate -q`, then app tests `GameModelLevelMomentTests`, `GameModelSceneTests`, `ViewSoundsTests`.

Expected: the build fails; one of the errors is `value of type 'GameModel' has no member 'playingScene'`.

- [ ] **Step 3: The code.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-08-the-model-scenes-as-a-cover.md --code`

**Edit `App/Feel/ViewSounds.swift`:**

```diff
--- a/App/Feel/ViewSounds.swift
+++ b/App/Feel/ViewSounds.swift
@@ -17,6 +17,16 @@ struct ViewSounds {
         player.play(name)
     }
 
+    /// The sound of a sheet or menu opening or closing. A close that let a held moment or the level card play its own sound
+    /// (`GameModel.closeWasLoud`) makes none, so one tap still makes one sound.
+    func playCover(open: Bool, closeWasLoud: Bool) {
+        if open {
+            play(.sheetOpen)
+        } else if !closeWasLoud {
+            play(.sheetClose)
+        }
+    }
+
     /// Plays the music loop while the app is in front (`inFront`) and the Music switch is on, and stops it otherwise
     /// (phase 5 spec section 4.3). With no loop in the app (5A, contract D10) it does nothing at all, so the audio
     /// session is never set up for music that does not exist.
```

**Edit `App/Model/GameModel.swift`:**

```diff
--- a/App/Model/GameModel.swift
+++ b/App/Model/GameModel.swift
@@ -78,7 +78,8 @@ final class GameModel {
     /// `caughtUpNow()` and cleared when the action ends (`endAction()`), so it never reaches a later, unrelated banner.
     @ObservationIgnored private var catchUpText: String?
     /// True while something covers the screen: the Shop sheet, the Build menu or the Start over question (the views say so
-    /// through `setCovered`), the notes card, the system's prompt after it, or the level card (phase 5 decision D4). Every
+    /// through `setCovered`), the notes card, the system's prompt after it, the level card (phase 5 decision D4) or a story
+    /// scene. Every
     /// catch-up then (one with no tap, like a build ending, and the one before an action) keeps its news in `heldNews`
     /// instead of showing it under the cover, where it would time out unseen. Worked out in `updateCover`.
     @ObservationIgnored private var isCovered = false
@@ -110,6 +111,17 @@ final class GameModel {
     /// Story orders that just arrived and whose line has not been in the banner yet, oldest first. Each line waits until no
     /// other banner shows (phase 5 spec section 5.1).
     @ObservationIgnored private var waitingLines: [Order] = []
+    /// The story scene on screen, nil when none plays (phase 5 spec section 5.2). It covers the screen like the level card.
+    private(set) var playingScene: ScenePlay?
+    /// True while a piece, a building or a stored piece is being dragged, so no scene starts in the middle of it.
+    @ObservationIgnored private var isDragging = false
+    /// True when the notes card is due but the level card or a scene comes first (phase 5 spec section 5.2).
+    @ObservationIgnored private var notesAskWaits = false
+    /// True when a level card that refilled energy closed but something still covers the energy count.
+    @ObservationIgnored private var pulseWaits = false
+    /// True when the cover that just closed let something with its own sound go: a held moment or a level card. The view
+    /// that closed it then plays no closing sound, so one tap still makes one sound.
+    @ObservationIgnored private(set) var closeWasLoud = false
 
     @ObservationIgnored private var rng: SeededRNG
     private let saveURL: URL
@@ -236,7 +248,10 @@ final class GameModel {
         unseenSentCount = 0
         emptyPlaces = []
         waitingLines = []
-        // The level card no longer covers the screen. Nothing waits any more, so this only works out the cover again.
+        playingScene = nil
+        notesAskWaits = false
+        pulseWaits = false
+        // Neither the level card nor a scene covers the screen any more.
         updateCover()
         save()
         endAction()
@@ -257,29 +272,36 @@ final class GameModel {
         updateCover()
     }
 
-    /// The level card closed: its Continue button, a tap or the escape gesture (phase 5 spec section 4.1). A refill pulses
-    /// the energy count now that it can be seen (decision D5), and what waited behind the card follows: a level card that
-    /// waited, or the feel events and the banner.
+    /// The level card closed: its Continue button, a tap or the escape gesture (phase 5 spec section 4.1). What waited behind
+    /// the card follows (`updateCover`). A refill pulses the energy count once it can be seen (decision D5).
     func closeLevelMoment() {
         guard let moment = levelMoment else { return }
         levelMoment = nil
-        if moment.energyRefilled {
-            energyPulse += 1
-        }
+        pulseWaits = pulseWaits || moment.energyRefilled
         updateCover()
     }
 
-    /// Works out `isCovered` (and its observed copy `isScreenCovered`) from the views, the notes card, the system prompt
-    /// and the level card. A level that waited behind another cover becomes the card first (decision D4), and the news
-    /// keeps waiting behind it. When nothing covers the screen any more, the feel events that waited are logged and the
-    /// news that waited is told, so the sound, the haptic and the banner come together (phase 5 decision D3).
+    /// Works out `isCovered` (and its observed copy `isScreenCovered`) from the views, the notes card, the system prompt,
+    /// the level card and the story scene. When the screen is free, the next thing that waited takes it, in the order of
+    /// phase 5 spec section 5.2: a level card, then the scenes that are due, then the notes card. When nothing covers the
+    /// screen any more, the feel events that waited are logged and the news that waited is told, so the sound, the haptic
+    /// and the banner come together (phase 5 decision D3).
     private func updateCover() {
-        let otherCover = viewCovered || isAskingAboutNotes || awaitingSystemAnswer
-        if !otherCover, levelMoment == nil, let waiting = heldLevel {
-            heldLevel = nil
-            levelMoment = waiting
+        closeWasLoud = false
+        if !viewCovered, !isAskingAboutNotes, !awaitingSystemAnswer, levelMoment == nil, playingScene == nil {
+            if let waiting = heldLevel {
+                heldLevel = nil
+                levelMoment = waiting
+                closeWasLoud = true
+            } else if storyIsOn, let due = state.dueScene {
+                // A drag holds it back: `setDragging(false)` looks again.
+                if !isDragging { play(due) }
+            } else if notesAskWaits {
+                notesAskWaits = false
+                isAskingAboutNotes = true
+            }
         }
-        let covered = otherCover || levelMoment != nil
+        let covered = viewCovered || isAskingAboutNotes || awaitingSystemAnswer || levelMoment != nil || playingScene != nil
         if covered, !isCovered {
             noticeIDAtCover = notice?.id
         }
@@ -288,8 +310,13 @@ final class GameModel {
             isScreenCovered = covered
         }
         guard !covered else { return }
+        if pulseWaits {
+            pulseWaits = false
+            energyPulse += 1
+        }
         let feelsThatWaited = heldFeels
         heldFeels = []
+        closeWasLoud = !FeelSound.cues(for: feelsThatWaited).isEmpty
         emit(feelsThatWaited)
         if let text = heldNews {
             heldNews = nil
@@ -311,6 +338,59 @@ final class GameModel {
         }
     }
 
+    // MARK: Story scenes
+
+    /// Puts `scene` on screen. Good news in the banner would time out unseen behind it, so it waits with the other held news,
+    /// and a villager's line goes back to the front of its queue.
+    private func play(_ scene: StoryScene) {
+        guard let play = ScenePlay(scene, in: state) else {
+            // No lines for it: it counts as seen, so the scenes after it still play.
+            state.markSeen(scene)
+            return
+        }
+        playingScene = play
+        guard let shown = notice, shown.kind.isGoodNews else { return }
+        notice = nil
+        if case .villager(let villager) = shown.kind {
+            waitingLines = state.orders.open.filter { $0.villager == villager } + waitingLines
+        } else {
+            heldNews = joinedOptional(heldNews, shown.text)
+        }
+    }
+
+    /// A tap on the scene: the next line, or the end of the scene after its last one.
+    func advanceScene() {
+        guard var play = playingScene else { return }
+        if play.advance() {
+            playingScene = play
+        } else {
+            endScene()
+        }
+    }
+
+    /// Skip, or the escape gesture: the scene ends here and counts as seen.
+    func skipScene() {
+        endScene()
+    }
+
+    /// The scene is over: it is marked as seen and saved, so it never plays again, and what waited behind it follows.
+    private func endScene() {
+        guard let play = playingScene else { return }
+        playingScene = nil
+        state.markSeen(play.scene)
+        save()
+        updateCover()
+    }
+
+    /// Called by the board, the town grid and the storage row when a drag starts (`true`) and ends or is cancelled (`false`).
+    func setDragging(_ dragging: Bool) {
+        guard dragging != isDragging else { return }
+        isDragging = dragging
+        if !dragging {
+            updateCover()
+        }
+    }
+
     // MARK: Orders
 
     /// Turns the story on: the orders, the scenes and the tutorial (phase 5 spec sections 5.1 to 5.4). RootView calls it once
@@ -322,14 +402,15 @@ final class GameModel {
     }
 
     /// Runs at the end of every action and catch-up. The text that a later banner of the same action would have followed is
-    /// used up, and once the story is on, the orders are brought up to date with what the action changed.
+    /// used up, and once the story is on, the orders are brought up to date with what the action changed and a scene that is
+    /// due now starts.
     private func endAction() {
         catchUpText = nil
         guard storyIsOn else { return }
         if !ordersWait {
             refreshOrders()
         }
-        showWaitingLine()
+        updateCover()
     }
 
     /// Makes the orders that are due (`GameState.refreshOrders`) and saves them. A story order that just opened puts its
@@ -843,11 +924,16 @@ final class GameModel {
     // MARK: Notes
 
     /// Opens the notes card the first time energy runs out or a timed build starts (phase 4 spec section 3). It asks once
-    /// ever: the answer is kept in the settings store. With no note center, or while another cover is open, it does not
-    /// ask; it asks the next time one of the two happens.
+    /// ever: the answer is kept in the settings store. Behind the level card or a story scene it waits its turn (phase 5 spec
+    /// section 5.2). With no note center, or while a sheet is open, it does not ask; it asks the next time one of the two
+    /// happens.
     private func askAboutNotesIfDue() {
-        guard notes != nil, !isAskingAboutNotes, !isCovered,
+        guard notes != nil, !isAskingAboutNotes, !viewCovered, !awaitingSystemAnswer,
               settings.object(forKey: Self.notesAskedKey) as? Bool != true else { return }
+        if levelMoment != nil || playingScene != nil || (storyIsOn && state.dueScene != nil) {
+            notesAskWaits = true
+            return
+        }
         isAskingAboutNotes = true
         updateCover()
     }
@@ -1130,10 +1216,15 @@ final class GameModel {
 
     /// Shows a banner. While an action runs, the text the action's catch-up showed comes first, joined with a space, and is
     /// then used up: a finish or a milestone is told once, so a later banner of the action must not drop it, and a second
-    /// banner must not repeat it. The kind is the banner's own, so a refusal stays `.notAllowed`.
+    /// banner must not repeat it. The kind is the banner's own, so a refusal stays `.notAllowed`. Good news behind the level
+    /// card or a scene would time out unseen, so it waits with the other held news.
     private func show(_ kind: Notice.Kind, _ text: String) {
         let full = catchUpText.map { "\($0) \(text)" } ?? text
         catchUpText = nil
+        if kind.isGoodNews, levelMoment != nil || playingScene != nil {
+            heldNews = joinedOptional(heldNews, full)
+            return
+        }
         noticeCount += 1
         notice = Notice(id: noticeCount, kind: kind, text: full)
     }
```

**Create `App/Model/ScenePlay.swift`:**

```swift
import MergevaleCore

/// A story scene on screen and the line it is at (phase 5 spec section 5.2).
struct ScenePlay: Equatable, Identifiable {
    let scene: StoryScene
    let place: StoryText.Place
    /// The villagers on stage, in the order they stand.
    let cast: [Villager]
    /// The lines, with the piece they name filled in.
    let beats: [StoryText.Beat]
    /// The line showing now, from 0.
    private(set) var index = 0

    /// `scene` from its first line, or nil when the text file has no lines for it, so a scene can never get stuck.
    init?(_ scene: StoryScene, in state: GameState, text: StoryText = .chapter1) {
        let beats = text.beats(for: scene, in: state)
        guard let written = text.scenes[scene.rawValue], !beats.isEmpty else { return nil }
        self.scene = scene
        place = written.place
        cast = written.cast
        self.beats = beats
    }

    var id: StoryScene { scene }
    var beat: StoryText.Beat { beats[index] }
    var isAtLastBeat: Bool { index == beats.count - 1 }

    /// Goes on to the next line. False at the last one, where the scene ends instead.
    mutating func advance() -> Bool {
        guard !isAtLastBeat else { return false }
        index += 1
        return true
    }
}
```

**Edit `App/Views/BoardView.swift`:**

```diff
--- a/App/Views/BoardView.swift
+++ b/App/Views/BoardView.swift
@@ -66,6 +66,10 @@ struct BoardView: View {
             wiggles[pair.first, default: 0] += 1
             wiggles[pair.second, default: 0] += 1
         })
+        // No story scene starts in the middle of a drag (phase 5 spec section 5.2).
+        .onChange(of: drag != nil) { _, dragging in
+            model.setDragging(dragging)
+        }
         .onAppear {
             visible = true
             cursor = model.feels.last?.id ?? cursor
```

**Edit `App/Views/ContentView.swift`:**

```diff
--- a/App/Views/ContentView.swift
+++ b/App/Views/ContentView.swift
@@ -57,7 +57,7 @@ struct ContentView: View {
         // sound; the gear itself plays none, so one tap is one sound (contract D12).
         .onChange(of: showingSettings) { _, open in
             model.setCovered(open)
-            sounds.play(open ? .sheetOpen : .sheetClose)
+            sounds.playCover(open: open, closeWasLoud: model.closeWasLoud)
         }
     }
 }
```

**Edit `App/Views/RootView.swift`:**

```diff
--- a/App/Views/RootView.swift
+++ b/App/Views/RootView.swift
@@ -90,9 +90,10 @@ struct RootView: View {
             sounds.updateMusic(inFront: scenePhase != .background)
         }
         // Continue on the level card, a tap on it or the escape gesture closes it: one button sound (contract D12). A card
-        // that gives way straight to the next one plays the level sound instead, from `FeelDirector`.
+        // that gives way straight to the next one plays the level sound instead, from `FeelDirector`, and so does a moment
+        // that waited behind it.
         .onChange(of: model.levelMoment?.id) { old, new in
-            if old != nil, new == nil {
+            if old != nil, new == nil, !model.closeWasLoud {
                 sounds.play(.button)
             }
         }
```

**Edit `App/Views/StorageRow.swift`:**

```diff
--- a/App/Views/StorageRow.swift
+++ b/App/Views/StorageRow.swift
@@ -32,6 +32,10 @@ struct StorageRow: View {
         .frame(maxWidth: .infinity, alignment: .leading)
         .background { FrostedPanel(cornerRadius: 16, shadowRadius: 6, shadowY: 3) }
         .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
+        // No story scene starts in the middle of a drag (phase 5 spec section 5.2).
+        .onChange(of: drag != nil) { _, dragging in
+            model.setDragging(dragging)
+        }
     }
 
     /// The line above the slots, for example "Storage 9 of 16".
```

**Edit `App/Views/TownGridView.swift`:**

```diff
--- a/App/Views/TownGridView.swift
+++ b/App/Views/TownGridView.swift
@@ -38,6 +38,10 @@ struct TownGridView: View {
             .onAppear { tileSide = side }
             .onChange(of: side) { _, new in tileSide = new }
         }
+        // No story scene starts in the middle of a drag (phase 5 spec section 5.2).
+        .onChange(of: buildingDrag != nil) { _, dragging in
+            model.setDragging(dragging)
+        }
     }
 
     // MARK: Ground and roads
```

**Edit `App/Views/TownToolRow.swift`:**

```diff
--- a/App/Views/TownToolRow.swift
+++ b/App/Views/TownToolRow.swift
@@ -37,7 +37,7 @@ struct TownToolRow: View {
         // sound; Build and the menu's buttons play none of their own, so one tap is one sound (contract D12).
         .onChange(of: choosingBuilding) { _, open in
             model.setCovered(open)
-            sounds.play(open ? .sheetOpen : .sheetClose)
+            sounds.playCover(open: open, closeWasLoud: model.closeWasLoud)
         }
     }
 
```

**Edit `App/Views/TownView.swift`:**

```diff
--- a/App/Views/TownView.swift
+++ b/App/Views/TownView.swift
@@ -60,7 +60,7 @@ struct TownView: View {
         // their sound; the Shop button itself plays none, so one tap is one sound (contract D12).
         .onChange(of: showingShop) { _, open in
             model.setCovered(open)
-            sounds.play(open ? .sheetOpen : .sheetClose)
+            sounds.playCover(open: open, closeWasLoud: model.closeWasLoud)
         }
         // Coins fly and buildings settle only for what happens while the town is on screen (phase 5 decision D9).
         .onAppear {
```

- [ ] **Step 4: The same tests pass.** Run Step 2's commands again.

Expected tests in each class, 0 failures: GameModelLevelMomentTests 12, GameModelSceneTests 13, ViewSoundsTests 7.

- [ ] **Step 5: Everything passes.** All core tests and all app tests (they can run at the same time).

Expected: core 328, app 508, 0 failures.

- [ ] **Step 6: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git status --short
git add App/Feel/ViewSounds.swift \
  App/Model/GameModel.swift \
  App/Model/ScenePlay.swift \
  App/Views/BoardView.swift \
  App/Views/ContentView.swift \
  App/Views/RootView.swift \
  App/Views/StorageRow.swift \
  App/Views/TownGridView.swift \
  App/Views/TownToolRow.swift \
  App/Views/TownView.swift \
  AppTests/GameModelLevelMomentTests.swift \
  AppTests/GameModelSceneTests.swift \
  AppTests/ViewSoundsTests.swift
git commit -m "Scenes as a cover in the model; held banners, one sound per tap, the pulse waits"
git status --short
```

Expected: only the files of this task, then nothing. Add your harness's attribution lines to the commit.

### Task 9: Draft art in the build, portraits, and Len in the Shop

**Files:**
- Create: `App/Views/VillagerPortrait.swift`, `tools/art/draft_catalog.py`
- Create (tests): `AppTests/StoryArtTests.swift`
- Modify: `App/Model/ArtNames.swift`, `App/Model/GameModel.swift`, `App/Views/NoticeBanner.swift`, `App/Views/Palette.swift`, `App/Views/ShopSheet.swift`, `project.yml`

`tools/art/draft_catalog.py` collects the drafts of ART-01 to ART-01c into `build/art/DraftArt.xcassets`, and `project.yml` lists that folder as an optional source, so a Mac with the drafts shows them and a clone builds without (D13). `VillagerHead` and `VillagerFigure` draw a villager, with a stand-in when the picture is missing. The banner shows the speaker's head, a villager's line stays 2 seconds longer, and Len's head stands beside the Shop's title once he is in town.

- [ ] **Step 1: The tests first.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-09-draft-art-in-the-build-portraits.md --tests`

**Create `AppTests/StoryArtTests.swift`:**

```swift
import MergevaleCore
import SwiftUI
import UIKit
import XCTest
@testable import Mergevale

/// The story pictures, their names, and what shows without them (phase 5 spec section 9.2).
@MainActor
final class StoryArtTests: XCTestCase {
    func testEveryStoryPictureHasItsOwnName() {
        XCTAssertEqual(ArtNames.portrait(.mavis), "villager-mavis")
        XCTAssertEqual(ArtNames.head(.bryn, .worried), "villager-bryn-worried")
        XCTAssertEqual(ArtNames.storyPlace(.meadow), "scene-crossroads")
        XCTAssertEqual(ArtNames.storyPlace(.townHall), "scene-townhall-steps")
        XCTAssertEqual(ArtNames.story.count, 28, "six villagers with a figure and three faces, two places and two papers")
        XCTAssertEqual(Set(ArtNames.story).count, 28)
        XCTAssertTrue(Set(ArtNames.story).isDisjoint(with: SceneKind.allCases.map(ArtNames.scene)))
    }

    /// The drafts are in the build only on a Mac that has them, so without any this is skipped, not failed. With some, all
    /// must be there: a missing one would show a letter beside finished pictures.
    func testAllOrNoneOfTheStoryPicturesAreBundled() throws {
        let missing = ArtNames.story.filter { UIImage(named: $0) == nil }
        try XCTSkipIf(missing.count == ArtNames.story.count, "This build has no story art (tools/art/draft_catalog.py)")
        XCTAssertEqual(missing, [])
    }

    func testEachVillagerHasTheirOwnTint() {
        let tints = Villager.allCases.map { UIColor(Palette.villagerTint($0)) }
        XCTAssertEqual(Set(tints).count, Villager.allCases.count)
    }

    func testAVillagersLineStaysLongerThanANoticeOfTheSameLength() {
        let text = "One Plank, please. The innkeeper's reply shelf has given way again."
        let line = Notice(id: 1, kind: .villager(.mavis), text: text)
        let news = Notice(id: 2, kind: .townNews, text: text)
        XCTAssertEqual(GameModel.noticeSeconds(for: news), GameModel.noticeSeconds(for: text))
        XCTAssertEqual(GameModel.noticeSeconds(for: line), GameModel.noticeSeconds(for: text) + 2)
    }

    func testLenKeepsTheShopFromTheSecondCottageOn() {
        var g = GameState.newGame()
        XCTAssertNil(ShopSheet.keeper(in: g))
        let now = Date(timeIntervalSince1970: 3_000_000)
        for (n, x) in [1, 4].enumerated() {
            g.storage = Catalog.building(.cottage).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
            _ = g.placeBlueprint(.cottage, at: Coord(x, 6))
            for _ in 0..<4 { _ = g.addPart(fromStorage: 0, now: now) }
            if n == 0 { XCTAssertNil(ShopSheet.keeper(in: g)) }
        }
        XCTAssertNil(ShopSheet.keeper(in: g), "the second cottage is still being built")
        g.catchUp(now: now.addingTimeInterval(901))
        XCTAssertEqual(ShopSheet.keeper(in: g), .len)
    }
}
```

- [ ] **Step 2: See them fail.** `xcodegen generate -q`, then app tests `StoryArtTests`.

Expected: the build fails; one of the errors is `cannot find 'StoryArt' in scope`.

- [ ] **Step 3: The code.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-09-draft-art-in-the-build-portraits.md --code`

**Edit `App/Model/ArtNames.swift`:**

```diff
--- a/App/Model/ArtNames.swift
+++ b/App/Model/ArtNames.swift
@@ -4,7 +4,7 @@ import MergevaleCore
 /// The names of the pictures in the asset catalog (`App/Resources/Assets.xcassets/Art`).
 /// A piece is `piece-<chain>-<tier>`, a generator is `generator-<chain>`, a building is `building-<kind>`, there is one
 /// `coin`, one `energy` bolt and one bread basket, and the board and the town share one scene, the lumberyard, the
-/// quarry or the meadow.
+/// quarry or the meadow. The story's pictures have fixed names too, but may be missing from a build (`StoryArt`).
 enum ArtNames {
     static func item(_ item: Item) -> String {
         "piece-\(item.chain.rawValue)-\(item.tier)"
@@ -56,4 +56,35 @@ enum ArtNames {
         case .meadow: return "scene-meadow"
         }
     }
+
+    // MARK: Story (phase 5 spec section 9.2)
+
+    /// A villager from the waist up, for the scenes.
+    static func portrait(_ villager: Villager) -> String {
+        "villager-\(villager.rawValue)"
+    }
+
+    /// A villager's head with one of its three faces.
+    static func head(_ villager: Villager, _ face: StoryText.Face) -> String {
+        "villager-\(villager.rawValue)-\(face.rawValue)"
+    }
+
+    /// The picture behind a story scene.
+    static func storyPlace(_ place: StoryText.Place) -> String {
+        switch place {
+        case .meadow: return "scene-crossroads"
+        case .townHall: return "scene-townhall-steps"
+        }
+    }
+
+    /// The blank paper the poster's words are set on.
+    static let posterPaper = "poster-paper"
+
+    /// The second poster, folded, with a pencil ring around an empty line.
+    static let foldedPoster = "poster-folded"
+
+    /// Every story picture, for the tool that collects the drafts and the test that looks for them.
+    static let story: [String] = Villager.allCases.flatMap { villager in
+        [portrait(villager)] + StoryText.Face.allCases.map { head(villager, $0) }
+    } + StoryText.Place.allCases.map(storyPlace) + [posterPaper, foldedPoster]
 }
```

**Edit `App/Model/GameModel.swift`:**

```diff
--- a/App/Model/GameModel.swift
+++ b/App/Model/GameModel.swift
@@ -23,6 +23,15 @@ final class GameModel {
         let extra = Double(max(0, text.count - 40) / 40)
         return min(noticeSeconds + extra, longestNoticeSeconds)
     }
+    /// How much longer a villager's line stays: it is read, not glanced at.
+    static let lineExtraSeconds: Double = 2
+
+    /// How long `notice` stays: by its text, and `lineExtraSeconds` more for a villager's line.
+    static func noticeSeconds(for notice: Notice) -> Double {
+        let seconds = noticeSeconds(for: notice.text)
+        if case .villager = notice.kind { return seconds + lineExtraSeconds }
+        return seconds
+    }
     /// What the next tap on the town grid does.
     private(set) var townMode: TownMode = .idle
     /// True while the game's own card asks whether to send notes (phase 4 spec section 5.2).
```

**Edit `App/Views/NoticeBanner.swift`:**

```diff
--- a/App/Views/NoticeBanner.swift
+++ b/App/Views/NoticeBanner.swift
@@ -1,7 +1,8 @@
 import SwiftUI
 
 /// The notice just above the board: a gold gradient for good news, dark for a problem. The board view keeps its space, so
-/// the board does not jump. It clears itself after `GameModel.noticeSeconds(for:)`, longer for a longer text. Both screens
+/// the board does not jump. A villager's line shows their portrait in place of the icon. It clears itself after
+/// `GameModel.noticeSeconds(for:)`, longer for a longer text. Both screens
 /// hold one, so `RootView` posts the VoiceOver announcement once for a new notice instead of each banner doing it.
 struct NoticeBanner: View {
     let notice: Notice?
@@ -32,7 +33,7 @@ struct NoticeBanner: View {
         .allowsHitTesting(false)
         .task(id: notice?.id) {
             guard let id = notice?.id else { return }
-            try? await Task.sleep(for: .seconds(GameModel.noticeSeconds(for: notice?.text ?? "")))
+            try? await Task.sleep(for: .seconds(notice.map(GameModel.noticeSeconds(for:)) ?? 0))
             guard !Task.isCancelled else { return }
             onExpire(id)
         }
@@ -40,7 +41,7 @@ struct NoticeBanner: View {
 
     private func banner(_ notice: Notice) -> some View {
         let good = notice.kind.isGoodNews
-        return Label(notice.text, systemImage: symbol(for: notice.kind))
+        return Label { Text(notice.text) } icon: { icon(for: notice.kind) }
             .font(Typeface.scaled(Typeface.bold, size: 16, relativeTo: .subheadline))
             .lineLimit(3)
             .minimumScaleFactor(0.7)
@@ -81,6 +82,15 @@ struct NoticeBanner: View {
         }
     }
 
+    /// The speaker's head for a villager's line, the kind's symbol for anything else.
+    @ViewBuilder private func icon(for kind: Notice.Kind) -> some View {
+        if case .villager(let villager) = kind {
+            VillagerHead(villager: villager, side: 36)
+        } else {
+            Image(systemName: symbol(for: kind))
+        }
+    }
+
     private func symbol(for kind: Notice.Kind) -> String {
         switch kind {
         case .readyForTown: return "star.fill"
```

**Edit `App/Views/Palette.swift`:**

```diff
--- a/App/Views/Palette.swift
+++ b/App/Views/Palette.swift
@@ -1,3 +1,4 @@
+import MergevaleCore
 import SwiftUI
 
 /// Every color the board and header use, in one place. Fixed colors, since the app is always Light (the board sits on a
@@ -44,6 +45,21 @@ enum Palette {
     /// The border of the picked cell.
     static let selection = Color(red: 0.90, green: 0.45, blue: 0.10)
 
+    // MARK: Villagers
+
+    /// The soft color behind a villager's head, its own for each, light enough for the ink letter that stands in for a
+    /// missing picture.
+    static func villagerTint(_ villager: Villager) -> Color {
+        switch villager {
+        case .mavis: return Color(hex: 0xCFE0F2)
+        case .tansy: return Color(hex: 0xF6DC9A)
+        case .otto: return Color(hex: 0xD9DDD6)
+        case .ada: return Color(hex: 0xF3CDB6)
+        case .len: return Color(hex: 0xCBE3CF)
+        case .bryn: return Color(hex: 0xE3D3EE)
+        }
+    }
+
     // MARK: Banner
 
     /// Good news: gold, top to bottom, with ink text.
```

**Edit `App/Views/ShopSheet.swift`:**

```diff
--- a/App/Views/ShopSheet.swift
+++ b/App/Views/ShopSheet.swift
@@ -39,8 +39,18 @@ struct ShopSheet: View {
         }
     }
 
+    /// Who keeps the shop: Len, from the day he arrives (phase 5 spec section 2.2, item 8). Nil before.
+    static func keeper(in state: GameState) -> Villager? {
+        state.isInTown(.len) ? .len : nil
+    }
+
     private var header: some View {
         HStack {
+            if let keeper = Self.keeper(in: model.state) {
+                VillagerHead(villager: keeper, side: 44)
+                    .accessibilityElement()
+                    .accessibilityLabel("\(keeper.name) keeps the shop")
+            }
             Text("Shop")
                 .font(Typeface.scaled(Typeface.extraBold, size: 28, relativeTo: .title))
                 .foregroundStyle(Palette.ink)
```

**Create `App/Views/VillagerPortrait.swift`:**

```swift
import MergevaleCore
import SwiftUI
import UIKit

/// Which story pictures are in this build. The art is drafts until Flynn approves it, and drafts are never committed
/// (`tools/art/draft_catalog.py`), so every view that shows one draws a simple stand-in when it is missing.
@MainActor
enum StoryArt {
    /// What was looked up before, so a view redrawn every frame does not search the bundle again.
    private static var known: [String: Bool] = [:]

    /// True when the picture `name` is in the app.
    static func has(_ name: String) -> Bool {
        if let answer = known[name] { return answer }
        let answer = UIImage(named: name) != nil
        known[name] = answer
        return answer
    }
}

/// A villager's head in a round frame, for the order cards, the banner, the poster and the line box of a scene (phase 5
/// spec sections 5.1 and 5.2). Without its picture it shows the first letter of their name. Decorative: the view around it
/// says who it is.
struct VillagerHead: View {
    let villager: Villager
    var face: StoryText.Face = .calm
    /// The frame's width and height, in points.
    let side: CGFloat

    var body: some View {
        let name = ArtNames.head(villager, face)
        Circle()
            .fill(Palette.villagerTint(villager))
            .overlay {
                if StoryArt.has(name) {
                    Image(decorative: name)
                        .resizable()
                        .scaledToFit()
                        .padding(side * 0.04)
                } else {
                    Text(villager.firstName.prefix(1))
                        .font(Typeface.fixed(Typeface.bold, size: side * 0.5))
                        .foregroundStyle(Palette.ink)
                }
            }
            .clipShape(Circle())
            .overlay(Circle().strokeBorder(.white.opacity(0.9), lineWidth: max(1.5, side * 0.04)))
            .frame(width: side, height: side)
            .accessibilityHidden(true)
            .allowsHitTesting(false)
    }
}

/// A villager from the waist up, standing in a scene (phase 5 spec section 5.2). It is as large as the room it gets allows,
/// and stands on the bottom of it, since the picture is cut at the waist. Without its picture a round frame with the first
/// letter stands in. Decorative.
struct VillagerFigure: View {
    let villager: Villager
    /// The stand-in frame's size, in points.
    private let standInSide: CGFloat = 130

    var body: some View {
        let name = ArtNames.portrait(villager)
        Group {
            if StoryArt.has(name) {
                Image(decorative: name)
                    .resizable()
                    .scaledToFit()
            } else {
                VillagerHead(villager: villager, side: standInSide)
                    .padding(.bottom, 34)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}
```

**Edit `project.yml`:**

```diff
--- a/project.yml
+++ b/project.yml
@@ -29,6 +29,10 @@ targets:
           - Info.plist
           # Where each sound came from: kept beside the sounds in the repo, left out of the app.
           - Resources/Sounds/SOURCES.md
+      # The story art drafts, only on a Mac that has them (tools/art/draft_catalog.py). Never committed; a clone without
+      # them builds and shows simple stand-ins.
+      - path: build/art/DraftArt.xcassets
+        optional: true
     info:
       path: App/Info.plist
       properties:
```

**Create `tools/art/draft_catalog.py`:**

```python
#!/usr/bin/env python3
"""Collect the story art drafts into an asset catalog the app build picks up (phase 5B plan, D13).

Reads the character cutouts in build/art/characters/cutout/ (made by tools/art/cutout.py), the two scene backgrounds in
build/art/scenes/ and the two paper pieces in build/art/scenes/cutout/. Writes build/art/DraftArt.xcassets, which
project.yml lists as an optional source: a Mac that has the drafts builds the app with them, and a fresh clone or the CI
builds it without them (the app then draws its own simple stand-ins). Everything here is an AI draft and stays in build/
(never committed). Approved shipping art goes into App/Resources instead, under the same names.

Usage: build/venv/bin/python tools/art/draft_catalog.py
Needs Pillow (installed in build/venv; not a project dependency).
"""
import json
import pathlib
import shutil
import sys

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[2]
ART = ROOT / "build" / "art"
OUT = ART / "DraftArt.xcassets"
VILLAGERS = ["mavis", "tansy", "otto", "ada", "len", "bryn"]
FACES = ["calm", "happy", "worried"]
INFO = {"author": "xcode", "version": 1}


def pictures():
    """Catalog name, source file and the tallest height in pixels worth keeping."""
    cut = ART / "characters" / "cutout"
    for who in VILLAGERS:
        yield f"villager-{who}", cut / f"{who}-portrait.png", 1020
        for face in FACES:
            yield f"villager-{who}-{face}", cut / f"{who}-head-{face}.png", 360
    yield "scene-crossroads", ART / "scenes" / "meadow.png", 1536
    yield "scene-townhall-steps", ART / "scenes" / "townhall-steps.png", 1536
    yield "poster-paper", ART / "scenes" / "cutout" / "poster-paper.png", 1377
    yield "poster-folded", ART / "scenes" / "cutout" / "folded-poster.png", 869


def write_set(name, source, max_height):
    folder = OUT / f"{name}.imageset"
    folder.mkdir(parents=True)
    with Image.open(source) as im:
        if im.height > max_height:
            im = im.resize((round(im.width * max_height / im.height), max_height), Image.LANCZOS)
        if name.startswith("scene-"):
            file = f"{name}.jpg"
            im.convert("RGB").save(folder / file, quality=88)
        else:
            file = f"{name}.png"
            im.save(folder / file, optimize=True)
    # One file for every screen scale: the views size the pictures themselves.
    contents = {"images": [{"filename": file, "idiom": "universal"}], "info": INFO}
    (folder / "Contents.json").write_text(json.dumps(contents, indent=2) + "\n")


def main():
    wanted = list(pictures())
    missing = [str(source.relative_to(ROOT)) for _, source, _ in wanted if not source.exists()]
    if missing:
        sys.exit("Missing drafts, nothing written:\n" + "\n".join(missing))
    if OUT.exists():
        shutil.rmtree(OUT)
    OUT.mkdir(parents=True)
    (OUT / "Contents.json").write_text(json.dumps({"info": INFO}, indent=2) + "\n")
    for name, source, max_height in wanted:
        write_set(name, source, max_height)
    size = sum(f.stat().st_size for f in OUT.rglob("*") if f.is_file())
    print(f"{len(wanted)} pictures, {size / 1_000_000:.1f} MB in {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
```

- [ ] **Step 4: The same tests pass.** Run Step 2's commands again.

Expected tests in each class, 0 failures: StoryArtTests 5.

- [ ] **Step 4b: Make the draft catalog on this Mac.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && build/venv/bin/python tools/art/draft_catalog.py && git status --short | grep DraftArt; echo "not in git: $?"
```

Expected: it says it wrote 28 pictures, then `not in git: 1` (git does not see the catalog). Then `xcodegen generate -q` again, so the project picks it up. Where `build/art/` has no drafts, skip this step: the app builds, and one test that checks the pictures is skipped.

- [ ] **Step 5: Everything passes.** All core tests and all app tests (they can run at the same time).

Expected: core 328, app 513, 0 failures. Without the drafts on this Mac, one of them is skipped.

- [ ] **Step 6: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git status --short
git add App/Model/ArtNames.swift \
  App/Model/GameModel.swift \
  App/Views/NoticeBanner.swift \
  App/Views/Palette.swift \
  App/Views/ShopSheet.swift \
  App/Views/VillagerPortrait.swift \
  AppTests/StoryArtTests.swift \
  project.yml \
  tools/art/draft_catalog.py
git commit -m "Villager portraits from an optional draft catalog; Len in the Shop"
git status --short
```

Expected: only the files of this task, then nothing. Add your harness's attribution lines to the commit.

### Task 10: The scene view, and the story switched on

**Files:**
- Create: `App/Feel/SceneMotion.swift`, `App/Views/SceneView.swift`
- Create (tests): `AppTests/ScenePlayTests.swift`
- Modify: `App/Model/ScenePlay.swift`, `App/Views/RootView.swift`

Plays a scene full screen over both tabs: the place behind, at most two villagers breathing, the line box with the speaker's head and name, Skip, and the bell at its caption. All motion is pure math in `SceneMotion`; with Reduce Motion everything holds still and lines crossfade. VoiceOver moves to each new line. This task adds `model.beginStory()` to RootView, so from here on the game plays its story, first with the arrival on a fresh install.

- [ ] **Step 1: The tests first.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-10-the-scene-view-and-the-story.md --tests`

**Create `AppTests/ScenePlayTests.swift`:**

```swift
import MergevaleCore
import XCTest
@testable import Mergevale

/// Who stands on stage and what VoiceOver reads at each line of a scene, and the scene's slight motion (phase 5 spec
/// section 5.2).
@MainActor
final class ScenePlayTests: XCTestCase {
    private func play(_ scene: StoryScene, at index: Int = 0) throws -> ScenePlay {
        var play = try XCTUnwrap(ScenePlay(scene, in: .newGame()))
        for _ in 0..<index { XCTAssertTrue(play.advance()) }
        return play
    }

    // MARK: Lines

    func testASceneGoesThroughItsLinesAndStops() throws {
        var play = try play(.arrival)
        XCTAssertEqual(play.index, 0)
        XCTAssertTrue(play.advance())
        XCTAssertTrue(play.advance())
        XCTAssertTrue(play.isAtLastBeat)
        XCTAssertFalse(play.advance())
        XCTAssertEqual(play.index, 2)
    }

    func testVoiceOverReadsTheSpeakersNameAndACaptionAlone() throws {
        XCTAssertEqual(try play(.arrival).spokenText, "Tansy Platen says: I printed the town. You build it.")
        XCTAssertEqual(try play(.bell, at: 1).spokenText, "The bell rings.")
    }

    // MARK: On stage

    func testNeverMoreThanTwoVillagersAreOnStage() throws {
        for scene in StoryScene.allCases {
            var play = try play(scene)
            repeat {
                XCTAssertTrue((1...2).contains(play.onStage.count), "\(scene) line \(play.index)")
                if let who = play.beat.who { XCTAssertTrue(play.onStage.contains(who), "\(scene) line \(play.index)") }
            } while play.advance()
        }
    }

    func testTheClosingSceneShowsTheTwoWhoAreTalking() throws {
        let stages = try (0..<7).map { try play(.posterTrue, at: $0).onStage }
        XCTAssertEqual(stages, [
            [.otto, .mavis], [.otto, .mavis], [.otto, .tansy], [.mavis, .tansy], [.otto, .mavis], [.otto, .tansy],
            [.otto, .tansy],
        ])
    }

    // MARK: Taps

    func testTheBellsCaptionHoldsTapsLongest() {
        XCTAssertEqual(SceneView.tapDelay(index: 1, bell: true), 1.5)
        XCTAssertEqual(SceneView.tapDelay(index: 0, bell: false), 0.8)
        XCTAssertEqual(SceneView.tapDelay(index: 2, bell: false), 0.25)
    }

    // MARK: Motion

    func testTheBackgroundNeverPansPastItsOwnEdge() {
        // On the narrowest phone, 375 points wide, the larger background reaches this far past each side.
        let spare = 375 * (SceneMotion.backgroundScale - 1) / 2
        XCTAssertLessThan(SceneMotion.panReach + SceneMotion.backgroundShift, spare)
        XCTAssertEqual(SceneMotion.pan(at: 0), 0, accuracy: 0.001, "it starts where Reduce Motion holds it")
        for second in stride(from: 0.0, through: 60, by: 0.5) {
            XCTAssertLessThanOrEqual(abs(SceneMotion.pan(at: second)), SceneMotion.panReach + 0.001)
        }
    }

    func testABreathIsSmall() {
        for second in stride(from: 0.0, through: 10, by: 0.1) {
            XCTAssertEqual(SceneMotion.breath(at: second, index: 1), 1, accuracy: 0.0081)
        }
        XCTAssertNotEqual(SceneMotion.breath(at: 1, index: 0), SceneMotion.breath(at: 1, index: 1))
    }

    func testTheSpeakersSide() {
        XCTAssertEqual(SceneMotion.side(ofSpeaker: 0, of: 2), -1)
        XCTAssertEqual(SceneMotion.side(ofSpeaker: 1, of: 2), 1)
        XCTAssertEqual(SceneMotion.side(ofSpeaker: 0, of: 1), 0)
        XCTAssertEqual(SceneMotion.side(ofSpeaker: nil, of: 2), 0)
    }
}
```

- [ ] **Step 2: See them fail.** `xcodegen generate -q`, then app tests `ScenePlayTests`.

Expected: the build fails; one of the errors is `cannot find 'SceneMotion' in scope`.

- [ ] **Step 3: The code.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-10-the-scene-view-and-the-story.md --code`

**Create `App/Feel/SceneMotion.swift`:**

```swift
import CoreGraphics
import Foundation

/// The slight motion of a story scene (phase 5 spec section 5.2), as pure math the tests can check: the background pans
/// slowly, the villagers breathe, and the layers shift a little against each other when the speaker changes. With Reduce
/// Motion the scene view draws the rest pose of each and only crossfades its lines.
enum SceneMotion {
    /// How much larger than the screen the background is drawn, so the pan and the shift never show its edge.
    static let backgroundScale: CGFloat = 1.12
    /// How far the background pans to either side, in points.
    static let panReach: CGFloat = 12
    /// One pan there and back, in seconds.
    static let panSeconds: Double = 26
    /// One breath in and out, in seconds.
    static let breathSeconds: Double = 4.2
    /// How much taller a villager is at the top of a breath.
    static let breathRise: CGFloat = 0.008
    /// The speaker's size against the others'.
    static let speakerScale: CGFloat = 1.05
    /// How dark the villager who listens gets, from 0 to 1.
    static let listenerDim: Double = 0.16
    /// How far the background moves away from the speaker's side, and the villagers toward it, in points.
    static let backgroundShift: CGFloat = 7
    static let figureShift: CGFloat = 5
    /// How long the lean, the dimming and the shift take when the speaker changes, in seconds.
    static let turnSeconds: Double = 0.45
    /// The crossfade of a line, in seconds.
    static let lineFadeSeconds: Double = 0.18

    /// How far the background has panned `seconds` after the scene began. It starts in the middle and is never farther than
    /// `panReach`.
    static func pan(at seconds: Double) -> CGFloat {
        panReach * CGFloat(sin(2 * .pi * seconds / panSeconds))
    }

    /// The height of villager number `index` on stage, against their height at rest. Each breathes a little out of step with
    /// the next one.
    static func breath(at seconds: Double, index: Int) -> CGFloat {
        1 + breathRise * CGFloat(sin(2 * .pi * (seconds / breathSeconds + Double(index) * 0.37)))
    }

    /// Where the speaker stands, from -1 (left) to 1 (right): 0 when one villager is on stage or nobody speaks.
    static func side(ofSpeaker index: Int?, of count: Int) -> CGFloat {
        guard let index, count > 1 else { return 0 }
        return CGFloat(index) / CGFloat(count - 1) * 2 - 1
    }
}
```

**Edit `App/Model/ScenePlay.swift`:**

```diff
--- a/App/Model/ScenePlay.swift
+++ b/App/Model/ScenePlay.swift
@@ -25,6 +25,28 @@ struct ScenePlay: Equatable, Identifiable {
     var beat: StoryText.Beat { beats[index] }
     var isAtLastBeat: Bool { index == beats.count - 1 }
 
+    /// Who is on stage at this line, at most two at a time (phase 5 spec section 5.2), in the order they stand. With a
+    /// bigger cast it is the last speaker and the one before, so the two who are talking face each other.
+    var onStage: [Villager] {
+        guard cast.count > 2 else { return cast }
+        var two: [Villager] = []
+        for beat in beats[...index].reversed() {
+            guard let who = beat.who, !two.contains(who) else { continue }
+            two.append(who)
+            if two.count == 2 { break }
+        }
+        // At the first line nobody spoke before: the next speaker already stands there.
+        for who in beats[index...].compactMap(\.who) + cast where two.count < 2 && !two.contains(who) {
+            two.append(who)
+        }
+        return cast.filter(two.contains)
+    }
+
+    /// What VoiceOver reads for this line: the speaker's name first, or the caption alone.
+    var spokenText: String {
+        beat.who.map { "\($0.name) says: \(beat.text)" } ?? beat.text
+    }
+
     /// Goes on to the next line. False at the last one, where the scene ends instead.
     mutating func advance() -> Bool {
         guard !isAtLastBeat else { return false }
```

**Edit `App/Views/RootView.swift`:**

```diff
--- a/App/Views/RootView.swift
+++ b/App/Views/RootView.swift
@@ -35,8 +35,9 @@ struct RootView: View {
                 model.townSeen()
             }
         }
-        // While the notes card asks or the level card shows, VoiceOver cannot reach the screens or the tab bar behind it.
-        .accessibilityHidden(model.isAskingAboutNotes || model.levelMoment != nil)
+        // While the notes card asks, the level card shows or a scene plays, VoiceOver cannot reach the screens or the tab bar
+        // behind it.
+        .accessibilityHidden(model.isAskingAboutNotes || model.levelMoment != nil || model.playingScene != nil)
         .tint(Palette.newGame)
         // The notes card covers both screens and the tab bar while it asks (phase 4 spec section 5.2).
         .overlay {
@@ -49,6 +50,8 @@ struct RootView: View {
         // The new town level card covers both screens and the tab bar until it is closed (phase 5 spec section 4.1). The
         // model never shows it and the notes card at the same time: each one counts as a cover for the other.
         .overlay { LevelMomentLayer(model: model) }
+        // A story scene covers both screens and the tab bar (phase 5 spec section 5.2). The model shows one cover at a time.
+        .overlay { SceneLayer(model: model, sounds: sounds) }
         // One announcement per notice, whichever screen is showing it. `initial` also reads out a banner set while the model
         // was made, before any view existed (builds that ended while the app was closed).
         .onChange(of: model.notice?.id, initial: true) {
@@ -102,6 +105,8 @@ struct RootView: View {
         .task {
             sounds.updateMusic(inFront: scenePhase != .background)
             model.appBecameActive()
+            // The screens are up, so the orders, the scenes and the tutorial may start (phase 5 spec section 5).
+            model.beginStory()
             await readWebTime()
         }
         // The next order slides in one second after a delivery; another delivery meanwhile starts the second again.
```

**Create `App/Views/SceneView.swift`:**

```swift
import MergevaleCore
import SwiftUI

/// One story scene (phase 5 spec section 5.2): the place, one or two villagers from the waist up, and the line box with the
/// speaker's head and name. A tap anywhere goes on; Skip ends the scene. The picture moves slightly: the background pans,
/// the villagers breathe, the speaker comes forward and the other dims. With Reduce Motion all of it holds still and the
/// lines crossfade. The same view carries on when the next scene follows at once, so the board never flashes between them.
struct SceneView: View {
    let play: ScenePlay
    /// The circled line of the second poster, shown on the prop.
    let secondPosterLine: String
    /// Called for a tap on the scene: the next line, or the end.
    let onAdvance: () -> Void
    let onSkip: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// When the scene came up, for the pan and the breathing.
    @State private var began = Date()
    /// False for a moment after each line appears, so a tap on its way to the board, or a quick second tap, does not skip
    /// a line unread.
    @State private var acceptsTaps = false
    @AccessibilityFocusState private var lineFocused: Bool

    static let skipLabel = "Skip"
    /// How long a new line ignores taps, in seconds.
    static let lineDelay: Double = 0.25
    /// How long the first line ignores them: the scene is still fading in.
    static let firstLineDelay: Double = 0.8
    /// How long the bell's caption ignores them, so its first ring is heard.
    static let bellDelay: Double = 1.5
    /// When VoiceOver moves to a new line. A move set at once is often lost.
    static let focusDelay: Double = 0.4

    /// How long taps wait at line `index`, which may be the bell's.
    static func tapDelay(index: Int, bell: Bool) -> Double {
        if bell { return bellDelay }
        return index == 0 ? firstLineDelay : lineDelay
    }

    /// The scene and its line, so every new line starts its waits again.
    private struct LineKey: Hashable {
        let scene: StoryScene
        let index: Int
    }

    private var lineKey: LineKey { LineKey(scene: play.scene, index: play.index) }

    var body: some View {
        ZStack {
            // The place fills the whole screen, under the status bar and the home indicator; the rest stays inside.
            GeometryReader { geo in
                moving { seconds in place(size: geo.size, seconds: seconds) }
            }
            .ignoresSafeArea()
            VStack(spacing: 0) {
                skipButton
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(.horizontal, 16)
                if play.beat.prop == .secondPoster {
                    secondPoster
                        .padding(.top, 20)
                        .transition(.opacity)
                }
                Spacer(minLength: 12)
                // The villagers stand on the line box, so a long line or large text never hides a face.
                moving { seconds in figures(seconds: seconds) }
                    .frame(minHeight: 90, maxHeight: 260)
                    .padding(.bottom, -figureOverlap)
                lineBox
                    .padding(.horizontal, 16)
            }
            .padding(.top, 8)
            .padding(.bottom, 20)
            .animation(.easeOut(duration: SceneMotion.lineFadeSeconds), value: play.beat.prop)
        }
        .background { Palette.paper.ignoresSafeArea() }
        .contentShape(Rectangle())
        .onTapGesture { advance() }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape) { onSkip() }
        .task(id: lineKey) {
            acceptsTaps = false
            try? await Task.sleep(for: .seconds(Self.tapDelay(index: play.index, bell: play.beat.bell == true)))
            guard !Task.isCancelled else { return }
            acceptsTaps = true
        }
        .task(id: lineKey) {
            lineFocused = false
            try? await Task.sleep(for: .seconds(Self.focusDelay))
            guard !Task.isCancelled else { return }
            lineFocused = true
        }
    }

    private func advance() {
        guard acceptsTaps else { return }
        onAdvance()
    }

    // MARK: The picture

    /// How far the line box reaches up over the villagers' cut edge, in points.
    private let figureOverlap: CGFloat = 30

    /// Which of the villagers on stage speaks, counted from the left, nil for a caption.
    private var speaker: Int? { play.beat.who.flatMap { play.onStage.firstIndex(of: $0) } }

    /// -1 while the villager on the left speaks, 1 for the right, 0 for one alone, a caption and Reduce Motion.
    private var side: CGFloat {
        reduceMotion ? 0 : SceneMotion.side(ofSpeaker: speaker, of: play.onStage.count)
    }

    /// Draws `content` again about 30 times a second with the seconds since the scene came up; once, at 0, with Reduce
    /// Motion.
    private func moving(@ViewBuilder _ content: @escaping (Double) -> some View) -> some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { context in
            content(reduceMotion ? 0 : context.date.timeIntervalSince(began))
        }
        .animation(
            .easeInOut(duration: reduceMotion ? SceneMotion.lineFadeSeconds : SceneMotion.turnSeconds), value: lineKey
        )
        .accessibilityHidden(true)
    }

    /// The place's picture, or the game's own meadow in a build without the story art. A little larger than the screen, it
    /// pans slowly and moves away from the speaker's side.
    private func place(size: CGSize, seconds: Double) -> some View {
        let name = ArtNames.storyPlace(play.place)
        return Image(decorative: StoryArt.has(name) ? name : ArtNames.scene(.meadow))
            .resizable()
            .scaledToFill()
            .frame(width: size.width, height: size.height)
            .scaleEffect(SceneMotion.backgroundScale)
            .offset(x: SceneMotion.pan(at: seconds) - side * SceneMotion.backgroundShift)
            .clipped()
    }

    /// The one or two villagers on stage.
    private func figures(seconds: Double) -> some View {
        HStack(alignment: .bottom, spacing: -14) {
            ForEach(Array(play.onStage.enumerated()), id: \.element) { index, villager in
                figure(villager, index: index, seconds: seconds)
                    .transition(.opacity)
            }
        }
        .offset(x: side * SceneMotion.figureShift)
        // Nobody speaks over the bell: the villagers step back for its caption.
        .opacity(play.beat.who == nil ? 0.35 : 1)
    }

    private func figure(_ villager: Villager, index: Int, seconds: Double) -> some View {
        let speaks = speaker == index
        let listens = speaker != nil && !speaks
        let size = speaks && !reduceMotion ? SceneMotion.speakerScale : 1
        return VillagerFigure(villager: villager)
            .brightness(listens ? -SceneMotion.listenerDim : 0)
            .scaleEffect(
                x: size,
                y: size * (reduceMotion ? 1 : SceneMotion.breath(at: seconds, index: index)),
                anchor: .bottom
            )
            .zIndex(speaks ? 1 : 0)
    }

    // MARK: The words

    /// The speaker's head and name with their line, or the caption alone. One VoiceOver element that goes on when activated.
    private var lineBox: some View {
        HStack(alignment: .top, spacing: 12) {
            if let who = play.beat.who {
                VillagerHead(villager: who, face: play.beat.face ?? .calm, side: 58)
            }
            VStack(alignment: play.beat.who == nil ? .center : .leading, spacing: 4) {
                if let who = play.beat.who {
                    Text(who.name)
                        .font(Typeface.scaled(Typeface.bold, size: 15, relativeTo: .subheadline))
                        .foregroundStyle(Palette.newGame)
                }
                Text(play.beat.text)
                    .font(Typeface.scaled(Typeface.text, size: 18, relativeTo: .body))
                    .foregroundStyle(Palette.ink)
                    .multilineTextAlignment(play.beat.who == nil ? .center : .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, minHeight: 58, alignment: play.beat.who == nil ? .center : .topLeading)
        }
        .id(lineKey)
        .transition(.opacity)
        .animation(.easeOut(duration: SceneMotion.lineFadeSeconds), value: lineKey)
        .padding(16)
        // Room for the arrow under the last line.
        .padding(.bottom, 16)
        .overlay(alignment: .bottomTrailing) {
            Image(systemName: "chevron.right.circle.fill")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(Palette.newGame.opacity(acceptsTaps ? 0.9 : 0.25))
                .padding(10)
                .accessibilityHidden(true)
        }
        .background { FrostedPanel(cornerRadius: 20) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(play.spokenText + (play.beat.prop == .secondPoster ? " The circled line reads: \(secondPosterLine)." : ""))
        .accessibilityHint(play.isAtLastBeat ? "Ends the scene" : "Next line")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { advance() }
        .accessibilityFocused($lineFocused)
    }

    private var skipButton: some View {
        Button(Self.skipLabel) { onSkip() }
            .font(Typeface.scaled(Typeface.bold, size: 16, relativeTo: .callout))
            .foregroundStyle(Palette.newGame)
            .padding(.horizontal, 16)
            .frame(minHeight: 44)
            .background { FrostedPanel(cornerRadius: 22, shadowRadius: 5, shadowY: 2) }
            .buttonStyle(PressFeel())
            .accessibilityHint("Ends the scene")
    }

    /// Tansy's other poster with one line in a pencil ring. Only that line shows: it is the hook for chapter 2. The words are
    /// live text over the paper. VoiceOver reads them with the spoken line.
    private var secondPoster: some View {
        let hasArt = StoryArt.has(ArtNames.foldedPoster)
        return Color.clear
            .aspectRatio(1432 / 869, contentMode: .fit)
            .overlay {
                if hasArt {
                    Image(decorative: ArtNames.foldedPoster)
                        .resizable()
                        .scaledToFit()
                } else {
                    RoundedRectangle(cornerRadius: 6).fill(Palette.topFillTop)
                    Ellipse().stroke(Palette.hint, lineWidth: 2).padding(.horizontal, 14).padding(.vertical, 66)
                }
            }
            .overlay {
                // The ring's middle is a touch below the paper's.
                Text(secondPosterLine)
                    .font(Typeface.scaled(Typeface.bold, size: 19, relativeTo: .body))
                    .foregroundStyle(Palette.ink)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 44)
                    .offset(y: 4)
            }
            .frame(maxWidth: 330)
            .shadow(color: .black.opacity(0.25), radius: 8, y: 5)
            .accessibilityHidden(true)
            .allowsHitTesting(false)
    }
}

/// Shows `GameModel.playingScene` over both screens and the tab bar, and rings the bell where the text says so. A view of its
/// own, like `LevelMomentLayer`, so its fade never animates the board. The first scene fades in a moment late, so the merge or
/// the finished building that brought it is seen first.
struct SceneLayer: View {
    let model: GameModel
    let sounds: ViewSounds

    var body: some View {
        ZStack {
            if let play = model.playingScene {
                SceneView(play: play, secondPosterLine: StoryText.chapter1.secondPosterLine) {
                    model.advanceScene()
                } onSkip: {
                    model.skipScene()
                    // One tap, one sound: a moment that waited behind the scene may have played its own.
                    if !model.closeWasLoud {
                        sounds.play(.button)
                    }
                }
                .transition(.asymmetric(
                    insertion: .opacity.animation(.easeOut(duration: 0.35).delay(0.45)),
                    removal: .opacity.animation(.easeOut(duration: 0.25))
                ))
            }
        }
        .animation(.easeOut(duration: 0.3), value: model.playingScene == nil)
        .onChange(of: model.playingScene) { _, play in
            if play?.beat.bell == true {
                sounds.play(.bell)
            }
        }
    }
}
```

- [ ] **Step 4: The same tests pass.** Run Step 2's commands again.

Expected tests in each class, 0 failures: ScenePlayTests 8.

- [ ] **Step 4b: See it once, in this task's own build.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && U=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED && B=com.dunewaterstudio.mergevale
xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination "platform=iOS Simulator,id=$U" -derivedDataPath build/dd-5b build 2>&1 | tail -2
xcrun simctl bootstatus $U -b > /dev/null; xcrun simctl uninstall $U $B
xcrun simctl install $U build/dd-5b/Build/Products/Debug-iphonesimulator/Mergevale.app && xcrun simctl launch $U $B
sleep 4; mkdir -p build/5b-shots && xcrun simctl io $U screenshot build/5b-shots/task-10.png
xcrun simctl terminate $U $B; xcrun simctl uninstall $U $B
```

Expected: `** BUILD SUCCEEDED **`, a process id, and a picture (look at it) of the arrival scene: Tansy and Mavis on the crossroads, "I printed the town. You build it." A fresh install always starts with it.

- [ ] **Step 5: Everything passes.** All core tests and all app tests (they can run at the same time).

Expected: core 328, app 521, 0 failures.

- [ ] **Step 6: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git status --short
git add App/Feel/SceneMotion.swift \
  App/Model/ScenePlay.swift \
  App/Views/RootView.swift \
  App/Views/SceneView.swift \
  AppTests/ScenePlayTests.swift
git commit -m "Story scenes on screen, and the story switched on"
git status --short
```

Expected: only the files of this task, then nothing. Add your harness's attribution lines to the commit.

### Task 11: The whole poster as a sheet

**Files:**
- Create: `App/Model/TownName.swift`, `App/Views/PosterSheet.swift`
- Create (tests): `AppTests/PosterSheetTests.swift`
- Modify: `App/Views/ContentView.swift`, `App/Views/Palette.swift`
- Modify (tests): `AppTests/PaletteTests.swift`

The poster's eight lines with a tick for each true one, and the portraits of the villagers in town, ticked once their story order is delivered (spec 5.1). The words are live text over the paper picture. The town's name now comes from `TownName.current` (D17). The Goal card opens this sheet from Task 12 on.

- [ ] **Step 1: The tests first.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-11-the-whole-poster-as-a-sheet.md --tests`

**Edit `AppTests/PaletteTests.swift`:**

```diff
--- a/AppTests/PaletteTests.swift
+++ b/AppTests/PaletteTests.swift
@@ -1,3 +1,4 @@
+import MergevaleCore
 import SwiftUI
 import UIKit
 import XCTest
@@ -48,6 +49,19 @@ final class PaletteTests: XCTestCase {
         XCTAssertGreaterThanOrEqual(contrast(Palette.ink, skyCream), 4.5)
     }
 
+    /// The letter that stands in for a villager's missing picture, on their tint (phase 5 spec section 9.2).
+    func testInkIsReadableOnEveryVillagersTint() {
+        for villager in Villager.allCases {
+            XCTAssertGreaterThanOrEqual(contrast(Palette.ink, Palette.villagerTint(villager)), 4.5, "\(villager)")
+        }
+    }
+
+    /// The tick is a picture, not text, so it needs 3 to 1 against the paper and the panels.
+    func testTheTrueTickStandsOutOnThePaper() {
+        XCTAssertGreaterThanOrEqual(contrast(Palette.trueTick, Palette.paper), 3)
+        XCTAssertGreaterThanOrEqual(contrast(Palette.trueTick, Palette.topFillTop), 3)
+    }
+
     func testHintIsReadableOnTheSky() {
         XCTAssertGreaterThanOrEqual(contrast(Palette.hint, skyBlue), 4.5)
         XCTAssertGreaterThanOrEqual(contrast(Palette.hint, skyCream), 4.5)
```

**Create `AppTests/PosterSheetTests.swift`:**

```swift
import MergevaleCore
import XCTest
@testable import Mergevale

/// The words of the whole poster (phase 5 spec section 5.1).
@MainActor
final class PosterSheetTests: XCTestCase {
    func testEachLineIsReadWithTrueOrNotYet() {
        XCTAssertEqual(PosterSheet.spoken(.bakersCottage, isTrue: true), "A cottage for the baker, true")
        XCTAssertEqual(PosterSheet.spoken(.bell, isTrue: false), "A bell you can hear from either road, not yet")
    }

    func testEachCopySaysWhetherTheOrderWasHandedOver() {
        XCTAssertEqual(PosterSheet.spoken(.mavis, ticked: true), "Mavis Trot, order handed over")
        XCTAssertEqual(PosterSheet.spoken(.tansy, ticked: false), "Tansy Platen, order not handed over yet")
    }

    func testOnlyVillagersInTownHaveACopy() {
        var g = GameState.newGame()
        XCTAssertEqual(PosterSheet.copies(in: g), [.mavis, .tansy])
        g.discovered.insert(Item(chain: .stone, tier: 6))
        XCTAssertEqual(PosterSheet.copies(in: g), [.mavis, .tansy, .otto])
    }

    func testThePostersHeadlineIsTheTownsNameAndNoLineRepeatsIt() {
        XCTAssertFalse(TownName.current.isEmpty)
        for line in PosterLine.allCases {
            XCTAssertFalse(line.text.localizedCaseInsensitiveContains(TownName.current))
        }
    }
}
```

- [ ] **Step 2: See them fail.** `xcodegen generate -q`, then app tests `PaletteTests`, `PosterSheetTests`.

Expected: the build fails; one of the errors is `cannot find 'PosterSheet' in scope`.

- [ ] **Step 3: The code.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-11-the-whole-poster-as-a-sheet.md --code`

**Create `App/Model/TownName.swift`:**

```swift
/// The town's name, in one place (phase 5 spec section 2.2, item 9): the game's title over the board and the poster's
/// headline. The rename to the picked name changes this one string. No story line contains it.
enum TownName {
    static let current = "Mergevale"
}
```

**Edit `App/Views/ContentView.swift`:**

```diff
--- a/App/Views/ContentView.swift
+++ b/App/Views/ContentView.swift
@@ -16,7 +16,7 @@ struct ContentView: View {
             // and the title shrinks to half size when the row is tight. The gear took New game's 44 point slot, so the
             // row is as wide as before (contract D7); Start over is in the Settings sheet now.
             HStack(spacing: 8) {
-                Text("Mergevale")
+                Text(TownName.current)
                     .font(Typeface.scaled(Typeface.extraBold, size: 31, relativeTo: .title))
                     .foregroundStyle(Palette.ink)
                     .lineLimit(1)
```

**Edit `App/Views/Palette.swift`:**

```diff
--- a/App/Views/Palette.swift
+++ b/App/Views/Palette.swift
@@ -13,6 +13,9 @@ enum Palette {
     /// The Settings gear, the text buttons (Shop, Close, the Settings rows) and the tab bar's tint.
     static let newGame = Color(hex: 0x7A3D1C)
 
+    /// The tick on a true poster line and on a piece an order can have, on paper and on the panels.
+    static let trueTick = Color(hex: 0x3F7D3A)
+
     // MARK: Scene and tray
 
     /// Shows under the scene picture, and as the whole background if the picture is missing.
```

**Create `App/Views/PosterSheet.swift`:**

```swift
import MergevaleCore
import SwiftUI

/// Tansy's whole poster (phase 5 spec section 5.1), opened from the Goal card: the town's name, the eight lines with the true
/// ones ticked, and below them the villagers in town, each ticked once their own order was handed over (their copy of the
/// poster). The words are live text over a paper picture, so they follow the reader's text size, and VoiceOver reads each
/// line with "true" or "not yet".
struct PosterSheet: View {
    let state: GameState
    @Environment(\.dismiss) private var dismiss

    static let close = "Close"
    static let copiesTitle = "Who has a copy"

    /// What VoiceOver reads for `line`: "A cottage for the baker, true".
    static func spoken(_ line: PosterLine, isTrue: Bool) -> String {
        "\(line.text), \(isTrue ? "true" : "not yet")"
    }

    /// What VoiceOver reads for a villager's copy.
    static func spoken(_ villager: Villager, ticked: Bool) -> String {
        ticked ? "\(villager.name), order handed over" : "\(villager.name), order not handed over yet"
    }

    /// The villagers below the lines: everyone in town, in the order they came.
    static func copies(in state: GameState) -> [Villager] {
        Villager.allCases.filter(state.isInTown)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                poster
                copies
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        // Stays put while the poster scrolls.
        .safeAreaInset(edge: .top, spacing: 0) {
            HStack {
                Spacer()
                Button(Self.close) { dismiss() }
                    .font(Typeface.scaled(Typeface.bold, size: 16, relativeTo: .callout))
                    .foregroundStyle(Palette.newGame)
                    .frame(minWidth: 44, minHeight: 44)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .background(Palette.paper)
        }
        .background(Palette.paper)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    private var poster: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(TownName.current)
                .font(Typeface.scaled(Typeface.extraBold, size: 34, relativeTo: .largeTitle))
                .foregroundStyle(Palette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .frame(maxWidth: .infinity)
                .accessibilityAddTraits(.isHeader)
            ForEach(PosterLine.allCases, id: \.self) { line in
                row(line)
            }
        }
        // Inside the printed border of the paper picture.
        .padding(.horizontal, 36)
        .padding(.top, 48)
        .padding(.bottom, 44)
        .frame(maxWidth: .infinity)
        .background { paper }
    }

    /// The paper stretches to the words, so larger text gets a longer poster.
    @ViewBuilder private var paper: some View {
        if StoryArt.has(ArtNames.posterPaper) {
            Image(decorative: ArtNames.posterPaper)
                .resizable()
                .shadow(color: .black.opacity(0.18), radius: 6, y: 4)
        } else {
            RoundedRectangle(cornerRadius: 6)
                .fill(Palette.topFillTop)
                .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(Palette.newGame.opacity(0.4), lineWidth: 2).padding(12))
                .shadow(color: .black.opacity(0.18), radius: 6, y: 4)
        }
    }

    private func row(_ line: PosterLine) -> some View {
        let isTrue = state.isTrue(line)
        return HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: isTrue ? "checkmark.circle.fill" : "circle")
                .font(Typeface.scaled(Typeface.bold, size: 17, relativeTo: .body))
                .foregroundStyle(isTrue ? Palette.trueTick : Palette.hint.opacity(0.5))
            Text(line.text)
                .font(Typeface.scaled(Typeface.text, size: 17, relativeTo: .body))
                .foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Self.spoken(line, isTrue: isTrue))
    }

    private var copies: some View {
        VStack(spacing: 10) {
            Text(Self.copiesTitle)
                .font(Typeface.scaled(Typeface.bold, size: 17, relativeTo: .headline))
                .foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 88), spacing: 12)], spacing: 14) {
                ForEach(Self.copies(in: state), id: \.self) { villager in
                    copy(of: villager)
                }
            }
        }
    }

    private func copy(of villager: Villager) -> some View {
        let ticked = state.orders.delivered.contains(villager)
        return VStack(spacing: 4) {
            VillagerHead(villager: villager, face: ticked ? .happy : .calm, side: 64)
                .overlay(alignment: .bottomTrailing) {
                    if ticked {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(.white, Palette.trueTick)
                    }
                }
            Text(villager.firstName)
                .font(Typeface.scaled(Typeface.text, size: 15, relativeTo: .subheadline))
                .foregroundStyle(Palette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Self.spoken(villager, ticked: ticked))
    }
}
```

- [ ] **Step 4: The same tests pass.** Run Step 2's commands again.

Expected tests in each class, 0 failures: PaletteTests 11, PosterSheetTests 4.

- [ ] **Step 5: Everything passes.** All core tests and all app tests (they can run at the same time).

Expected: core 328, app 527, 0 failures.

- [ ] **Step 6: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git status --short
git add App/Model/TownName.swift \
  App/Views/ContentView.swift \
  App/Views/Palette.swift \
  App/Views/PosterSheet.swift \
  AppTests/PaletteTests.swift \
  AppTests/PosterSheetTests.swift
git commit -m "The poster sheet, and one place for the town's name"
git status --short
```

Expected: only the files of this task, then nothing. Add your harness's attribution lines to the commit.

### Task 12: The Goal card and the order cards above the board

**Files:**
- Create: `App/Model/GoalText.swift`, `App/Views/GoalCard.swift`, `App/Views/OrderCard.swift`, `App/Views/OrderRow.swift`
- Create (tests): `AppTests/GoalTextTests.swift`, `AppTests/OrderRowTests.swift`
- Modify: `App/Model/GameModel.swift`, `App/Views/BoardView.swift`, `App/Views/CellView.swift`, `App/Views/ContentView.swift`
- Delete: `App/Views/BoardHintPanel.swift`
- Delete (tests): `AppTests/BoardHintPanelTests.swift`

The card row takes the hint panel's place, at its height (D5, D6, D7). The Goal card shows the poster line and what makes it true next, its tick when a line comes true, or the Send to town button while a top piece is picked. Order cards show who wants what, what it pays and the Hand over button. Wanted pieces glow. The hint panel and its tests are deleted: 12 new tests come, 2 go.

- [ ] **Step 0: Delete the hint panel and its tests.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git rm -q App/Views/BoardHintPanel.swift AppTests/BoardHintPanelTests.swift && git status --short
```

Expected: two lines starting with `D`.

- [ ] **Step 1: The tests first.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-12-the-goal-card-and-the-order.md --tests`

**Create `AppTests/GoalTextTests.swift`:**

```swift
import MergevaleCore
import XCTest
@testable import Mergevale

/// The Goal card's words for every step and some whole towns (phase 5 spec section 5.1).
final class GoalTextTests: XCTestCase {
    private let wall = Item(chain: .lumber, tier: 6)
    private let foundation = Item(chain: .stone, tier: 6)
    private let oven = Item(chain: .bakery, tier: 6)

    func testEveryStepSaysWhatToDo() {
        let expected: [(GoalStep, String)] = [
            (.make(wall), "Next: a Timber wall, from the Tool shed"),
            (.make(foundation), "Next: a Stone foundation, from the Quarry cart"),
            (.make(oven), "Next: a Bakery oven, from the Flour sack"),
            (.send(wall), "Send the Timber wall to the town"),
            (.putIn(wall, .cottage), "Put the Timber wall in the cottage"),
            (.putIn(wall, .warehouse), "Put the Timber wall in the Warehouse"),
            (.place(oven), "Place the Bakery oven in the town"),
            (.putDown(.cottage, cottage: 1), "Put the cottage blueprint down"),
            (.putDown(.cottage, cottage: 2), "Put a second cottage blueprint down"),
            (.putDown(.cottage, cottage: 3), "Put a third cottage blueprint down"),
            (.putDown(.cottage, cottage: nil), "Put another cottage blueprint down"),
            (.putDown(.warehouse, cottage: nil), "Put the Warehouse blueprint down"),
            (.getBlueprint(.warehouse, price: 120, freeAtLevel: 2), "Warehouse blueprint: 120 coins, or free at level 2"),
            (.getBlueprint(.townhall, price: 300, freeAtLevel: 3), "Town Hall blueprint: 300 coins, or free at level 3"),
            (.reachTopLevel(points: 5), "5 points left. A cottage gives 2, a Park bed 5."),
            (.reachTopLevel(points: 1), "1 point left. A cottage gives 2, a Park bed 5."),
        ]
        for (step, text) in expected {
            XCTAssertEqual(GoalText.next(for: step), text)
        }
    }

    func testABuildUnderWaySaysTheTimeLeft() {
        let end = Date(timeIntervalSince1970: 3_000_000)
        XCTAssertEqual(
            GoalText.next(for: .wait(.townhall, endsAt: end), timeLeft: 3 * 3600 + 12 * 60),
            "The Town Hall is being built: 3 h 12 min left"
        )
        XCTAssertEqual(GoalText.next(for: .wait(.cottage, endsAt: end), timeLeft: 0), "The cottage is being built: under 1 min left")
        XCTAssertEqual(GoalText.next(for: .wait(.cottage, endsAt: nil)), "The cottage waits for a builder")
    }

    func testTheTitleIsThePosterLineOrWhatTheTownGrowsToward() {
        XCTAssertEqual(GoalText.title(for: Goal(line: .bread, step: .make(oven))), "The finest bread in three valleys")
        XCTAssertEqual(GoalText.title(for: Goal(line: nil, step: .reachTopLevel(points: 2))), "Grow the town to level 3")
        XCTAssertEqual(GoalText.title(for: Goal(line: nil, step: .putDown(.cottage, cottage: nil))), "Grow the town")
    }

    /// The card and Tansy say the same thing while the tutorial runs (spec section 5.4).
    func testTheTutorialsStepIsTheCardsNextStep() {
        var g = GameState.newGame()
        XCTAssertEqual(
            GoalText.card(for: g),
            GoalText.Card(line: .bakersCottage, title: "A cottage for the baker", next: "Tap the Tool shed")
        )
        g.story.hasTappedToolShed = true
        XCTAssertEqual(GoalText.card(for: g).next, "Drag two Twigs together")
    }

    /// While the cottage fills, the card names the next part.
    func testTheTutorialsLastStepNamesTheNextPart() {
        var g = GameState.newGame()
        g.story.hasTappedToolShed = true
        g.story.hasMerged = true
        g.orders = OrderBook(delivered: [.mavis])
        g.discovered.insert(wall)
        g.storage = [wall]
        _ = g.placeBlueprint(.cottage, at: Coord(1, 6))
        XCTAssertEqual(g.tutorialStep, .fillBlueprint)
        XCTAssertEqual(GoalText.card(for: g).next, "Put the Timber wall in the cottage")
        _ = g.addPart(fromStorage: 0, now: Date(timeIntervalSince1970: 3_000_000))
        XCTAssertEqual(GoalText.card(for: g).next, "Next: a Timber wall, from the Tool shed")
    }

    func testAfterTheTutorialTheCardSaysTheTownsNextStep() {
        var g = GameState.newGame()
        g.storage = Catalog.building(.cottage).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
        _ = g.placeBlueprint(.cottage, at: Coord(1, 6))
        for _ in 0..<4 { _ = g.addPart(fromStorage: 0, now: Date(timeIntervalSince1970: 3_000_000)) }
        XCTAssertNil(g.tutorialStep)
        XCTAssertEqual(
            GoalText.card(for: g),
            GoalText.Card(
                line: .shopCottage, title: "A roadside cottage for the shop", next: "Put a second cottage blueprint down"
            )
        )
    }
}
```

**Create `AppTests/OrderRowTests.swift`:**

```swift
import MergevaleCore
import SwiftUI
import UIKit
import XCTest
@testable import Mergevale

/// The row above the board (phase 5 spec section 5.1): it keeps one height whatever it shows, and never more than the hint
/// panel it replaced, because its height decides how much room the board keeps.
@MainActor
final class OrderRowTests: XCTestCase {
    private var folder: URL!
    private let twig = Item(chain: .lumber, tier: 1)
    private let plank = Item(chain: .lumber, tier: 2)
    private let foundation = Item(chain: .stone, tier: 6)

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: folder)
    }

    // MARK: Helpers

    /// A new game with a Stone foundation (the longest top piece name) at (1, 1), a Plank at (6, 6), every scene seen, and
    /// `open` as its orders.
    private func makeModel(open: [Order], storyOn: Bool = false) throws -> GameModel {
        var g = GameState.newGame()
        g.story.seen = Set(StoryScene.allCases)
        g.board[Coord(1, 1)] = .item(foundation)
        g.board[Coord(6, 6)] = .item(plank)
        g.orders = OrderBook(open: open, nextID: 3)
        let url = folder.appendingPathComponent("save.json")
        try JSONEncoder().encode(g).write(to: url)
        let model = GameModel(saveURL: url)
        if storyOn { model.beginStory() }
        return model
    }

    private var mavis: Order { Order(id: 1, villager: .mavis, item: plank, coins: 2, kind: .story) }
    private var otto: Order {
        Order(id: 2, villager: .otto, item: Item(chain: .roofing, tier: 5), coins: 16, kind: .filler)
    }

    /// The row's height in a column `width` points wide: 358 on the iPhone 17e, 343 on the narrowest phone.
    private func height(_ model: GameModel, _ size: DynamicTypeSize, width: CGFloat = 358) -> CGFloat {
        let host = UIHostingController(
            rootView: OrderRow(model: model, openPoster: {}).environment(\.dynamicTypeSize, size)
        )
        return host.sizeThatFits(in: CGSize(width: width, height: 2000)).height
    }

    // MARK: Height

    func testTheRowKeepsOneHeightWhateverItShows() throws {
        let models = try [[], [mavis], [mavis, otto]].map { try makeModel(open: $0) }
        let picked = try makeModel(open: [mavis, otto])
        picked.tapCell(Coord(1, 1))
        XCTAssertTrue(picked.canSendSelected)
        for size in [DynamicTypeSize.xSmall, .large, .xxxLarge, .accessibility5] {
            for width in [343.0, 358] {
                let alone = height(models[0], size, width: width)
                for model in models.dropFirst() + [picked] {
                    XCTAssertEqual(height(model, size, width: width), alone, accuracy: 0.5, "\(size) at \(width)")
                }
            }
        }
    }

    /// The hint panel was 74.7 points tall at the standard text size and 93.3 from xxxLarge on (358 points wide, measured
    /// 2026-12-18 before it went).
    func testTheRowTakesNoMoreRoomThanTheHintPanelDid() throws {
        let model = try makeModel(open: [mavis, otto])
        XCTAssertEqual(height(model, .large), 74.7, accuracy: 0.5)
        for size in [DynamicTypeSize.xxxLarge, .accessibility1, .accessibility3, .accessibility5] {
            XCTAssertLessThanOrEqual(height(model, size), 93.4, "\(size) takes the board's room")
            XCTAssertGreaterThanOrEqual(height(model, size), 74.7)
        }
    }

    // MARK: Places

    func testTheRowKeepsTheEmptyPlaceUntilTheNextOrderComes() {
        XCTAssertEqual(OrderRow.places([], isSending: false), [])
        XCTAssertEqual(OrderRow.places([mavis, otto], isSending: false).map(\.id), [1, 2])
        XCTAssertEqual(OrderRow.places([nil, otto], isSending: false).map(\.order), [nil, otto], "Otto's card stays put")
        XCTAssertEqual(OrderRow.places([nil, nil], isSending: false).map(\.id), [-1, -2], "each place has its own number")
        XCTAssertEqual(OrderRow.places([mavis, otto], isSending: true), [], "Send to town needs the whole row")
    }

    // MARK: Words

    func testVoiceOverReadsTheOrderWithItsLineAndCoins() {
        let line = StoryText.chapter1.line(for: mavis)
        XCTAssertEqual(
            OrderCard.spoken(mavis, line: line, isReady: false),
            "Mavis Trot: One Plank, please. The innkeeper's reply shelf has given way again. Pays 2 coins."
        )
        XCTAssertTrue(OrderCard.spoken(mavis, line: line, isReady: true).hasSuffix("Pays 2 coins. A Plank is on the board."))
        let pebble = Order(id: 4, villager: .otto, item: Item(chain: .stone, tier: 1), coins: 1, kind: .story)
        XCTAssertTrue(OrderCard.spoken(pebble, line: "One Pebble, please.", isReady: false).hasSuffix("Pays 1 coin."))
        XCTAssertEqual(OrderRow.handedOver(mavis), "Mavis has the Plank. 2 coins.")
    }

    // MARK: The tick

    func testALineThatJustBecameTrueTicksOnce() {
        XCTAssertNil(GoalCard.newlyTrue([.bakersCottage], movedPast: nil), "nothing ticks before the card is up")
        XCTAssertNil(GoalCard.newlyTrue([.bakersCottage], movedPast: [.bakersCottage]))
        XCTAssertEqual(GoalCard.newlyTrue([.bakersCottage, .shopCottage], movedPast: [.bakersCottage]), .shopCottage)
        XCTAssertEqual(GoalCard.newlyTrue([.townHall, .bell], movedPast: []), .townHall, "both tick, one after the other")
    }

    // MARK: The board

    func testOnlyThePieceAHandOverWouldTakeGlows() throws {
        let model = try makeModel(open: [mavis, otto])
        XCTAssertEqual(model.wantedCells, [Coord(6, 6): .mavis])
        model.drop(from: Coord(6, 6), to: Coord(0, 0))
        XCTAssertEqual(model.wantedCells, [Coord(0, 0): .mavis])
    }
}
```

- [ ] **Step 2: See them fail.** `xcodegen generate -q`, then app tests `GoalTextTests`, `OrderRowTests`.

Expected: the build fails; one of the errors is `cannot find 'GoalText' in scope`.

- [ ] **Step 3: The code.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-12-the-goal-card-and-the-order.md --code`

**Edit `App/Model/GameModel.swift`:**

```diff
--- a/App/Model/GameModel.swift
+++ b/App/Model/GameModel.swift
@@ -487,6 +487,23 @@ final class GameModel {
         show(.villager(order.villager), StoryText.chapter1.line(for: order))
     }
 
+    /// Who wants the piece in each cell that a Hand over would take: the first matching cell of every open order. The board
+    /// gives those cells a soft glow.
+    var wantedCells: [Coord: Villager] {
+        var cells: [Coord: Villager] = [:]
+        for order in state.orders.open {
+            if let c = state.board.firstCell(of: order.item) { cells[c] = order.villager }
+        }
+        return cells
+    }
+
+    /// Seconds left on the building the Goal card waits for, nil when it waits for none or for a builder. Read from the clock
+    /// without catching up, so drawing the card never changes the game.
+    var goalTimeLeft: TimeInterval? {
+        guard case .wait(_, let endsAt?) = state.goal.step else { return nil }
+        return max(0, endsAt.timeIntervalSince(clock()))
+    }
+
     /// Shows the oldest villager's line that waits, once no other banner shows and nothing covers the screen. A line whose
     /// order has gone meanwhile is dropped.
     private func showWaitingLine() {
@@ -499,13 +516,13 @@ final class GameModel {
 
     // MARK: Board to town
 
-    /// The picked top tier item, which the hint panel above the board offers to send to the town.
+    /// The picked top tier item, which the Goal card offers to send to the town.
     var selectedTopTierItem: Item? {
         guard let c = selected, case .item(let item)? = state.board[c], item.isTopTier else { return nil }
         return item
     }
 
-    /// The picked cell holds a top tier item, so the hint panel shows "Send to town".
+    /// The picked cell holds a top tier item, so the Goal card shows "Send to town".
     var canSendSelected: Bool {
         selectedTopTierItem != nil
     }
```

**Create `App/Model/GoalText.swift`:**

```swift
import Foundation
import MergevaleCore

/// The Goal card's words (phase 5 spec section 5.1): the poster line that is not true yet, and what makes it true next.
/// Pure, so every town state is tested without a view.
enum GoalText {
    /// The two texts of the card. `line` is the poster line it shows, nil once the poster has none to show.
    struct Card: Equatable {
        let line: PosterLine?
        let title: String
        let next: String
    }

    /// The card for `state`. `timeLeft` is the seconds left on the building the goal waits for, nil when it waits for none.
    /// While the tutorial runs, the card says its step, so the card and Tansy never ask for different things (spec 5.4).
    static func card(for state: GameState, timeLeft: TimeInterval? = nil) -> Card {
        let goal = state.goal
        let next = state.tutorialStep.flatMap(StoryText.chapter1.goal(for:)) ?? next(for: goal.step, timeLeft: timeLeft)
        return Card(line: goal.line, title: title(for: goal), next: next)
    }

    /// The poster line, or, with none left, what the town still grows toward.
    static func title(for goal: Goal) -> String {
        if let line = goal.line { return line.text }
        if case .reachTopLevel = goal.step { return "Grow the town to level \(TownLevel.topLevel)" }
        return "Grow the town"
    }

    /// What to do next, short enough for two lines beside two order cards (measured; phase 5B plan, decision D6).
    static func next(for step: GoalStep, timeLeft: TimeInterval? = nil) -> String {
        switch step {
        case .make(let item):
            return "Next: a \(item.name), from the \(Catalog.generator(item.chain).name)"
        case .send(let item):
            return "Send the \(item.name) to the town"
        case .putIn(let item, let kind):
            return "Put the \(item.name) in the \(Catalog.building(kind).nameInSentence)"
        case .place(let item):
            return "Place the \(item.name) in the town"
        case .putDown(let kind, let cottage):
            return "Put \(article(kind, cottage: cottage)) \(Catalog.building(kind).nameInSentence) blueprint down"
        case .getBlueprint(let kind, let price, let level):
            return "\(Catalog.building(kind).name) blueprint: \(price) coins, or free at level \(level)"
        case .wait(let kind, _):
            let name = Catalog.building(kind).nameInSentence
            guard let timeLeft else { return "The \(name) waits for a builder" }
            return "The \(name) is being built: \(BuildTime.short(timeLeft)) left"
        case .reachTopLevel(let points):
            return "\(points) \(points == 1 ? "point" : "points") left. A cottage gives 2, a Park bed 5."
        }
    }

    /// "the", or which cottage it is: the second and third have their own poster lines, and any later one is another.
    private static func article(_ kind: BuildingKind, cottage: Int?) -> String {
        guard kind == .cottage else { return "the" }
        switch cottage {
        case 1: return "the"
        case 2: return "a second"
        case 3: return "a third"
        default: return "another"
        }
    }
}
```

**Edit `App/Views/BoardView.swift`:**

```diff
--- a/App/Views/BoardView.swift
+++ b/App/Views/BoardView.swift
@@ -81,8 +81,9 @@ struct BoardView: View {
 
     private func grid(side: CGFloat) -> some View {
         ZStack(alignment: .topLeading) {
+            let wanted = model.wantedCells
             ForEach(Board.allCoords, id: \.self) { c in
-                cell(c, side: side)
+                cell(c, side: side, wantedBy: wanted[c])
             }
             // Above every cell, the dragged one included.
             ForEach(ghosts) { ghost in
@@ -104,7 +105,7 @@ struct BoardView: View {
         model.state.nextNeededPart.map { Item(chain: $0.chain, tier: 2) }
     }
 
-    private func cell(_ c: Coord, side: CGFloat) -> some View {
+    private func cell(_ c: Coord, side: CGFloat, wantedBy: Villager?) -> some View {
         let dragged = drag?.from == c
         let motion = motions[c]
         // Read here, not inside the animator, which redraws the cell on every frame of a motion.
@@ -116,6 +117,7 @@ struct BoardView: View {
                 occupant: occupant,
                 isSelected: isSelected,
                 basketGives: gives,
+                wantedBy: wantedBy,
                 pose: motion?.kind.pose(at: progress) ?? .still
             )
         } keyframes: { _ in
```

**Edit `App/Views/CellView.swift`:**

```diff
--- a/App/Views/CellView.swift
+++ b/App/Views/CellView.swift
@@ -2,14 +2,17 @@ import MergevaleCore
 import SwiftUI
 
 /// One board cell: a soft white tile with the piece's picture. Items also wear a tier number badge on the bottom right
-/// corner, and a bread basket the number of pieces left in it. The top tier gets a gold tile and border, and the picked
-/// cell an orange border.
+/// corner, and a bread basket the number of pieces left in it. The top tier gets a gold tile and border, a piece an open
+/// order wants a soft gold glow, and the picked cell an orange border.
 struct CellView: View {
     let occupant: Occupant?
     let isSelected: Bool
     /// What a basket tap would give; only a basket's label reads it. It is the next part's chain at tier 2, and nil
     /// when no blueprint is waiting.
     let basketGives: Item?
+    /// The villager whose order would take this piece, nil when none would. It gives the cell a soft glow (phase 5 spec
+    /// section 5.1).
+    var wantedBy: Villager? = nil
     /// Where the picture and its badge are during a board moment (phase 5 spec section 4.1). The tile, its border, its
     /// tap area and its VoiceOver element never move. At rest unless the board is playing a moment.
     var pose: PiecePose = .still
@@ -28,6 +31,7 @@ struct CellView: View {
         shape.fill(fill)
             // A neutral shadow lifts the top tier tile. It sits on the tile shape only, never on the picture.
             .shadow(color: .black.opacity(isTopTier ? 0.18 : 0), radius: 3, y: 3)
+            .shadow(color: Palette.topBorder.opacity(wantedBy == nil ? 0 : 0.9), radius: 5)
             .overlay { GeometryReader { geo in layers(side: min(geo.size.width, geo.size.height)) } }
             .contentShape(shape)
             .accessibilityElement(children: .ignore)
@@ -113,7 +117,7 @@ struct CellView: View {
         if isSelected {
             return Palette.selection
         }
-        return isTopTier ? Palette.topBorder : .clear
+        return isTopTier || wantedBy != nil ? Palette.topBorder : .clear
     }
 
     private var borderWidth: CGFloat {
@@ -125,7 +129,8 @@ struct CellView: View {
         case .some(.item(let item)):
             let top = Catalog.chain(item.chain).topTier
             let ready = item.isTopTier ? ", ready for the town" : ""
-            return "\(item.name), tier \(item.tier) of \(top)\(ready)"
+            let wanted = wantedBy.map { ", \($0.firstName) wants one" } ?? ""
+            return "\(item.name), tier \(item.tier) of \(top)\(ready)\(wanted)"
         case .some(.generator(let generator)):
             return "\(generator.name). Tap for \(Catalog.chain(generator.chain).name) pieces."
         case .some(.basket(let basket)):
```

**Edit `App/Views/ContentView.swift`:**

```diff
--- a/App/Views/ContentView.swift
+++ b/App/Views/ContentView.swift
@@ -6,12 +6,14 @@ struct ContentView: View {
     let sounds: ViewSounds
     /// True while the Settings sheet is open (phase 5 spec section 4.4).
     @State private var showingSettings = false
+    /// True while the whole poster is open (phase 5 spec section 5.1).
+    @State private var showingPoster = false
 
     var body: some View {
         VStack(alignment: .leading, spacing: 12) {
             // The title and the counts stop growing at the largest standard text size and the Settings gear never
-            // grows, so the header never takes the board's room at the accessibility sizes. The hint below grows one
-            // size further (see BoardHintPanel).
+            // grows, so the header never takes the board's room at the accessibility sizes. The card row below stops one
+            // size earlier (see OrderRow).
             // Only the title gives way: the energy count and the coins keep their full width, so they always show whole,
             // and the title shrinks to half size when the row is tight. The gear took New game's 44 point slot, so the
             // row is as wide as before (contract D7); Start over is in the Settings sheet now.
@@ -44,7 +46,7 @@ struct ContentView: View {
                     Label(SettingsSheet.title, systemImage: "gearshape.fill")
                 }
             }
-            BoardHintPanel(model: model)
+            OrderRow(model: model) { showingPoster = true }
             BoardView(model: model)
         }
         .padding()
@@ -53,6 +55,14 @@ struct ContentView: View {
             SettingsSheet(model: model, sounds: sounds)
                 .presentationDetents([.medium, .large])
         }
+        .sheet(isPresented: $showingPoster) {
+            PosterSheet(state: model.state)
+                .presentationDetents([.large])
+        }
+        .onChange(of: showingPoster) { _, open in
+            model.setCovered(open)
+            sounds.playCover(open: open, closeWasLoud: model.closeWasLoud)
+        }
         // Catch-up news that comes while Settings is open waits for it to close. Opening and closing each play their
         // sound; the gear itself plays none, so one tap is one sound (contract D12).
         .onChange(of: showingSettings) { _, open in
```

**Create `App/Views/GoalCard.swift`:**

```swift
import MergevaleCore
import SwiftUI

/// Tansy's poster as a card (phase 5 spec section 5.1): one printed line that is not true yet and, under it, what makes it
/// true next. A line that just became true shows ticked for a moment before the card moves on. While a top piece is picked
/// the card offers to send it to the town instead. A tap away from that button opens the whole poster.
struct GoalCard: View {
    let model: GameModel
    /// True while the card has the row to itself, so its text can be as large as the old hint's.
    let isAlone: Bool
    let openPoster: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The lines that were true when the card last moved on. One that is true now and not in here has its tick to show.
    @State private var movedPast: Set<PosterLine>?
    @State private var onScreen = false

    /// How long a line that just became true stays, ticked, in seconds.
    static let tickSeconds: Double = 1.2

    /// The first line that is true now but was not when the card last moved on, nil when there is none.
    static func newlyTrue(_ trueLines: Set<PosterLine>, movedPast: Set<PosterLine>?) -> PosterLine? {
        guard let movedPast else { return nil }
        return trueLines.subtracting(movedPast).min { $0.rawValue < $1.rawValue }
    }

    private var trueLines: Set<PosterLine> {
        Set(PosterLine.allCases.filter(model.state.isTrue))
    }

    /// The tick's wait starts again when any of these changes: it runs only while the card can be seen.
    private struct TickKey: Equatable {
        let line: PosterLine?
        let canBeSeen: Bool
    }

    var body: some View {
        let ticked = Self.newlyTrue(trueLines, movedPast: movedPast)
        Group {
            if let item = model.selectedTopTierItem {
                sendRow(item)
            } else {
                // Wakes twice a minute for the time left on a build; drawing never changes the game.
                TimelineView(.periodic(from: .now, by: 30)) { _ in
                    goal(ticked: ticked)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .background { FrostedPanel(cornerRadius: 14, shadowRadius: 6, shadowY: 3) }
        .contentShape(Rectangle())
        .onTapGesture {
            model.noteTouch()
            openPoster()
        }
        .animation(.easeOut(duration: reduceMotion ? 0.15 : 0.25), value: ticked)
        .onAppear {
            onScreen = true
            if movedPast == nil { movedPast = trueLines }
        }
        .onDisappear { onScreen = false }
        // Start over: lines that were true are not any more.
        .onChange(of: trueLines) { _, now in movedPast?.formIntersection(now) }
        .task(id: TickKey(line: ticked, canBeSeen: onScreen && !model.isScreenCovered)) {
            guard let ticked, onScreen, !model.isScreenCovered else { return }
            try? await Task.sleep(for: .seconds(Self.tickSeconds))
            guard !Task.isCancelled else { return }
            movedPast?.insert(ticked)
        }
    }

    private var titleSize: CGFloat { isAlone ? 17 : 14 }

    private func goal(ticked: PosterLine?) -> some View {
        let card = GoalText.card(for: model.state, timeLeft: model.goalTimeLeft)
        return VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                if ticked != nil {
                    Image(systemName: "checkmark.circle.fill")
                        .font(Typeface.scaled(Typeface.bold, size: titleSize, relativeTo: .subheadline))
                        .foregroundStyle(Palette.trueTick)
                }
                Text(ticked?.text ?? card.title)
                    .font(Typeface.scaled(Typeface.bold, size: titleSize, relativeTo: .subheadline))
                    .foregroundStyle(Palette.ink)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
            }
            if ticked == nil {
                Text(card.next)
                    .font(Typeface.scaled(Typeface.text, size: isAlone ? 15 : 12, relativeTo: .subheadline))
                    .foregroundStyle(Palette.hint)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
            }
        }
        .padding(.vertical, 5)
        .id(ticked)
        .transition(.opacity)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(ticked.map { PosterSheet.spoken($0, isTrue: true) } ?? "Poster: \(card.title). \(card.next)")
        .accessibilityHint("Opens the whole poster")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { openPoster() }
        // The card's text stops growing with the text size, so a long press shows it large.
        .accessibilityShowsLargeContentViewer {
            Text("\(card.title). \(card.next)")
        }
    }

    /// "<piece> is ready for the town." with the Send to town button, as the hint panel had it. The button sits in the card,
    /// never over a cell, so a tap on another cell still moves, merges or swaps the piece.
    private func sendRow(_ item: Item) -> some View {
        HStack(spacing: 12) {
            Text("\(item.name) is ready for the town.")
                .font(Typeface.scaled(Typeface.text, size: 15, relativeTo: .subheadline))
                .foregroundStyle(Palette.hint)
                .lineLimit(3)
                .minimumScaleFactor(0.3)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button {
                model.sendSelectedToTown()
            } label: {
                Text("Send to town")
                    .font(Typeface.scaled(Typeface.bold, size: 15, relativeTo: .subheadline))
                    .foregroundStyle(Palette.ink)
                    .lineLimit(1)
                    .padding(.horizontal, 12)
                    .frame(minHeight: 44)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(LinearGradient(colors: [Palette.bannerTop, Palette.bannerBottom], startPoint: .top, endPoint: .bottom))
                            .shadow(color: .black.opacity(0.2), radius: 4, y: 3)
                    )
            }
            // Its sound is the send to town sound from the feel log, so the button plays none (phase 5A contract D12).
            .buttonStyle(PressFeel())
            .layoutPriority(1)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        }
    }
}
```

**Create `App/Views/OrderCard.swift`:**

```swift
import MergevaleCore
import SwiftUI

/// One villager's wish (phase 5 spec section 5.1): their portrait with the coins it pays, and the piece they want, ticked
/// once one is on the board. Then the piece's name gives way to the Hand over button, whose touch area is the lower 44
/// points of the card. A tap anywhere else has the villager say their line in the banner.
struct OrderCard: View {
    let order: Order
    /// True while a piece it wants is on the board.
    let isReady: Bool
    /// The villager's line, which VoiceOver reads with the card.
    let line: String
    let onHandOver: () -> Void
    let onTap: () -> Void

    /// The card's width: two of them and a readable Goal card fit the narrowest phone (measured; phase 5B plan, D6).
    static let width: CGFloat = 76
    static let handOver = "Hand over"

    /// What VoiceOver reads: who, their line, what it pays, and whether the piece is there.
    static func spoken(_ order: Order, line: String, isReady: Bool) -> String {
        let coins = order.coins == 1 ? "1 coin" : "\(order.coins) coins"
        return "\(order.villager.name): \(line) Pays \(coins)." + (isReady ? " A \(order.item.name) is on the board." : "")
    }

    var body: some View {
        VStack(spacing: 2) {
            HStack(spacing: 0) {
                VillagerHead(villager: order.villager, side: 34)
                    .overlay(alignment: .bottomLeading) { pay.offset(x: -3, y: 4) }
                Image(decorative: ArtNames.item(order.item))
                    .resizable()
                    .scaledToFit()
                    .frame(width: 34, height: 34)
                    .overlay(alignment: .topTrailing) {
                        if isReady {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.white, Palette.trueTick)
                                .offset(x: 2, y: -2)
                        }
                    }
            }
            .frame(maxHeight: .infinity)
            if isReady {
                // Keeps the room; the button itself is drawn in the overlay with its full touch area.
                Color.clear.frame(height: Self.buttonHeight)
            } else {
                Text(order.item.name)
                    .font(Typeface.scaled(Typeface.bold, size: 12, relativeTo: .subheadline))
                    .foregroundStyle(Palette.ink)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                    .multilineTextAlignment(.center)
                    .frame(height: Self.buttonHeight)
            }
        }
        .padding(5)
        .frame(width: Self.width)
        .frame(maxHeight: .infinity)
        .background { FrostedPanel(cornerRadius: 14, shadowRadius: 6, shadowY: 3) }
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
        .overlay(alignment: .bottom) {
            if isReady { handOverButton }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Self.spoken(order, line: line, isReady: isReady))
        .accessibilityHint(isReady ? "Hands it over" : "Says it again in the banner")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { isReady ? onHandOver() : onTap() }
        .accessibilityShowsLargeContentViewer {
            Text("\(order.villager.firstName): \(order.item.name), \(order.coins) coins")
        }
    }

    /// How tall the visible button is. Its touch area is 44.
    private static let buttonHeight: CGFloat = 24

    private var handOverButton: some View {
        Button(action: onHandOver) {
            Text(Self.handOver)
                .font(Typeface.scaled(Typeface.bold, size: 13, relativeTo: .subheadline))
                .foregroundStyle(Palette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.horizontal, 3)
                .frame(maxWidth: .infinity)
                .frame(height: Self.buttonHeight)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(LinearGradient(colors: [Palette.bannerTop, Palette.bannerBottom], startPoint: .top, endPoint: .bottom))
                        .shadow(color: .black.opacity(0.2), radius: 2, y: 1)
                )
                .padding(.horizontal, 5)
                .padding(.bottom, 5)
                .frame(height: 44, alignment: .bottom)
                .contentShape(Rectangle())
        }
        // Its sound is the order delivered sound from the feel log, so the button plays none (phase 5A contract D12).
        .buttonStyle(PressFeel())
    }

    /// The coins it pays, on a small light pill over the portrait's corner.
    private var pay: some View {
        HStack(spacing: 1) {
            Image(decorative: ArtNames.coin)
                .resizable()
                .scaledToFit()
                .frame(width: 11, height: 11)
            Text("\(order.coins)")
                .font(Typeface.fixed(Typeface.bold, size: 11))
                .foregroundStyle(Palette.ink)
        }
        .padding(.leading, 2)
        .padding(.trailing, 4)
        .padding(.vertical, 1)
        .background(Capsule().fill(Palette.panelTint(reduceTransparency: true)).shadow(color: .black.opacity(0.25), radius: 1, y: 1))
    }
}
```

**Create `App/Views/OrderRow.swift`:**

```swift
import MergevaleCore
import SwiftUI

/// The row above the board (phase 5 spec section 5.1): the Goal card and up to two order cards beside it, in place of the
/// hint panel phases 1 to 5A had. With no order open, and while a top piece is picked, the Goal card takes the whole row. The
/// row is as tall whatever it shows, so the board never moves.
struct OrderRow: View {
    let model: GameModel
    let openPoster: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The space between two cards, in points.
    static let gap: CGFloat = 8
    /// The text size at which the row stops growing: the cards' texts fit it and shrink past it, and the board keeps its room.
    static let largestGrowth: DynamicTypeSize = .xxLarge

    /// One place for an order card. `order` is nil for the place of a card that was just handed over, until the next order
    /// slides in.
    struct Place: Identifiable, Equatable {
        /// The order's number, or a number below 0 for an empty place, so a card keeps its identity when it moves over.
        let id: Int
        let order: Order?
    }

    /// The places the row shows, from left to right. None while a top piece is picked: Send to town needs the whole row.
    static func places(_ orders: [Order?], isSending: Bool) -> [Place] {
        guard !isSending else { return [] }
        return orders.enumerated().map { Place(id: $1?.id ?? -1 - $0, order: $1) }
    }

    static func places(for model: GameModel) -> [Place] {
        places(model.orderPlaces, isSending: model.selectedTopTierItem != nil)
    }

    var body: some View {
        let places = Self.places(for: model)
        ruler
            .frame(maxWidth: .infinity)
            .overlay {
                HStack(spacing: Self.gap) {
                    GoalCard(model: model, isAlone: places.isEmpty, openPoster: openPoster)
                    ForEach(places) { place in
                        if let order = place.order {
                            OrderCard(
                                order: order,
                                isReady: model.state.board.firstCell(of: order.item) != nil,
                                line: StoryText.chapter1.line(for: order)
                            ) {
                                model.handOver(order.id)
                                AccessibilityNotification.Announcement(Self.handedOver(order)).post()
                            } onTap: {
                                model.tapOrder(order.id)
                            }
                            .transition(reduceMotion ? .opacity : .asymmetric(
                                insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity
                            ))
                        } else {
                            Color.clear
                                .frame(width: OrderCard.width)
                                .transition(.identity)
                        }
                    }
                }
                .animation(reduceMotion ? .easeOut(duration: 0.15) : .spring(duration: 0.35, bounce: 0.2), value: places)
            }
    }

    /// What VoiceOver says after a delivery, since the card is gone by then.
    static func handedOver(_ order: Order) -> String {
        "\(order.villager.firstName) has the \(order.item.name). \(order.coins == 1 ? "1 coin" : "\(order.coins) coins")."
    }

    /// Three hidden lines of the old hint panel's text and its padding: the row's height, whatever the cards show.
    private var ruler: some View {
        Text(" ")
            .font(Typeface.scaled(Typeface.text, size: 15, relativeTo: .subheadline))
            .lineLimit(3, reservesSpace: true)
            .dynamicTypeSize(...Self.largestGrowth)
            .frame(minHeight: 44)
            .padding(.vertical, 8)
            .hidden()
            .accessibilityHidden(true)
    }
}
```

- [ ] **Step 4: The same tests pass.** Run Step 2's commands again.

Expected tests in each class, 0 failures: GoalTextTests 6, OrderRowTests 6.

- [ ] **Step 5: Everything passes.** All core tests and all app tests (they can run at the same time).

Expected: core 328, app 537, 0 failures.

- [ ] **Step 6: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git status --short
git add App/Model/GameModel.swift \
  App/Model/GoalText.swift \
  App/Views/BoardView.swift \
  App/Views/CellView.swift \
  App/Views/ContentView.swift \
  App/Views/GoalCard.swift \
  App/Views/OrderCard.swift \
  App/Views/OrderRow.swift \
  AppTests/GoalTextTests.swift \
  AppTests/OrderRowTests.swift
git commit -m "The Goal card and the order cards replace the hint panel"
git status --short
```

Expected: only the files of this task, then nothing. Add your harness's attribution lines to the commit.

### Task 13: The delivery motion

**Files:**
- Create: `App/Feel/CoinFlight.swift`, `App/Feel/DeliveryMotion.swift`, `App/Views/Spot.swift`
- Create (tests): `AppTests/DeliveryMotionTests.swift`
- Modify: `App/Views/BoardView.swift`, `App/Views/ContentView.swift`, `App/Views/OrderRow.swift`, `App/Views/TownView.swift`

A handed over piece flies from its cell to the order's card, then coins fly from the card to the count, which rolls as they land (spec 4.1 and 5.1). The town's coin flight moves out of `TownView` into `CoinFlight.swift`, so both screens use it. Views mark where things are with `.spot(_:)`, and the screen reads all marks at once (`SpotKey`). With Reduce Motion the piece fades out in its cell and the count changes at once.

- [ ] **Step 1: The tests first.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-13-the-delivery-motion.md --tests`

**Create `AppTests/DeliveryMotionTests.swift`:**

```swift
import MergevaleCore
import SwiftUI
import XCTest
@testable import Mergevale

/// Where a handed over piece and its coins fly (phase 5 spec sections 4.1 and 5.1).
@MainActor
final class DeliveryMotionTests: XCTestCase {
    /// A board with 44 point cells, 16 points in from the left and 200 down.
    private let board = CGRect(x: 16, y: 200, width: 7 * 44 + 6 * 6, height: 9 * 44 + 8 * 6)
    private let row = CGRect(x: 16, y: 90, width: 358, height: 75)
    private let plank = Item(chain: .lumber, tier: 2)

    func testTheCellsCenterOnTheScreenFollowsTheBoardsFrame() {
        XCTAssertEqual(DeliveryMotion.side(in: board), 44, accuracy: 0.001)
        XCTAssertEqual(DeliveryMotion.center(of: Coord(0, 0), in: board), CGPoint(x: 38, y: 222))
        XCTAssertEqual(DeliveryMotion.center(of: Coord(6, 8), in: board), CGPoint(x: 16 + 6 * 50 + 22, y: 200 + 8 * 50 + 22))
    }

    func testTheCardsSitAtTheRowsRightEnd() {
        XCTAssertEqual(OrderRow.cardCenter(slot: 0, places: 1, in: row), CGPoint(x: 374 - 38, y: 127.5))
        XCTAssertEqual(OrderRow.cardCenter(slot: 1, places: 2, in: row), CGPoint(x: 374 - 38, y: 127.5))
        XCTAssertEqual(OrderRow.cardCenter(slot: 0, places: 2, in: row), CGPoint(x: 374 - 38 - 84, y: 127.5))
    }

    func testThePieceFliesToTheCardAndShrinksToItsSizeThere() {
        let card = CGPoint(x: 336, y: 127.5)
        let ghost = DeliveryMotion.piece(
            feel: 7, item: plank, from: Coord(0, 0), card: card, board: board, reduceMotion: false
        )
        guard case .piece(let item, let from, let to, let seconds, let endScale, let fades) = ghost.kind else {
            return XCTFail("not a piece")
        }
        XCTAssertEqual(item, plank)
        XCTAssertEqual(from, CGPoint(x: 38, y: 222))
        XCTAssertEqual(to, card)
        XCTAssertEqual(seconds, DeliveryMotion.pieceSeconds)
        XCTAssertEqual(endScale, 34 / (44 * CellView.artShare), accuracy: 0.001)
        XCTAssertFalse(fades)
    }

    func testWithReduceMotionThePieceFadesWhereItWas() {
        let ghost = DeliveryMotion.piece(
            feel: 7, item: plank, from: Coord(2, 3), card: .zero, board: board, reduceMotion: true
        )
        guard case .piece(_, let from, let to, _, let endScale, let fades) = ghost.kind else { return XCTFail("not a piece") }
        XCTAssertEqual(from, to)
        XCTAssertEqual(endScale, 1)
        XCTAssertTrue(fades)
    }

    func testCoinsLandOnTheCoinPictureOfTheCount() {
        XCTAssertEqual(CoinFlight.landing(in: CGRect(x: 250, y: 60, width: 70, height: 32)), CGPoint(x: 267, y: 76))
    }
}
```

- [ ] **Step 2: See them fail.** `xcodegen generate -q`, then app tests `DeliveryMotionTests`.

Expected: the build fails; one of the errors is `cannot find 'DeliveryMotion' in scope`.

- [ ] **Step 3: The code.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-13-the-delivery-motion.md --code`

**Create `App/Feel/CoinFlight.swift`:**

```swift
import CoreGraphics
import SwiftUI

/// Coins on their way to a coin count (phase 5 spec section 4.1): from a collect bubble or the gift in the town, or from an
/// order's card above the board. Both points are in the space the flight's layer is drawn in.
struct CoinFlight: Identifiable, Equatable {
    let id: Int
    let from: CGPoint
    let to: CGPoint
    /// Seconds before the first coin leaves.
    var delay: Double = 0

    /// How long a coin takes to the count. The count's roll waits this long, so it turns as they land.
    static let seconds: Double = 0.5
    /// Coins in one flight. They leave one after another.
    static let coins = 3
    /// Seconds between two coins of one flight.
    static let gap: Double = 0.07

    /// Where a flight lands: the coin picture in the count's pill, 5 points of padding plus half its 24 point width from the
    /// left edge.
    static func landing(in count: CGRect) -> CGPoint {
        CGPoint(x: count.minX + 17, y: count.midY)
    }
}

/// The coins of one flight. `onLanded` runs when the last one lands. Decorative: hidden from VoiceOver, takes no taps.
struct CoinFlightView: View {
    let flight: CoinFlight
    let onLanded: () -> Void

    var body: some View {
        ForEach(0..<CoinFlight.coins, id: \.self) { i in
            FlyingCoin(
                from: flight.from,
                to: flight.to,
                delay: flight.delay + Double(i) * CoinFlight.gap,
                isLast: i == CoinFlight.coins - 1,
                onLanded: onLanded
            )
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// One coin flying to the count. Across and up move on different curves (slow then fast across, fast then slow up), so the
/// coin rises first and swings into the count. It shows only once it leaves.
private struct FlyingCoin: View {
    let from: CGPoint
    let to: CGPoint
    /// Seconds before this coin leaves, so the coins of one flight go one after another.
    let delay: Double
    /// True for the last coin of a flight: its landing ends the flight.
    let isLast: Bool
    /// Called when the last coin lands.
    let onLanded: () -> Void
    @State private var across: CGFloat = 0
    @State private var up: CGFloat = 0
    @State private var hasLeft = false

    var body: some View {
        Image(decorative: ArtNames.coin)
            .resizable()
            .scaledToFit()
            .frame(width: 22, height: 22)
            .opacity(hasLeft ? 1 : 0)
            .position(from)
            .offset(x: across)
            .offset(y: up)
            .onAppear {
                withAnimation(.linear(duration: 0.05).delay(delay)) {
                    hasLeft = true
                }
                withAnimation(.easeIn(duration: CoinFlight.seconds).delay(delay)) {
                    across = to.x - from.x
                }
                withAnimation(.easeOut(duration: CoinFlight.seconds).delay(delay)) {
                    up = to.y - from.y
                } completion: {
                    if isLast { onLanded() }
                }
            }
    }
}
```

**Create `App/Feel/DeliveryMotion.swift`:**

```swift
import MergevaleCore
import SwiftUI

/// The motion of handing a piece over (phase 5 spec sections 4.1 and 5.1), as pure math the tests can check: the piece flies
/// from its cell to the order's card, then coins fly from the card to the count. With Reduce Motion the piece fades out where
/// it was and the count changes at once.
enum DeliveryMotion {
    /// The piece's flight to the card, in seconds. The coins leave as it lands.
    static let pieceSeconds: Double = 0.35

    /// The cell side of a board drawn in `frame`.
    static func side(in frame: CGRect) -> CGFloat {
        (frame.width - BoardGeometry.gap * CGFloat(Board.width - 1)) / CGFloat(Board.width)
    }

    /// The center of cell `c` of a board drawn in `frame`.
    static func center(of c: Coord, in frame: CGRect) -> CGPoint {
        let inBoard = BoardGeometry.center(c, side: side(in: frame))
        return CGPoint(x: frame.minX + inBoard.x, y: frame.minY + inBoard.y)
    }

    /// The flying piece for a delivery: from its cell to the card, shrinking to the size it has there, or fading out in its
    /// cell with Reduce Motion.
    static func piece(
        feel id: Int, item: Item, from c: Coord, card: CGPoint, board: CGRect, reduceMotion: Bool
    ) -> BoardGhost {
        let start = center(of: c, in: board)
        let key = BoardGhost.Key(feel: id, slot: 0)
        guard FeelMotion.motion(for: .handOver, reduceMotion: reduceMotion) == .flyToCard else {
            return BoardGhost(id: key, kind: .piece(
                item: item, from: start, to: start, seconds: BoardMotion.fadeSeconds, endScale: 1, fades: true
            ))
        }
        let size = side(in: board) * CellView.artShare
        return BoardGhost(id: key, kind: .piece(
            item: item, from: start, to: card, seconds: pieceSeconds, endScale: size > 0 ? 34 / size : 1, fades: false
        ))
    }
}

/// Draws the deliveries in flight over the whole board screen. It reads the feel log, so the game never waits for it, and
/// skips what was logged before it appeared. Decorative: hidden from VoiceOver, takes no taps.
struct DeliveryFlights: View {
    let model: GameModel
    /// Where the board, the order row and the coin count are, in this view's space.
    let frames: [Spot: CGRect]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The newest feel handled.
    @State private var cursor = 0
    @State private var pieces: [BoardGhost] = []
    @State private var coins: [CoinFlight] = []

    var body: some View {
        ZStack {
            ForEach(pieces) { piece in
                BoardGhostView(ghost: piece, side: frames[.board].map(DeliveryMotion.side(in:)) ?? 0)
            }
            ForEach(coins) { flight in
                CoinFlightView(flight: flight) {
                    coins.removeAll { $0.id == flight.id }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear { cursor = model.feels.last?.id ?? cursor }
        .onChange(of: model.feels.last?.id) { play() }
    }

    private func play() {
        let fresh = model.feels.filter { $0.id > cursor }
        cursor = model.feels.last?.id ?? cursor
        guard let board = frames[.board], let row = frames[.orderRow], let count = frames[.coins] else { return }
        for feel in fresh {
            guard case .orderDelivered(let from, let item, let slot, _) = feel.event else { continue }
            // The card has gone, but its place is still there.
            let card = OrderRow.cardCenter(slot: slot, places: max(model.orderPlaces.count, slot + 1), in: row)
            let piece = DeliveryMotion.piece(
                feel: feel.id, item: item, from: from, card: card, board: board, reduceMotion: reduceMotion
            )
            pieces.append(piece)
            Task {
                try? await Task.sleep(for: .seconds(piece.kind.seconds + 0.1))
                pieces.removeAll { $0.id == piece.id }
            }
            if FeelMotion.motion(for: .collectCoins, reduceMotion: reduceMotion) == .coinFlightAndRoll {
                coins.append(CoinFlight(
                    id: feel.id, from: card, to: CoinFlight.landing(in: count), delay: DeliveryMotion.pieceSeconds
                ))
            }
        }
    }
}
```

**Edit `App/Views/BoardView.swift`:**

```diff
--- a/App/Views/BoardView.swift
+++ b/App/Views/BoardView.swift
@@ -93,6 +93,7 @@ struct BoardView: View {
         }
         .frame(width: length(Board.width, side), height: length(Board.height, side), alignment: .topLeading)
         .coordinateSpace(name: "board")
+        .spot(.board)
         // Every feel past the cursor plays, so the feels of one action (a merge and a landing) or of two quick actions
         // in one update all count.
         .onChange(of: model.feels.last?.id) {
```

**Edit `App/Views/ContentView.swift`:**

```diff
--- a/App/Views/ContentView.swift
+++ b/App/Views/ContentView.swift
@@ -27,8 +27,10 @@ struct ContentView: View {
                 Spacer(minLength: 0)
                 EnergyCount(model: model)
                     .fixedSize(horizontal: true, vertical: false)
-                CoinCount(coins: model.state.coins)
+                // On this screen coins come in only from orders, so a rise waits for the piece and the coins to fly.
+                CoinCount(coins: model.state.coins, rollDelay: DeliveryMotion.pieceSeconds + CoinFlight.seconds)
                     .fixedSize(horizontal: true, vertical: false)
+                    .spot(.coins)
                 Button {
                     showingSettings = true
                 } label: {
@@ -47,9 +49,16 @@ struct ContentView: View {
                 }
             }
             OrderRow(model: model) { showingPoster = true }
+                .spot(.orderRow)
             BoardView(model: model)
         }
         .padding()
+        // A handed over piece flies from its cell to the order's card, and the coins from there to the count.
+        .overlayPreferenceValue(SpotKey.self) { anchors in
+            GeometryReader { geo in
+                DeliveryFlights(model: model, frames: anchors.mapValues { geo[$0] })
+            }
+        }
         .background { SceneBackground(scene: model.scene) }
         .sheet(isPresented: $showingSettings) {
             SettingsSheet(model: model, sounds: sounds)
```

**Edit `App/Views/OrderRow.swift`:**

```diff
--- a/App/Views/OrderRow.swift
+++ b/App/Views/OrderRow.swift
@@ -32,6 +32,13 @@ struct OrderRow: View {
         places(model.orderPlaces, isSending: model.selectedTopTierItem != nil)
     }
 
+    /// The center of the card in place `slot` of `places`, counted from the left, in a row with `frame`. The cards sit at the
+    /// row's right end.
+    static func cardCenter(slot: Int, places: Int, in frame: CGRect) -> CGPoint {
+        let fromRight = CGFloat(places - 1 - slot) * (OrderCard.width + gap) + OrderCard.width / 2
+        return CGPoint(x: frame.maxX - fromRight, y: frame.midY)
+    }
+
     var body: some View {
         let places = Self.places(for: model)
         ruler
```

**Create `App/Views/Spot.swift`:**

```swift
import SwiftUI

/// A place on a screen that something flies to or the tutorial's hand points at. The view that owns the place marks itself
/// with `spot(_:)`, and the screen reads where each one is (`SpotKey`), so no view passes its frame around by hand.
enum Spot: Hashable {
    /// The board's grid of cells.
    case board
    /// The row with the Goal card and the order cards.
    case orderRow
    /// The coin count.
    case coins
}

/// The marked places, as anchors the screen turns into frames in its own space.
struct SpotKey: PreferenceKey {
    static let defaultValue: [Spot: Anchor<CGRect>] = [:]

    static func reduce(value: inout [Spot: Anchor<CGRect>], nextValue: () -> [Spot: Anchor<CGRect>]) {
        value.merge(nextValue()) { _, new in new }
    }
}

extension View {
    /// Marks this view as `spot`. Places marked inside it keep their own marks.
    func spot(_ spot: Spot) -> some View {
        transformAnchorPreference(key: SpotKey.self, value: .bounds) { spots, anchor in
            spots[spot] = anchor
        }
    }
}
```

**Edit `App/Views/TownView.swift`:**

```diff
--- a/App/Views/TownView.swift
+++ b/App/Views/TownView.swift
@@ -97,7 +97,7 @@ struct TownView: View {
                 .layoutPriority(1)
             levelLine
             Spacer(minLength: 0)
-            CoinCount(coins: model.state.coins, rollDelay: Self.coinFlightSeconds)
+            CoinCount(coins: model.state.coins, rollDelay: CoinFlight.seconds)
                 .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("town")) } action: { coinFrame = $0 }
                 .layoutPriority(1)
             Button {
@@ -207,11 +207,6 @@ struct TownView: View {
         }
     }
 
-    /// How long a coin takes from the bubble to the count. The count's roll waits this long, so it turns as they land.
-    static let coinFlightSeconds: Double = 0.5
-    /// Coins in one flight. They leave one after another.
-    static let coinsPerFlight = 3
-
     /// Plays feels from now on: everything already in the log is skipped, never replayed (phase 5 decision D2).
     private func startLive() {
         feelCursor = model.feels.last?.id ?? feelCursor
@@ -246,8 +241,7 @@ struct TownView: View {
         flights.append(CoinFlight(
             id: flightCount,
             from: Self.bubblePoint(for: b, gridFrame: gridFrame, tileSide: tileSide),
-            // The coin picture in the pill: 5 points of padding plus half its 24 point width from the left edge.
-            to: CGPoint(x: coinFrame.minX + 17, y: coinFrame.midY)
+            to: CoinFlight.landing(in: coinFrame)
         ))
     }
 
@@ -269,62 +263,13 @@ struct TownView: View {
         GeometryReader { proxy in
             let origin = proxy.frame(in: .named("town")).origin
             ForEach(flights) { flight in
-                ForEach(0..<Self.coinsPerFlight, id: \.self) { i in
-                    FlyingCoin(
-                        from: CGPoint(x: flight.from.x - origin.x, y: flight.from.y - origin.y),
-                        to: CGPoint(x: flight.to.x - origin.x, y: flight.to.y - origin.y),
-                        delay: Double(i) * 0.07,
-                        isLast: i == Self.coinsPerFlight - 1
-                    ) {
-                        flights.removeAll { $0.id == flight.id }
-                    }
+                CoinFlightView(flight: flight) {
+                    flights.removeAll { $0.id == flight.id }
                 }
             }
+            .offset(x: -origin.x, y: -origin.y)
         }
         .allowsHitTesting(false)
         .accessibilityHidden(true)
     }
 }
-
-/// Coins on their way from a collect bubble to the coin count, both points in the "town" space.
-private struct CoinFlight: Identifiable, Equatable {
-    let id: Int
-    let from: CGPoint
-    let to: CGPoint
-}
-
-/// One coin flying from a collect bubble to the coin count (phase 5 spec section 4.1). Across and up move on different
-/// curves (slow then fast across, fast then slow up), so the coin rises first and swings into the count. Decorative:
-/// hidden from VoiceOver, takes no taps.
-private struct FlyingCoin: View {
-    let from: CGPoint
-    let to: CGPoint
-    /// Seconds before this coin leaves, so the coins of one collect go one after another.
-    let delay: Double
-    /// True for the last coin of a collect: its landing ends the flight.
-    let isLast: Bool
-    /// Called when the last coin lands.
-    let onLanded: () -> Void
-    @State private var across: CGFloat = 0
-    @State private var up: CGFloat = 0
-
-    var body: some View {
-        Image(decorative: ArtNames.coin)
-            .resizable()
-            .scaledToFit()
-            .frame(width: 22, height: 22)
-            .position(from)
-            .offset(x: across)
-            .offset(y: up)
-            .onAppear {
-                withAnimation(.easeIn(duration: TownView.coinFlightSeconds).delay(delay)) {
-                    across = to.x - from.x
-                }
-                withAnimation(.easeOut(duration: TownView.coinFlightSeconds).delay(delay)) {
-                    up = to.y - from.y
-                } completion: {
-                    if isLast { onLanded() }
-                }
-            }
-    }
-}
```

- [ ] **Step 4: The same tests pass.** Run Step 2's commands again.

Expected tests in each class, 0 failures: DeliveryMotionTests 5.

- [ ] **Step 5: Everything passes.** All core tests and all app tests (they can run at the same time).

Expected: core 328, app 542, 0 failures.

- [ ] **Step 6: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git status --short
git add App/Feel/CoinFlight.swift \
  App/Feel/DeliveryMotion.swift \
  App/Views/BoardView.swift \
  App/Views/ContentView.swift \
  App/Views/OrderRow.swift \
  App/Views/Spot.swift \
  App/Views/TownView.swift \
  AppTests/DeliveryMotionTests.swift
git commit -m "A handed over piece flies to its card, and the coins to the count"
git status --short
```

Expected: only the files of this task, then nothing. Add your harness's attribution lines to the commit.

### Task 14: Tansy's tutorial and the pointing hand

**Files:**
- Create: `App/Feel/HandMotion.swift`, `App/Model/TutorialGuide.swift`, `App/Views/TutorialViews.swift`
- Create (tests): `AppTests/TutorialGuideTests.swift`
- Modify: `App/Model/GameModel.swift`, `App/Views/BoardView.swift`, `App/Views/ContentView.swift`, `App/Views/GoalCard.swift`, `App/Views/RootView.swift`, `App/Views/Spot.swift`, `App/Views/StorageRow.swift`, `App/Views/TownToolRow.swift`, `App/Views/TownView.swift`

`TutorialGuide` works out from the game what Tansy says on each tab and where her hand points (spec 5.4, D11). Her line sits in the banner's place above the board whenever no notice needs it, and in the tool row on the Town tab while nothing is picked. The hand taps its place, or drags from one Twig to the other; with Reduce Motion it holds still. RootView reads a new line out with low priority, so it waits for a notice that is being read. The tutorial never locks anything and ends when the first cottage is finished.

- [ ] **Step 1: The tests first.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-14-tansy-s-tutorial-and-the-pointing.md --tests`

**Create `AppTests/TutorialGuideTests.swift`:**

```swift
import MergevaleCore
import SwiftUI
import XCTest
@testable import Mergevale

/// Tansy's line and where her hand points, through a whole first session (phase 5 spec section 5.4).
@MainActor
final class TutorialGuideTests: XCTestCase {
    private let plank = Item(chain: .lumber, tier: 2)
    private let wall = Item(chain: .lumber, tier: 6)
    private let foundation = Item(chain: .stone, tier: 6)
    private let text = StoryText.chapter1
    private let now = Date(timeIntervalSince1970: 3_000_000)

    private func boardLine(_ g: GameState) -> String? { TutorialGuide.line(in: g, onTownTab: false) }
    private func townLine(_ g: GameState) -> String? { TutorialGuide.line(in: g, onTownTab: true) }

    /// A new game past the tutorial's first `steps` steps, as far as the save knows.
    private func game(past steps: Int) -> GameState {
        var g = GameState.newGame()
        g.story.hasTappedToolShed = steps >= 1
        g.story.hasMerged = steps >= 2
        if steps >= 2 {
            g.orders = OrderBook(
                open: [Order(id: 1, villager: .mavis, item: plank, coins: 2, kind: .story)], nextID: 2
            )
        }
        if steps >= 3 {
            g.orders = OrderBook(nextID: 2, delivered: [.mavis])
        }
        return g
    }

    func testTheHandStartsAtTheToolShed() {
        let g = game(past: 0)
        XCTAssertEqual(boardLine(g), text.line(for: .tapToolShed, pieceMissing: false))
        XCTAssertEqual(TutorialGuide.boardTarget(in: g, picked: nil), .cell(GameState.toolShedStart))
        XCTAssertNil(townLine(g), "a step done on the board has no line on the Town tab")
        XCTAssertNil(TutorialGuide.townTarget(in: g, mode: .idle))
    }

    func testTheHandDragsOneTwigToTheOther() {
        var g = game(past: 1)
        XCTAssertEqual(boardLine(g), "Drag a Twig onto its twin. Two alike make one better.")
        XCTAssertEqual(TutorialGuide.boardTarget(in: g, picked: nil), .pair(Coord(2, 4), Coord(4, 4)))
        g.board[Coord(4, 4)] = nil
        XCTAssertEqual(TutorialGuide.boardTarget(in: g, picked: nil), .cell(GameState.toolShedStart), "one Twig needs another")
    }

    func testMavissPlankPointsAtHerCardOrBackAtTheToolShed() {
        var g = game(past: 2)
        XCTAssertEqual(boardLine(g), text.line(for: .handOverPlank, pieceMissing: true))
        XCTAssertEqual(TutorialGuide.boardTarget(in: g, picked: nil), .cell(GameState.toolShedStart))
        g.board[Coord(0, 0)] = .item(plank)
        XCTAssertEqual(boardLine(g), text.line(for: .handOverPlank, pieceMissing: false))
        XCTAssertEqual(TutorialGuide.boardTarget(in: g, picked: nil), .order(slot: 0))
    }

    func testAFirstTownPieceIsMadeThenSent() {
        var g = game(past: 3)
        XCTAssertEqual(boardLine(g), text.line(for: .makeTownPiece, pieceMissing: false))
        XCTAssertNil(TutorialGuide.boardTarget(in: g, picked: nil), "any way of making one is right")
        g.board[Coord(5, 5)] = .item(foundation)
        g.discovered.insert(foundation)
        XCTAssertEqual(boardLine(g), text.line(for: .sendToTown, pieceMissing: false))
        XCTAssertEqual(TutorialGuide.boardTarget(in: g, picked: nil), .cell(Coord(5, 5)))
        XCTAssertEqual(TutorialGuide.boardTarget(in: g, picked: Coord(5, 5)), .sendToTown)
    }

    func testTheCottageIsPutDownAndFilled() {
        var g = game(past: 3)
        g.discovered.insert(foundation)
        g.storage = [foundation]
        XCTAssertEqual(boardLine(g), "Open the Town tab and tap Build. The cottage goes first.")
        XCTAssertEqual(townLine(g), "Tap Build. The cottage goes first.")
        XCTAssertNil(TutorialGuide.boardTarget(in: g, picked: nil))
        XCTAssertEqual(TutorialGuide.townTarget(in: g, mode: .idle), .build)
        XCTAssertNil(TutorialGuide.townTarget(in: g, mode: .placing(.cottage)), "any free grass is right")

        _ = g.placeBlueprint(.cottage, at: Coord(1, 6))
        let id = g.town.blueprint?.id ?? -1
        XCTAssertEqual(townLine(g), text.lineInTown(for: .fillBlueprint, pieceMissing: false))
        XCTAssertEqual(TutorialGuide.townTarget(in: g, mode: .idle), .storage(foundation))
        XCTAssertEqual(TutorialGuide.townTarget(in: g, mode: .part(index: 0)), .building(id))
    }

    func testWhileTheCottageWaitsForPiecesTansySendsYouBackToTheBoard() {
        var g = game(past: 3)
        g.discovered.insert(foundation)
        g.storage = [foundation]
        _ = g.placeBlueprint(.cottage, at: Coord(1, 6))
        _ = g.addPart(fromStorage: 0, now: now)
        XCTAssertEqual(boardLine(g), "A cottage takes four pieces. Make the next one.")
        XCTAssertEqual(townLine(g), boardLine(g))
        XCTAssertNil(TutorialGuide.boardTarget(in: g, picked: nil))
        XCTAssertNil(TutorialGuide.townTarget(in: g, mode: .idle))

        // A second foundation is no use, a Timber wall is.
        g.board[Coord(0, 0)] = .item(foundation)
        XCTAssertNil(TutorialGuide.boardTarget(in: g, picked: nil))
        g.board[Coord(5, 5)] = .item(wall)
        XCTAssertEqual(boardLine(g), text.line(for: .sendToTown, pieceMissing: false))
        XCTAssertEqual(TutorialGuide.boardTarget(in: g, picked: nil), .cell(Coord(5, 5)))
        XCTAssertNil(townLine(g))
    }

    func testTheFinishedCottageEndsIt() {
        var g = game(past: 3)
        g.storage = Catalog.building(.cottage).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
        _ = g.placeBlueprint(.cottage, at: Coord(1, 6))
        for _ in 0..<4 { _ = g.addPart(fromStorage: 0, now: now) }
        XCTAssertNil(boardLine(g))
        XCTAssertNil(townLine(g))
        XCTAssertNil(TutorialGuide.boardTarget(in: g, picked: nil))
        XCTAssertNil(TutorialGuide.townTarget(in: g, mode: .idle))
    }

    // MARK: The hand

    func testTheHandsPointsComeFromTheMarkedPlaces() throws {
        let frames: [Spot: CGRect] = [
            .board: CGRect(x: 16, y: 200, width: 7 * 44 + 6 * 6, height: 9 * 44 + 8 * 6),
            .orderRow: CGRect(x: 16, y: 90, width: 358, height: 75),
            .build: CGRect(x: 200, y: 600, width: 44, height: 44),
            .storage(foundation): CGRect(x: 24, y: 700, width: 44, height: 44),
            .townGrid: CGRect(x: 16, y: 80, width: 358, height: 440),
        ]
        let pair = try XCTUnwrap(BoardTutorialHand.points(for: .pair(Coord(0, 0), Coord(6, 0)), frames: frames, places: 1))
        XCTAssertEqual(pair.from, CGPoint(x: 38, y: 222))
        XCTAssertEqual(pair.to, CGPoint(x: 338, y: 222))
        let card = try XCTUnwrap(BoardTutorialHand.points(for: .order(slot: 0), frames: frames, places: 1))
        XCTAssertEqual(card.from, CGPoint(x: 336, y: 151))
        XCTAssertNil(BoardTutorialHand.points(for: .order(slot: 0), frames: frames, places: 0), "no card shows")
        XCTAssertNil(BoardTutorialHand.points(for: .sendToTown, frames: frames, places: 1), "the button does not show")

        var g = GameState.newGame()
        _ = g.placeBlueprint(.cottage, at: Coord(1, 6))
        let id = try XCTUnwrap(g.town.blueprint?.id)
        func town(_ target: TutorialGuide.Target) -> CGPoint? {
            TownTutorialHand.point(for: target, frames: frames, town: g.town, tileSide: 44)
        }
        XCTAssertEqual(town(.build), CGPoint(x: 222, y: 622))
        XCTAssertEqual(town(.storage(foundation)), CGPoint(x: 46, y: 722))
        // The grid is 352 wide, centered in 358, so it starts at 19. A cottage is 2 by 2.
        XCTAssertEqual(town(.building(id)), CGPoint(x: 19 + 2 * 44, y: 80 + 7 * 44))
    }

    func testTheHandTapsAndDragsAndStartsEachRoundTheSame() {
        XCTAssertEqual(HandMotion.tap(at: 0).press, 1, accuracy: 0.001)
        XCTAssertEqual(HandMotion.tap(at: HandMotion.tapSeconds / 2).press, 0, accuracy: 0.001)
        XCTAssertEqual(HandMotion.drag(at: 0.45), HandMotion.Pose(along: 0, press: 1, opacity: 1))
        XCTAssertEqual(HandMotion.drag(at: 1.5), HandMotion.Pose(along: 1, press: 1, opacity: 1))
        XCTAssertEqual(HandMotion.drag(at: 2.4).opacity, 0, accuracy: 0.001)
        XCTAssertEqual(HandMotion.drag(at: 1).along, HandMotion.drag(at: 1 + HandMotion.dragSeconds).along, accuracy: 0.001)
        for step in 0...100 {
            let pose = HandMotion.drag(at: Double(step) * 0.05)
            XCTAssertTrue((0...1).contains(pose.along) && (0...1).contains(pose.press) && (0...1).contains(pose.opacity))
        }
    }

    // MARK: The model

    /// Nothing shows until the screens have started the story, and the merge moves Tansy on.
    func testTheModelStartsAndMovesTheTutorial() {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let model = GameModel(saveURL: url)
        XCTAssertNil(model.tutorialLine(onTownTab: false))
        XCTAssertNil(model.tutorialBoardTarget)
        model.beginStory()
        model.skipScene()
        XCTAssertEqual(model.tutorialLine(onTownTab: false), text.line(for: .tapToolShed, pieceMissing: false))
        model.tapCell(GameState.toolShedStart)
        XCTAssertEqual(model.tutorialLine(onTownTab: false), text.line(for: .mergeTwigs, pieceMissing: false))
        model.drop(from: Coord(2, 4), to: Coord(4, 4))
        XCTAssertEqual(model.tutorialLine(onTownTab: false), text.line(for: .handOverPlank, pieceMissing: false))
        XCTAssertEqual(model.tutorialBoardTarget, .order(slot: 0))
        model.handOver(model.state.orders.open[0].id)
        XCTAssertEqual(model.tutorialLine(onTownTab: false), text.line(for: .makeTownPiece, pieceMissing: false))
        model.newGame()
        XCTAssertNotNil(model.playingScene, "Start over plays the first scene again")
        XCTAssertEqual(model.tutorialLine(onTownTab: false), text.line(for: .tapToolShed, pieceMissing: false))
    }
}
```

- [ ] **Step 2: See them fail.** `xcodegen generate -q`, then app tests `TutorialGuideTests`.

Expected: the build fails; one of the errors is `cannot find 'TutorialGuide' in scope`.

- [ ] **Step 3: The code.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-14-tansy-s-tutorial-and-the-pointing.md --code`

**Create `App/Feel/HandMotion.swift`:**

```swift
import CoreGraphics
import Foundation

/// The pointing hand's motion (phase 5 spec section 5.4), as pure math the tests can check: it taps the place it points at
/// over and over, or drags from one piece to the other. With Reduce Motion it holds still (`rest`).
enum HandMotion {
    struct Pose: Equatable {
        /// How far along the drag the hand is: 0 on the first piece, 1 on the second.
        var along: CGFloat
        /// 1 when the fingertip touches, 0 when it is lifted.
        var press: CGFloat
        var opacity: Double
    }

    /// The hand at rest, its fingertip on the place.
    static let rest = Pose(along: 0, press: 1, opacity: 1)

    /// One tap, in seconds.
    static let tapSeconds: Double = 1.4
    /// One drag and the wait before the next, in seconds.
    static let dragSeconds: Double = 2.6

    static func tap(at seconds: Double) -> Pose {
        Pose(along: 0, press: CGFloat(0.5 + 0.5 * cos(2 * .pi * seconds / tapSeconds)), opacity: 1)
    }

    /// Down on the first piece, across to the second, up and away, then a short wait with no hand.
    static func drag(at seconds: Double) -> Pose {
        let t = seconds.truncatingRemainder(dividingBy: dragSeconds)
        return Pose(
            along: ease(part(t, from: 0.45, to: 1.45)),
            press: t < 1.75 ? part(t, from: 0, to: 0.3) : 1 - part(t, from: 1.75, to: 2.05),
            opacity: Double(min(part(t, from: 0, to: 0.2), 1 - part(t, from: 1.8, to: 2.1)))
        )
    }

    /// How far `t` is from `start` to `end`, held between 0 and 1.
    private static func part(_ t: Double, from start: Double, to end: Double) -> CGFloat {
        CGFloat(min(max((t - start) / (end - start), 0), 1))
    }

    /// Slow at both ends.
    private static func ease(_ x: CGFloat) -> CGFloat {
        x * x * (3 - 2 * x)
    }
}
```

**Edit `App/Model/GameModel.swift`:**

```diff
--- a/App/Model/GameModel.swift
+++ b/App/Model/GameModel.swift
@@ -514,6 +514,23 @@ final class GameModel {
         show(.villager(order.villager), StoryText.chapter1.line(for: order))
     }
 
+    // MARK: Tutorial (phase 5 spec section 5.4)
+
+    /// What Tansy says now on the board screen or the Town tab, nil once the tutorial is over and before the story is on.
+    func tutorialLine(onTownTab: Bool) -> String? {
+        storyIsOn ? TutorialGuide.line(in: state, onTownTab: onTownTab) : nil
+    }
+
+    /// Where her hand points on the board screen.
+    var tutorialBoardTarget: TutorialGuide.Target? {
+        storyIsOn ? TutorialGuide.boardTarget(in: state, picked: selected) : nil
+    }
+
+    /// Where her hand points on the Town tab.
+    var tutorialTownTarget: TutorialGuide.Target? {
+        storyIsOn ? TutorialGuide.townTarget(in: state, mode: townMode) : nil
+    }
+
     // MARK: Board to town
 
     /// The picked top tier item, which the Goal card offers to send to the town.
```

**Create `App/Model/TutorialGuide.swift`:**

```swift
import MergevaleCore

/// What Tansy's tutorial shows (phase 5 spec section 5.4): her line on each tab, and the place her hand points at. Pure, read
/// from the game each time, so a step ends the moment the player does the thing and one already done is passed over. It never
/// locks anything.
enum TutorialGuide {
    /// A place the hand points at.
    enum Target: Hashable {
        /// A cell of the board.
        case cell(Coord)
        /// Two pieces to drag together: the hand moves from the first to the second.
        case pair(Coord, Coord)
        /// The card in this place, counted from the left, with its Hand over button.
        case order(slot: Int)
        /// The Send to town button on the Goal card.
        case sendToTown
        /// The Build button on the Town tab.
        case build
        /// This piece's slot in the town's storage.
        case storage(Item)
        /// The building with this id on the town grid.
        case building(Int)
    }

    private static let plank = Item(chain: .lumber, tier: 2)

    /// The step Tansy talks about now, nil once the tutorial is over. It is the game's own step, except that a piece the
    /// cottage needs and that still sits on the board has to be sent to the town first.
    static func step(in state: GameState) -> TutorialStep? {
        guard let step = state.tutorialStep else { return nil }
        if step == .fillBlueprint, storedPart(in: state) == nil, partOnBoard(in: state) != nil { return .sendToTown }
        return step
    }

    /// Tansy's line on the board screen or the Town tab. Nil when the tutorial is over, and on the Town tab also while the
    /// step is done on the board.
    static func line(in state: GameState, onTownTab: Bool) -> String? {
        guard let step = step(in: state) else { return nil }
        let missing = pieceIsMissing(for: step, in: state)
        let text = StoryText.chapter1
        return onTownTab ? text.lineInTown(for: step, pieceMissing: missing) : text.line(for: step, pieceMissing: missing)
    }

    /// Where the hand points on the board screen. `picked` is the cell the player has picked. Nil where there is nothing to
    /// point at: any way of making a town piece is right, and the tab bar has no place to measure.
    static func boardTarget(in state: GameState, picked: Coord?) -> Target? {
        switch step(in: state) {
        case .tapToolShed:
            return toolShed(in: state)
        case .mergeTwigs:
            guard let pair = state.board.firstMergeablePair() else { return toolShed(in: state) }
            return .pair(pair.first, pair.second)
        case .handOverPlank:
            guard state.board.firstCell(of: plank) != nil else { return toolShed(in: state) }
            return state.orders.open.firstIndex { $0.villager == .mavis }.map { .order(slot: $0) }
        case .sendToTown:
            if let picked, case .item(let item)? = state.board[picked], item.isTopTier { return .sendToTown }
            return (partOnBoard(in: state) ?? anyTopPiece(in: state)).map { .cell($0) }
        case .makeTownPiece, .placeBlueprint, .fillBlueprint, nil:
            return nil
        }
    }

    /// Where the hand points on the Town tab.
    static func townTarget(in state: GameState, mode: TownMode) -> Target? {
        switch (step(in: state), mode) {
        case (.placeBlueprint, .idle):
            return .build
        case (.fillBlueprint, .idle):
            return storedPart(in: state).map { .storage($0) }
        case (.fillBlueprint, .part(let index)):
            guard let cottage = state.town.blueprint, state.storage.indices.contains(index),
                  cottage.stillNeeds(state.storage[index]) > 0 else { return nil }
            return .building(cottage.id)
        default:
            return nil
        }
    }

    /// True while the piece the step needs is not there yet.
    private static func pieceIsMissing(for step: TutorialStep, in state: GameState) -> Bool {
        switch step {
        case .handOverPlank: return state.board.firstCell(of: plank) == nil
        case .fillBlueprint: return storedPart(in: state) == nil
        default: return false
        }
    }

    private static func toolShed(in state: GameState) -> Target? {
        Board.allCoords.first {
            guard case .generator(let generator)? = state.board[$0] else { return false }
            return generator.chain == .lumber
        }.map { .cell($0) }
    }

    /// The first stored piece the open blueprint still needs.
    private static func storedPart(in state: GameState) -> Item? {
        guard let blueprint = state.town.blueprint else { return nil }
        return state.storage.first { blueprint.stillNeeds($0) > 0 }
    }

    /// The cell of the first piece on the board that the open blueprint still needs.
    private static func partOnBoard(in state: GameState) -> Coord? {
        guard let blueprint = state.town.blueprint else { return nil }
        return Board.allCoords.first {
            guard case .item(let item)? = state.board[$0] else { return false }
            return blueprint.stillNeeds(item) > 0
        }
    }

    private static func anyTopPiece(in state: GameState) -> Coord? {
        Board.allCoords.first {
            guard case .item(let item)? = state.board[$0] else { return false }
            return item.isTopTier
        }
    }
}
```

**Edit `App/Views/BoardView.swift`:**

```diff
--- a/App/Views/BoardView.swift
+++ b/App/Views/BoardView.swift
@@ -52,6 +52,8 @@ struct BoardView: View {
                     model.dismissNotice(id: id)
                 }
                 .frame(height: NoticeBanner.height)
+                // Tansy's line while the tutorial runs, whenever no notice needs the place.
+                .background { TutorialSlot(line: model.notice == nil ? model.tutorialLine(onTownTab: false) : nil) }
                 // Drawn over the grid, so a banner taller than its room (centered on it) shows over the top row instead of
                 // under it. One and two line banners sit as before.
                 .zIndex(1)
```

**Edit `App/Views/ContentView.swift`:**

```diff
--- a/App/Views/ContentView.swift
+++ b/App/Views/ContentView.swift
@@ -53,10 +53,13 @@ struct ContentView: View {
             BoardView(model: model)
         }
         .padding()
-        // A handed over piece flies from its cell to the order's card, and the coins from there to the count.
+        // A handed over piece flies from its cell to the order's card, and the coins from there to the count. Tansy's hand
+        // points over the same places while the tutorial runs.
         .overlayPreferenceValue(SpotKey.self) { anchors in
             GeometryReader { geo in
-                DeliveryFlights(model: model, frames: anchors.mapValues { geo[$0] })
+                let frames = anchors.mapValues { geo[$0] }
+                DeliveryFlights(model: model, frames: frames)
+                BoardTutorialHand(model: model, frames: frames)
             }
         }
         .background { SceneBackground(scene: model.scene) }
```

**Edit `App/Views/GoalCard.swift`:**

```diff
--- a/App/Views/GoalCard.swift
+++ b/App/Views/GoalCard.swift
@@ -138,6 +138,7 @@ struct GoalCard: View {
             }
             // Its sound is the send to town sound from the feel log, so the button plays none (phase 5A contract D12).
             .buttonStyle(PressFeel())
+            .spot(.sendToTown)
             .layoutPriority(1)
             .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
         }
```

**Edit `App/Views/RootView.swift`:**

```diff
--- a/App/Views/RootView.swift
+++ b/App/Views/RootView.swift
@@ -59,6 +59,14 @@ struct RootView: View {
                 AccessibilityNotification.Announcement(notice.spokenText).post()
             }
         }
+        // Tansy's tutorial line, read out when it changes and nothing covers the screen. Low priority: it waits for a notice
+        // that is being read.
+        .onChange(of: tutorialLine, initial: true) { _, line in
+            guard let line else { return }
+            var said = AttributedString(TutorialSlot.spoken(line))
+            said.accessibilitySpeechAnnouncementPriority = .low
+            AccessibilityNotification.Announcement(said).post()
+        }
         // Sounds and haptics for new moments come from here only (phase 5 decision D2): both tabs stay alive, so a tab
         // would play them twice. `initial` also plays, once, what the model logged before any view existed (builds that
         // ended while the app was closed).
@@ -129,6 +137,11 @@ struct RootView: View {
         }
     }
 
+    /// What Tansy says on the tab that shows, nil while something covers it.
+    private var tutorialLine: String? {
+        model.isScreenCovered ? nil : model.tutorialLine(onTownTab: tab == .town)
+    }
+
     /// Plays `feedback` through the `sensoryFeedback` modifier, nil plays nothing (phase 5 spec section 4.2).
     private func playHaptic(_ feedback: SensoryFeedback?) {
         guard let feedback else { return }
```

**Edit `App/Views/Spot.swift`:**

```diff
--- a/App/Views/Spot.swift
+++ b/App/Views/Spot.swift
@@ -1,3 +1,4 @@
+import MergevaleCore
 import SwiftUI
 
 /// A place on a screen that something flies to or the tutorial's hand points at. The view that owns the place marks itself
@@ -9,6 +10,14 @@ enum Spot: Hashable {
     case orderRow
     /// The coin count.
     case coins
+    /// The Send to town button on the Goal card.
+    case sendToTown
+    /// The Build button on the Town tab.
+    case build
+    /// A piece's slot in the town's storage.
+    case storage(Item)
+    /// The view the town grid is centered in.
+    case townGrid
 }
 
 /// The marked places, as anchors the screen turns into frames in its own space.
```

**Edit `App/Views/StorageRow.swift`:**

```diff
--- a/App/Views/StorageRow.swift
+++ b/App/Views/StorageRow.swift
@@ -75,6 +75,7 @@ struct StorageRow: View {
             .overlay(alignment: .bottomTrailing) {
                 if group.count >= 2 { countBadge(group.count) }
             }
+            .spot(.storage(group.item))
             .offset(drag?.index == index ? (drag?.offset ?? .zero) : .zero)
             .zIndex(drag?.index == index ? 1 : 0)
             .onTapGesture { model.tapStorage(index) }
```

**Edit `App/Views/TownToolRow.swift`:**

```diff
--- a/App/Views/TownToolRow.swift
+++ b/App/Views/TownToolRow.swift
@@ -2,7 +2,7 @@ import MergevaleCore
 import SwiftUI
 
 /// Under the grid: what the next tap does, and the buttons for the mode (Build and Road when idle; Cancel, Remove or
-/// Done otherwise).
+/// Done otherwise). While the tutorial runs and nothing is picked, Tansy says what to do instead (phase 5 spec section 5.4).
 struct TownToolRow: View {
     let model: GameModel
     /// The menu sounds (phase 5 spec section 4.3).
@@ -11,12 +11,17 @@ struct TownToolRow: View {
 
     var body: some View {
         HStack(spacing: 10) {
-            Text(instruction)
+            if tutorialLine != nil {
+                VillagerHead(villager: .tansy, face: .happy, side: 36)
+                    .padding(.vertical, 6)
+            }
+            Text(tutorialLine ?? instruction)
                 .font(Typeface.scaled(Typeface.text, size: 14, relativeTo: .footnote))
                 .foregroundStyle(Palette.hint)
                 .lineLimit(3)
                 .minimumScaleFactor(0.7)
                 .frame(maxWidth: .infinity, alignment: .leading)
+                .accessibilityLabel(tutorialLine.map(TutorialSlot.spoken) ?? instruction)
             buttons
         }
         .padding(.horizontal, 12)
@@ -80,6 +85,10 @@ struct TownToolRow: View {
         }.joined(separator: "\n")
     }
 
+    private var tutorialLine: String? {
+        model.townMode == .idle ? model.tutorialLine(onTownTab: true) : nil
+    }
+
     private var instruction: String {
         Self.instruction(for: model.townMode, in: model.state)
     }
@@ -115,6 +124,7 @@ struct TownToolRow: View {
         switch model.townMode {
         case .idle:
             toolButton("Build", enabled: model.state.town.blueprint == nil) { choosingBuilding = true }
+                .spot(.build)
             toolButton("Road \(model.state.town.roadStock)") { model.toggleRoadMode() }
         case .road:
             toolButton("Done") { model.toggleRoadMode() }
```

**Edit `App/Views/TownView.swift`:**

```diff
--- a/App/Views/TownView.swift
+++ b/App/Views/TownView.swift
@@ -38,6 +38,7 @@ struct TownView: View {
             header
             TownGridView(model: model, tileSide: $tileSide, settles: settles, puffing: puffing)
                 .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("town")) } action: { gridFrame = $0 }
+                .spot(.townGrid)
                 .overlay(alignment: .top) {
                     NoticeBanner(notice: model.notice) { id in model.dismissNotice(id: id) }
                         .frame(height: NoticeBanner.height)
@@ -50,6 +51,12 @@ struct TownView: View {
         .padding()
         // Inside the "town" space, so the flights' points (bubble and coin count, both measured there) line up.
         .overlay { coinFlights }
+        // Tansy's hand points at the place the tutorial talks about.
+        .overlayPreferenceValue(SpotKey.self) { anchors in
+            GeometryReader { geo in
+                TownTutorialHand(model: model, frames: anchors.mapValues { geo[$0] }, tileSide: tileSide)
+            }
+        }
         .coordinateSpace(name: "town")
         .background { SceneBackground(scene: model.scene) }
         .sheet(isPresented: $showingShop) {
@@ -198,6 +205,16 @@ struct TownView: View {
         )
     }
 
+    /// The middle of building `b`'s tiles, in the space `gridFrame` is in.
+    static func center(of b: Building, gridFrame: CGRect, tileSide: CGFloat) -> CGPoint {
+        let left = gridFrame.minX + (gridFrame.width - tileSide * CGFloat(Town.width)) / 2
+        let top = gridFrame.minY + (gridFrame.height - tileSide * CGFloat(Town.height)) / 2
+        return CGPoint(
+            x: left + (CGFloat(b.origin.x) + CGFloat(b.spec.width) / 2) * tileSide,
+            y: top + (CGFloat(b.origin.y) + CGFloat(b.spec.height) / 2) * tileSide
+        )
+    }
+
     /// The building coins came from: the cottage whose bubble was collected, or the Town Hall for the gift. Nil for a
     /// gift with no Town Hall or a building that is gone, and then no coins fly.
     static func building(for source: CoinSource, in town: Town) -> Building? {
```

**Create `App/Views/TutorialViews.swift`:**

```swift
import MergevaleCore
import SwiftUI

/// Tansy's line beside her portrait in the banner's place above the board (phase 5 spec section 5.4). A notice takes the
/// place while it shows, and the line comes back after it. Takes no taps.
struct TutorialSlot: View {
    /// Nil while the tutorial has nothing to say, or while a notice shows.
    let line: String?

    var body: some View {
        ZStack {
            if let line {
                HStack(spacing: 10) {
                    VillagerHead(villager: .tansy, face: .happy, side: 40)
                    Text(line)
                        .font(Typeface.scaled(Typeface.bold, size: 15, relativeTo: .subheadline))
                        .foregroundStyle(Palette.ink)
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 10)
                .frame(maxHeight: .infinity)
                .background { FrostedPanel(cornerRadius: 14, shadowRadius: 6, shadowY: 3) }
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Self.spoken(line))
                .accessibilityAddTraits(.isStaticText)
                .id(line)
                .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: NoticeBanner.height)
        .animation(.easeOut(duration: 0.2), value: line)
        .allowsHitTesting(false)
    }

    /// What VoiceOver reads for her line.
    static func spoken(_ line: String) -> String {
        "\(Villager.tansy.firstName): \(line)"
    }
}

/// Tansy's pointing hand over a screen (phase 5 spec section 5.4). It taps the place it points at, or drags from one point to
/// the other; with Reduce Motion it holds still. Decorative: hidden from VoiceOver, takes no taps.
struct TutorialHand: View {
    /// Where the fingertip goes, and for a drag where it ends, in this view's space.
    let from: CGPoint
    var to: CGPoint?
    /// True while something covers the screen, so nothing moves unseen.
    let isPaused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var began = Date.now

    /// The hand's size, in points.
    private static let side: CGFloat = 34
    /// How far a lifted fingertip is from the place, in points.
    private static let lift: CGFloat = 9

    var body: some View {
        TimelineView(.animation(paused: reduceMotion || isPaused)) { timeline in
            let pose = pose(at: timeline.date.timeIntervalSince(began))
            let end = to ?? from
            let up = (1 - pose.press) * Self.lift
            Image(systemName: "hand.point.up.left.fill")
                .resizable()
                .scaledToFit()
                .foregroundStyle(.white)
                .shadow(color: Palette.ink, radius: 0.6)
                .shadow(color: Palette.ink, radius: 0.6)
                .shadow(color: .black.opacity(0.35), radius: 3, x: 1, y: 3)
                .frame(width: Self.side, height: Self.side)
                .opacity(pose.opacity)
                // The fingertip is the picture's top left corner.
                .position(
                    x: from.x + (end.x - from.x) * pose.along + Self.side / 2 - 3 + up,
                    y: from.y + (end.y - from.y) * pose.along + Self.side / 2 - 3 + up
                )
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func pose(at seconds: Double) -> HandMotion.Pose {
        if reduceMotion { return HandMotion.rest }
        return to == nil ? HandMotion.tap(at: seconds) : HandMotion.drag(at: seconds)
    }
}

/// The hand on the board screen: turns the tutorial's target into points from the marked places.
struct BoardTutorialHand: View {
    let model: GameModel
    let frames: [Spot: CGRect]

    var body: some View {
        if let target = model.tutorialBoardTarget,
           let points = Self.points(for: target, frames: frames, places: OrderRow.places(for: model).count) {
            TutorialHand(from: points.from, to: points.to, isPaused: model.isScreenCovered)
                .id(target)
        }
    }

    /// The fingertip's point for `target`, and the end of the drag for two pieces. `places` is how many order cards the row
    /// shows room for. Nil when the place is not on screen.
    static func points(
        for target: TutorialGuide.Target, frames: [Spot: CGRect], places: Int
    ) -> (from: CGPoint, to: CGPoint?)? {
        switch target {
        case .cell(let c):
            return frames[.board].map { (DeliveryMotion.center(of: c, in: $0), nil) }
        case .pair(let first, let second):
            return frames[.board].map { (DeliveryMotion.center(of: first, in: $0), DeliveryMotion.center(of: second, in: $0)) }
        case .order(let slot):
            guard slot < places, let row = frames[.orderRow] else { return nil }
            // The Hand over button is at the card's lower edge.
            return (CGPoint(x: OrderRow.cardCenter(slot: slot, places: places, in: row).x, y: row.maxY - 14), nil)
        case .sendToTown:
            return frames[.sendToTown].map { (CGPoint(x: $0.midX, y: $0.midY), nil) }
        case .build, .storage, .building:
            return nil
        }
    }
}

/// The hand on the Town tab.
struct TownTutorialHand: View {
    let model: GameModel
    let frames: [Spot: CGRect]
    let tileSide: CGFloat

    var body: some View {
        if let target = model.tutorialTownTarget,
           let point = Self.point(for: target, frames: frames, town: model.state.town, tileSide: tileSide) {
            TutorialHand(from: point, isPaused: model.isScreenCovered)
                .id(target)
        }
    }

    /// The fingertip's point for `target`, nil when the place is not on screen.
    static func point(
        for target: TutorialGuide.Target, frames: [Spot: CGRect], town: Town, tileSide: CGFloat
    ) -> CGPoint? {
        switch target {
        case .build:
            return frames[.build].map { CGPoint(x: $0.midX, y: $0.midY) }
        case .storage(let item):
            return frames[.storage(item)].map { CGPoint(x: $0.midX, y: $0.midY) }
        case .building(let id):
            guard let grid = frames[.townGrid], let b = town.building(id: id) else { return nil }
            return TownView.center(of: b, gridFrame: grid, tileSide: tileSide)
        case .cell, .pair, .order, .sendToTown:
            return nil
        }
    }
}
```

- [ ] **Step 4: The same tests pass.** Run Step 2's commands again.

Expected tests in each class, 0 failures: TutorialGuideTests 10.

- [ ] **Step 5: Everything passes.** All core tests and all app tests (they can run at the same time).

Expected: core 328, app 552, 0 failures.

- [ ] **Step 6: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git status --short
git add App/Feel/HandMotion.swift \
  App/Model/GameModel.swift \
  App/Model/TutorialGuide.swift \
  App/Views/BoardView.swift \
  App/Views/ContentView.swift \
  App/Views/GoalCard.swift \
  App/Views/RootView.swift \
  App/Views/Spot.swift \
  App/Views/StorageRow.swift \
  App/Views/TownToolRow.swift \
  App/Views/TownView.swift \
  App/Views/TutorialViews.swift \
  AppTests/TutorialGuideTests.swift
git commit -m "Tansy's tutorial: her line on both tabs and the pointing hand"
git status --short
```

Expected: only the files of this task, then nothing. Add your harness's attribution lines to the commit.

### Task 15: Small leftovers from the 5A review

**Files:**
- Modify: `App/Feel/IdleNudge.swift`, `App/Views/SettingsSheet.swift`
- Modify (tests): `AppTests/IdleNudgeTests.swift`, `AppTests/SystemSoundPlayerTests.swift`, `AppTests/ViewTextTests.swift`

Items 2 and 8 of `docs/sessions/logs/5A-17.md`. The idle wiggle comes back only after a touch, no longer after a tab trip, a sheet or a scene. Three tests whose names promised more than they check get honest names. The Start over question now says that the story starts again.

- [ ] **Step 1: The tests first.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-15-small-leftovers-from-the-5a-review.md --tests`

**Edit `AppTests/IdleNudgeTests.swift`:**

```diff
--- a/AppTests/IdleNudgeTests.swift
+++ b/AppTests/IdleNudgeTests.swift
@@ -49,9 +49,15 @@ final class IdleNudgeTests: XCTestCase {
         XCTAssertFalse(dragging.allowWiggle)
     }
 
-    func testANewTouchMakesNewConditionsSoTheWaitStartsAgain() {
+    /// After a wiggle, coming back from the town, a sheet or a scene starts no new wait; a touch does.
+    func testOnlyATouchStartsTheNextWait() {
+        XCTAssertTrue(idle.startWait(nudgedAt: nil))
+        XCTAssertFalse(idle.startWait(nudgedAt: idle.touches))
         var touched = idle
         touched.touches += 1
-        XCTAssertNotEqual(touched, idle)
+        XCTAssertNotEqual(touched, idle, "a change starts the view's wait again")
+        XCTAssertTrue(touched.startWait(nudgedAt: idle.touches))
+        touched.covered = true
+        XCTAssertFalse(touched.startWait(nudgedAt: idle.touches))
     }
 }
```

**Edit `AppTests/SystemSoundPlayerTests.swift`:**

```diff
--- a/AppTests/SystemSoundPlayerTests.swift
+++ b/AppTests/SystemSoundPlayerTests.swift
@@ -50,7 +50,7 @@ final class SystemSoundPlayerTests: XCTestCase {
         XCTAssertFalse(secondButton === firstButton)
     }
 
-    func testASoundThatIsNotBundledStaysSilent() {
+    func testASoundThatIsNotBundledHasNoPlayer() {
         let player = SystemSoundPlayer(bundle: bundleWithNoSounds)
         XCTAssertNil(player.nextPlayer(for: .button))
         player.play(.button)
```

**Edit `AppTests/ViewTextTests.swift`:**

```diff
--- a/AppTests/ViewTextTests.swift
+++ b/AppTests/ViewTextTests.swift
@@ -188,7 +188,7 @@ final class ViewTextTests: XCTestCase {
         XCTAssertEqual(LevelUpCard.title(level: 3), "Town level 3")
     }
 
-    func testTheLevelCardClosesWithAContinueButton() {
+    func testTheLevelCardsButtonSaysContinue() {
         XCTAssertEqual(LevelUpCard.continueLabel, "Continue")
     }
 
@@ -202,10 +202,10 @@ final class ViewTextTests: XCTestCase {
         XCTAssertEqual(SettingsSheet.close, "Close")
     }
 
-    func testStartOverInSettingsAsksTheSameQuestionAsTheOldNewGameButton() {
+    func testStartOverInSettingsAsksFirstAndSaysWhatGoes() {
         XCTAssertEqual(SettingsSheet.startOver, "Start over")
         XCTAssertEqual(SettingsSheet.startOverQuestion, "Start over?")
-        XCTAssertEqual(SettingsSheet.startOverMessage, "This clears the board, the town, storage and coins.")
+        XCTAssertEqual(SettingsSheet.startOverMessage, "This clears the board, the town, storage and coins, and the story starts again.")
         XCTAssertEqual(SettingsSheet.cancel, "Cancel")
     }
 
```

- [ ] **Step 2: See them fail.** `xcodegen generate -q`, then app tests `IdleNudgeTests`, `SystemSoundPlayerTests`, `ViewTextTests`.

Expected: the build fails; one of the errors is `value of type 'IdleNudge.Conditions' has no member 'startWait'`.

- [ ] **Step 3: The code.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-15-small-leftovers-from-the-5a-review.md --code`

**Edit `App/Feel/IdleNudge.swift`:**

```diff
--- a/App/Feel/IdleNudge.swift
+++ b/App/Feel/IdleNudge.swift
@@ -2,8 +2,8 @@ import MergevaleCore
 import SwiftUI
 
 /// The rules of the idle nudge (phase 5 spec section 3 and the table in section 4.1, phase 5A plan D11): after 10 seconds
-/// of wall time with no touch on the board screen, the first two pieces that can merge wiggle once. The next touch starts
-/// a new wait, so it plays once per idle stretch. Kept out of the view so the tests can check when it may play.
+/// of wall time with no touch on the board screen, the first two pieces that can merge wiggle once. Only the next touch
+/// starts a new wait, so it plays once per idle stretch. Kept out of the view so the tests can check when it may play.
 enum IdleNudge {
     /// How long the board waits after the latest touch. Wall time, never the game clock, which holds after a restart.
     static let delay: Duration = .seconds(10)
@@ -35,13 +35,19 @@ enum IdleNudge {
         var allowWiggle: Bool {
             motion == .wiggle && boardOnScreen && appActive && !covered && !picked && !dragging
         }
+
+        /// True when a wait may start: a wiggle may play, and there was a touch since the last one. `nudgedAt` is the touch
+        /// count when the board last wiggled. A tab trip, a story scene or a sheet is not a touch.
+        func startWait(nudgedAt: Int?) -> Bool {
+            allowWiggle && touches != nudgedAt
+        }
     }
 }
 
 /// Runs the idle nudge's wait for the board (phase 5A plan D11). The wait starts again whenever the conditions change: a
 /// touch the model counts, a drag starting or ending, the board coming on screen, the app coming to the front, a cover
 /// opening or closing, a pick, or Reduce Motion. When the wait ends, the pair is found on the board as it is then, since
-/// pieces may have moved meanwhile.
+/// pieces may have moved meanwhile. After a wiggle only a touch starts the next wait.
 struct IdleNudgeTimer: ViewModifier {
     let model: GameModel
     /// True while a piece is being dragged.
@@ -54,6 +60,8 @@ struct IdleNudgeTimer: ViewModifier {
     /// True while the board is on screen. The tab bar keeps the board alive while the Town tab shows, and says so through
     /// onAppear and onDisappear (phase 5A plan D18).
     @State private var visible = false
+    /// The touch count when the board last wiggled.
+    @State private var nudgedAt: Int?
 
     func body(content: Content) -> some View {
         let conditions = IdleNudge.Conditions(
@@ -69,9 +77,10 @@ struct IdleNudgeTimer: ViewModifier {
             .onAppear { visible = true }
             .onDisappear { visible = false }
             .task(id: conditions) {
-                guard conditions.allowWiggle else { return }
+                guard conditions.startWait(nudgedAt: nudgedAt) else { return }
                 try? await Task.sleep(for: IdleNudge.delay)
                 guard !Task.isCancelled, let pair = model.state.board.firstMergeablePair() else { return }
+                nudgedAt = conditions.touches
                 onNudge(pair)
             }
     }
```

**Edit `App/Views/SettingsSheet.swift`:**

```diff
--- a/App/Views/SettingsSheet.swift
+++ b/App/Views/SettingsSheet.swift
@@ -25,7 +25,7 @@ struct SettingsSheet: View {
     static let close = "Close"
     static let startOver = "Start over"
     static let startOverQuestion = "Start over?"
-    static let startOverMessage = "This clears the board, the town, storage and coins."
+    static let startOverMessage = "This clears the board, the town, storage and coins, and the story starts again."
     static let cancel = "Cancel"
 
     /// The notes row's words: "Turn on notes" while the system has never asked, "Notification settings" after.
```

- [ ] **Step 4: The same tests pass.** Run Step 2's commands again.

Expected tests in each class, 0 failures: IdleNudgeTests 6, SystemSoundPlayerTests 7, ViewTextTests 30.

- [ ] **Step 5: Everything passes.** All core tests and all app tests (they can run at the same time).

Expected: core 328, app 552, 0 failures.

- [ ] **Step 6: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git status --short
git add App/Feel/IdleNudge.swift \
  App/Views/SettingsSheet.swift \
  AppTests/IdleNudgeTests.swift \
  AppTests/SystemSoundPlayerTests.swift \
  AppTests/ViewTextTests.swift
git commit -m "Idle nudge waits for a touch; honest test names; Start over names the story"
git status --short
```

Expected: only the files of this task, then nothing. Add your harness's attribution lines to the commit.

### Task 16: Finish: version, full test run, walkthrough, docs and report

**Files:**
- Modify: `project.yml` (`MARKETING_VERSION`), `docs/HANDOFF.md` (section 3 and one line of section 4), `docs/RELEASING.md` (section 3, the tester list, the run log), `README.md` (a new last section)
- Throwaway, never committed (all under the git-ignored `build/`): `build/seed5b/`, `build/5b-seeds/`, `build/5b-uitests/`, `build/5b-walk.sh`, `build/5b-walk/`, `build/5b-walk-target.py`, `build/5b-docs-edit.py`, `build/5b-*.log`

This is the phase end step: session model Opus, `docs/sessions/procedures/phase-end.md`. The walkthrough tools below were run in the scratch copy while this plan was written, and every pass went as described.

- [ ] **Step 1: The version.** 0.6.0 is a new version, so `CURRENT_PROJECT_VERSION` stays 1.

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && sed -i '' 's/^    MARKETING_VERSION: 0\.5\.0$/    MARKETING_VERSION: 0.6.0/' project.yml && grep -n "MARKETING_VERSION:\|CURRENT_PROJECT_VERSION:" project.yml && xcodegen generate -q
git add project.yml && git commit -m "Version 0.6.0 (1) for the phase 5B tester build"
```

Expected: `MARKETING_VERSION: 0.6.0` and `CURRENT_PROJECT_VERSION: 1`. (It is committed first, because Step 5 changes `project.yml` for a while and then restores it.)

- [ ] **Step 2: Put in the walkthrough tools.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-16-finish-version-full-test-run-walkthrough.md --code && python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-16-finish-version-full-test-run-walkthrough.md --tests && chmod +x build/5b-walk.sh && mkdir -p build/5b-seeds && cp -R Packages/MergevaleCore/Package.swift Packages/MergevaleCore/Sources build/seed5b/ && git status --short
```

Expected: five `create` lines, all under `build/`, and no output from `git status`.

**Create `build/seed5b/Tests/MergevaleCoreTests/ZZWalkthroughSeed.swift`:**

```swift
import Foundation
import MergevaleCore
import XCTest

/// Throwaway, never committed: writes the phase 5B walkthrough saves into the folder in MERGEVALE_SEED_OUT.
final class ZZWalkthroughSeed: XCTestCase {
    private let now = Date()

    private func parts(_ kind: BuildingKind) -> [Item] {
        Catalog.building(kind).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
    }

    /// Puts `kind` down at `c`, fills it and, when `finished`, lets its time pass.
    private func build(_ kind: BuildingKind, at c: Coord, finished: Bool = true, in g: inout GameState) throws {
        g.ownedBlueprints.insert(kind)
        guard case .placed(let id) = g.placeBlueprint(kind, at: c) else { return XCTFail("no room for \(kind) at \(c)") }
        for part in parts(kind) {
            g.storage = [part]
            _ = g.addPart(fromStorage: 0, now: now)
        }
        if finished, let i = g.town.buildings.firstIndex(where: { $0.id == id }), !g.town.buildings[i].isFinished {
            g.town.buildings[i].buildEndsAt = now.addingTimeInterval(-1)
        }
        g.catchUp(now: now)
    }

    private func write(_ g: GameState, _ name: String) throws {
        guard let out = ProcessInfo.processInfo.environment["MERGEVALE_SEED_OUT"] else {
            throw XCTSkip("set MERGEVALE_SEED_OUT to write the walkthrough saves")
        }
        let data = try JSONEncoder().encode(g)
        XCTAssertEqual(try JSONDecoder().decode(GameState.self, from: data), g)
        try data.write(to: URL(fileURLWithPath: out).appendingPathComponent(name))
    }

    /// Save 1: one cottage finished, the second one part short, pieces for orders and a first Loaf on the board.
    func testWriteTheOrdersSave() throws {
        var g = GameState.newGame()
        try build(.cottage, at: Coord(1, 6), in: &g)
        g.story.seen.formUnion([.arrival, .firstTopPiece, .bakerArrives])
        g.orders = OrderBook(delivered: [.mavis, .tansy, .otto])
        guard case .placed = g.placeBlueprint(.cottage, at: Coord(4, 6)) else { return XCTFail("the second cottage did not fit") }
        let all = parts(.cottage)
        for part in all.dropLast() {
            g.storage = [part]
            _ = g.addPart(fromStorage: 0, now: now)
        }
        g.storage = [all[all.count - 1]]
        g.board[Coord(0, 0)] = .item(Item(chain: .bakery, tier: 1))
        g.board[Coord(5, 0)] = .item(Item(chain: .bakery, tier: 3))
        g.board[Coord(6, 0)] = .item(Item(chain: .bakery, tier: 3))
        XCTAssertNil(g.dueScene)
        XCTAssertEqual(g.goal.line, .shopCottage)
        try write(g, "orders.json")
    }

    /// Save 2: lines 1 to 6 are true, the town is at level 3, and the Town Hall finishes MERGEVALE_BELL_IN seconds from now (60
    /// when it is not set).
    func testWriteTheEndingSave() throws {
        var g = GameState.newGame()
        for c in [Coord(1, 6), Coord(4, 6), Coord(1, 4)] { try build(.cottage, at: c, in: &g) }
        g.storage = [Item(chain: .bakery, tier: 6), Item(chain: .garden, tier: 6), Item(chain: .garden, tier: 6)]
        for c in [Coord(0, 9), Coord(7, 9), Coord(7, 8)] { _ = g.placeProducer(fromStorage: 0, at: c, now: now) }
        try build(.warehouse, at: Coord(4, 4), in: &g)
        try build(.townhall, at: Coord(4, 0), finished: false, in: &g)
        guard let i = g.town.buildings.firstIndex(where: { $0.kind == .townhall }) else { return XCTFail("no Town Hall") }
        let wait = Double(ProcessInfo.processInfo.environment["MERGEVALE_BELL_IN"] ?? "") ?? 60
        g.town.buildings[i].buildEndsAt = now.addingTimeInterval(wait)
        g.story.seen = Set(StoryScene.allCases).subtracting([.onlyTheBell, .bell, .posterTrue])
        g.orders = OrderBook(nextID: 7, delivered: Set(Villager.allCases))
        XCTAssertEqual(g.townLevel.level, TownLevel.topLevel)
        XCTAssertEqual(PosterLine.allCases.filter(g.isTrue).map(\.rawValue), [1, 2, 3, 4, 5, 6])
        XCTAssertEqual(g.dueScene, .onlyTheBell)
        var later = g
        later.catchUp(now: now.addingTimeInterval(wait + 1))
        later.markSeen(.onlyTheBell)
        XCTAssertEqual(later.dueScene, .bell)
        later.markSeen(.bell)
        XCTAssertEqual(later.dueScene, .posterTrue)
        try write(g, "ending.json")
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
        XCTAssertEqual(g.finishedCottages, 0)
        XCTAssertEqual(g.dueScene, .arrival, "no finished cottage, so the story starts from the beginning")
        XCTAssertTrue(g.orders.open.isEmpty)
    }
}
```

**Create `build/5b-uitests/StoryWalk.swift`:**

```swift
import XCTest

/// Throwaway, never committed: drives the phase 5B walkthrough and saves screenshots to the folder in SHOTS.
final class StoryWalk: XCTestCase {
    private let app = XCUIApplication()
    private var shots: String { ProcessInfo.processInfo.environment["SHOTS"] ?? "/tmp" }
    private var pass: String { ProcessInfo.processInfo.environment["PASS"] ?? "x" }
    private var count = 0

    private func shot(_ name: String) {
        count += 1
        let file = "\(shots)/\(pass)-\(String(format: "%02d", count))-\(name).png"
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: file))
    }

    private func pause(_ seconds: Double) { usleep(useconds_t(seconds * 1_000_000)) }

    private func tapMiddle() { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4)).tap() }

    private func button(_ start: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", start)).firstMatch
    }

    private var toolShed: XCUIElement { app.buttons["Tool shed. Tap for Lumber pieces."] }

    /// The center of a board cell, from the Tool shed's frame (column 2, row 8).
    private func cell(_ column: Int, _ row: Int) -> XCUICoordinate {
        let f = toolShed.frame
        let pitch = f.width + 6
        return app.coordinate(withNormalizedOffset: .zero).withOffset(
            CGVector(dx: f.midX + CGFloat(column - 2) * pitch, dy: f.midY + CGFloat(row - 8) * pitch)
        )
    }

    /// Hands over through the visible button on a villager's card.
    private func handOver(to name: String) {
        button(name).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85)).tap()
    }

    /// A fresh install: the arrival scene, the tutorial to Mavis's Plank, the next order and the poster.
    func testNewGame() {
        app.launch()
        pause(1.5); shot("arrival")
        for i in 2...3 { tapMiddle(); pause(0.9); shot("arrival-line-\(i)") }
        tapMiddle(); pause(1); shot("tutorial-tool-shed")
        toolShed.tap(); pause(0.9); shot("tutorial-merge")
        cell(2, 4).press(forDuration: 0.05, thenDragTo: cell(4, 4)); pause(1); shot("tutorial-plank")
        handOver(to: "Mavis Trot"); pause(0.25); shot("delivery"); pause(1.6); shot("next-order")
        button("Poster:").tap(); pause(1); shot("poster")
    }

    /// orders.json: a delivery, the first Loaf, then the last part of the second cottage: Otto's scene before the notes card.
    func testOrders() {
        app.launch()
        pause(1.5); shot("start")
        handOver(to: "Ada Kett")
        for i in 1...3 { shot("delivery-\(i)") }
        pause(1.2); shot("next-order")
        cell(5, 0).press(forDuration: 0.05, thenDragTo: cell(6, 0)); pause(1.5); shot("first-loaf")
        tapMiddle(); pause(1); tapMiddle(); pause(1); shot("after-the-scene")
        app.tabBars.buttons["Town"].tap(); pause(0.8); shot("town")
        button("Roof, 1 in storage").tap(); pause(0.3)
        button("Cottage blueprint").tap(); pause(1.6); shot("second-cottage-started")
        tapMiddle(); pause(1); tapMiddle(); pause(1.2); shot("notes-card")
    }

    /// ending.json: Tansy's short note, the Town Hall finishing on the board, the bell and the closing scene.
    func testEnding() {
        app.launch()
        pause(1.5); shot("only-the-bell")
        tapMiddle(); pause(1); shot("board")
        for _ in 0..<60 where !app.buttons["Skip"].exists { pause(1) }
        pause(1); shot("bell")
        for i in 1...11 { tapMiddle(); pause(1.7); shot("after-\(i)") }
    }
}
```

**Create `build/5b-walk.sh`:**

```zsh
#!/bin/zsh
# Throwaway, never committed: runs one walkthrough pass on the spare simulator, from a fresh install.
# usage: build/5b-walk.sh <pass name> <test> [save file]
ROOT=${ROOT:-/Users/flynnkavanaugh/Documents/GitHub/mergevale}
BUILD=/Users/flynnkavanaugh/Documents/GitHub/mergevale/build
U=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED
B=com.dunewaterstudio.mergevale
cd $ROOT && mkdir -p $BUILD/5b-walk
common=(-project Mergevale.xcodeproj -scheme StoryWalk -destination "platform=iOS Simulator,id=$U" -derivedDataPath $BUILD/dd-5b)
xcodebuild $common build-for-testing > $BUILD/5b-walk/$1-build.log 2>&1 || { grep error: $BUILD/5b-walk/$1-build.log; exit 1; }
xcrun simctl bootstatus $U -b > /dev/null
xcrun simctl uninstall $U $B 2>/dev/null
xcrun simctl install $U $BUILD/dd-5b/Build/Products/Debug-iphonesimulator/Mergevale.app
if [[ -n "$3" ]]; then
  folder="$(xcrun simctl get_app_container $U $B data)/Library/Application Support"
  mkdir -p "$folder" && cp "$3" "$folder/mergevale-save.json"
fi
TEST_RUNNER_SHOTS=$BUILD/5b-walk TEST_RUNNER_PASS=$1 \
  xcodebuild $common -only-testing:StoryWalk/StoryWalk/$2 test-without-building > $BUILD/5b-walk/$1.log 2>&1
grep -E "error:|TEST|Executed" $BUILD/5b-walk/$1.log | sort -u | tail -4
```

**Create `build/5b-walk-target.py`:**

```python
# Throwaway: adds the StoryWalk UI test target to project.yml. `git checkout -- project.yml` takes it out again.
import pathlib
import sys

path = pathlib.Path(sys.argv[1]) / "project.yml"
text = path.read_text()
assert text.count("\nschemes:\n  Mergevale:\n") == 1
path.write_text(text.replace("\nschemes:\n  Mergevale:\n", """
  StoryWalk:
    type: bundle.ui-testing
    platform: iOS
    sources:
      - path: /Users/flynnkavanaugh/Documents/GitHub/mergevale/build/5b-uitests
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.dunewaterstudio.mergevale.walk
        GENERATE_INFOPLIST_FILE: YES
    dependencies:
      - target: Mergevale

schemes:
  StoryWalk:
    build:
      targets:
        Mergevale: all
        StoryWalk: all
    test:
      config: Debug
      targets:
        - StoryWalk
  Mergevale:
"""))
```

**Create `build/5b-docs-edit.py`:**

```python
import os

core, app, day = os.environ["CORE"], os.environ["APP"], os.environ["DAY"]
assert core.isdigit() and app.isdigit(), "CORE and APP must be the counts from Step 3"
assert len(day) == 10, "DAY must be today's date from date +%F"


def edit(path, pairs):
    text = open(path).read()
    for old, new in pairs:
        assert text.count(old) == 1, (path, text.count(old), old[:70])
        text = text.replace(old, new)
    open(path, "w").write(text)


edit("docs/HANDOFF.md", [
    ("## 3. Current state (2026-12-14)\n\n",
     f"## 3. Current state ({day})\n\n"
     "- Phase 5B (orders, story scenes, chapter 1, tutorial): built on `phase-5b`, cut from `main`. Villagers with order "
     "cards and Tansy's poster as the Goal card replace the hint panel; 15 story scenes from the arrival to the closing "
     "scene; a tutorial led by Tansy; save version 7. The story art is AI drafts that stay out of git, so a clone shows "
     "simple stand-ins until Flynn approves the art. Step 5B-RL pushes it and merges it into `main` once CI passes; step "
     f"5B-TF uploads 0.6.0 (1). Tests: core {core}, app {app}.\n"),
    ("- What it lacks (Flynn: \"a little more polished\"): no characters or story, no haptics, no sound, only 6 small "
     "animations, a big hint panel instead of goals, an empty board at the start, code drawn art.",
     "- Since 5A and 5B: haptics, sounds, motion, Settings, orders, the poster, chapter 1 and the tutorial (README has the "
     "player's view). What it still lacks: an overgrown board at the start and the new painted look (5C), a music loop."),
])

edit("docs/RELEASING.md", [
    ("## 3. Archive\n\n",
     "## 3. Archive\n\n"
     "The story art is drafts until Flynn approves it, and drafts never leave the Mac (phase 5B plan, D13). Until then, take "
     "them out of the project before archiving, and put them back after the upload:\n\n"
     "```\n"
     "mv build/art/DraftArt.xcassets build/art/DraftArt-aside.xcassets; xcodegen generate -q   # before\n"
     "mv build/art/DraftArt-aside.xcassets build/art/DraftArt.xcassets; xcodegen generate -q   # after\n"
     "```\n\n"
     "The app then shows a colored circle with the first letter for each villager. Check the archive: "
     "`xcrun assetutil --info build/Mergevale.xcarchive/Products/Applications/Mergevale.app/Assets.car | grep -c villager-` "
     "prints 0.\n\n"),
    ("\n## Run log\n\n",
     "\nOn the 0.6.0 build (phase 5B), also try:\n\n"
     "- Start over from Settings: the arrival scene plays, then Tansy shows the first steps with a pointing hand until the "
     "first cottage is finished. Other taps work all the time.\n"
     "- Order cards above the board: make the piece, tap Hand over. The piece flies to the card, coins fly to the count, and "
     "the next card slides in. Tap a card anywhere else: the villager says what it is for.\n"
     "- The Goal card says what to do next. Tap it: the whole poster opens, with a tick for each line that is true.\n"
     "- Scenes play when something happens in the town. Tap to go on, or Skip. Each plays once. The bell sounds when the "
     "Town Hall is finished.\n"
     "- A town from an older build opens with one short welcome back scene, no tutorial, and keeps everything.\n"
     "- Turn on Reduce Motion: scenes hold still, lines crossfade, a handed over piece fades out, the hand holds still.\n"
     "- VoiceOver: each line is read with the speaker's name; an order card reads who, their line, what it pays and whether "
     "the piece is there.\n"
     "\n## Run log\n\n"
     f"{day} (branch `phase-5b`, 0.6.0 (1), not archived):\n"
     f"- Core {core} tests and app {app} tests, 0 failures, on the spare iPhone 17e simulator (E4EC7AA6).\n"
     "- Walkthrough on the spare iPhone 17e from a fresh install and from two seeded saves, at three text sizes, with Reduce "
     "Motion off and on (phase 5B plan, Task 16). Sounds by ear, haptics and VoiceOver need a real phone.\n\n"),
])

readme = open("README.md").read().rstrip("\n")
assert "## Orders and the story (phase 5B)" not in readme
readme += """

## Orders and the story (phase 5B)

- Tansy's poster has eight lines about the town. The Goal card above the board shows the next one that is not true yet and what to do for it. Tap it to open the whole poster.
- Villagers ask for pieces on up to two order cards. When the piece is on the board the card shows Hand over; it takes the piece and pays 1, 2, 4, 8 or 16 coins for tier 1 to 5. Each villager's first order is part of the story. Other orders come once energy is on, only for pieces whose generator is on the board.
- Chapter 1 is 15 short scenes, from the arrival to the closing scene when all eight lines are true and the town is at level 3. A scene waits for a drag or an open sheet to end. What the villagers say is in `App/Resources/Story/chapter-1.json`.
- In a new game Tansy shows the first steps with a pointing hand until the first cottage is finished. Start over plays it again.
- Saves are version 7. An older save with a finished cottage skips the tutorial and the scenes it has passed, and gets one welcome back scene.
- The villagers' pictures are drafts that are not in this repo. Without them the app shows a colored circle with the first letter.
"""
open("README.md", "w").write(readme)
print("docs updated: core", core, "app", app, "on", day)
```

- [ ] **Step 3: Every test, with the logs kept.** The two commands can run at the same time.

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale/Packages/MergevaleCore && swift test 2>&1 | tee ../../build/5b-core-tests.log | tail -3
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' -derivedDataPath build/dd-5b test 2>&1 | tee build/5b-app-tests.log | tail -5
```

Expected: core 328 and app 552, 0 failures.

- [ ] **Step 4: Flynn's backup still reads, and the seeds.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && MERGEVALE_BACKUP=$PWD/build/saves/flynn-iphone17-save-2026-12-12.json MERGEVALE_SEED_OUT=$PWD/build/5b-seeds MERGEVALE_BELL_IN=50 swift test --package-path build/seed5b 2>&1 | tail -3 && ls build/5b-seeds
```

Expected: `Executed 3 tests, with 0 failures`, then `ending.json` and `orders.json`. (The backup is only read.)

- [ ] **Step 5: Add the walkthrough's test target for a while.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && python3 build/5b-walk-target.py . && xcodegen generate -q && git status --short
```

Expected: ` M project.yml`. It is restored in Step 9. Never commit it.

- [ ] **Step 6: Is the draft art in?** `ls -d build/art/DraftArt.xcassets` shows the folder (Task 9 made it). Without it the walkthrough shows the stand-ins; that is fine too, say so in the run log.

- [ ] **Step 7: Passes A to C, full motion, large text.** Each pass installs fresh, runs about 20 to 40 seconds and leaves numbered screenshots in `build/5b-walk/`. Make the ending save right before its pass: its Town Hall finishes 50 seconds after the save is written. If the pass shows the bell too early or not at all, change `MERGEVALE_BELL_IN`.

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && U=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED
xcrun simctl bootstatus $U -b > /dev/null; xcrun simctl ui $U content_size large
build/5b-walk.sh a testNewGame
build/5b-walk.sh b testOrders $PWD/build/5b-seeds/orders.json
MERGEVALE_SEED_OUT=$PWD/build/5b-seeds MERGEVALE_BELL_IN=50 swift test --package-path build/seed5b --filter ZZWalkthroughSeed 2>&1 | tail -1
build/5b-walk.sh c testEnding $PWD/build/5b-seeds/ending.json
```

Expected: `** TEST EXECUTE SUCCEEDED **` three times. Look at every picture:
  - A: the arrival with three lines; "Tap the Tool shed" on the Goal card and from Tansy, the hand on the Tool shed; the hand dragging one Twig to the other; Mavis's card with Hand over and the hand on it; the Plank and the coins in flight; Tansy's Twig order with her line in the banner; the whole poster, no line ticked, Mavis's copy ticked.
  - B: Ada's Wheat and a filler order; the Wheat flying to Ada's place while the other card stays where it is; the next card; Ada's first loaf scene right after the merge; in the town the last part goes in, then Otto's scene, and only after it the notes card.
  - C: "Nearly there. Only the bell now."; the Goal card counting the Town Hall down; the line ticked; the bell scene with "The bell rings." while the villagers are faded; Mavis's gift; the closing scene with "A footbridge at the crossing" on the folded poster; then the "Town Hall finished!" banner and a Goal card with no poster line.

- [ ] **Step 8: Passes D to F: Reduce Motion, and two more text sizes.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && U=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED
xcrun simctl spawn $U defaults write com.apple.Accessibility ReduceMotionEnabled -bool true
build/5b-walk.sh d testNewGame
xcrun simctl spawn $U defaults write com.apple.Accessibility ReduceMotionEnabled -bool false
xcrun simctl ui $U content_size extra-extra-extra-large
build/5b-walk.sh e testNewGame
xcrun simctl ui $U content_size accessibility-extra-large
build/5b-walk.sh f testNewGame
xcrun simctl ui $U content_size large
```

Look for: D: the hand rests on its place in every picture, the handed over Plank fades in its cell and no coins fly. E and F: every line whole in the scene's box, no button cut off, the card row no taller than the old hint panel's room, the board as large as in pass A.

- [ ] **Step 9: Take the test target out again, and clean the simulator.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git checkout -- project.yml && xcodegen generate -q && git status --short
for b in com.dunewaterstudio.mergevale com.dunewaterstudio.mergevale.walk.xctrunner; do xcrun simctl uninstall E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED $b; done
```

Expected: no changed files.

- [ ] **Step 10: What VoiceOver would read.** The pictures cannot show it. Read the labels in code for a scene (`ScenePlay.spokenText`), an order card (`OrderCard.spoken`), the poster (`PosterSheet.spoken`) and Tansy's line (`TutorialSlot.spoken`), and check with the Accessibility Inspector on the simulator if a person is there. VoiceOver on a phone stays on Flynn's list; say so.

- [ ] **Step 11: The compliance scan and the whole branch review.**

```bash
bash ~/.claude/hooks/app-store-compliance-guard.sh /Users/flynnkavanaugh/Documents/GitHub/mergevale 2>&1 | tail -20
```

Expected: 0 critical. Then one Sonnet agent reads `git diff main...phase-5b` against spec sections 2.2, 3, 4.1, 5 and 7 and lists bugs first. Fix every important finding in its own commit, test first, then run Step 3 again. The rest goes into the log.

- [ ] **Step 12: The docs, with the counts.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && CORE=$(grep -Eo "Executed [0-9]+ tests?" build/5b-core-tests.log | tail -1 | grep -Eo "[0-9]+") APP=$(grep -Eo "Executed [0-9]+ tests?" build/5b-app-tests.log | tail -1 | grep -Eo "[0-9]+") DAY=$(date +%F) python3 build/5b-docs-edit.py && grep -n "$(printf '\xe2\x80\x94')\|$(printf '\xe2\x80\x93')" docs/HANDOFF.md docs/RELEASING.md README.md; echo "dashes: $?"
```

Expected: `docs updated: core N app M on <today>` with Step 3's numbers, then `dashes: 1` (none found). If a walkthrough picture did not look as listed, add one plain line about it to the new run log entry.

- [ ] **Step 13: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add docs/HANDOFF.md docs/RELEASING.md README.md && git commit -m "Docs: phase 5B checks, tester list and how to play" && git status --short
```

Expected: the commit, then nothing.

- [ ] **Step 14: The phase report** (procedure `phase-end.md`, items 3 to 5): what changed, the counts, what the walkthrough showed, what was not checked (sounds by ear, haptics, VoiceOver, iOS 17, a real phone), the small differences from the spec (D6, D7, D11, D13), and what is next: 5B-RL, then 5B-TF, with Flynn's art approval deciding whether the tester build shows the pictures or the stand-ins.

## Carried to the 5C plan and later

- Flynn's look at the story art (`build/art/characters/preview-r2.html`, `build/art/scenes/preview.html`). After his approval, step ART-LLC makes the shipping set on an account the LLC holds; it goes into `App/Resources/Assets.xcassets` under the same names, and the optional `build/art/DraftArt.xcassets` source leaves `project.yml`.
- The music loop (MUS-01). The player and the Settings switch already handle `music-loop.m4a`.
- The rename to Printwick (NM-02): `TownName.current`, plus the places NM-02 lists.
- From the 5A review: item 5, the first sounds may lag because players are made on the first tap (listen on the phone first); item 6, the Settings text stops growing at xxxLarge and the level card at accessibility2 (with the 5C restyle); item 7, the audio session is not started again after an interruption (unconfirmed).
- A Story list to replay scenes (spec 5.2 leaves it for later).
- Order rewards and blueprint prices are starting values. Spec 3.1 says to change the Town Hall price first if testers buy it too early.
- The held "Ready in 15 min." banner of a started build can come a little late when a scene and the notes card come first. Accepted.
- The spawn under an idle hand: while the tutorial's hand drags one Twig to the other, the idle wiggle can also play. Accepted.

## Appendix: what was checked while this plan was written

- Every task was built as one commit in a scratch copy of the repo and the app's and the core's full suites ran at each commit that changes them. Final: core 328 and app 552 tests, 0 failures, on the spare iPhone 17e simulator (iOS 27). The blocks in this file were taken from those commits by a script, then put back into a fresh copy with `tools/session/plan_code.py`; the result was identical file by file, and so were the two sound files that Task 6's command makes. (After the last full round, 6 points of padding changed in Task 10; the final code ran in full again, the commits in between did not.)
- The real app ran from a fresh install through the first delivery, and from the two seeded saves through the first loaf, the second cottage's start, the bell and the closing scene (Task 16's scripts). Pictures were looked at for each moment, also with Reduce Motion and at two larger text sizes.
- That run found one bug that no test had: a piece handed over from the left card seemed to fly to the neighbor, because that card moved over at once. The emptied place now stays (D8, `orderPlaces`).
- Card row, HTML mockup, longest real texts, two 76 point cards, 8 point gaps. Large text on 375, 390 and 402 wide phones: the old panel is 77 points tall, the row needs at most 74. xxxLarge: 98 against at most 97. accessibility1: 113 against at most 99.
- Card row in SwiftUI: 74.7 points at Large and at most 93.4 at larger sizes on a 358 wide row. The old panel was 74.7 at Large and 93.3 at xxxLarge and up. On the narrowest phone at xxxLarge the row may be a few points taller than the old panel was.
- Not checked: VoiceOver itself, sounds by ear, haptics, a real phone, iOS 17, and whether the new lines match something known (Task 5 does that).

### Notes for whoever changes this plan

- Spec coverage: 3 and 3.1 in Task 4; 4.1 in Tasks 6 and 13; 4.3 (bell, order delivered) in Task 6; 5.1 in Tasks 2, 4, 7, 11, 12, 13; 5.2 in Tasks 3, 8, 10; 5.3 in Tasks 1, 2, 3, 5; 5.4 in Tasks 3, 14; 7 in Task 3; 9 in Task 9; 10 and 11 in every task and Task 16.
- If a block has to change, change the code first, test it, then paste the new block. The blocks of later tasks are diffs against the earlier ones, so a change in an early file can make a later diff stop fitting: `plan_code.py <task file> --check` tells.
