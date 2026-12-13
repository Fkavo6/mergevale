import Foundation
import XCTest
@testable import MergevaleCore

final class BakeryTests: XCTestCase {
    let wall = Item(chain: .lumber, tier: 6)
    let foundation = Item(chain: .stone, tier: 6)
    let roof = Item(chain: .roofing, tier: 6)
    let ovenPiece = Item(chain: .bakery, tier: 6)
    let start = Date(timeIntervalSince1970: 2_000_000)
    let flourSack = Occupant.generator(Generator(chain: .bakery))

    func at(_ seconds: Double) -> Date { start.addingTimeInterval(seconds) }

    /// A new game with a finished cottage at (1,6), touching the starting road, and what the catch-up after its last part
    /// reported: the town's first cottage finishes at once, and the Flour sack comes with it. With `fullBoard`, every empty
    /// cell is filled before the last part goes in, so the Flour sack has nowhere to land.
    func gameWithCottageAndNews(fullBoard: Bool = false) -> (GameState, TownNews) {
        var g = GameState.newGame()
        g.storage = [wall, wall, foundation, roof]
        _ = g.placeBlueprint(.cottage, at: Coord(1, 6))
        for _ in 0..<3 { _ = g.addPart(fromStorage: 0, now: start) }
        if fullBoard {
            for c in Board.allCoords where g.board[c] == nil { g.board[c] = .item(Item(chain: .stone, tier: 1)) }
        }
        guard case .allPartsIn(_, let news) = g.addPart(fromStorage: 0, now: start) else {
            XCTFail("the fourth part fills the blueprint")
            return (g, TownNews())
        }
        return (g, news)
    }

    /// A new game with a finished cottage at (1,6), touching the starting road.
    func gameWithCottage() -> GameState {
        gameWithCottageAndNews().0
    }

    // MARK: Flour sack

    func testNoMilestoneBeforeTheFirstCottage() {
        var g = GameState.newGame()
        XCTAssertTrue(g.reachMilestones(now: .distantPast).isEmpty)
        XCTAssertFalse(g.hasGenerator(.bakery))
    }

    func testTheFirstCottageBringsTheFlourSackNearTheClayPitStart() {
        let (g, news) = gameWithCottageAndNews()
        XCTAssertEqual(news.milestones.landed.map(\.chain), [.bakery])
        let spot = news.milestones.landed[0].at
        XCTAssertEqual(g.board[spot], flourSack)
        XCTAssertEqual(spot, Coord(2, 7), "(3,8) holds the Clay pit; row 7 is nearest, smallest x first")
        XCTAssertTrue(g.hasGenerator(.bakery))
    }

    func testTheFlourSackComesOnlyOnce() {
        let (fresh, news) = gameWithCottageAndNews()
        var g = fresh
        XCTAssertEqual(news.milestones.landed.map(\.chain), [.bakery])
        XCTAssertTrue(g.reachMilestones(now: .distantPast).isEmpty)
        XCTAssertEqual(g.board.cells.filter { $0 == flourSack }.count, 1)
    }

    func testOnAFullBoardTheFlourSackWaits() {
        let (fresh, news) = gameWithCottageAndNews(fullBoard: true)
        var g = fresh
        XCTAssertEqual(news.milestones.landed, [])
        XCTAssertEqual(news.milestones.waiting, [.bakery])
        XCTAssertEqual(g.pendingGenerators, [.bakery])
        XCTAssertTrue(g.reachMilestones(now: .distantPast).isEmpty, "waiting counts as having it")
    }

    func testFinishedCottagesCountsOnlyFinishedOnes() {
        var g = gameWithCottage()
        XCTAssertEqual(g.finishedCottages, 1)
        _ = g.placeBlueprint(.cottage, at: Coord(4, 6))
        XCTAssertEqual(g.finishedCottages, 1)
    }

    // MARK: The oven

    func testOvenSpecMatchesTheSpec() {
        let oven = Catalog.building(.oven)
        XCTAssertEqual(oven.name, "Bakery oven")
        XCTAssertEqual(oven.width, 1)
        XCTAssertEqual(oven.height, 1)
        XCTAssertEqual(oven.parts, [PartNeed(item: Item(chain: .bakery, tier: 6), count: 1)])
        XCTAssertEqual(oven.output, .breadBaskets(secondsEach: 4 * 3600, cap: 2, starting: 1))
    }

    func testOnlyTheBakeryOvenPieceBecomesABuildingByItself() {
        XCTAssertEqual(Catalog.producerBuilding(for: Item(chain: .bakery, tier: 6)), .oven)
        XCTAssertNil(Catalog.producerBuilding(for: wall))
        XCTAssertNil(Catalog.producerBuilding(for: Item(chain: .bakery, tier: 5)))
    }

