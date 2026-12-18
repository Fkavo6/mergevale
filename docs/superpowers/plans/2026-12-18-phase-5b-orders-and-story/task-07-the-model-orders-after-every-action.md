### Task 7: The model: orders after every action, handing over, villagers' lines

**Files:**
- Create (tests): `AppTests/GameModelOrderTests.swift`
- Modify: `App/Model/GameModel.swift`, `App/Model/Notice.swift`, `App/Views/NoticeBanner.swift`, `App/Views/RootView.swift`

`GameModel` gets the story switch (D1), the hook after every action (D2), handing over with the 1 second wait for the next card (D8), and the queue of villagers' lines in the banner (D9; their longer stay comes in Task 9). RootView's announcement now uses `notice.spokenText`, so VoiceOver says who speaks, and it wakes the next order. Nothing turns the story on yet, so the game plays as before.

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

