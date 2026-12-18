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