    func testEveryProducerChainsTopPieceBecomesABuilding() {
        for id in ChainID.allCases where Catalog.chain(id).townPieceKind == .producer {
            XCTAssertNotNil(Catalog.producerBuilding(for: Item(chain: id, tier: Catalog.chain(id).topTier)), "\(id)")
        }
    }

    func testTheOvenIsNotABlueprint() {
        XCTAssertFalse(Catalog.blueprintKinds.contains(.oven))
    }

    // MARK: Placing an oven

    func testPlacingAnOvenTakesItFromStorageFinishedWithOneBasket() {
        var g = GameState.newGame()
        g.storage = [wall, ovenPiece]
        guard case .placed(let id) = g.placeProducer(fromStorage: 1, at: Coord(2, 7), now: start) else {
            return XCTFail("not placed")
        }
        XCTAssertEqual(g.storage, [wall])
        let oven = g.town.building(id: id)!
        XCTAssertEqual(oven.kind, .oven)
        XCTAssertEqual(oven.origin, Coord(2, 7))
        XCTAssertTrue(oven.isFinished)
        XCTAssertEqual(oven.parts, [ovenPiece])
        XCTAssertEqual(oven.bubble, 1)
        XCTAssertEqual(oven.earningSince, start)
        XCTAssertNil(g.town.blueprint, "an oven is never the blueprint")
    }

    func testAnOvenCanBePlacedWhileABlueprintWaits() {
        var g = GameState.newGame()
        g.storage = [ovenPiece]
        _ = g.placeBlueprint(.cottage, at: Coord(1, 6))
        guard case .placed = g.placeProducer(fromStorage: 0, at: Coord(4, 7), now: start) else { return XCTFail() }
        XCTAssertEqual(g.town.blueprint?.kind, .cottage)
    }

    func testAnOvenIsRefusedOnRoadOnABuildingOrOffTheGrid() {
        var g = GameState.newGame()
        g.storage = [ovenPiece]
        _ = g.placeBlueprint(.cottage, at: Coord(1, 6))
        let before = g
        XCTAssertEqual(g.placeProducer(fromStorage: 0, at: Coord(3, 8), now: start), .doesNotFit, "road")
        XCTAssertEqual(g.placeProducer(fromStorage: 0, at: Coord(2, 7), now: start), .doesNotFit, "under the blueprint")
        XCTAssertEqual(g.placeProducer(fromStorage: 0, at: Coord(8, 0), now: start), .doesNotFit, "off the grid")
        XCTAssertEqual(g, before)
    }

    func testABuildingPartIsNotPlacedByItself() {
        var g = GameState.newGame()
        g.storage = [wall]
        XCTAssertEqual(g.placeProducer(fromStorage: 0, at: Coord(0, 0), now: start), .notAProducer)
        XCTAssertEqual(g.placeProducer(fromStorage: 3, at: Coord(0, 0), now: start), .noSuchPiece)
        XCTAssertEqual(g.storage, [wall])
    }

    func testABlueprintDoesNotTakeAnOven() {
        var g = GameState.newGame()
        g.storage = [ovenPiece]
        _ = g.placeBlueprint(.cottage, at: Coord(1, 6))
        XCTAssertEqual(g.addPart(fromStorage: 0, now: start), .notNeeded(ovenPiece))
    }

    // MARK: Baking

    /// An oven at (2,7), touching the starting road at (3,7), placed at `start` with 1 basket.
    func gameWithOven() -> (GameState, Int) {
        var g = GameState.newGame()
        g.storage = [ovenPiece]
        guard case .placed(let id) = g.placeProducer(fromStorage: 0, at: Coord(2, 7), now: start) else { fatalError() }
        return (g, id)
    }

    func testAnOvenBakesOneBasketEveryFourHoursUpToTwo() {
        let (g, id) = gameWithOven()
        XCTAssertEqual(g.amountWaiting(in: id, now: at(4 * 3600 - 1)), 1)
        XCTAssertEqual(g.amountWaiting(in: id, now: at(4 * 3600)), 2)
        XCTAssertEqual(g.amountWaiting(in: id, now: at(40 * 3600)), 2, "it stops at 2")
    }

    func testAnOvenOffTheRoadBakesNothing() {
        var g = GameState.newGame()
        g.storage = [ovenPiece]
        guard case .placed(let id) = g.placeProducer(fromStorage: 0, at: Coord(0, 0), now: start) else { return XCTFail() }
        XCTAssertEqual(g.amountWaiting(in: id, now: at(9 * 3600)), 1, "only its starting basket")
    }

