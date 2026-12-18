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

