# Phase 2A: the cottage loop, implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Top tier pieces leave the board for a town grid, fill a cottage blueprint, and the finished cottage earns coins that buy road.

**Architecture:** All rules live in `MergevaleCore` as pure functions on `GameState`, with time passed in as `now` (the core never reads the clock). The app's `GameModel` turns taps into those calls, keeps the town's tap mode, and saves after each change. A bottom bar switches between the Board screen (today's screen plus "Send to town") and a new Town screen.

**Tech Stack:** Swift 5 language mode, SwiftUI, iOS 17+, XcodeGen, XCTest, headless Chrome for art export (`tools/art/export.mjs`).

**Spec:** `docs/superpowers/specs/2026-12-11-phase-2a-town-design.md`. Branch `phase-2a-town`.

---

## Builders and order

| Task group | Builder | Touches only | Starts |
| --- | --- | --- | --- |
| A. Core rules, tasks 1 to 7 | Sonnet subagent | `Packages/MergevaleCore/` | now |
| B. Art, task 8 | Sonnet subagent | `Art/`, `tools/art/`, `App/Resources/Assets.xcassets/Art/`, `docs/design/roofing-check.html` | now, beside A |
| C. App, tasks 9 to 12 | Sonnet subagent | `App/` (not `App/Resources`), `AppTests/` | after A is reviewed |
| D. Join, task 13 | Claude | README, this plan's status, simulator checks | after B and C |

Rules for every builder:

- Commit only the paths your task lists, with `git add <path>`. Never `git add -A` or `git add .`. If git says `index.lock` exists, wait 5 seconds and retry.
- Never push. Never touch another group's paths.
- No em dashes or en dashes in code comments or docs.
- Commit messages end with these two lines:

```
Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01D2hRLBczL12cZMfq56vJcY
```

- Only group C runs `xcodebuild`, on the iPhone 17e simulator (`id=461422F8-FC96-45C1-B551-232ADC249BE9`) with derived data in `/private/tmp/claude-501/s/043578918566/scratchpad/dd-2a`. The iPhone 17 simulator holds Flynn's save: never install on it.

Commands used below:

- Core tests: `cd /Users/flynnkavanaugh/Documents/GitHub/mergevale/Packages/MergevaleCore && swift test 2>&1 | tail -5`
- App tests: `cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=461422F8-FC96-45C1-B551-232ADC249BE9' -derivedDataPath /private/tmp/claude-501/s/043578918566/scratchpad/dd-2a test 2>&1 | grep -E "Executed|error:|failed" | tail -5`

---

## File map

Core (`Packages/MergevaleCore/Sources/MergevaleCore/`):

- `Catalog.swift` (modify): `ChainID.roofing`, its chain and its generator.
- `Buildings.swift` (create): `BuildingKind`, `PartNeed`, `BuildingSpec`, `Catalog.building(_:)`.
- `Economy.swift` (create): storage size, starting road, road price.
- `Town.swift` (create): `Building`, `Town` (grid, roads, fit and road-touch rules).
- `Earnings.swift` (create): `Building.settle(now:onRoad:)` and `coinsWaiting(at:onRoad:)`.
- `GameState.swift` (modify): town fields, version, own coding, Phase 1 upgrade, Clay pit in a new game, `landPendingGenerators`.
- `GameState+Town.swift` (create): send to town and every town action, with result enums.

Core tests (`Packages/MergevaleCore/Tests/MergevaleCoreTests/`): `CatalogTests.swift` and `GameStateTests.swift` (modify), `TownTests.swift`, `EarningsTests.swift`, `GameStateTownTests.swift`, `SaveUpgradeTests.swift` (create).

Art: `Art/roofing.svg`, `Art/town.svg` (create), `tools/art/export.mjs` (modify), new image sets, `docs/design/roofing-check.html` (create).

App (`App/`): `Model/Notice.swift`, `Model/ArtNames.swift`, `Model/GameModel.swift`, `MergevaleApp.swift`, `Views/ContentView.swift`, `Views/BoardView.swift`, `Views/NoticeBanner.swift` (modify); `Model/TownMode.swift`, `Views/RootView.swift`, `Views/SceneBackground.swift`, `Views/CoinCount.swift`, `Views/TownView.swift`, `Views/TownGridView.swift`, `Views/TownToolRow.swift`, `Views/StorageRow.swift`, `Views/ShopSheet.swift` (create).

App tests (`AppTests/`): `ArtNamesTests.swift`, `BundledArtTests.swift` (modify), `GameModelTownTests.swift` (create).

---

## Group A: core rules

### Task 1: Roofing chain, Clay pit, new game

**Files:**
- Modify: `Packages/MergevaleCore/Sources/MergevaleCore/Catalog.swift`
- Modify: `Packages/MergevaleCore/Sources/MergevaleCore/GameState.swift` (only `newGame` and a new `clayPitStart`)
- Test: `Packages/MergevaleCore/Tests/MergevaleCoreTests/CatalogTests.swift`, `GameStateTests.swift`

- [ ] **Step 1: Write the failing tests.** Add to `CatalogTests`:

```swift
    func testRoofingChainAndClayPit() {
        let roofing = Catalog.chain(.roofing)
        XCTAssertEqual(roofing.name, "Roofing")
        XCTAssertEqual(roofing.tierNames, ["Clay", "Tile", "Tile stack", "Gutter", "Roof frame", "Roof"])
        XCTAssertEqual(roofing.townPieceKind, .buildingPart)
        XCTAssertEqual(Catalog.generator(.roofing).name, "Clay pit")
        XCTAssertEqual(Catalog.generator(.roofing).dropWeights, [85, 15])
    }
```

In `GameStateTests.testNewGameLayout`, add the Clay pit line and change the empty count from 59 to 58:

```swift
        XCTAssertEqual(game.board[GameState.clayPitStart], .generator(Generator(chain: .roofing)))
        XCTAssertEqual(GameState.clayPitStart, Coord(3, 8))
        XCTAssertEqual(game.board.emptyCount, 58)
```

- [ ] **Step 2: Run the core tests.** Expected: compile failure, `type 'ChainID' has no member 'roofing'`.

- [ ] **Step 3: Implement.** In `Catalog.swift`, change the `ChainID` comment and cases:

```swift
/// The merge chains in the game. Phase 2A ships three of the five in the spec (section 3).
public enum ChainID: String, Codable, CaseIterable, Sendable {
    case lumber
    case stone
    case roofing
}
```

Add to the `chain(_:)` switch:

```swift
        case .roofing:
            return Chain(
                id: .roofing,
                name: "Roofing",
                tierNames: ["Clay", "Tile", "Tile stack", "Gutter", "Roof frame", "Roof"],
                townPieceKind: .buildingPart
            )
```

Add to the `generator(_:)` switch:

```swift
        case .roofing:
            return GeneratorSpec(chain: .roofing, name: "Clay pit", dropWeights: [85, 15])
```

In `GameState.swift`, after `quarryCartStart`:

```swift
    /// The Clay pit sits between the other two. Old saves get it in the empty cell nearest this spot.
    public static let clayPitStart = Coord(3, 8)
```

and in `newGame()` after the Quarry cart line:

```swift
        board[clayPitStart] = .generator(Generator(chain: .roofing))
```

Update the `newGame` doc comment to "all three generators on the bottom row".

- [ ] **Step 4: Run the core tests.** Expected: all pass.

- [ ] **Step 5: Commit.**

```bash
git add Packages/MergevaleCore/Sources/MergevaleCore/Catalog.swift Packages/MergevaleCore/Sources/MergevaleCore/GameState.swift Packages/MergevaleCore/Tests/MergevaleCoreTests/CatalogTests.swift Packages/MergevaleCore/Tests/MergevaleCoreTests/GameStateTests.swift
git commit -m "Core: Roofing chain and Clay pit" -m "<trailer lines>"
```

### Task 2: Buildings and economy numbers

**Files:**
- Create: `Packages/MergevaleCore/Sources/MergevaleCore/Buildings.swift`, `Economy.swift`
- Test: `Packages/MergevaleCore/Tests/MergevaleCoreTests/CatalogTests.swift`

- [ ] **Step 1: Write the failing test.** Add to `CatalogTests`:

```swift
    func testCottageSpec() {
        let cottage = Catalog.building(.cottage)
        XCTAssertEqual(cottage.name, "Cottage")
        XCTAssertEqual(cottage.width, 2)
        XCTAssertEqual(cottage.height, 2)
        XCTAssertEqual(cottage.parts, [
            PartNeed(item: Item(chain: .lumber, tier: 6), count: 2),
            PartNeed(item: Item(chain: .stone, tier: 6), count: 1),
            PartNeed(item: Item(chain: .roofing, tier: 6), count: 1),
        ])
        XCTAssertEqual(cottage.partCount, 4)
        XCTAssertEqual(cottage.needed(Item(chain: .lumber, tier: 6)), 2)
        XCTAssertEqual(cottage.needed(Item(chain: .lumber, tier: 5)), 0)
        XCTAssertEqual(cottage.coinsPerHour, 10)
        XCTAssertEqual(cottage.bubbleCap, 30)
        XCTAssertEqual(cottage.startingCoins, 20)
        XCTAssertEqual(cottage.secondsPerCoin, 360)
    }

    func testEconomyNumbers() {
        XCTAssertEqual(Economy.storageSize, 6)
        XCTAssertEqual(Economy.roadPrice, 5)
        XCTAssertEqual(Economy.startingRoad, [Coord(3, 7), Coord(3, 8), Coord(3, 9)])
    }
```

- [ ] **Step 2: Run the core tests.** Expected: compile failure, `cannot find 'Catalog.building'` / `PartNeed` / `Economy`.

- [ ] **Step 3: Implement.** `Buildings.swift`:

```swift
/// A building the town can hold. Phase 2A has one.
public enum BuildingKind: String, Codable, CaseIterable, Sendable {
    case cottage
}

/// How many of one town piece a blueprint needs.
public struct PartNeed: Hashable, Sendable {
    public let item: Item
    public let count: Int

    public init(item: Item, count: Int) {
        self.item = item
        self.count = count
    }
}

/// Fixed facts about a kind of building (spec sections 3 and 4.5). The numbers are starting values to tune.
public struct BuildingSpec: Sendable {
    public let kind: BuildingKind
    public let name: String
    /// Footprint in town tiles.
    public let width: Int
    public let height: Int
    /// The parts the blueprint needs, in the order they are shown.
    public let parts: [PartNeed]
    public let coinsPerHour: Int
    /// The most coins the bubble holds.
    public let bubbleCap: Int
    /// Coins already in the bubble the moment the building is finished.
    public let startingCoins: Int

    /// Every part the blueprint takes, counted.
    public var partCount: Int { parts.reduce(0) { $0 + $1.count } }

    /// How many of `item` the blueprint needs in all, 0 when it needs none.
    public func needed(_ item: Item) -> Int {
        parts.first { $0.item == item }?.count ?? 0
    }

    /// Seconds of earning for one coin.
    public var secondsPerCoin: Double { 3600 / Double(coinsPerHour) }
}

extension Catalog {
    public static func building(_ kind: BuildingKind) -> BuildingSpec {
        switch kind {
        case .cottage:
            return BuildingSpec(
                kind: .cottage,
                name: "Cottage",
                width: 2,
                height: 2,
                parts: [
                    PartNeed(item: Item(chain: .lumber, tier: 6), count: 2),
                    PartNeed(item: Item(chain: .stone, tier: 6), count: 1),
                    PartNeed(item: Item(chain: .roofing, tier: 6), count: 1),
                ],
                coinsPerHour: 10,
                bubbleCap: 30,
                startingCoins: 20
            )
        }
    }
}
```

`Economy.swift`:

```swift
/// Town and shop numbers (spec section 3). Starting values to tune after testers play.
public enum Economy {
    /// How many town pieces storage holds.
    public static let storageSize = 6
    /// The road a new town starts with: three tiles coming up from the bottom edge.
    public static let startingRoad: Set<Coord> = [Coord(3, 7), Coord(3, 8), Coord(3, 9)]
    /// Coins for one road tile.
    public static let roadPrice = 5
}
```

- [ ] **Step 4: Run the core tests.** Expected: all pass.

- [ ] **Step 5: Commit** `Buildings.swift`, `Economy.swift`, `CatalogTests.swift` with message "Core: cottage spec and economy numbers".

### Task 3: Town grid

**Files:**
- Create: `Packages/MergevaleCore/Sources/MergevaleCore/Town.swift`
- Test: `Packages/MergevaleCore/Tests/MergevaleCoreTests/TownTests.swift`

- [ ] **Step 1: Write the failing tests.** `TownTests.swift`:

```swift
import XCTest
@testable import MergevaleCore

final class TownTests: XCTestCase {
    private func town(roads: Set<Coord> = [], buildings: [Building] = []) -> Town {
        Town(roads: roads, roadStock: 0, buildings: buildings, nextBuildingID: 100)
    }

    func testNewTownHasTheStartingRoadAndNothingElse() {
        let t = Town()
        XCTAssertEqual(t.roads, Economy.startingRoad)
        XCTAssertEqual(t.roadStock, 0)
        XCTAssertTrue(t.buildings.isEmpty)
        XCTAssertNil(t.blueprint)
        XCTAssertEqual(Town.width, 8)
        XCTAssertEqual(Town.height, 10)
        XCTAssertEqual(Town.allCoords.count, 80)
    }

    func testBuildingCoversItsFootprint() {
        let b = Building(id: 1, kind: .cottage, origin: Coord(4, 2))
        XCTAssertEqual(Set(b.tiles), [Coord(4, 2), Coord(5, 2), Coord(4, 3), Coord(5, 3)])
        XCTAssertTrue(b.covers(Coord(5, 3)))
        XCTAssertFalse(b.covers(Coord(6, 3)))
        XCTAssertEqual(town(buildings: [b]).building(at: Coord(5, 2))?.id, 1)
        XCTAssertNil(town(buildings: [b]).building(at: Coord(0, 0)))
    }

    func testFitsOnlyOnEmptyTilesInsideTheGrid() {
        let other = Building(id: 1, kind: .cottage, origin: Coord(0, 0))
        let t = town(roads: [Coord(5, 5)], buildings: [other])
        XCTAssertTrue(t.fits(.cottage, at: Coord(2, 0)))
        XCTAssertFalse(t.fits(.cottage, at: Coord(1, 0)), "overlaps the other cottage")
        XCTAssertFalse(t.fits(.cottage, at: Coord(4, 4)), "covers a road")
        XCTAssertFalse(t.fits(.cottage, at: Coord(7, 0)), "runs off the right edge")
        XCTAssertFalse(t.fits(.cottage, at: Coord(0, 9)), "runs off the bottom edge")
        XCTAssertFalse(t.fits(.cottage, at: Coord(-1, 3)), "starts off the grid")
    }

    func testABuildingFitsOverItsOwnTilesWhenMoving() {
        let b = Building(id: 7, kind: .cottage, origin: Coord(2, 2))
        let t = town(buildings: [b])
        XCTAssertFalse(t.fits(.cottage, at: Coord(3, 2)))
        XCTAssertTrue(t.fits(.cottage, at: Coord(3, 2), ignoring: 7))
    }

    func testTouchesRoadBySideNotByCorner() {
        let b = Building(id: 1, kind: .cottage, origin: Coord(1, 1))
        XCTAssertTrue(town(roads: [Coord(3, 1)], buildings: [b]).touchesRoad(b), "right side")
        XCTAssertTrue(town(roads: [Coord(1, 3)], buildings: [b]).touchesRoad(b), "below")
        XCTAssertTrue(town(roads: [Coord(0, 2)], buildings: [b]).touchesRoad(b), "left side")
        XCTAssertTrue(town(roads: [Coord(2, 0)], buildings: [b]).touchesRoad(b), "above")
        XCTAssertFalse(town(roads: [Coord(3, 3)], buildings: [b]).touchesRoad(b), "corner only")
        XCTAssertFalse(town(roads: [Coord(0, 0)], buildings: [b]).touchesRoad(b), "corner only")
        XCTAssertFalse(town(roads: [Coord(5, 5)], buildings: [b]).touchesRoad(b))
    }

    func testBlueprintIsTheUnfinishedBuilding() {
        var done = Building(id: 1, kind: .cottage, origin: Coord(0, 0))
        done.isFinished = true
        let open = Building(id: 2, kind: .cottage, origin: Coord(4, 0))
        XCTAssertEqual(town(buildings: [done, open]).blueprint?.id, 2)
        XCTAssertNil(town(buildings: [done]).blueprint)
    }

    func testStillNeedsCountsWhatIsAlreadyIn() {
        var b = Building(id: 1, kind: .cottage, origin: Coord(0, 0))
        let wall = Item(chain: .lumber, tier: 6)
        XCTAssertEqual(b.stillNeeds(wall), 2)
        b.parts = [wall]
        XCTAssertEqual(b.stillNeeds(wall), 1)
        XCTAssertEqual(b.stillNeeds(Item(chain: .stone, tier: 6)), 1)
        XCTAssertEqual(b.stillNeeds(Item(chain: .stone, tier: 5)), 0)
    }
}
```

- [ ] **Step 2: Run the core tests.** Expected: compile failure, `cannot find 'Town' in scope`.

- [ ] **Step 3: Implement.** `Town.swift`:

```swift
import Foundation

/// A building or blueprint standing in the town. `origin` is its top left tile.
public struct Building: Hashable, Codable, Sendable, Identifiable {
    public let id: Int
    public let kind: BuildingKind
    public var origin: Coord
    /// The parts put in so far. It stays a blueprint until every part is in.
    public var parts: [Item]
    public var isFinished: Bool
    /// Coins waiting to be collected.
    public var bubble: Int
    /// The moment earning counts from. Nil while it is a blueprint.
    public var earningSince: Date?

    /// A new, empty blueprint.
    public init(id: Int, kind: BuildingKind, origin: Coord) {
        self.id = id
        self.kind = kind
        self.origin = origin
        parts = []
        isFinished = false
        bubble = 0
        earningSince = nil
    }

    public var spec: BuildingSpec { Catalog.building(kind) }

    /// Every tile it covers, row by row.
    public var tiles: [Coord] { Building.tiles(of: kind, at: origin) }

    /// The tiles a building of `kind` would cover with its top left corner on `origin`.
    public static func tiles(of kind: BuildingKind, at origin: Coord) -> [Coord] {
        let spec = Catalog.building(kind)
        return (0..<spec.height).flatMap { dy in
            (0..<spec.width).map { dx in Coord(origin.x + dx, origin.y + dy) }
        }
    }

    public func covers(_ c: Coord) -> Bool {
        tiles.contains(c)
    }

    /// How many more of `item` the blueprint takes.
    public func stillNeeds(_ item: Item) -> Int {
        spec.needed(item) - parts.filter { $0 == item }.count
    }
}

/// The town grid (spec section 4.4): 8 by 10 tiles, each empty, a road, or under a building.
public struct Town: Hashable, Codable, Sendable {
    public static let width = 8
    public static let height = 10

    public var roads: Set<Coord>
    /// Road tiles owned but not laid.
    public var roadStock: Int
    public var buildings: [Building]
    /// The id the next building gets. Ids are never reused.
    public var nextBuildingID: Int

    /// A new town: the starting road and nothing else.
    public init(
        roads: Set<Coord> = Economy.startingRoad,
        roadStock: Int = 0,
        buildings: [Building] = [],
        nextBuildingID: Int = 1
    ) {
        self.roads = roads
        self.roadStock = roadStock
        self.buildings = buildings
        self.nextBuildingID = nextBuildingID
    }

    public static func contains(_ c: Coord) -> Bool {
        c.x >= 0 && c.x < width && c.y >= 0 && c.y < height
    }

    /// Every tile, row by row from the top left.
    public static let allCoords: [Coord] = (0..<height).flatMap { y in (0..<width).map { x in Coord(x, y) } }

    public func building(at c: Coord) -> Building? {
        buildings.first { $0.covers(c) }
    }

    public func building(id: Int) -> Building? {
        buildings.first { $0.id == id }
    }

    public func index(of id: Int) -> Int? {
        buildings.firstIndex { $0.id == id }
    }

    /// The one blueprint still waiting for parts, if any.
    public var blueprint: Building? {
        buildings.first { !$0.isFinished }
    }

    /// True when a building of `kind` with its top left corner on `origin` lies inside the grid, on tiles that are not
    /// road and not under another building. The building `ignoring` names may overlap its own tiles while it moves.
    public func fits(_ kind: BuildingKind, at origin: Coord, ignoring id: Int? = nil) -> Bool {
        Building.tiles(of: kind, at: origin).allSatisfy { c in
            guard Town.contains(c), !roads.contains(c) else { return false }
            guard let there = building(at: c) else { return true }
            return there.id == id
        }
    }

    /// True when a road tile shares a side with one of the building's tiles. Touching only at a corner does not count.
    public func touchesRoad(_ b: Building) -> Bool {
        b.tiles.contains { c in
            [Coord(c.x - 1, c.y), Coord(c.x + 1, c.y), Coord(c.x, c.y - 1), Coord(c.x, c.y + 1)]
                .contains { roads.contains($0) }
        }
    }
}
```

- [ ] **Step 4: Run the core tests.** Expected: all pass.

- [ ] **Step 5: Commit** `Town.swift` and `TownTests.swift` with message "Core: town grid, buildings and road touch rule".

### Task 4: Earning

**Files:**
- Create: `Packages/MergevaleCore/Sources/MergevaleCore/Earnings.swift`
- Test: `Packages/MergevaleCore/Tests/MergevaleCoreTests/EarningsTests.swift`

- [ ] **Step 1: Write the failing tests.** `EarningsTests.swift`:

```swift
import Foundation
import XCTest
@testable import MergevaleCore

final class EarningsTests: XCTestCase {
    private let start = Date(timeIntervalSince1970: 1_000_000)

    /// A finished cottage with `bubble` coins, earning since `start`.
    private func cottage(bubble: Int = 0) -> Building {
        var b = Building(id: 1, kind: .cottage, origin: Coord(0, 0))
        b.isFinished = true
        b.bubble = bubble
        b.earningSince = start
        return b
    }

    private func at(_ seconds: Double) -> Date {
        start.addingTimeInterval(seconds)
    }

    func testTenCoinsAnHourOnTheRoad() {
        var b = cottage()
        b.settle(now: at(3600), onRoad: true)
        XCTAssertEqual(b.bubble, 10)
        XCTAssertEqual(b.earningSince, at(3600))
    }

    func testPartTimeTowardTheNextCoinIsKept() {
        var b = cottage()
        b.settle(now: at(500), onRoad: true)
        XCTAssertEqual(b.bubble, 1)
        XCTAssertEqual(b.earningSince, at(360), "the 140 seconds past the first coin still count")
        b.settle(now: at(720), onRoad: true)
        XCTAssertEqual(b.bubble, 2)
    }

    func testBubbleStopsAtTheCapAndTimeAtTheCapIsLost() {
        var b = cottage(bubble: 25)
        b.settle(now: at(10 * 3600), onRoad: true)
        XCTAssertEqual(b.bubble, 30)
        XCTAssertEqual(b.earningSince, at(10 * 3600))
        b.bubble = 0
        b.settle(now: at(10 * 3600 + 360), onRoad: true)
        XCTAssertEqual(b.bubble, 1, "after collecting, earning starts again from the collect")
    }

    func testOffTheRoadEarnsNothingAndThatTimeIsNotPaidLater() {
        var b = cottage(bubble: 4)
        b.settle(now: at(7200), onRoad: false)
        XCTAssertEqual(b.bubble, 4)
        XCTAssertEqual(b.earningSince, at(7200))
        b.settle(now: at(7200 + 360), onRoad: true)
        XCTAssertEqual(b.bubble, 5)
    }

    func testClockSetBackEarnsNothingAndKeepsTheSavedTime() {
        var b = cottage(bubble: 3)
        b.settle(now: at(-5000), onRoad: true)
        XCTAssertEqual(b.bubble, 3)
        XCTAssertEqual(b.earningSince, start)
        b.settle(now: at(-5000), onRoad: false)
        XCTAssertEqual(b.earningSince, start, "even off the road, a clock behind the saved time changes nothing")
        b.settle(now: at(360), onRoad: true)
        XCTAssertEqual(b.bubble, 4, "back on time, nothing is paid twice")
    }

    func testABlueprintNeverEarns() {
        var b = Building(id: 1, kind: .cottage, origin: Coord(0, 0))
        b.settle(now: at(99_999), onRoad: true)
        XCTAssertEqual(b.bubble, 0)
        XCTAssertNil(b.earningSince)
    }

    func testCoinsWaitingLooksWithoutChanging() {
        let b = cottage(bubble: 2)
        XCTAssertEqual(b.coinsWaiting(at: at(3600), onRoad: true), 12)
        XCTAssertEqual(b.coinsWaiting(at: at(3600), onRoad: false), 2)
        XCTAssertEqual(b.bubble, 2)
        XCTAssertEqual(b.earningSince, start)
    }
}
```

- [ ] **Step 2: Run the core tests.** Expected: compile failure, `value of type 'Building' has no member 'settle'`.

- [ ] **Step 3: Implement.** `Earnings.swift`:

```swift
import Foundation

extension Building {
    /// Adds the coins earned from `earningSince` up to `now` to the bubble (spec section 4.7).
    ///
    /// - Coins are whole. Time already spent toward the next coin is kept.
    /// - Time at the cap earns nothing: a full bubble restarts the earning time at `now`.
    /// - Off the road it earns nothing, and that time is never paid later.
    /// - A `now` before `earningSince` (the phone clock was set back) changes nothing, so nothing is paid twice.
    public mutating func settle(now: Date, onRoad: Bool) {
        guard isFinished, let since = earningSince, now >= since else { return }
        guard onRoad, bubble < spec.bubbleCap else {
            earningSince = now
            return
        }
        let perCoin = spec.secondsPerCoin
        let earned = Int((now.timeIntervalSince(since) / perCoin).rounded(.down))
        let room = spec.bubbleCap - bubble
        if earned >= room {
            bubble = spec.bubbleCap
            earningSince = now
        } else {
            bubble += earned
            earningSince = since.addingTimeInterval(Double(earned) * perCoin)
        }
    }

    /// What the bubble would hold at `now`, without changing anything.
    public func coinsWaiting(at now: Date, onRoad: Bool) -> Int {
        var copy = self
        copy.settle(now: now, onRoad: onRoad)
        return copy.bubble
    }
}
```

- [ ] **Step 4: Run the core tests.** Expected: all pass.

- [ ] **Step 5: Commit** `Earnings.swift` and `EarningsTests.swift` with message "Core: cottage earning, cap and clock rules".

### Task 5: Town fields in the game state, send to town, waiting generators

**Files:**
- Modify: `Packages/MergevaleCore/Sources/MergevaleCore/GameState.swift`
- Create: `Packages/MergevaleCore/Sources/MergevaleCore/GameState+Town.swift`
- Test: `Packages/MergevaleCore/Tests/MergevaleCoreTests/GameStateTownTests.swift`

- [ ] **Step 1: Write the failing tests.** `GameStateTownTests.swift` (task 6 adds more tests to this file):

```swift
import Foundation
import XCTest
@testable import MergevaleCore

final class GameStateTownTests: XCTestCase {
    let wall = Item(chain: .lumber, tier: 6)
    let foundation = Item(chain: .stone, tier: 6)
    let roof = Item(chain: .roofing, tier: 6)
    let start = Date(timeIntervalSince1970: 2_000_000)

    func at(_ seconds: Double) -> Date {
        start.addingTimeInterval(seconds)
    }

    // MARK: Send to town

    func testSendingATopTierItemMovesItToStorage() {
        var game = GameState.newGame()
        game.board[Coord(1, 1)] = .item(wall)
        XCTAssertEqual(game.sendToTown(from: Coord(1, 1)), .sent(wall))
        XCTAssertNil(game.board[Coord(1, 1)])
        XCTAssertEqual(game.storage, [wall])
    }

    func testOnlyTopTierItemsCanBeSent() {
        var game = GameState.newGame()
        let before = game
        XCTAssertEqual(game.sendToTown(from: Coord(2, 4)), .notTopTier, "a Twig")
        XCTAssertEqual(game.sendToTown(from: GameState.toolShedStart), .notTopTier, "a generator")
        XCTAssertEqual(game.sendToTown(from: Coord(0, 0)), .notTopTier, "an empty cell")
        XCTAssertEqual(game.sendToTown(from: Coord(9, 9)), .notTopTier, "off the board")
        XCTAssertEqual(game, before)
    }

    func testFullStorageRefusesAndChangesNothing() {
        var game = GameState.newGame()
        game.storage = Array(repeating: wall, count: Economy.storageSize)
        game.board[Coord(1, 1)] = .item(roof)
        let before = game
        XCTAssertEqual(game.sendToTown(from: Coord(1, 1)), .storageFull)
        XCTAssertEqual(game, before)
    }

    // MARK: Waiting generators

    func testWaitingGeneratorLandsNearestTheClayPitStart() {
        var game = GameState(board: Board(), pendingGenerators: [.roofing])
        let landed = game.landPendingGenerators()
        XCTAssertEqual(landed, [GeneratorLanding(chain: .roofing, at: GameState.clayPitStart)])
        XCTAssertEqual(game.board[GameState.clayPitStart], .generator(Generator(chain: .roofing)))
        XCTAssertTrue(game.pendingGenerators.isEmpty)
    }

    func testWaitingGeneratorStaysWhileTheBoardIsFull() {
        var board = Board()
        for c in Board.allCoords {
            board[c] = .item(Item(chain: .stone, tier: 1))
        }
        var game = GameState(board: board, pendingGenerators: [.roofing])
        XCTAssertEqual(game.landPendingGenerators(), [])
        XCTAssertEqual(game.pendingGenerators, [.roofing])
    }

    func testNewGameHasAnEmptyTownAndNoCoins() {
        let game = GameState.newGame()
        XCTAssertEqual(game.town, Town())
        XCTAssertTrue(game.storage.isEmpty)
        XCTAssertEqual(game.coins, 0)
        XCTAssertTrue(game.pendingGenerators.isEmpty)
        XCTAssertEqual(game.version, GameState.currentVersion)
        XCTAssertEqual(GameState.currentVersion, 2)
    }
}
```

- [ ] **Step 2: Run the core tests.** Expected: compile failure, `value of type 'GameState' has no member 'sendToTown'`.

- [ ] **Step 3: Implement.** In `GameState.swift`, replace the stored properties and `init` with:

```swift
/// Everything the game saves (spec section 5).
public struct GameState: Hashable, Codable, Sendable {
    /// The save format: 1 was phase 1 (written without this key), 2 is phase 2A (the town).
    public static let currentVersion = 2

    public private(set) var version: Int
    public var board: Board
    /// Every item that has ever been on this board, for "new piece" moments.
    public var discovered: Set<Item>
    public var town: Town
    /// Town pieces sent from the board, oldest first. At most `Economy.storageSize`.
    public var storage: [Item]
    public var coins: Int
    /// Generators that could not land because the board was full. They land in the next freed cell.
    public var pendingGenerators: [ChainID]

    public init(
        board: Board = Board(),
        discovered: Set<Item> = [],
        town: Town = Town(),
        storage: [Item] = [],
        coins: Int = 0,
        pendingGenerators: [ChainID] = []
    ) {
        version = GameState.currentVersion
        self.board = board
        self.discovered = discovered
        self.town = town
        self.storage = storage
        self.coins = coins
        self.pendingGenerators = pendingGenerators
    }
```

Add, after `tap(_:rng:)`, inside the struct:

```swift
    /// Puts waiting generators, oldest first, in the empty cells nearest the Clay pit's start. Returns where each landed;
    /// empty when nothing was waiting or the board is full.
    @discardableResult
    public mutating func landPendingGenerators() -> [GeneratorLanding] {
        var landed: [GeneratorLanding] = []
        while let chain = pendingGenerators.first, let spot = board.nearestEmpty(to: GameState.clayPitStart) {
            board[spot] = .generator(Generator(chain: chain))
            pendingGenerators.removeFirst()
            landed.append(GeneratorLanding(chain: chain, at: spot))
        }
        return landed
    }
```

Add at file scope, after `TapResult`:

```swift
/// A waiting generator that found a cell.
public struct GeneratorLanding: Equatable, Sendable {
    public let chain: ChainID
    public let at: Coord

    public init(chain: ChainID, at: Coord) {
        self.chain = chain
        self.at = at
    }
}
```

Create `GameState+Town.swift` with the send result and the send action (task 6 adds the rest of this file):

```swift
import Foundation

/// What "Send to town" did (spec section 4.2).
public enum SendResult: Equatable, Sendable {
    /// The cell holds no top tier item. Nothing changed.
    case notTopTier
    /// Storage has no room. Nothing changed.
    case storageFull
    case sent(Item)
}

extension GameState {
    /// Moves the top tier item in `c` into storage and empties the cell.
    public mutating func sendToTown(from c: Coord) -> SendResult {
        guard Board.contains(c), case .item(let item)? = board[c], item.isTopTier else { return .notTopTier }
        guard storage.count < Economy.storageSize else { return .storageFull }
        board[c] = nil
        storage.append(item)
        return .sent(item)
    }
}
```

Note: the synthesized `Codable` still works after this task because every stored property is `Codable`; task 7 replaces it with an explicit decoder.

- [ ] **Step 4: Run the core tests.** Expected: all pass, including the old `CodingTests` round trip.

- [ ] **Step 5: Commit** `GameState.swift`, `GameState+Town.swift`, `GameStateTownTests.swift` with message "Core: town fields, send to town, waiting generators".

### Task 6: Town actions

**Files:**
- Modify: `Packages/MergevaleCore/Sources/MergevaleCore/GameState+Town.swift`
- Test: `Packages/MergevaleCore/Tests/MergevaleCoreTests/GameStateTownTests.swift`

- [ ] **Step 1: Write the failing tests.** Add to `GameStateTownTests`:

```swift
    // MARK: Helpers for the town

    /// A new game with the given parts already in storage.
    func game(storage: [Item]) -> GameState {
        var g = GameState.newGame()
        g.storage = storage
        return g
    }

    /// A finished cottage at (1,8), touching the starting road at (3,8) on its right side, earning since `start`.
    func gameWithFinishedCottage() -> (GameState, Int) {
        var g = game(storage: [wall, wall, foundation, roof])
        guard case .placed(let id) = g.placeBlueprint(.cottage, at: Coord(1, 8)) else {
            XCTFail("could not place")
            return (g, 0)
        }
        for _ in 0..<4 {
            _ = g.addPart(fromStorage: 0, now: start)
        }
        return (g, id)
    }

    // MARK: Blueprints and parts

    func testPlacingABlueprint() {
        var g = GameState.newGame()
        XCTAssertEqual(g.placeBlueprint(.cottage, at: Coord(0, 0)), .placed(id: 1))
        XCTAssertEqual(g.town.blueprint?.origin, Coord(0, 0))
        XCTAssertEqual(g.town.nextBuildingID, 2)
    }

    func testOnlyOneBlueprintAtATime() {
        var g = GameState.newGame()
        _ = g.placeBlueprint(.cottage, at: Coord(0, 0))
        XCTAssertEqual(g.placeBlueprint(.cottage, at: Coord(5, 0)), .blueprintExists)
        XCTAssertEqual(g.town.buildings.count, 1)
    }

    func testABlueprintMustFit() {
        var g = GameState.newGame()
        XCTAssertEqual(g.placeBlueprint(.cottage, at: Coord(3, 6)), .doesNotFit, "covers the starting road")
        XCTAssertEqual(g.placeBlueprint(.cottage, at: Coord(7, 0)), .doesNotFit, "off the right edge")
        XCTAssertTrue(g.town.buildings.isEmpty)
    }

    func testAddingPartsUntilTheCottageIsFinished() {
        var g = game(storage: [roof, wall, foundation, wall])
        _ = g.placeBlueprint(.cottage, at: Coord(0, 0))
        XCTAssertEqual(g.addPart(fromStorage: 0, now: start), .added(roof))
        XCTAssertEqual(g.addPart(fromStorage: 0, now: start), .added(wall))
        XCTAssertEqual(g.addPart(fromStorage: 0, now: start), .added(foundation))
        XCTAssertEqual(g.storage, [wall])
        XCTAssertEqual(g.addPart(fromStorage: 0, now: at(60)), .finished(id: 1))
        let cottage = g.town.building(id: 1)
        XCTAssertEqual(cottage?.isFinished, true)
        XCTAssertEqual(cottage?.bubble, 20)
        XCTAssertEqual(cottage?.earningSince, at(60))
        XCTAssertNil(g.town.blueprint)
        XCTAssertTrue(g.storage.isEmpty)
    }

    func testAPartTheBlueprintHasEnoughOfStaysInStorage() {
        var g = game(storage: [roof, roof])
        _ = g.placeBlueprint(.cottage, at: Coord(0, 0))
        _ = g.addPart(fromStorage: 0, now: start)
        XCTAssertEqual(g.addPart(fromStorage: 0, now: start), .notNeeded(roof))
        XCTAssertEqual(g.storage, [roof])
    }

    func testAddingWithNoBlueprintOrNoSuchPart() {
        var g = game(storage: [roof])
        XCTAssertEqual(g.addPart(fromStorage: 0, now: start), .noBlueprint)
        _ = g.placeBlueprint(.cottage, at: Coord(0, 0))
        XCTAssertEqual(g.addPart(fromStorage: 3, now: start), .noSuchPart)
        XCTAssertEqual(g.storage, [roof])
    }

    func testRemovingOnlyAnEmptyBlueprint() {
        var g = game(storage: [roof])
        guard case .placed(let id) = g.placeBlueprint(.cottage, at: Coord(0, 0)) else { return XCTFail() }
        _ = g.addPart(fromStorage: 0, now: start)
        XCTAssertEqual(g.removeBlueprint(id), .hasParts)
        var empty = GameState.newGame()
        guard case .placed(let emptyID) = empty.placeBlueprint(.cottage, at: Coord(0, 0)) else { return XCTFail() }
        XCTAssertEqual(empty.removeBlueprint(emptyID), .removed)
        XCTAssertTrue(empty.town.buildings.isEmpty)
        XCTAssertEqual(empty.removeBlueprint(99), .noSuchBlueprint)
    }

    func testAFinishedCottageIsNotABlueprintToRemove() {
        var (g, _) = gameWithFinishedCottage()
        let id = g.town.buildings[0].id
        XCTAssertEqual(g.removeBlueprint(id), .noSuchBlueprint)
    }

    // MARK: Moving

    func testMovingABuilding() {
        var g = GameState.newGame()
        guard case .placed(let id) = g.placeBlueprint(.cottage, at: Coord(0, 0)) else { return XCTFail() }
        XCTAssertEqual(g.moveBuilding(id, to: Coord(1, 0), now: start), .moved, "may overlap its own old tiles")
        XCTAssertEqual(g.town.building(id: id)?.origin, Coord(1, 0))
        XCTAssertEqual(g.moveBuilding(id, to: Coord(2, 7), now: start), .doesNotFit, "covers the road")
        XCTAssertEqual(g.moveBuilding(42, to: Coord(5, 0), now: start), .noSuchBuilding)
    }

    func testMovingOffTheRoadKeepsTheBubbleAndStopsEarning() {
        var (g, id) = gameWithFinishedCottage()
        XCTAssertEqual(g.moveBuilding(id, to: Coord(5, 0), now: at(3600)), .moved)
        XCTAssertEqual(g.town.building(id: id)?.bubble, 30, "20 to start plus 10 for the hour on the road")
        XCTAssertEqual(g.coinsWaiting(in: id, now: at(10 * 3600)), 30)
    }

    // MARK: Roads

    func testLayingAndLiftingRoad() {
        var g = GameState.newGame()
        g.town.roadStock = 1
        XCTAssertEqual(g.layRoad(at: Coord(0, 0), now: start), .laid)
        XCTAssertTrue(g.town.roads.contains(Coord(0, 0)))
        XCTAssertEqual(g.town.roadStock, 0)
        XCTAssertEqual(g.layRoad(at: Coord(1, 0), now: start), .noStock)
        XCTAssertEqual(g.liftRoad(at: Coord(3, 9), now: start), .lifted, "the starting road lifts too")
        XCTAssertEqual(g.town.roadStock, 1)
        XCTAssertEqual(g.liftRoad(at: Coord(6, 6), now: start), .notARoad)
    }

    func testRoadCannotGoOnARoadABuildingOrOffTheGrid() {
        var g = GameState.newGame()
        g.town.roadStock = 5
        _ = g.placeBlueprint(.cottage, at: Coord(0, 0))
        XCTAssertEqual(g.layRoad(at: Coord(3, 8), now: start), .occupied)
        XCTAssertEqual(g.layRoad(at: Coord(1, 1), now: start), .occupied)
        XCTAssertEqual(g.layRoad(at: Coord(8, 0), now: start), .offGrid)
        XCTAssertEqual(g.town.roadStock, 5)
    }

    func testLiftingTheLastRoadSettlesFirst() {
        var (g, id) = gameWithFinishedCottage()
        _ = g.collect(from: id, now: start)
        XCTAssertEqual(g.liftRoad(at: Coord(3, 9), now: start), .lifted, "still touching the road at (3,8)")
        XCTAssertEqual(g.liftRoad(at: Coord(3, 8), now: at(3600)), .lifted)
        XCTAssertEqual(g.town.building(id: id)?.bubble, 10, "the hour on the road was paid before the road went")
        XCTAssertEqual(g.coinsWaiting(in: id, now: at(5 * 3600)), 10, "no road now, so no more coins")
    }

    func testBuyingRoad() {
        var g = GameState.newGame()
        g.coins = 7
        XCTAssertEqual(g.buyRoad(), .bought)
        XCTAssertEqual(g.coins, 2)
        XCTAssertEqual(g.town.roadStock, 1)
        XCTAssertEqual(g.buyRoad(), .notEnoughCoins)
        XCTAssertEqual(g.coins, 2)
        XCTAssertEqual(g.town.roadStock, 1)
    }

    // MARK: Collecting

    func testCollectingTheStartingCoinsThenAnHourLater() {
        var (g, id) = gameWithFinishedCottage()
        XCTAssertEqual(g.collect(from: id, now: start), .collected(20))
        XCTAssertEqual(g.coins, 20)
        XCTAssertEqual(g.collect(from: id, now: start), .nothingToCollect)
        XCTAssertEqual(g.coinsWaiting(in: id, now: at(3600)), 10)
        XCTAssertEqual(g.collect(from: id, now: at(3600)), .collected(10))
        XCTAssertEqual(g.coins, 30)
    }

    func testCollectingFromABlueprintOrNothing() {
        var g = GameState.newGame()
        guard case .placed(let id) = g.placeBlueprint(.cottage, at: Coord(0, 0)) else { return XCTFail() }
        XCTAssertEqual(g.collect(from: id, now: start), .noSuchBuilding)
        XCTAssertEqual(g.collect(from: 77, now: start), .noSuchBuilding)
        XCTAssertEqual(g.coinsWaiting(in: 77, now: start), 0)
    }

    func testFirstPurchaseIsReachableFromTheStartingCoins() {
        var (g, id) = gameWithFinishedCottage()
        _ = g.collect(from: id, now: start)
        for _ in 0..<4 {
            XCTAssertEqual(g.buyRoad(), .bought)
        }
        XCTAssertEqual(g.coins, 0)
        XCTAssertEqual(g.town.roadStock, 4)
    }
```

- [ ] **Step 2: Run the core tests.** Expected: compile failure, `value of type 'GameState' has no member 'placeBlueprint'`.

- [ ] **Step 3: Implement.** Add to `GameState+Town.swift`, after `SendResult`:

```swift
/// What placing a blueprint did (spec section 4.5).
public enum PlaceResult: Equatable, Sendable {
    case placed(id: Int)
    /// Another blueprint is still waiting for parts. Nothing changed.
    case blueprintExists
    /// Off the grid, on a road or over a building. Nothing changed.
    case doesNotFit
}

/// What putting a stored part into the blueprint did.
public enum AddPartResult: Equatable, Sendable {
    case noSuchPart
    case noBlueprint
    /// The blueprint already has all of these. The part stays in storage.
    case notNeeded(Item)
    case added(Item)
    /// That part was the last one: the building is finished.
    case finished(id: Int)
}

/// What moving a town building did (spec section 4.8).
public enum TownMoveResult: Equatable, Sendable {
    case noSuchBuilding
    case doesNotFit
    case moved
}

/// What removing a blueprint did.
public enum RemoveResult: Equatable, Sendable {
    case noSuchBlueprint
    /// Parts are in it. In 2A a blueprint with parts can move but not go away.
    case hasParts
    case removed
}

/// What laying or lifting road did (spec section 4.6).
public enum RoadResult: Equatable, Sendable {
    case laid
    case lifted
    case offGrid
    /// A road or a building is already on that tile.
    case occupied
    /// No road on that tile to lift.
    case notARoad
    /// No road tiles left to lay.
    case noStock
}

public enum BuyResult: Equatable, Sendable {
    case bought
    case notEnoughCoins
}

public enum CollectResult: Equatable, Sendable {
    case noSuchBuilding
    case nothingToCollect
    case collected(Int)
}
```

Add inside `extension GameState`, after `sendToTown`:

```swift
    /// Puts a new blueprint with its top left corner on `origin`.
    public mutating func placeBlueprint(_ kind: BuildingKind, at origin: Coord) -> PlaceResult {
        guard town.blueprint == nil else { return .blueprintExists }
        guard town.fits(kind, at: origin) else { return .doesNotFit }
        let id = town.nextBuildingID
        town.nextBuildingID += 1
        town.buildings.append(Building(id: id, kind: kind, origin: origin))
        return .placed(id: id)
    }

    /// Moves the stored part at `index` into the blueprint. The last part finishes the building at `now`, with its
    /// starting coins already in the bubble.
    public mutating func addPart(fromStorage index: Int, now: Date) -> AddPartResult {
        guard storage.indices.contains(index) else { return .noSuchPart }
        guard let blueprint = town.blueprint, let i = town.index(of: blueprint.id) else { return .noBlueprint }
        let item = storage[index]
        guard blueprint.stillNeeds(item) > 0 else { return .notNeeded(item) }
        storage.remove(at: index)
        town.buildings[i].parts.append(item)
        guard town.buildings[i].parts.count == blueprint.spec.partCount else { return .added(item) }
        town.buildings[i].isFinished = true
        town.buildings[i].bubble = blueprint.spec.startingCoins
        town.buildings[i].earningSince = now
        return .finished(id: blueprint.id)
    }

    /// Adds what every finished building earned up to `now`, under the roads it had until now. Every action that
    /// changes roads or buildings calls this first, so a change never pays for the time before it.
    public mutating func settleTown(now: Date) {
        for i in town.buildings.indices {
            let onRoad = town.touchesRoad(town.buildings[i])
            town.buildings[i].settle(now: now, onRoad: onRoad)
        }
    }

    /// The coins building `id` would hand over at `now`, 0 for a blueprint or an unknown id.
    public func coinsWaiting(in id: Int, now: Date) -> Int {
        guard let b = town.building(id: id) else { return 0 }
        return b.coinsWaiting(at: now, onRoad: town.touchesRoad(b))
    }

    /// Moves building `id` so its top left corner sits on `origin`. It keeps its bubble.
    public mutating func moveBuilding(_ id: Int, to origin: Coord, now: Date) -> TownMoveResult {
        guard let i = town.index(of: id) else { return .noSuchBuilding }
        guard town.fits(town.buildings[i].kind, at: origin, ignoring: id) else { return .doesNotFit }
        settleTown(now: now)
        town.buildings[i].origin = origin
        return .moved
    }

    /// Removes blueprint `id` while it holds no parts.
    public mutating func removeBlueprint(_ id: Int) -> RemoveResult {
        guard let i = town.index(of: id), !town.buildings[i].isFinished else { return .noSuchBlueprint }
        guard town.buildings[i].parts.isEmpty else { return .hasParts }
        town.buildings.remove(at: i)
        return .removed
    }

    /// Lays one road tile from the stock on the empty tile `c`.
    public mutating func layRoad(at c: Coord, now: Date) -> RoadResult {
        guard Town.contains(c) else { return .offGrid }
        guard !town.roads.contains(c), town.building(at: c) == nil else { return .occupied }
        guard town.roadStock > 0 else { return .noStock }
        settleTown(now: now)
        town.roads.insert(c)
        town.roadStock -= 1
        return .laid
    }

    /// Lifts the road on `c` back into the stock.
    public mutating func liftRoad(at c: Coord, now: Date) -> RoadResult {
        guard town.roads.contains(c) else { return .notARoad }
        settleTown(now: now)
        town.roads.remove(c)
        town.roadStock += 1
        return .lifted
    }

    /// Buys one road tile for `Economy.roadPrice` coins.
    public mutating func buyRoad() -> BuyResult {
        guard coins >= Economy.roadPrice else { return .notEnoughCoins }
        coins -= Economy.roadPrice
        town.roadStock += 1
        return .bought
    }

    /// Moves the coins waiting in finished building `id` into the total.
    public mutating func collect(from id: Int, now: Date) -> CollectResult {
        guard let i = town.index(of: id), town.buildings[i].isFinished else { return .noSuchBuilding }
        settleTown(now: now)
        let amount = town.buildings[i].bubble
        guard amount > 0 else { return .nothingToCollect }
        coins += amount
        town.buildings[i].bubble = 0
        return .collected(amount)
    }
```

- [ ] **Step 4: Run the core tests.** Expected: all pass.

- [ ] **Step 5: Commit** `GameState+Town.swift` and `GameStateTownTests.swift` with message "Core: blueprints, parts, moving, roads, shop and collecting".

### Task 7: Saves from phase 1

**Files:**
- Modify: `Packages/MergevaleCore/Sources/MergevaleCore/GameState.swift`
- Test: `Packages/MergevaleCore/Tests/MergevaleCoreTests/SaveUpgradeTests.swift`

- [ ] **Step 1: Write the failing tests.** `SaveUpgradeTests.swift`. The JSON is written by hand in the exact shape a phase 1 build saved (checked against a real phase 1 save on 2026-12-11), so a change to the save format fails here:

```swift
import Foundation
import XCTest
@testable import MergevaleCore

final class SaveUpgradeTests: XCTestCase {
    private let wall = #"{"item":{"_0":{"chain":"lumber","tier":6}}}"#
    private let twig = #"{"item":{"_0":{"tier":1,"chain":"lumber"}}}"#
    private let pebble = #"{"item":{"_0":{"chain":"stone","tier":1}}}"#
    private let shed = #"{"generator":{"_0":{"chain":"lumber"}}}"#
    private let cart = #"{"generator":{"_0":{"chain":"stone"}}}"#

    /// A phase 1 save: no version, town, storage or coins. `cells` maps a cell index (y * 7 + x) to its JSON.
    private func phase1Save(_ cells: [Int: String]) -> Data {
        let all = (0..<63).map { cells[$0] ?? "null" }.joined(separator: ",")
        let json = #"{"discovered":[{"chain":"lumber","tier":1},{"tier":6,"chain":"lumber"}],"board":{"cells":[\#(all)]}}"#
        return Data(json.utf8)
    }

    func testPhase1SaveLoadsWithItsBoardAndAddsTheClayPit() throws {
        let data = phase1Save([30: wall, 31: twig, 58: shed, 60: cart])
        let game = try JSONDecoder().decode(GameState.self, from: data)
        XCTAssertEqual(game.board[Coord(2, 4)], .item(Item(chain: .lumber, tier: 6)))
        XCTAssertEqual(game.board[Coord(3, 4)], .item(Item(chain: .lumber, tier: 1)))
        XCTAssertEqual(game.board[Coord(2, 8)], .generator(Generator(chain: .lumber)))
        XCTAssertEqual(game.board[Coord(4, 8)], .generator(Generator(chain: .stone)))
        XCTAssertEqual(game.board[Coord(3, 8)], .generator(Generator(chain: .roofing)))
        XCTAssertEqual(game.board.emptyCount, 63 - 5)
        XCTAssertEqual(game.discovered, [Item(chain: .lumber, tier: 1), Item(chain: .lumber, tier: 6)])
        XCTAssertEqual(game.town, Town())
        XCTAssertTrue(game.storage.isEmpty)
        XCTAssertEqual(game.coins, 0)
        XCTAssertTrue(game.pendingGenerators.isEmpty)
        XCTAssertEqual(game.version, 2)
    }

    func testClayPitTakesTheNearestEmptyCellWhenItsSpotIsTaken() throws {
        let data = phase1Save([59: pebble, 58: shed, 60: cart])
        let game = try JSONDecoder().decode(GameState.self, from: data)
        XCTAssertEqual(game.board[Coord(3, 8)], .item(Item(chain: .stone, tier: 1)))
        XCTAssertEqual(game.board[Coord(2, 7)], .generator(Generator(chain: .roofing)), "row 7 is nearest, smallest x first")
    }

    func testOnAFullBoardTheClayPitWaitsForAFreeCell() throws {
        var cells: [Int: String] = [:]
        for i in 0..<63 {
            cells[i] = pebble
        }
        var game = try JSONDecoder().decode(GameState.self, from: phase1Save(cells))
        XCTAssertEqual(game.pendingGenerators, [.roofing])
        XCTAssertEqual(game.board.emptyCount, 0)

        XCTAssertEqual(game.move(from: Coord(0, 0), to: Coord(1, 0)), .merged(into: Coord(1, 0), item: Item(chain: .stone, tier: 2), isNewDiscovery: true))
        XCTAssertEqual(game.landPendingGenerators(), [GeneratorLanding(chain: .roofing, at: Coord(0, 0))])
        XCTAssertTrue(game.pendingGenerators.isEmpty)
    }

    func testAPhase2SaveRoundTripsWithItsTown() throws {
        var game = GameState.newGame()
        game.storage = [Item(chain: .roofing, tier: 6)]
        game.coins = 12
        game.town.roadStock = 2
        _ = game.placeBlueprint(.cottage, at: Coord(0, 0))
        let data = try JSONEncoder().encode(game)
        let decoded = try JSONDecoder().decode(GameState.self, from: data)
        XCTAssertEqual(decoded, game)
        XCTAssertEqual(decoded.board[GameState.clayPitStart], .generator(Generator(chain: .roofing)))
    }

    func testAPhase2SaveIsNotUpgradedAgain() throws {
        var game = GameState.newGame()
        game.board[GameState.clayPitStart] = nil
        let decoded = try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(game))
        XCTAssertNil(decoded.board[GameState.clayPitStart], "a version 2 save gets no second Clay pit")
        XCTAssertTrue(decoded.pendingGenerators.isEmpty)
    }
}
```

- [ ] **Step 2: Run the core tests.** Expected: `testPhase1SaveLoadsWithItsBoardAndAddsTheClayPit` fails with a decoding error (`keyNotFound` for `version` or `town`), and the full board and Clay pit tests fail.

- [ ] **Step 3: Implement.** In `GameState.swift`, inside the struct, after `init`:

```swift
    private enum CodingKeys: String, CodingKey {
        case version, board, discovered, town, storage, coins, pendingGenerators
    }

    /// Reads saves from every phase (spec section 5). A phase 1 save has no version, town, storage or coins. It loads
    /// with its board and discovered pieces unchanged, a new town, and the Clay pit added to the board.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let savedVersion = try container.decodeIfPresent(Int.self, forKey: .version) ?? 1
        board = try container.decode(Board.self, forKey: .board)
        discovered = try container.decode(Set<Item>.self, forKey: .discovered)
        town = try container.decodeIfPresent(Town.self, forKey: .town) ?? Town()
        storage = try container.decodeIfPresent([Item].self, forKey: .storage) ?? []
        coins = try container.decodeIfPresent(Int.self, forKey: .coins) ?? 0
        pendingGenerators = try container.decodeIfPresent([ChainID].self, forKey: .pendingGenerators) ?? []
        version = GameState.currentVersion
        if savedVersion < 2 {
            pendingGenerators.append(.roofing)
            landPendingGenerators()
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(version, forKey: .version)
        try container.encode(board, forKey: .board)
        try container.encode(discovered, forKey: .discovered)
        try container.encode(town, forKey: .town)
        try container.encode(storage, forKey: .storage)
        try container.encode(coins, forKey: .coins)
        try container.encode(pendingGenerators, forKey: .pendingGenerators)
    }
```

- [ ] **Step 4: Run the core tests.** Expected: all pass. Report the test count.

- [ ] **Step 5: Commit** `GameState.swift` and `SaveUpgradeTests.swift` with message "Core: load phase 1 saves and add the Clay pit".

---

## Group B: art

### Task 8: Roofing pieces, Clay pit, cottage and coin

**Files:**
- Create: `Art/roofing.svg`, `Art/town.svg`, `docs/design/roofing-check.html`
- Modify: `tools/art/export.mjs`
- Create (by running the export): `App/Resources/Assets.xcassets/Art/piece-roofing-1.imageset` to `piece-roofing-6.imageset`, `generator-roofing.imageset`, `building-cottage.imageset`, `coin.imageset`

Look at `Art/pieces.svg` and `Art/stone.svg` first: same style, same file shape. Each new file is an `<svg>` with one `<defs>` holding only `<symbol>` elements. Do not add a `filter`: the `#soft` filter lives in `pieces.svg` and the exporter joins every file's defs. Cartoon style, chunky shapes, no thin details that vanish at 46 points, light from the top left, a soft ground shadow ellipse only on the generator and the cottage. Each piece must read as the thing it is named. Every Roofing tier must be told apart from the others and from every Lumber and Stone piece at 46 points.

Colors: terracotta `#C4553C`, dark `#A8442F`, light `#E07A5A`, clay lump `#B9653E` and `#D98A5F`, wood `#C98A45` and `#9A5B2A`, copper `#C77B3B` and `#E3A066`, gold `#F9CF55` and `#E7A91D`, window blue `#9ED8F0`, stone grays from `Art/stone.svg`.

- [ ] **Step 1: Draw `Art/roofing.svg`**, all `viewBox="0 0 64 64"`, ids exactly:
  - `clay`: a soft round lump of orange clay with a thumb dent and a small shine.
  - `tile`: one curved terracotta roof tile seen at an angle, with its curve clear.
  - `tilestack`: three or four tiles stacked, tied with twine.
  - `gutter`: a short copper gutter half pipe with a bracket and a drip.
  - `roofframe`: wooden rafters in an A shape with two rows of tiles laid on the lower part.
  - `roof`: the town piece. A finished gable roof section covered in rows of terracotta tiles, with a small chimney. Its outline must differ from the Timber wall and the Stone foundation.
  - `claypit`: the generator. A bank of dug orange clay with a shovel stuck in it and a small bucket, with a ground shadow ellipse like `toolshed`.

- [ ] **Step 2: Draw `Art/town.svg`**:
  - `cottage`, `viewBox="0 0 128 144"`: a cottage seen from the front at an angle, filling 2 by 2 town tiles. The bottom edge of the drawing is the front edge of its footprint; the roof rises above it. A stone foundation band at the bottom, a timber wall with a window and a flower box (it echoes the Timber wall piece), a door, and a terracotta tile roof with a chimney (it echoes the Roof piece). Ground shadow ellipse at the bottom.
  - `coin`, `viewBox="0 0 64 64"`: a gold coin with a raised rim and a small embossed house, with a white shine at the top left.

- [ ] **Step 3: Let the exporter handle other sizes.** In `tools/art/export.mjs`, entries become `[id, name, width, height]`, where width and height default to 64. Replace the `ART` list with:

```js
// Drawing id in Art/*.svg, the asset name the app asks for (see App/Model/ArtNames.swift), and the size in points
// (64 by 64 when left out).
const ART = [
  ["twig", "piece-lumber-1"], ["plank", "piece-lumber-2"], ["boards", "piece-lumber-3"],
  ["beam", "piece-lumber-4"], ["frame", "piece-lumber-5"], ["timberwall", "piece-lumber-6"],
  ["pebble", "piece-stone-1"], ["stone", "piece-stone-2"], ["brick", "piece-stone-3"],
  ["brickstack", "piece-stone-4"], ["arch", "piece-stone-5"], ["foundation", "piece-stone-6"],
  ["clay", "piece-roofing-1"], ["tile", "piece-roofing-2"], ["tilestack", "piece-roofing-3"],
  ["gutter", "piece-roofing-4"], ["roofframe", "piece-roofing-5"], ["roof", "piece-roofing-6"],
  ["toolshed", "generator-lumber"], ["quarrycart", "generator-stone"], ["claypit", "generator-roofing"],
  ["cottage", "building-cottage", 128, 144], ["coin", "coin"],
];
```

and change the export loop head and body to use the size:

```js
for (const [id, name, width = 64, height = 64] of ART) {
  if (!drawn.has(id)) {
    missing.push(`${id} (${name})`);
    continue;
  }
  const dir = path.join(OUT, `${name}.imageset`);
  fs.mkdirSync(dir, { recursive: true });
  const body =
    `<svg width="0" height="0" style="position:absolute"><defs>${defs}</defs></svg>` +
    `<svg width="${width}" height="${height}" viewBox="0 0 ${width} ${height}" style="${svgStyle}"><use href="#${id}" style="${useStyle}"/></svg>`;
  for (const s of SCALES) render(page(body, "transparent"), width, height, s, path.join(dir, `${name}@${s}x.png`), true);
  writeImageSet(name);
  console.log(`${name}  (${id})`);
}
```

Update the header comment: "Pieces, generators and the coin are drawn in a 64 by 64 point box; the cottage in 128 by 144."

- [ ] **Step 4: Export.** Run `node tools/art/export.mjs`. Expected: every line printed, no "Not drawn yet", exit 0. Check: `sips -g pixelWidth -g pixelHeight App/Resources/Assets.xcassets/Art/building-cottage.imageset/building-cottage@3x.png` shows 384 by 432, and `piece-roofing-6@3x.png` shows 192 by 192.

- [ ] **Step 5: Check page and look.** Write `docs/design/roofing-check.html` in the shape of `docs/design/stone-check.html`: the defs inline, each new drawing at 46 and 92 points on a cell-colored tile in the Soft style (`filter:url(#soft)`), the six Roofing pieces in a row next to the six Lumber and six Stone pieces, and the cottage at 92 points wide on grass (`#A9D47E`). Render it with headless Chrome to a PNG in `/private/tmp/claude-501/s/043578918566/scratchpad/art-2a/`, read the PNG, and fix any piece that is hard to tell apart. At most three render rounds.

- [ ] **Step 6: Commit** `Art/roofing.svg`, `Art/town.svg`, `tools/art/export.mjs`, `docs/design/roofing-check.html` and the nine new image set folders with message "Art: Roofing pieces, Clay pit, cottage and coin". Report the path of the final check render.

---

## Group C: app

### Task 9: Art names and bundled art

**Files:**
- Modify: `App/Model/ArtNames.swift`, `AppTests/ArtNamesTests.swift`, `AppTests/BundledArtTests.swift`

- [ ] **Step 1: Write the failing tests.** Add to `ArtNamesTests`:

```swift
    func testBuildingAndCoinNames() {
        XCTAssertEqual(ArtNames.building(.cottage), "building-cottage")
        XCTAssertEqual(ArtNames.coin, "coin")
        XCTAssertEqual(ArtNames.item(Item(chain: .roofing, tier: 6)), "piece-roofing-6")
        XCTAssertEqual(ArtNames.generator(Generator(chain: .roofing)), "generator-roofing")
    }
```

Add to `BundledArtTests`:

```swift
    func testRoofingPiecesAreBundled() {
        assertPieces(of: .roofing)
    }

    func testBuildingsAndCoinAreBundled() {
        for kind in BuildingKind.allCases {
            XCTAssertNotNil(UIImage(named: ArtNames.building(kind)), "Missing image: \(ArtNames.building(kind))")
        }
        XCTAssertNotNil(UIImage(named: ArtNames.coin), "Missing image: \(ArtNames.coin)")
    }
```

- [ ] **Step 2: Run the app tests.** Expected: compile failure, `type 'ArtNames' has no member 'building'`. (If group B has not landed yet, `testRoofingPiecesAreBundled`, `testBuildingsAndCoinAreBundled` and the Clay pit in `testGeneratorsAreBundled` fail after step 3 until it does; that is expected, carry on.)

- [ ] **Step 3: Implement.** In `ArtNames.swift`, add after `generator(_:)`, and update the doc comment to mention buildings and the coin:

```swift
    static func building(_ kind: BuildingKind) -> String {
        "building-\(kind.rawValue)"
    }

    static let coin = "coin"
```

- [ ] **Step 4: Run the app tests.** Expected: pass once group B's art is in.

- [ ] **Step 5: Commit** the three files with message "App: art names for the cottage, coin and Roofing".

### Task 10: Notices and the town actions in GameModel

**Files:**
- Modify: `App/Model/Notice.swift`, `App/Views/NoticeBanner.swift`, `App/Model/GameModel.swift`
- Create: `App/Model/TownMode.swift`, `AppTests/GameModelTownTests.swift`

- [ ] **Step 1: Write the failing tests.** `AppTests/GameModelTownTests.swift`:

```swift
import MergevaleCore
import XCTest
@testable import Mergevale

/// The town through the model: taps, notices, saving and the clock.
@MainActor
final class GameModelTownTests: XCTestCase {
    private var folder: URL!
    private final class Clock {
        var now = Date(timeIntervalSince1970: 3_000_000)
    }
    private let clock = Clock()
    private let wall = Item(chain: .lumber, tier: 6)
    private let foundation = Item(chain: .stone, tier: 6)
    private let roof = Item(chain: .roofing, tier: 6)

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: folder)
    }

    private var saveURL: URL { folder.appendingPathComponent("save.json") }

    private func makeModel(_ state: GameState) throws -> GameModel {
        try JSONEncoder().encode(state).write(to: saveURL)
        let clock = self.clock
        return GameModel(saveURL: saveURL, clock: { clock.now })
    }

    private func saved() throws -> GameState {
        try JSONDecoder().decode(GameState.self, from: Data(contentsOf: saveURL))
    }

    private func newGame(storage: [Item] = []) -> GameState {
        var g = GameState.newGame()
        g.storage = storage
        return g
    }

    // MARK: Send to town

    func testSendToTownAppearsOnlyForAPickedTopTierPiece() throws {
        var g = newGame()
        g.board[Coord(1, 1)] = .item(wall)
        let model = try makeModel(g)
        XCTAssertFalse(model.canSendSelected)
        model.tapCell(Coord(2, 4))
        XCTAssertFalse(model.canSendSelected, "a Twig")
        model.tapCell(Coord(2, 4))
        model.tapCell(Coord(1, 1))
        XCTAssertTrue(model.canSendSelected)
    }

    func testSendingToTownFillsStorageSavesAndSaysSo() throws {
        var g = newGame()
        g.board[Coord(1, 1)] = .item(wall)
        let model = try makeModel(g)
        model.tapCell(Coord(1, 1))
        model.sendSelectedToTown()
        XCTAssertNil(model.selected)
        XCTAssertEqual(model.state.storage, [wall])
        XCTAssertNil(model.state.board[Coord(1, 1)])
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(model.notice?.text, "Timber wall went to the town.")
        XCTAssertEqual(try saved().storage, [wall])
    }

    func testFullStorageSaysWhy() throws {
        var g = newGame(storage: Array(repeating: roof, count: Economy.storageSize))
        g.board[Coord(1, 1)] = .item(wall)
        let model = try makeModel(g)
        model.tapCell(Coord(1, 1))
        model.sendSelectedToTown()
        XCTAssertEqual(model.notice?.kind, .notAllowed)
        XCTAssertEqual(model.notice?.text, "Storage is full. Put a part in the blueprint first.")
        XCTAssertEqual(model.state.board[Coord(1, 1)], .item(wall))
    }

    func testAWaitingClayPitArrivesWhenAMergeFreesACell() throws {
        var board = Board()
        for c in Board.allCoords {
            board[c] = .item(Item(chain: .stone, tier: 1))
        }
        let model = try makeModel(GameState(board: board, pendingGenerators: [.roofing]))
        model.drop(from: Coord(0, 0), to: Coord(1, 0))
        XCTAssertEqual(model.state.board[Coord(0, 0)], .generator(Generator(chain: .roofing)))
        XCTAssertEqual(model.notice?.text, "The Clay pit has arrived.")
    }

    // MARK: The whole loop

    func testBuildCollectBuyAndLayRoad() throws {
        let model = try makeModel(newGame(storage: [wall, wall, foundation, roof]))

        model.startPlacing(.cottage)
        XCTAssertEqual(model.townMode, .placing(.cottage))
        model.tapTownTile(Coord(1, 8))
        XCTAssertEqual(model.townMode, .idle)
        XCTAssertNotNil(model.state.town.blueprint)

        for _ in 0..<4 {
            model.tapStorage(0)
            model.tapTownTile(Coord(1, 8))
        }
        XCTAssertEqual(model.notice?.text, "Cottage finished!")
        let id = try XCTUnwrap(model.state.town.buildings.first?.id)
        XCTAssertEqual(model.coinsWaiting(in: id), 20)

        model.tapTownTile(Coord(2, 9))
        XCTAssertEqual(model.state.coins, 20)
        XCTAssertEqual(model.collectFlash?.amount, 20)

        model.buyRoad()
        XCTAssertEqual(model.state.coins, 15)
        XCTAssertEqual(model.state.town.roadStock, 1)

        model.toggleRoadMode()
        model.tapTownTile(Coord(0, 0))
        XCTAssertTrue(model.state.town.roads.contains(Coord(0, 0)))
        model.tapTownTile(Coord(0, 0))
        XCTAssertFalse(model.state.town.roads.contains(Coord(0, 0)), "a second tap lifts it")
        model.toggleRoadMode()
        XCTAssertEqual(model.townMode, .idle)

        clock.now = clock.now.addingTimeInterval(3600)
        XCTAssertEqual(model.coinsWaiting(in: id), 10)
        XCTAssertEqual(try saved().coins, 15)
    }

    func testRoadModeWithNoStockSaysWhereToGetMore() throws {
        let model = try makeModel(newGame())
        model.toggleRoadMode()
        model.tapTownTile(Coord(0, 0))
        XCTAssertEqual(model.notice?.text, "No road left. Buy more in the Shop.")
    }

    func testAPartTappedAwayFromTheBlueprintSaysWhereToTap() throws {
        let model = try makeModel(newGame(storage: [roof]))
        model.startPlacing(.cottage)
        model.tapTownTile(Coord(0, 0))
        model.tapStorage(0)
        XCTAssertEqual(model.townMode, .part(index: 0))
        model.tapTownTile(Coord(6, 6))
        XCTAssertEqual(model.notice?.text, "Tap the blueprint to put the part in.")
        XCTAssertEqual(model.state.storage, [roof])
    }

    func testAPartTheBlueprintDoesNotNeed() throws {
        let model = try makeModel(newGame(storage: [roof, roof]))
        model.startPlacing(.cottage)
        model.tapTownTile(Coord(0, 0))
        model.tapStorage(0)
        model.tapTownTile(Coord(0, 0))
        model.tapStorage(0)
        model.tapTownTile(Coord(0, 0))
        XCTAssertEqual(model.notice?.text, "The cottage has all its Roofs.")
    }

    func testMovingABuildingByTwoTaps() throws {
        let model = try makeModel(newGame())
        model.startPlacing(.cottage)
        model.tapTownTile(Coord(0, 0))
        model.tapTownTile(Coord(1, 1))
        let id = try XCTUnwrap(model.state.town.blueprint?.id)
        XCTAssertEqual(model.townMode, .building(id: id))
        model.tapTownTile(Coord(5, 0))
        XCTAssertEqual(model.state.town.building(id: id)?.origin, Coord(5, 0))
        XCTAssertEqual(model.townMode, .idle)
    }

    func testABlueprintThatDoesNotFitSaysSo() throws {
        let model = try makeModel(newGame())
        model.startPlacing(.cottage)
        model.tapTownTile(Coord(7, 0))
        XCTAssertEqual(model.notice?.text, "The cottage does not fit there.")
        XCTAssertEqual(model.townMode, .placing(.cottage))
    }

    func testRemovingThePickedEmptyBlueprint() throws {
        let model = try makeModel(newGame())
        model.startPlacing(.cottage)
        model.tapTownTile(Coord(0, 0))
        model.tapTownTile(Coord(0, 0))
        model.removePickedBlueprint()
        XCTAssertTrue(model.state.town.buildings.isEmpty)
        XCTAssertEqual(model.townMode, .idle)
    }

    func testNewGameClearsTheTownAndCoins() throws {
        var g = newGame(storage: [roof])
        g.coins = 40
        let model = try makeModel(g)
        model.toggleRoadMode()
        model.newGame()
        XCTAssertEqual(model.state.coins, 0)
        XCTAssertTrue(model.state.storage.isEmpty)
        XCTAssertEqual(model.state.town, Town())
        XCTAssertEqual(model.townMode, .idle)
    }
}
```

- [ ] **Step 2: Run the app tests.** Expected: compile failure, `extra argument 'clock' in call`.

- [ ] **Step 3: Implement notices.** In `Notice.swift`, add two kinds and update `isGoodNews`:

```swift
        /// Something happened in the town or between board and town (a piece sent, a cottage finished, a generator arrived).
        case townNews
        /// A town or send action was refused, with the reason.
        case notAllowed
```

```swift
            case .readyForTown, .newPiece, .townNews: return true
            case .boardFull, .saveFailed, .notAllowed: return false
```

In `NoticeBanner.symbol(for:)` add:

```swift
        case .townNews: return "house.fill"
        case .notAllowed: return "hand.raised.fill"
```

- [ ] **Step 4: Implement the town mode.** `App/Model/TownMode.swift`:

```swift
import MergevaleCore

/// What the next tap on the town grid does.
enum TownMode: Equatable {
    case idle
    /// Choosing where a new blueprint goes.
    case placing(BuildingKind)
    /// A stored part is picked; tapping the blueprint puts it in.
    case part(index: Int)
    /// A building or blueprint is picked; tapping a tile moves it there.
    case building(id: Int)
    /// Laying and lifting road.
    case road
}

/// The coins just collected, for the number that rises from the bubble. `id` counts up so the same amount twice still
/// shows twice.
struct CollectFlash: Equatable {
    let id: Int
    let buildingID: Int
    let amount: Int
}
```

- [ ] **Step 5: Implement the model.** In `GameModel.swift`:

Add stored properties after `notice`:

```swift
    /// What the next tap on the town grid does.
    private(set) var townMode: TownMode = .idle
    /// The coins just collected, for the rising number over the cottage.
    private(set) var collectFlash: CollectFlash? = nil
    @ObservationIgnored private var flashCount = 0
    /// Where "now" comes from. The phone clock in the app; a fixed clock in tests. Phase 4 moves it to server time.
    @ObservationIgnored private let clock: () -> Date
```

Change `init`:

```swift
    init(saveURL: URL = GameModel.defaultSaveURL(), clock: @escaping () -> Date = { Date() }) {
        self.saveURL = saveURL
        self.clock = clock
        rng = SeededRNG(seed: UInt64.random(in: 0...UInt64.max))
        state = GameModel.loadOrStartNew(from: saveURL)
    }
```

In `newGame()`, after `notice = nil`, add `townMode = .idle` and `collectFlash = nil`.

In `report(_:)`, replace the `.merged` case with one that also lands waiting generators, since a merge frees a cell:

```swift
        case .merged(_, let item, let isNew):
            if item.isTopTier {
                show(.readyForTown, "\(item.name) is ready for the town.")
            } else if isNew {
                show(.newPiece, "New piece: \(item.name)!")
            }
            landWaitingGenerators()
```

Add a new section at the end of the class, before `show`:

```swift
    // MARK: Board to town

    /// The picked cell holds a top tier item, so the board shows "Send to town" above it.
    var canSendSelected: Bool {
        guard let c = selected, case .item(let item)? = state.board[c] else { return false }
        return item.isTopTier
    }

    /// Sends the picked top tier item into storage.
    func sendSelectedToTown() {
        guard let c = selected else { return }
        selected = nil
        switch state.sendToTown(from: c) {
        case .sent(let item):
            show(.townNews, "\(item.name) went to the town.")
            landWaitingGenerators()
            save()
        case .storageFull:
            show(.notAllowed, "Storage is full. Put a part in the blueprint first.")
        case .notTopTier:
            break
        }
    }

    /// Picks `c` and sends it, for the VoiceOver action on a top tier cell.
    func sendToTown(from c: Coord) {
        selected = c
        sendSelectedToTown()
    }

    private func landWaitingGenerators() {
        for landing in state.landPendingGenerators() {
            show(.townNews, "The \(Catalog.generator(landing.chain).name) has arrived.")
        }
    }

    // MARK: Town

    /// Coins waiting in building `id` right now.
    func coinsWaiting(in id: Int) -> Int {
        state.coinsWaiting(in: id, now: clock())
    }

    /// True when building `id` touches a road, so it is earning.
    func isEarning(_ id: Int) -> Bool {
        guard let b = state.town.building(id: id) else { return false }
        return b.isFinished && state.town.touchesRoad(b)
    }

    func startPlacing(_ kind: BuildingKind) {
        guard state.town.blueprint == nil else { return }
        townMode = .placing(kind)
    }

    func toggleRoadMode() {
        townMode = townMode == .road ? .idle : .road
    }

    func cancelTownMode() {
        townMode = .idle
    }

    /// Picks the stored part at `index`, or drops the pick when it is already picked.
    func tapStorage(_ index: Int) {
        guard state.storage.indices.contains(index) else { return }
        townMode = townMode == .part(index: index) ? .idle : .part(index: index)
    }

    /// A tap on town tile `c`, read according to the mode.
    func tapTownTile(_ c: Coord) {
        let now = clock()
        switch townMode {
        case .road:
            if state.town.roads.contains(c) {
                if state.liftRoad(at: c, now: now) == .lifted { save() }
            } else {
                switch state.layRoad(at: c, now: now) {
                case .laid: save()
                case .noStock: show(.notAllowed, "No road left. Buy more in the Shop.")
                case .lifted, .offGrid, .occupied, .notARoad: break
                }
            }
        case .placing(let kind):
            switch state.placeBlueprint(kind, at: c) {
            case .placed:
                townMode = .idle
                save()
            case .doesNotFit:
                show(.notAllowed, "The \(Catalog.building(kind).name.lowercased()) does not fit there.")
            case .blueprintExists:
                townMode = .idle
            }
        case .part(let index):
            townMode = .idle
            guard let target = state.town.building(at: c), !target.isFinished else {
                show(.notAllowed, "Tap the blueprint to put the part in.")
                return
            }
            putPart(index)
        case .building(let id):
            townMode = .idle
            guard state.town.building(at: c)?.id != id else { return }
            moveBuilding(id, to: c)
        case .idle:
            guard let b = state.town.building(at: c) else { return }
            if b.isFinished, collect(b.id) { return }
            townMode = .building(id: b.id)
        }
    }

    /// Long press or VoiceOver: picks building `id` for moving, even when it has coins waiting.
    func pickBuilding(_ id: Int) {
        guard state.town.building(id: id) != nil else { return }
        townMode = .building(id: id)
    }

    /// The end of a drag of building `id` to a new top left tile.
    func dragBuilding(_ id: Int, to origin: Coord) {
        townMode = .idle
        moveBuilding(id, to: origin)
    }

    /// The end of a drag of the stored part at `index` onto tile `c`.
    func dropPart(_ index: Int, on c: Coord) {
        townMode = .idle
        guard let target = state.town.building(at: c), !target.isFinished else {
            show(.notAllowed, "Tap the blueprint to put the part in.")
            return
        }
        putPart(index)
    }

    func removePickedBlueprint() {
        guard case .building(let id) = townMode else { return }
        townMode = .idle
        switch state.removeBlueprint(id) {
        case .removed: save()
        case .hasParts: show(.notAllowed, "A blueprint with parts in it can move but not go away.")
        case .noSuchBlueprint: break
        }
    }

    func buyRoad() {
        switch state.buyRoad() {
        case .bought: save()
        case .notEnoughCoins: show(.notAllowed, "A road tile costs \(Economy.roadPrice) coins.")
        }
    }

    /// Collects building `id`. False when nothing was waiting.
    @discardableResult
    func collect(_ id: Int) -> Bool {
        guard case .collected(let amount) = state.collect(from: id, now: clock()) else { return false }
        flashCount += 1
        collectFlash = CollectFlash(id: flashCount, buildingID: id, amount: amount)
        save()
        return true
    }

    private func putPart(_ index: Int) {
        switch state.addPart(fromStorage: index, now: clock()) {
        case .finished(let id):
            let name = state.town.building(id: id)?.spec.name ?? "Building"
            show(.townNews, "\(name) finished!")
            save()
        case .added:
            save()
        case .notNeeded(let item):
            let name = state.town.blueprint?.spec.name.lowercased() ?? "blueprint"
            show(.notAllowed, "The \(name) has all its \(item.name)s.")
        case .noBlueprint:
            show(.notAllowed, "Place a blueprint first. Tap Build.")
        case .noSuchPart:
            break
        }
    }

    private func moveBuilding(_ id: Int, to origin: Coord) {
        switch state.moveBuilding(id, to: origin, now: clock()) {
        case .moved: save()
        case .doesNotFit: show(.notAllowed, "It does not fit there.")
        case .noSuchBuilding: break
        }
    }
```

- [ ] **Step 6: Run the app tests.** Expected: all pass (except the bundled art tests if group B has not landed). Report the count.

- [ ] **Step 7: Commit** `Notice.swift`, `NoticeBanner.swift`, `GameModel.swift`, `TownMode.swift`, `GameModelTownTests.swift` with message "App: town actions, send to town and notices in the model".

### Task 11: Two screens, the board changes and shared pieces

**Files:**
- Create: `App/Views/RootView.swift`, `App/Views/SceneBackground.swift`, `App/Views/CoinCount.swift`
- Modify: `App/MergevaleApp.swift`, `App/Views/ContentView.swift`, `App/Views/BoardView.swift`

These are views: no unit tests. The checks are the build, the full test run, and the screenshots in step 6.

- [ ] **Step 1: Shared pieces.** `SceneBackground.swift` (moved out of `ContentView`):

```swift
import SwiftUI

/// The lumberyard picture behind a whole screen. It sits in the background, so its size never changes the layout,
/// and the paper color shows if the picture is missing.
struct SceneBackground: View {
    var body: some View {
        Palette.paper
            .overlay {
                Image(decorative: ArtNames.scene)
                    .resizable()
                    .scaledToFill()
            }
            .clipped()
            .ignoresSafeArea()
    }
}
```

`CoinCount.swift`:

```swift
import SwiftUI

/// The coin total in a header: the coin picture and the number, on a small light pill so it reads over the sky.
struct CoinCount: View {
    let coins: Int

    var body: some View {
        HStack(spacing: 5) {
            Image(decorative: ArtNames.coin)
                .resizable()
                .scaledToFit()
                .frame(width: 24, height: 24)
            Text("\(coins)")
                .font(Typeface.scaled(Typeface.bold, size: 17, relativeTo: .headline))
                .foregroundStyle(Palette.ink)
                .monospacedDigit()
                .lineLimit(1)
        }
        .padding(.vertical, 4)
        .padding(.leading, 5)
        .padding(.trailing, 10)
        .background(Capsule().fill(Palette.panelTint(reduceTransparency: true)))
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(coins) coins")
    }
}
```

`RootView.swift`:

```swift
import SwiftUI

/// The two screens, switched by the bar at the bottom (spec section 6).
struct RootView: View {
    let model: GameModel

    var body: some View {
        TabView {
            ContentView(model: model)
                .tabItem { Label("Board", systemImage: "square.grid.3x3.fill") }
            TownView(model: model)
                .tabItem { Label("Town", systemImage: "house.fill") }
        }
        .tint(Palette.newGame)
    }
}
```

In `MergevaleApp.swift`, replace `ContentView(model: model)` with `RootView(model: model)`.

- [ ] **Step 2: Board header, hints and new game.** In `ContentView.swift`:
  - Put `CoinCount(coins: model.state.coins)` in the header `HStack` between the `Spacer` and the "New game" button.
  - Replace the hint `ZStack` with three hints in the same spot:

```swift
            ZStack(alignment: .topLeading) {
                hintText(Self.restHint, showing: model.selected == nil)
                hintText(Self.pickedHint, showing: model.selected != nil && !model.canSendSelected)
                hintText(Self.sendHint, showing: model.canSendSelected)
            }
```

  - Replace the hint strings:

```swift
    private static let restHint = "Tap the Tool shed, Clay pit or Quarry cart for pieces. Drag two matching pieces together to merge them."
    private static let pickedHint = "Tap another cell to move, merge or swap."
    private static let sendHint = "Tap Send to town, or another cell to move it."
```

  - Change the dialog to the spec's words:

```swift
        .confirmationDialog("Start over?", isPresented: $confirmingNewGame, titleVisibility: .visible) {
            Button("Start over", role: .destructive) {
                model.newGame()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This clears the board, the town, storage and coins.")
        }
```

  - Replace `.background { scene }` with `.background { SceneBackground() }` and delete the private `scene` property.

- [ ] **Step 3: Send to town on the board.** In `BoardView.grid(side:)`, add after the `ForEach` inside the `ZStack`:

```swift
            if model.canSendSelected, let c = model.selected {
                sendButton
                    // Above the piece; below it when the piece is on the top row, so it never covers the banner.
                    .position(x: center(c.x, side), y: center(c.y, side) + (c.y == 0 ? 1 : -1) * (side / 2 + 24))
                    .zIndex(2)
            }
```

Add to `BoardView`:

```swift
    private var sendButton: some View {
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
        .buttonStyle(.plain)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }
```

In `BoardView.cell(_:side:)`, after the "Pick up to move" action, add the VoiceOver send action for top tier items:

```swift
            .accessibilityActions {
                if case .item(let item)? = model.state.board[c], item.isTopTier {
                    Button("Send to town") { model.sendToTown(from: c) }
                }
            }
```

- [ ] **Step 4: Build.** Run the app tests command. Expected: build fails only because `TownView` does not exist yet. Task 12 adds it; build and commit tasks 11 and 12 together.

### Task 12: The Town screen

**Files:**
- Create: `App/Views/TownView.swift`, `App/Views/TownGridView.swift`, `App/Views/TownToolRow.swift`, `App/Views/StorageRow.swift`, `App/Views/ShopSheet.swift`

- [ ] **Step 1: The screen.** `TownView.swift`:

```swift
import MergevaleCore
import SwiftUI

/// The town screen (spec section 6): header with coins and Shop, the grid, the tool row and storage. Notices float
/// over the top of the grid for their 3 seconds, so they never take the grid's room.
struct TownView: View {
    let model: GameModel
    @State private var showingShop = false
    /// The grid's frame in the "town" space, so a part dragged from storage knows which tile it was dropped on.
    @State private var gridFrame: CGRect = .zero
    @State private var tileSide: CGFloat = 44

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            TownGridView(model: model, tileSide: $tileSide)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("town")) } action: { gridFrame = $0 }
                .overlay(alignment: .top) {
                    NoticeBanner(notice: model.notice) { id in model.dismissNotice(id: id) }
                        .frame(height: NoticeBanner.height)
                }
            TownToolRow(model: model)
            StorageRow(model: model) { index, point in
                dropPart(index, at: point)
            }
        }
        .padding()
        .coordinateSpace(name: "town")
        .background { SceneBackground() }
        .sheet(isPresented: $showingShop) {
            ShopSheet(model: model)
                .presentationDetents([.medium])
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Text("Town")
                .font(Typeface.scaled(Typeface.extraBold, size: 31, relativeTo: .title))
                .foregroundStyle(Palette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            Spacer(minLength: 0)
            CoinCount(coins: model.state.coins)
            Button {
                showingShop = true
            } label: {
                Text("Shop")
                    .font(Typeface.scaled(Typeface.bold, size: 16, relativeTo: .callout))
                    .foregroundStyle(Palette.newGame)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        }
    }

    /// A part dragged out of storage and let go at `point` (in the "town" space).
    /// The grid is centered in its frame, so the tiles start inset by half the spare room.
    private func dropPart(_ index: Int, at point: CGPoint) {
        guard tileSide > 0 else { return }
        let left = gridFrame.minX + (gridFrame.width - tileSide * CGFloat(Town.width)) / 2
        let top = gridFrame.minY + (gridFrame.height - tileSide * CGFloat(Town.height)) / 2
        guard point.x >= left, point.y >= top else { return }
        let c = Coord(Int((point.x - left) / tileSide), Int((point.y - top) / tileSide))
        guard Town.contains(c) else { return }
        model.dropPart(index, on: c)
    }
}
```

- [ ] **Step 2: The grid.** `TownGridView.swift`. Ground and roads are drawn in a `Canvas`; buildings sit on top; an invisible layer of tiles carries VoiceOver:

```swift
import MergevaleCore
import SwiftUI

/// The 8 by 10 town grid. Tile side = the smaller of width / 8 and height / 10, rounded down (spec section 4.4).
struct TownGridView: View {
    let model: GameModel
    @Binding var tileSide: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @GestureState private var buildingDrag: (id: Int, offset: CGSize)? = nil

    var body: some View {
        GeometryReader { geo in
            let side = floor(min(geo.size.width / CGFloat(Town.width), geo.size.height / CGFloat(Town.height)))
            let width = side * CGFloat(Town.width)
            let height = side * CGFloat(Town.height)
            TimelineView(.periodic(from: .now, by: 30)) { _ in
                ZStack(alignment: .topLeading) {
                    ground(side: side)
                        .frame(width: width, height: height)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .contentShape(Rectangle())
                        .onTapGesture(coordinateSpace: .local) { point in
                            model.tapTownTile(Coord(Int(point.x / side), Int(point.y / side)))
                        }
                    ForEach(model.state.town.buildings) { b in
                        building(b, side: side)
                    }
                    accessibilityTiles(side: side)
                }
                .frame(width: width, height: height, alignment: .topLeading)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .onAppear { tileSide = side }
            .onChange(of: side) { _, new in tileSide = new }
        }
    }

    // MARK: Ground and roads

    private func ground(side: CGFloat) -> some View {
        let roads = model.state.town.roads
        let roadMode = model.townMode == .road
        return Canvas { context, _ in
            for c in Town.allCoords {
                let rect = CGRect(x: CGFloat(c.x) * side, y: CGFloat(c.y) * side, width: side, height: side)
                let grass = (c.x + c.y).isMultiple(of: 2) ? Color(hex: 0xA2CE77) : Color(hex: 0xA9D47E)
                context.fill(Path(rect), with: .color(grass))
                if roadMode, !roads.contains(c) {
                    context.stroke(Path(rect.insetBy(dx: 0.5, dy: 0.5)), with: .color(.white.opacity(0.35)), lineWidth: 1)
                }
            }
            // A road is a sandy band in the middle of its tile that reaches out to each road neighbor, so roads join up.
            let band = side * 0.62
            let inset = (side - band) / 2
            for c in roads {
                let x = CGFloat(c.x) * side, y = CGFloat(c.y) * side
                var shape = Path(roundedRect: CGRect(x: x + inset, y: y + inset, width: band, height: band), cornerRadius: band * 0.3)
                if roads.contains(Coord(c.x - 1, c.y)) || c.x == 0 { shape.addRect(CGRect(x: x, y: y + inset, width: side / 2, height: band)) }
                if roads.contains(Coord(c.x + 1, c.y)) || c.x == Town.width - 1 { shape.addRect(CGRect(x: x + side / 2, y: y + inset, width: side / 2, height: band)) }
                if roads.contains(Coord(c.x, c.y - 1)) || c.y == 0 { shape.addRect(CGRect(x: x + inset, y: y, width: band, height: side / 2)) }
                if roads.contains(Coord(c.x, c.y + 1)) || c.y == Town.height - 1 { shape.addRect(CGRect(x: x + inset, y: y + side / 2, width: band, height: side / 2)) }
                context.fill(shape, with: .color(Color(hex: 0xD9C29A)))
                context.fill(Path(ellipseIn: CGRect(x: x + side * 0.3, y: y + side * 0.36, width: 3, height: 3)), with: .color(Color(hex: 0xC4AA7C)))
                context.fill(Path(ellipseIn: CGRect(x: x + side * 0.62, y: y + side * 0.6, width: 3.5, height: 3.5)), with: .color(Color(hex: 0xC4AA7C)))
            }
        }
    }

    // MARK: Buildings

    private func building(_ b: Building, side: CGFloat) -> some View {
        let w = side * CGFloat(b.spec.width)
        let h = side * CGFloat(b.spec.height)
        let picked = model.townMode == .building(id: b.id)
        let dragging = buildingDrag?.id == b.id
        let waiting = b.isFinished ? model.coinsWaiting(in: b.id) : 0
        return ZStack(alignment: .bottom) {
            if b.isFinished {
                // The cottage picture is 128 by 144: as wide as its footprint, its roof rising above it.
                Image(decorative: ArtNames.building(b.kind))
                    .resizable()
                    .scaledToFit()
                    .frame(width: w, height: w * 144 / 128)
            } else {
                BlueprintView(building: b, side: side)
                    .frame(width: w, height: h)
            }
            if picked {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(Palette.selection, lineWidth: 3)
                    .frame(width: w, height: h)
            }
        }
        .frame(width: w, height: h, alignment: .bottom)
        .overlay(alignment: .top) {
            if waiting > 0 {
                bubble(waiting)
                    .offset(y: -side * 0.55)
                    .onTapGesture { model.collect(b.id) }
            }
            if let flash = model.collectFlash, flash.buildingID == b.id {
                RisingCoins(flash: flash, reduceMotion: reduceMotion)
                    .id(flash.id)
                    .offset(y: -side * 0.6)
            }
        }
        .offset(dragging ? (buildingDrag?.offset ?? .zero) : .zero)
        .position(x: CGFloat(b.origin.x) * side + w / 2, y: CGFloat(b.origin.y) * side + h / 2)
        .zIndex(dragging ? 2 : 1)
        .onTapGesture { model.tapTownTile(b.origin) }
        .onLongPressGesture(minimumDuration: 0.4) { model.pickBuilding(b.id) }
        .gesture(
            DragGesture(minimumDistance: 8)
                .updating($buildingDrag) { value, state, _ in state = (b.id, value.translation) }
                .onEnded { value in
                    let dx = Int((value.translation.width / side).rounded())
                    let dy = Int((value.translation.height / side).rounded())
                    model.dragBuilding(b.id, to: Coord(b.origin.x + dx, b.origin.y + dy))
                }
        )
        .accessibilityHidden(true)
    }

    private func bubble(_ coins: Int) -> some View {
        HStack(spacing: 3) {
            Image(decorative: ArtNames.coin).resizable().scaledToFit().frame(width: 18, height: 18)
            Text("\(coins)")
                .font(Typeface.fixed(Typeface.bold, size: 14))
                .foregroundStyle(Palette.ink)
                .monospacedDigit()
        }
        .padding(.vertical, 3)
        .padding(.leading, 3)
        .padding(.trailing, 8)
        .background(Capsule().fill(.white).shadow(color: .black.opacity(0.22), radius: 3, y: 2))
        .frame(minWidth: 44, minHeight: 44)
        .contentShape(Rectangle())
    }

    // MARK: VoiceOver

    /// One invisible element per tile, row by row, doing what a tap does. A building speaks from its top left tile and
    /// its other tiles stay quiet.
    private func accessibilityTiles(side: CGFloat) -> some View {
        ForEach(Town.allCoords, id: \.self) { c in
            let b = model.state.town.building(at: c)
            if b == nil || b?.origin == c {
                Color.clear
                    .frame(width: side, height: side)
                    .contentShape(Rectangle())
                    .allowsHitTesting(false)
                    .accessibilityElement()
                    .accessibilityLabel(tileLabel(c, building: b))
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction { model.tapTownTile(c) }
                    .accessibilityActions {
                        if let b {
                            Button("Pick up to move") { model.pickBuilding(b.id) }
                        }
                    }
                    .position(x: (CGFloat(c.x) + 0.5) * side, y: (CGFloat(c.y) + 0.5) * side)
            }
        }
    }

    private func tileLabel(_ c: Coord, building b: Building?) -> String {
        let place = "column \(c.x + 1), row \(c.y + 1)"
        guard let b else {
            return model.state.town.roads.contains(c) ? "Road, \(place)" : "Grass, \(place)"
        }
        if !b.isFinished {
            return "\(b.spec.name) blueprint, \(b.parts.count) of \(b.spec.partCount) parts, \(place)"
        }
        let coins = model.coinsWaiting(in: b.id)
        let road = model.isEarning(b.id) ? "" : ", not touching a road"
        return "\(b.spec.name), \(coins) coins to collect\(road), \(place)"
    }
}

/// A blueprint: a dashed outline with a slot for each part, filled slots showing the part and empty ones faded.
private struct BlueprintView: View {
    let building: Building
    let side: CGFloat

    var body: some View {
        let slots = building.spec.parts.flatMap { need in Array(repeating: need.item, count: need.count) }
        var placed = building.parts
        let filled: [Bool] = slots.map { item in
            if let i = placed.firstIndex(of: item) {
                placed.remove(at: i)
                return true
            }
            return false
        }
        return ZStack {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(.white.opacity(0.25))
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(.white, style: StrokeStyle(lineWidth: 2.5, dash: [7, 5]))
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 4), GridItem(.flexible(), spacing: 4)], spacing: 4) {
                ForEach(Array(slots.enumerated()), id: \.offset) { i, item in
                    Image(decorative: ArtNames.item(item))
                        .resizable()
                        .scaledToFit()
                        .padding(3)
                        .frame(width: side * 0.8, height: side * 0.8)
                        .background(RoundedRectangle(cornerRadius: 8).fill(.white.opacity(0.62)))
                        .opacity(filled[i] ? 1 : 0.4)
                        .saturation(filled[i] ? 1 : 0)
                }
            }
            .padding(6)
        }
    }
}

/// "+20" rising from the bubble and fading. Under Reduce Motion it fades in place.
private struct RisingCoins: View {
    let flash: CollectFlash
    let reduceMotion: Bool
    @State private var gone = false

    var body: some View {
        Text("+\(flash.amount)")
            .font(Typeface.fixed(Typeface.extraBold, size: 20))
            .foregroundStyle(Palette.ink)
            .shadow(color: .white, radius: 2)
            .offset(y: gone && !reduceMotion ? -30 : 0)
            .opacity(gone ? 0 : 1)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .onAppear {
                gone = false
                withAnimation(.easeOut(duration: 1.2)) { gone = true }
            }
    }
}
```

- [ ] **Step 3: The tool row.** `TownToolRow.swift`. It says what the next tap does and holds the mode's buttons:

```swift
import MergevaleCore
import SwiftUI

/// Under the grid: what the next tap does, and the buttons for the mode (Build and Road when idle; Cancel, Remove or
/// Done otherwise).
struct TownToolRow: View {
    let model: GameModel

    var body: some View {
        HStack(spacing: 10) {
            Text(instruction)
                .font(Typeface.scaled(Typeface.text, size: 14, relativeTo: .footnote))
                .foregroundStyle(Palette.hint)
                .lineLimit(2)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, alignment: .leading)
            buttons
        }
        .padding(.horizontal, 12)
        .frame(minHeight: 52)
        .background { FrostedPanel(cornerRadius: 14, shadowRadius: 6, shadowY: 3) }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    private var instruction: String {
        switch model.townMode {
        case .idle:
            return model.state.town.blueprint == nil
                ? "Build a cottage, then fill it with parts from storage."
                : "Tap a part in storage, then the blueprint."
        case .placing(let kind):
            return "Tap where the \(Catalog.building(kind).name.lowercased()) goes."
        case .part(let index):
            let name = model.state.storage.indices.contains(index) ? model.state.storage[index].name : "part"
            return "Tap the blueprint to put the \(name) in."
        case .building:
            return "Tap where it should go."
        case .road:
            return "Tap grass to lay road, a road to lift it. Road left: \(model.state.town.roadStock)."
        }
    }

    @ViewBuilder private var buttons: some View {
        switch model.townMode {
        case .idle:
            toolButton("Build", enabled: model.state.town.blueprint == nil) { model.startPlacing(.cottage) }
            toolButton("Road \(model.state.town.roadStock)") { model.toggleRoadMode() }
        case .road:
            toolButton("Done") { model.toggleRoadMode() }
        case .building(let id):
            if let b = model.state.town.building(id: id), !b.isFinished, b.parts.isEmpty {
                toolButton("Remove") { model.removePickedBlueprint() }
            }
            toolButton("Cancel") { model.cancelTownMode() }
        case .placing, .part:
            toolButton("Cancel") { model.cancelTownMode() }
        }
    }

    private func toolButton(_ title: String, enabled: Bool = true, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(Typeface.scaled(Typeface.bold, size: 15, relativeTo: .subheadline))
                .foregroundStyle(enabled ? Palette.newGame : Palette.hint.opacity(0.5))
                .lineLimit(1)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }
}
```

- [ ] **Step 4: Storage.** `StorageRow.swift`:

```swift
import MergevaleCore
import SwiftUI

/// The parts waiting in storage, in arrival order, in 6 slots. Tap a part to pick it, or drag it onto the blueprint.
struct StorageRow: View {
    let model: GameModel
    /// A part let go at a point in the "town" space after a drag.
    let onDrop: (Int, CGPoint) -> Void
    @GestureState private var drag: (index: Int, offset: CGSize)? = nil
    private let slot: CGFloat = 44

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Storage \(model.state.storage.count) of \(Economy.storageSize)")
                .font(Typeface.scaled(Typeface.bold, size: 13, relativeTo: .caption))
                .foregroundStyle(Palette.ink)
            HStack(spacing: 6) {
                ForEach(0..<Economy.storageSize, id: \.self) { i in
                    slotView(i)
                }
            }
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { FrostedPanel(cornerRadius: 16, shadowRadius: 6, shadowY: 3) }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    @ViewBuilder private func slotView(_ i: Int) -> some View {
        let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
        if model.state.storage.indices.contains(i) {
            let item = model.state.storage[i]
            let picked = model.townMode == .part(index: i)
            Image(decorative: ArtNames.item(item))
                .resizable()
                .scaledToFit()
                .frame(width: slot - 4, height: slot - 4)
                .frame(width: slot, height: slot)
                .background(shape.fill(Palette.cellFill(reduceTransparency: true)))
                .overlay(shape.strokeBorder(picked ? Palette.selection : .clear, lineWidth: 3))
                .offset(drag?.index == i ? (drag?.offset ?? .zero) : .zero)
                .zIndex(drag?.index == i ? 1 : 0)
                .onTapGesture { model.tapStorage(i) }
                .gesture(
                    DragGesture(minimumDistance: 8, coordinateSpace: .named("town"))
                        .updating($drag) { value, state, _ in state = (i, value.translation) }
                        .onEnded { value in onDrop(i, value.location) }
                )
                .accessibilityElement()
                .accessibilityLabel("\(item.name), in storage")
                .accessibilityAddTraits(picked ? [.isButton, .isSelected] : .isButton)
                .accessibilityAction { model.tapStorage(i) }
        } else {
            shape.fill(Palette.cellFill(reduceTransparency: true).opacity(0.5))
                .frame(width: slot, height: slot)
                .accessibilityHidden(true)
        }
    }
}
```

- [ ] **Step 5: Shop.** `ShopSheet.swift`:

```swift
import MergevaleCore
import SwiftUI

/// The coin shop. In 2A it sells road tiles (spec section 4.6).
struct ShopSheet: View {
    let model: GameModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Shop")
                    .font(Typeface.scaled(Typeface.extraBold, size: 28, relativeTo: .title))
                    .foregroundStyle(Palette.ink)
                Spacer()
                CoinCount(coins: model.state.coins)
                Button("Close") { dismiss() }
                    .font(Typeface.scaled(Typeface.bold, size: 16, relativeTo: .callout))
                    .foregroundStyle(Palette.newGame)
                    .frame(minWidth: 44, minHeight: 44)
            }
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color(hex: 0xD9C29A))
                    .frame(width: 44, height: 44)
                    .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color(hex: 0xC4AA7C), lineWidth: 2))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Road tile")
                        .font(Typeface.scaled(Typeface.bold, size: 17, relativeTo: .headline))
                        .foregroundStyle(Palette.ink)
                    Text("You have \(model.state.town.roadStock) to lay. Buildings earn only when they touch a road.")
                        .font(Typeface.scaled(Typeface.text, size: 14, relativeTo: .footnote))
                        .foregroundStyle(Palette.hint)
                }
                Spacer(minLength: 8)
                Button {
                    model.buyRoad()
                } label: {
                    Text("Buy, \(Economy.roadPrice) coins")
                        .font(Typeface.scaled(Typeface.bold, size: 15, relativeTo: .subheadline))
                        .foregroundStyle(Palette.ink)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 44)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(LinearGradient(colors: [Palette.bannerTop, Palette.bannerBottom], startPoint: .top, endPoint: .bottom))
                        )
                }
                .buttonStyle(.plain)
                .disabled(model.state.coins < Economy.roadPrice)
                .opacity(model.state.coins < Economy.roadPrice ? 0.5 : 1)
            }
            Spacer()
        }
        .padding(20)
        .background(Palette.paper)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }
}
```

`Color(hex:)` in `Palette.swift` takes a `UInt32` such as `0xD9C29A`.

- [ ] **Step 6: Build, test and look.** Run the app tests command. Expected: build succeeds and every app test passes. Then install on the iPhone 17e (`xcrun simctl install 461422F8-FC96-45C1-B551-232ADC249BE9 <derived data>/Build/Products/Debug-iphonesimulator/Mergevale.app`), launch, and take screenshots with `xcrun simctl io 461422F8-FC96-45C1-B551-232ADC249BE9 screenshot <path>` into `/private/tmp/claude-501/s/043578918566/scratchpad/shots-2a/` of the Board screen and the Town screen. Read them. Fix anything clipped or overlapping.

- [ ] **Step 7: Commit** every file from tasks 11 and 12 with message "App: Board and Town screens, Send to town, storage, shop". Report the test count and the screenshot paths.

---

## Group D: join

### Task 13: Checks, README, status

- [ ] Review groups A, B and C against the spec, section by section.
- [ ] Run the core tests and the app tests. Record the counts.
- [ ] On the iPhone 17e, play the loop with a save that starts with the 4 parts in storage: place, fill, collect, buy, lay road. Check the tile side at the normal and the largest text size.
- [ ] On the iPhone 17: back up Flynn's save, install, launch, confirm his board is unchanged and the Clay pit has landed, then leave the upgraded save in place (it is the real upgrade path) and keep the backup.
- [ ] README: the layout lines for the new files and the art, and one line on the Town screen.
- [ ] Add a Status section to this plan with what was verified and what was not.
- [ ] Commit README and this plan.

## Spec coverage

| Spec section | Task |
| --- | --- |
| 1 Goal and done check | 13 |
| 2 Decisions: screens, grid, send, coins, roads, sizes, collect, scene (2B) | 3 to 12 |
| 3 Starting numbers | 2, 3, 4, 6 |
| 4.1 Roofing chain | 1, 8 |
| 4.2 Send to town | 5, 10, 11 |
| 4.3 Storage | 5, 12 |
| 4.4 Town grid and tile size | 3, 12, 13 |
| 4.5 Cottage blueprint | 6, 10, 12 |
| 4.6 Roads | 6, 10, 12 |
| 4.7 Earning and collecting | 4, 6, 10, 12 |
| 4.8 Moving | 6, 10, 12 |
| 4.9 Coins | 11, 12 |
| 4.10 New game | 10, 11 |
| 5 Saves | 7, 13 |
| 6 Screens | 11, 12 |
| 7 Code layout | all |
| 8 Tests | 1 to 13 |

## Status (2026-12-11)

Built: groups A (core), B (art) and C (app) are committed on `phase-2a-town`. Not pushed or merged.

Tests:

- Core: 84 tests, 0 failures (34 before 2A).
- App: 70 tests, 0 failures, on the iPhone 17e simulator (35 before 2A), after the additions of 2026-12-12 below.
- A throwaway UI test (kept out of the repo) played the loop on the iPhone 17e: send two Timber walls from the board edges, build, fill the cottage, collect 20 coins, buy two road tiles, lay road, drag a part onto a new blueprint, drag the cottage next to the road. It passed, with a screenshot after each step.

Changed from the plan after review and the UI test (the spec says the same now):

- Up to four cottages can touch the starting road, not two.
- Part-coin time is kept while a building stays on a road and dropped when it loses its road (under 6 minutes).
- Send to town sits in the hint panel above the board. Over the piece it ran 13 points off screen in the edge columns and covered the cell above.
- Build opens a menu: the button says "Cottage, 2 by 2" and the menu message gives the full offer, because the menu cut a long button text off.
- One VoiceOver announcement per notice, lower rows drawn in front, one joined notice when the Clay pit lands during a send or merge, and "Place a blueprint first" or "Tap where the cottage goes first" when a part is picked too early.

Checked by eye on the iPhone 17e: Board and Town screens at the default size, the largest standard size and the largest accessibility size (text stops growing at the largest standard size; the town tile stays 44 points).

The owner's iPhone 17 save: backed up first, then 2A installed and launched. The board is unchanged and the Clay pit landed at (3,8). The file upgrades to version 2 at the first change.

Not checked: real finger drags on a device, VoiceOver end to end, the iPhone 17 at the accessibility sizes.

Found, not built (for the owner):

- The Gutter piece reads more like a scoop than a gutter at board size.
- A building cannot be moved one tile right or down by taps (drag works).

Added on 2026-12-12, at the owner's pick of option 1 after the phase report:

- A finished cottage that touches no road shows a "No road" badge (a signpost and the words), and VoiceOver reads "no road, not earning" (it said "not touching a road").
- The hint panel above the board stops growing at the first accessibility text size. At the largest size the hidden "Tap another cell" hint filled its 3 lines at full size and set the panel to 184 points, which shrank board cells to about 38 points; the panel is now 93 points and the board keeps its full width (measured on iPhone 17e screenshots: cells about 43 points at the normal, xxxLarge and largest sizes, the same as the spec). Two tests measure the panel.
- The app icon (the cottage in the valley, `tools/art/icon.mjs`) and a privacy manifest (no tracking, no data collected) for the TestFlight build. `docs/RELEASING.md` has the steps and the run log.