    func testPartialBakingTimeSurvivesACollect() {
        let (fresh, id) = gameWithOven()
        var g = fresh
        XCTAssertEqual(g.collect(from: id, now: at(2 * 3600)), .baskets(placed: [Coord(3, 4)], left: 0))
        XCTAssertEqual(g.amountWaiting(in: id, now: at(4 * 3600 - 1)), 0)
        XCTAssertEqual(g.amountWaiting(in: id, now: at(4 * 3600)), 1, "the 2 hours before the collect still count")
    }

    func testSettingTheClockBackBakesNothingExtra() {
        let (fresh, id) = gameWithOven()
        var g = fresh
        XCTAssertEqual(g.amountWaiting(in: id, now: at(-3600)), 1)
        XCTAssertEqual(g.collect(from: id, now: at(-3600)), .baskets(placed: [Coord(3, 4)], left: 0))
        XCTAssertEqual(g.amountWaiting(in: id, now: at(4 * 3600)), 1, "one basket, not two")
    }

    func testAnOvenThatGetsARoadBakesFromThenOn() {
        var g = GameState.newGame()
        g.storage = [ovenPiece]
        guard case .placed(let id) = g.placeProducer(fromStorage: 0, at: Coord(0, 0), now: start) else { return XCTFail() }
        XCTAssertEqual(g.collect(from: id, now: at(9 * 3600)), .baskets(placed: [Coord(3, 4)], left: 0), "the starting basket")
        g.town.roadStock = 1
        XCTAssertEqual(g.layRoad(at: Coord(1, 0), now: at(9 * 3600)), .laid)
        XCTAssertEqual(g.amountWaiting(in: id, now: at(13 * 3600 - 1)), 0)
        XCTAssertEqual(g.amountWaiting(in: id, now: at(13 * 3600)), 1, "4 hours after the road, not from the start")
    }

    // MARK: Next part

    func testTheNextPartFollowsWallsThenFoundationThenRoof() {
        var g = GameState.newGame()
        XCTAssertNil(g.nextNeededPart, "no blueprint")
        g.storage = [wall, roof, wall, foundation]
        _ = g.placeBlueprint(.cottage, at: Coord(1, 6))
        XCTAssertEqual(g.nextNeededPart, wall, "storage is not counted")
        _ = g.addPart(fromStorage: 0, now: start)          // wall
        XCTAssertEqual(g.nextNeededPart, wall)
        _ = g.addPart(fromStorage: 0, now: start)          // roof
        XCTAssertEqual(g.nextNeededPart, wall, "the roof is in, but a wall is still missing")
        _ = g.addPart(fromStorage: 0, now: start)          // wall
        XCTAssertEqual(g.nextNeededPart, foundation)
        _ = g.addPart(fromStorage: 0, now: start)          // foundation: finished
        XCTAssertNil(g.nextNeededPart)
    }

    // MARK: Bread basket

    func testABasketTapDropsATier2PieceOfTheNextPartNearby() {
        var g = GameState.newGame()
        g.storage = [wall, wall]
        _ = g.placeBlueprint(.cottage, at: Coord(1, 6))
        g.board[Coord(0, 0)] = .basket(Basket())
        var rng = SeededRNG(seed: 1)
        XCTAssertEqual(g.tap(Coord(0, 0), now: .distantPast, rng: &rng), .spawned(at: Coord(1, 0), item: Item(chain: .lumber, tier: 2)))
        XCTAssertEqual(g.board[Coord(0, 0)], .basket(Basket(pieces: 3)))
        _ = g.addPart(fromStorage: 0, now: start)
        _ = g.addPart(fromStorage: 0, now: start)
        guard case .spawned(_, let next) = g.tap(Coord(0, 0), now: .distantPast, rng: &rng) else { return XCTFail() }
        XCTAssertEqual(next, Item(chain: .stone, tier: 2), "both walls are in, so the foundation is next")
    }

    func testTheLastBasketPieceLandsInTheBasketsOwnCell() {
        var g = GameState(board: Board())
        for c in Board.allCoords { g.board[c] = .item(Item(chain: .stone, tier: 1)) }
        g.board[Coord(3, 3)] = .basket(Basket(pieces: 1))
        var rng = SeededRNG(seed: 1)
        guard case .spawned(let at, let item) = g.tap(Coord(3, 3), now: .distantPast, rng: &rng) else { return XCTFail() }
        XCTAssertEqual(at, Coord(3, 3))
        XCTAssertEqual(g.board[Coord(3, 3)], .item(item))
        XCTAssertEqual(item.tier, 2)
    }

