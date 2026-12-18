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

    /// False while something covers the screen, and while the Send to town row has the card's place.
    private var canBeSeen: Bool {
        onScreen && !model.isScreenCovered && model.selectedTopTierItem == nil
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
        .task(id: TickKey(line: ticked, canBeSeen: canBeSeen)) {
            guard let ticked, canBeSeen else { return }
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
        // Voice Control: "Tap Hand over", or the villager's name.
        .accessibilityInputLabels(isReady ? [Self.handOver, order.villager.firstName] : [order.villager.firstName])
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

