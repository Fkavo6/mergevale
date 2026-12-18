### Task 14: Tansy's tutorial and the pointing hand

**Files:**
- Create: `App/Feel/HandMotion.swift`, `App/Model/TutorialGuide.swift`, `App/Views/TutorialViews.swift`
- Create (tests): `AppTests/TutorialGuideTests.swift`
- Modify: `App/Model/GameModel.swift`, `App/Views/BoardView.swift`, `App/Views/ContentView.swift`, `App/Views/GoalCard.swift`, `App/Views/RootView.swift`, `App/Views/Spot.swift`, `App/Views/StorageRow.swift`, `App/Views/TownToolRow.swift`, `App/Views/TownView.swift`

`TutorialGuide` works out from the game what Tansy says on each tab and where her hand points (spec 5.4, D11). Her line sits in the banner's place above the board whenever no notice needs it, and in the tool row on the Town tab while nothing is picked. The hand taps its place, or drags from one Twig to the other; with Reduce Motion it holds still. RootView reads a new line out with low priority, so it waits for a notice that is being read. The tutorial never locks anything and ends when the first cottage is finished. Its tests quote three of Tansy's lines; `docs/story/chapter-1-new-lines-check.md` (Task 5) says whether one of them was replaced, and then the test quotes the words in `chapter-1.json`.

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

