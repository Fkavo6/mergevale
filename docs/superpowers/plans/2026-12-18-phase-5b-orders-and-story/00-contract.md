# Phase 5B, Orders and Story: Implementation Plan

> **For agentic workers:** this repo runs one task per session by `docs/sessions/procedures/build.md`, which replaces the usual sub-skills. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give Mergevale a reason for every merge: villagers with order cards, Tansy's poster as the Goal card, 15 short story scenes for chapter 1, and a tutorial led by Tansy (phase 5 spec section 5).

**Architecture:** The rules live in `MergevaleCore` and are read from the saved game, never from events: which poster line is true, what the goal is, which scene is due, the tutorial's step, which orders come next. So closing the app never loses a scene. `GameModel` looks after every action (`endAction()`), shows one cover at a time and holds good news behind it. All spoken words sit in one JSON file. Views draw the card row, the poster sheet, the scenes, the delivery flight and the pointing hand; the last two read where things are from marked places (`Spot`).

**Tech Stack:** Swift 5 language mode, SwiftUI on iOS 17+, XcodeGen, XCTest, the MergevaleCore Swift package (safe on Linux, no UI imports), Kenney CC0 sounds converted with ffmpeg and afconvert, Python 3 with Pillow (`build/venv`) for the draft art catalog.

**Spec:** `docs/superpowers/specs/2026-12-13-phase-5-polish-and-story-design.md` (sections 2.2, 3, 4.1, 5, 7, 8, 10, 11). **Cast and approved lines:** `docs/story/chapter-1-cast-poster.md`.

**Status (2026-12-18):** written in step 5B-P1. All code below was written, compiled and tested in a scratch copy first, one commit per task, and then copied into this file by a script, so each block is the tested text. Reviewed and split in step 5B-P2 the same day: the words were corrected in places, and two blocks of Task 12 changed (last section of `99-after-the-tasks.md`).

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

Expected counts: before Task 1, core 282 and app 469 (STATE, 2026-12-18). Each task gives its own numbers after it. They are the numbers of the scratch runs. A different count is a finding, not a pass. `swift test` ends with a second summary from Swift Testing that says "0 tests"; the count that matters is the last line with `Executed`, so do not cut the output with a short `tail`.

Code style: `///` doc comments in plain sentences that cite the spec section; no file headers; no em dashes or en dashes anywhere; U.S. spelling; `import MergevaleCore`, then `import SwiftUI`; `GameModel` imports only Foundation, Observation and MergevaleCore; fonts through `Typeface`, colors through `Palette`; decorative views get `.accessibilityHidden(true)` and `.allowsHitTesting(false)`; Reduce Motion through `@Environment(\.accessibilityReduceMotion)`; test names are full sentences.

## Decisions

