import Foundation
import XCTest
@testable import MergevaleCore

final class BlueprintTests: XCTestCase {
    let wall = Item(chain: .lumber, tier: 6)
    let foundation = Item(chain: .stone, tier: 6)
    let roof = Item(chain: .roofing, tier: 6)
    let start = Date(timeIntervalSince1970: 2_000_000)

    /// Builds a building of `kind` at `origin` from storage and lets its build time pass, so it is finished. The blueprint
    /// must be allowed. Returns everything the build reported: the news of the last part going in and of the catch-up
    /// that finished the building.
    @discardableResult
    func build(_ kind: BuildingKind, at origin: Coord, in g: inout GameState) -> TownNews {
        let spec = Catalog.building(kind)
        g.storage = spec.parts.flatMap { Array(repeating: $0.item, count: $0.count) }
        let id = g.town.nextBuildingID
        XCTAssertEqual(g.placeBlueprint(kind, at: origin), .placed(id: id))
        var news = TownNews()
        for _ in 0..<spec.partCount {
            if case .allPartsIn(_, let lastPart) = g.addPart(fromStorage: 0, now: start) { news = lastPart }
        }
        let finishing = g.catchUp(now: start.addingTimeInterval(86_400))
        news.finished += finishing.finished
        news.milestones.landed += finishing.milestones.landed
        news.milestones.waiting += finishing.milestones.waiting
        news.milestones.unlocked += finishing.milestones.unlocked
        return news
    }

    func testWarehouseSpecMatchesTheSpec() {
        let w = Catalog.building(.warehouse)
        XCTAssertEqual(w.name, "Warehouse")
        XCTAssertEqual(w.width, 3)
        XCTAssertEqual(w.height, 2)
        XCTAssertEqual(w.parts, [PartNeed(item: wall, count: 4), PartNeed(item: foundation, count: 2), PartNeed(item: roof, count: 1)])
        XCTAssertEqual(w.output, .nothing)
        XCTAssertFalse(w.makesSomething)
        XCTAssertEqual(Economy.warehouseStorage, 10)
    }

    func testAFinishedWarehouseRaisesStorageTo16() {
        var g = GameState.newGame()
        g.ownedBlueprints = [.warehouse]
        XCTAssertEqual(g.storageCapacity, 6)
        build(.warehouse, at: Coord(0, 0), in: &g)
        XCTAssertEqual(g.storageCapacity, 16)
        g.storage = Array(repeating: wall, count: 15)
        g.board[Coord(0, 0)] = .item(roof)
        XCTAssertEqual(g.sendToTown(from: Coord(0, 0)), .sent(roof))
        g.board[Coord(0, 0)] = .item(roof)
        XCTAssertEqual(g.sendToTown(from: Coord(0, 0)), .storageFull, "16 is the limit")
    }

    func testAWarehouseBlueprintDoesNotRaiseStorage() {
        var g = GameState.newGame()
        g.ownedBlueprints = [.warehouse]
        _ = g.placeBlueprint(.warehouse, at: Coord(0, 0))
        XCTAssertEqual(g.storageCapacity, 6)
    }

    func testAWarehouseMakesNothingOverTime() {
        var g = GameState.newGame()
        g.ownedBlueprints = [.warehouse]
        build(.warehouse, at: Coord(0, 0), in: &g)
        let id = g.town.buildings.last!.id
        XCTAssertEqual(g.amountWaiting(in: id, now: start.addingTimeInterval(99 * 3600)), 0)
        XCTAssertEqual(g.collect(from: id, now: start), .nothingToCollect)
    }

    func testTheBuildMenuOffersTheCottageTheWarehouseAndTheTownHall() {
        XCTAssertEqual(Catalog.blueprintKinds, [.cottage, .warehouse, .townhall])
        XCTAssertNil(Catalog.unlock(.cottage))
        XCTAssertEqual(Catalog.unlock(.warehouse), BlueprintUnlock(levelNeeded: 2, price: 120, buyableFromLevel: 1))
        XCTAssertTrue(Catalog.isOnePerTown(.warehouse))
        XCTAssertFalse(Catalog.isOnePerTown(.cottage))
    }

    func testTheWarehouseGoalAndPriceComeFromEconomy() {
        XCTAssertEqual(Economy.warehouseLevel, 2)
        XCTAssertEqual(Economy.warehouseBlueprintPrice, 120)
        XCTAssertEqual(Catalog.unlock(.warehouse), BlueprintUnlock(levelNeeded: Economy.warehouseLevel, price: Economy.warehouseBlueprintPrice, buyableFromLevel: 1))
    }