    func testTheLastBasketPieceOnAnOtherwiseEmptyBoardAlsoLandsInItsOwnCell() {
        var g = GameState(board: Board())
        g.board[Coord(3, 3)] = .basket(Basket(pieces: 1))
        var rng = SeededRNG(seed: 1)
        guard case .spawned(let at, let item) = g.tap(Coord(3, 3), now: .distantPast, rng: &rng) else { return XCTFail() }
        XCTAssertEqual(at, Coord(3, 3))
        XCTAssertEqual(g.board[Coord(3, 3)], .item(item))
        XCTAssertEqual(g.board.emptyCount, 62, "the basket is gone and nothing else was placed")
    }

    func testABasketOnAFullBoardChangesNothingBeforeItsLastPiece() {
        var g = GameState(board: Board())
        for c in Board.allCoords { g.board[c] = .item(Item(chain: .stone, tier: 1)) }
        g.board[Coord(3, 3)] = .basket(Basket(pieces: 2))
        let before = g
        var rng = SeededRNG(seed: 1)
        XCTAssertEqual(g.tap(Coord(3, 3), now: .distantPast, rng: &rng), .boardFull)
        XCTAssertEqual(g, before)
    }

    func testWithNoBlueprintABasketPicksAmongTheBuildingChains() {
        var seen: Set<ChainID> = []
        for seed in 1...40 {
            var g = GameState(board: Board())
            g.board[Coord(0, 0)] = .basket(Basket())
            var rng = SeededRNG(seed: UInt64(seed))
            guard case .spawned(_, let item) = g.tap(Coord(0, 0), now: .distantPast, rng: &rng) else { return XCTFail() }
            XCTAssertEqual(item.tier, 2)
            seen.insert(item.chain)
        }
        XCTAssertEqual(seen, [.lumber, .stone, .roofing])
    }

    func testTwoBasketsDoNotMerge() {
        var g = GameState(board: Board())
        g.board[Coord(0, 0)] = .basket(Basket())
        g.board[Coord(1, 0)] = .basket(Basket(pieces: 2))
        XCTAssertEqual(g.move(from: Coord(0, 0), to: Coord(1, 0)), .swapped(Coord(0, 0), Coord(1, 0)))
    }

    func testABasketTapCountsThePieceAsDiscovered() {
        var g = GameState(board: Board())
        g.board[Coord(0, 0)] = .basket(Basket())
        var rng = SeededRNG(seed: 3)
        guard case .spawned(_, let item) = g.tap(Coord(0, 0), now: .distantPast, rng: &rng) else { return XCTFail() }
        XCTAssertTrue(g.discovered.contains(item))
    }

    // MARK: Collecting baskets

    func testCollectingAnOvenPutsItsBasketsNearTheMiddle() {
        let (fresh, id) = gameWithOven()
        var g = fresh
        let result = g.collect(from: id, now: at(4 * 3600))
        XCTAssertEqual(result, .baskets(placed: [Coord(3, 4), Coord(2, 3)], left: 0))
        XCTAssertEqual(g.board[Coord(3, 4)], .basket(Basket()))
        XCTAssertEqual(g.town.building(id: id)?.bubble, 0)
        XCTAssertEqual(g.coins, 0, "baskets are not coins")
        XCTAssertEqual(g.amountWaiting(in: id, now: at(8 * 3600)), 1, "it was full, so baking restarted at the collect")
    }

    func testBasketsThatFindNoCellStayInTheOven() {
        let (fresh, id) = gameWithOven()
        var g = fresh
        for c in Board.allCoords where g.board[c] == nil { g.board[c] = .item(Item(chain: .stone, tier: 1)) }
        g.board[Coord(0, 0)] = nil
        XCTAssertEqual(g.collect(from: id, now: at(4 * 3600)), .baskets(placed: [Coord(0, 0)], left: 1))
        XCTAssertEqual(g.town.building(id: id)?.bubble, 1)
    }

    func testAFullBoardTakesNoBaskets() {
        let (fresh, id) = gameWithOven()
        var g = fresh
        for c in Board.allCoords where g.board[c] == nil { g.board[c] = .item(Item(chain: .stone, tier: 1)) }
        let before = g
        XCTAssertEqual(g.collect(from: id, now: start), .boardFull)
        XCTAssertEqual(g.board, before.board)
        XCTAssertEqual(g.town.building(id: id)?.bubble, 1)
    }
}
