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