    func testTheOvenIsNotOwnedLikeABlueprint() {
        var g = GameState.newGame()
        XCTAssertFalse(g.owns(.oven))
        g.ownedBlueprints = [.oven]
        XCTAssertFalse(g.owns(.oven), "even a stray entry does not make it a blueprint")
    }

    func testBlueprintStatus() {
        var g = GameState.newGame()
        XCTAssertEqual(g.blueprintStatus(.cottage), .ready)
        XCTAssertEqual(g.blueprintStatus(.warehouse), .toGet(price: 120, levelNeeded: 2, buyableFromLevel: 1, level: 1))
        g.ownedBlueprints = [.warehouse]
        XCTAssertEqual(g.blueprintStatus(.warehouse), .ready)
        _ = g.placeBlueprint(.warehouse, at: Coord(0, 0))
        XCTAssertEqual(g.blueprintStatus(.warehouse), .alreadyInTown)
    }

    func testTheOvenHasNoBlueprintStatus() {
        var g = GameState.newGame()
        XCTAssertEqual(g.blueprintStatus(.oven), .notABlueprint)
        g.coins = 1_000
        XCTAssertEqual(g.buyBlueprint(.oven), .alreadyOwned, "nothing to buy")
        XCTAssertEqual(g.coins, 1_000)
    }

    func testBuyingTheWarehouseBlueprint() {
        var g = GameState.newGame()
        g.coins = 119
        XCTAssertEqual(g.buyBlueprint(.warehouse), .notEnoughCoins(price: 120))
        XCTAssertEqual(g.coins, 119)
        g.coins = 130
        XCTAssertEqual(g.buyBlueprint(.warehouse), .bought)
        XCTAssertEqual(g.coins, 10)
        XCTAssertTrue(g.owns(.warehouse))
        XCTAssertEqual(g.buyBlueprint(.warehouse), .alreadyOwned)
        XCTAssertEqual(g.buyBlueprint(.cottage), .alreadyOwned)
        XCTAssertEqual(g.coins, 10)
    }

    func testTheWarehouseBlueprintIsBoughtWithExactlyItsPrice() {
        var g = GameState.newGame()
        g.coins = 120
        XCTAssertEqual(g.buyBlueprint(.warehouse), .bought)
        XCTAssertEqual(g.coins, 0)
        XCTAssertTrue(g.owns(.warehouse))
    }

    func testABlueprintNotOwnedCannotBePlaced() {
        var g = GameState.newGame()
        XCTAssertEqual(g.placeBlueprint(.warehouse, at: Coord(0, 0)), .notOwned)
        XCTAssertEqual(g.placeBlueprint(.oven, at: Coord(0, 0)), .notOwned, "the oven is never a blueprint")
        XCTAssertTrue(g.town.buildings.isEmpty)
    }

    func testOnlyOneWarehousePerTown() {
        var g = GameState.newGame()
        g.ownedBlueprints = [.warehouse]
        build(.warehouse, at: Coord(0, 0), in: &g)
        XCTAssertEqual(g.placeBlueprint(.warehouse, at: Coord(4, 0)), .alreadyInTown)
    }

    func testRemovingAnEmptyWarehouseBlueprintKeepsItOwned() {
        var g = GameState.newGame()
        g.ownedBlueprints = [.warehouse]
        guard case .placed(let id) = g.placeBlueprint(.warehouse, at: Coord(0, 0)) else { return XCTFail() }
        XCTAssertEqual(g.removeBlueprint(id), .removed)
        XCTAssertEqual(g.blueprintStatus(.warehouse), .ready)
    }

    func testTheThirdCottageMakesTheWarehouseFree() {
        var g = GameState.newGame()
        build(.cottage, at: Coord(1, 6), in: &g)
        let second = build(.cottage, at: Coord(4, 6), in: &g)
        XCTAssertEqual(second.milestones.unlocked, [])
        XCTAssertEqual(g.blueprintStatus(.warehouse), .toGet(price: 120, levelNeeded: 2, buyableFromLevel: 1, level: 1))
        let third = build(.cottage, at: Coord(1, 8), in: &g)
        XCTAssertEqual(third.milestones.unlocked, [.warehouse])
        XCTAssertTrue(g.owns(.warehouse))
        XCTAssertEqual(g.reachMilestones(now: .distantPast).unlocked, [], "only once")
    }

    func testABoughtWarehouseIsNotUnlockedAgain() {
        var g = GameState.newGame()
        g.ownedBlueprints = [.warehouse]
        var unlocked: [BuildingKind] = []
        for origin in [Coord(1, 6), Coord(4, 6), Coord(1, 8)] {
            unlocked += build(.cottage, at: origin, in: &g).milestones.unlocked
        }
        XCTAssertEqual(unlocked, [])
        XCTAssertEqual(g.reachMilestones(now: .distantPast).unlocked, [])
    }