The recommended option was taken for each (Flynn's standing rule, 2026-12-14). Items marked "beyond the spec" or "differs" are small changes to the approved spec.

D1. The story has a switch. Orders, scenes and the tutorial run only after `GameModel.beginStory()`. RootView calls it, from Task 10 on, when the screens are up. So no task before it leaves a build with a scene that nothing can draw, and the tests that never call it see the game as it was.
D2. One hook after every action. `endAction()` clears the catch-up text, refreshes the orders and looks for a due scene. It replaces nine `defer { catchUpText = nil }` lines in `GameModel`.
D3. Cover order (spec 5.2): the town level card, then due scenes one after another, then the notes card, then held sounds, news and banners, then villagers' lines. Good news that comes under a level card or a scene is held; bad news is not. `isCovered` counts a scene as a cover.
D4. Scenes: a scene counts as seen at its end or on Skip. None starts in the middle of a drag. The first one after an action fades in 0.45 s late, so the merge that caused it is seen. Taps wait 0.8 s on the first line, 0.25 s on later ones and 1.5 s on the bell's caption, so a quick double tap skips nothing. At most two villagers stand on stage.
D5. An order card shows the villager's head with the coins it pays, and the piece. Once the piece is on the board it gets a tick and the name gives way to a Hand over button (44 points of touch area). A tap anywhere else has the villager say the line in the banner. Wanted pieces glow on the board.
D6. The card row keeps the height of the old hint panel, so the board does not move. It was measured in an HTML mockup with the game's fonts and the longest real texts, then in SwiftUI (numbers in the Appendix): two order cards of 76 points, 8 point gaps, a row that stops growing at `.xxLarge` (the cards' text may go one size further and shrinks to fit). To fit two lines, some Goal card texts are shorter than in the spec (differs): "Town Hall blueprint: 300 coins, or free at level 3", "The Town Hall is being built: 3 h 12 min left", "5 points left. A cottage gives 2, a Park bed 5." under "Grow the town to level 3".
D7. The Goal card takes the whole row when no order is open and while a top piece is picked (then it offers Send to town, as the hint panel did). `GoalStep.send` is beyond the spec: a finished town piece still on the board has to be sent before it can be placed. A line that comes true stays ticked for 1.2 s, counted only while the card can be seen.
D8. After a delivery the card's place stays empty for 1 s, then the next order slides in.
D9. A villager's line uses the notice banner with their head, and stays 2 s longer than a notice of the same length. Several wait in a queue; a line whose order is gone is dropped.
D10. Save version 7 adds `story` and `orders`. An older save with a finished cottage gets the scenes it has passed marked as seen, no tutorial, and the one welcome back scene. An older save without one starts the story from the beginning. Orders are made at the app's first look, not while reading the save. An order in a save that breaks the rules (a town piece, a number used twice, a third card) is left out and the rest of the save is kept. A villager or scene id the build does not know still makes the save unreadable, like an unknown piece always did (the file is kept as `.corrupt`); this version never writes one.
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
- `StoryText.Beat`, `Place`, `Face`, `Prop`; `StoryText.chapter1` with `beats(for:in:)`, `line(for: Order)`, `goal(for: TutorialStep)`, `line(for:pieceMissing:)`, `lineInTown(for:pieceMissing:)` (Task 5)
- `SoundName.orderDelivered`, `.bell`, `FeelEvent.orderDelivered(from:item:slot:coins:)`, `FeelMotion.Moment.handOver` (Task 6)
- `GameModel`: `storyIsOn`, `beginStory()`, `handOver(_:)`, `tapOrder(_:)`, `nextOrder()`, `nextOrderSeconds`, `ordersWait`, `orderPlaces`, `deliveryCount` (Task 7); `playingScene`, `advanceScene()`, `skipScene()`, `setDragging(_:)`, `closeWasLoud` (Task 8); `wantedCells`, `goalTimeLeft` (Task 12); `tutorialLine(onTownTab:)`, `tutorialBoardTarget`, `tutorialTownTarget` (Task 14). From 5A and used by the new views: `isScreenCovered`, `setCovered(_:)`, `noteTouch()`
- `Notice.Kind.villager(Villager)`, `Notice.spokenText` (Task 7); `ScenePlay` (Task 8); `ViewSounds.playCover(open:closeWasLoud:)` (Task 8)
- `StoryArt.has(_:)`, `VillagerHead`, `VillagerFigure`, `ArtNames.portrait`, `head`, `storyPlace`, `posterPaper`, `foldedPoster` (Task 9); `SceneMotion`, `SceneView`, `SceneLayer` (Task 10); `TownName`, `PosterSheet`, `Palette.trueTick` (Task 11)
- `GoalText`, `GoalCard`, `OrderCard`, `OrderRow` (Task 12); `Spot`, `SpotKey`, `.spot(_:)`, `CoinFlight`, `CoinFlightView`, `DeliveryMotion`, `DeliveryFlights` (Task 13); `TutorialGuide`, `HandMotion`, `TutorialSlot`, `TutorialHand`, `BoardTutorialHand`, `TownTutorialHand` (Task 14)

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