    // MARK: Unlocks by town level (phase 3B)

    /// `count` finished cottages along the top rows, ids from 1.
    func cottages(_ count: Int) -> [Building] {
        (0..<count).map { i in
            var b = Building(id: i + 1, kind: .cottage, origin: Coord((i % 4) * 2, (i / 4) * 2))
            b.parts = Catalog.building(.cottage).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
            b.isFinished = true
            b.earningSince = start
            return b
        }
    }

    /// A new game with `count` finished cottages, its milestones handed out.
    func game(cottages count: Int) -> GameState {
        var g = GameState.newGame()
        g.town.buildings = cottages(count)
        g.town.nextBuildingID = count + 1
        g.catchUp(now: start)
        return g
    }

    func testTheTownHallIsFreeAtLevel3OrBoughtFromLevel2() {
        XCTAssertEqual(Catalog.unlock(.townhall), BlueprintUnlock(levelNeeded: 3, price: 300, buyableFromLevel: 2))
        XCTAssertNil(Catalog.unlock(.parkbed), "a Park bed is never a blueprint")
        XCTAssertFalse(Catalog.blueprintKinds.contains(.parkbed))
    }

    func testTheBlueprintStatusCarriesTheLevelsTheMenuNeeds() {
        let level1 = game(cottages: 0)
        XCTAssertEqual(level1.blueprintStatus(.townhall), .toGet(price: 300, levelNeeded: 3, buyableFromLevel: 2, level: 1))
        let level2 = game(cottages: 3)
        XCTAssertEqual(level2.blueprintStatus(.warehouse), .ready, "free at level 2")
        XCTAssertEqual(level2.blueprintStatus(.townhall), .toGet(price: 300, levelNeeded: 3, buyableFromLevel: 2, level: 2))
    }

    func testTheTownHallCannotBeBoughtAtLevel1() {
        var g = game(cottages: 0)
        g.coins = 1_000
        XCTAssertEqual(g.buyBlueprint(.townhall), .notYet(fromLevel: 2))
        XCTAssertEqual(g.coins, 1_000)
        XCTAssertFalse(g.owns(.townhall))
        XCTAssertEqual(g.placeBlueprint(.townhall, at: Coord(0, 4)), .notOwned)
    }

    func testTheTownHallIsBoughtFromLevel2() {
        var g = game(cottages: 3)
        g.coins = 299
        XCTAssertEqual(g.buyBlueprint(.townhall), .notEnoughCoins(price: 300))
        g.coins = 300
        XCTAssertEqual(g.buyBlueprint(.townhall), .bought)
        XCTAssertEqual(g.coins, 0)
        XCTAssertTrue(g.owns(.townhall))
        XCTAssertEqual(g.placeBlueprint(.townhall, at: Coord(0, 4)), .placed(id: 4))
        XCTAssertEqual(g.blueprintStatus(.townhall), .alreadyInTown)
        XCTAssertEqual(g.placeBlueprint(.townhall, at: Coord(4, 4)), .alreadyInTown, "one per town")
    }

    func testTheWarehouseCanStillBeBoughtAtLevel1() {
        var g = game(cottages: 0)
        g.coins = 120
        XCTAssertEqual(g.buyBlueprint(.warehouse), .bought)
    }

    func testLevel3MakesTheTownHallFreeAndABoughtOneIsNotNewsAgain() {
        var free = game(cottages: 7)  // 14 points: level 2
        XCTAssertFalse(free.owns(.townhall))
        free.town.buildings = cottages(8)  // the eighth is finished too
        free.town.nextBuildingID = 9
        let news = free.catchUp(now: start)
        XCTAssertEqual(news.milestones.levels, [3])
        XCTAssertEqual(news.milestones.unlocked, [.townhall])

        var bought = game(cottages: 7)
        bought.coins = 300
        XCTAssertEqual(bought.buyBlueprint(.townhall), .bought)
        bought.town.buildings = cottages(8)
        bought.town.nextBuildingID = 9
        let later = bought.catchUp(now: start)
        XCTAssertEqual(later.milestones.levels, [3], "the level is still news")
        XCTAssertEqual(later.milestones.unlocked, [], "but the blueprint is owned already")
    }

    func testCrossingBothLevelsFreesBothBlueprints() {
        var g = GameState.newGame()
        g.town.buildings = cottages(8)
        g.town.nextBuildingID = 9
        let news = g.catchUp(now: start)
        XCTAssertEqual(news.milestones.levels, [2, 3])
        XCTAssertEqual(news.milestones.unlocked, [.warehouse, .townhall])
    }
}
