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

    /// A new game with a finished cottage at (1,6), touching the starting road.
    func gameWithCottage() -> GameState {
        var g = GameState.newGame()
        g.storage = [wall, wall, foundation, roof]
        _ = g.placeBlueprint(.cottage, at: Coord(1, 6))
        for _ in 0..<4 { _ = g.addPart(fromStorage: 0, now: start) }
        return g
    }

    // MARK: Flour sack

    func testNoMilestoneBeforeTheFirstCottage() {
        var g = GameState.newGame()
        XCTAssertTrue(g.reachMilestones().isEmpty)
        XCTAssertFalse(g.hasGenerator(.bakery))
    }

    func testTheFirstCottageBringsTheFlourSackNearTheClayPitStart() {
        var g = gameWithCottage()
        let news = g.reachMilestones()
        XCTAssertEqual(news.landed.map(\.chain), [.bakery])
        let spot = news.landed[0].at
        XCTAssertEqual(g.board[spot], flourSack)
        XCTAssertEqual(spot, Coord(2, 7), "(3,8) holds the Clay pit; row 7 is nearest, smallest x first")
        XCTAssertTrue(g.hasGenerator(.bakery))
    }

    func testTheFlourSackComesOnlyOnce() {
        var g = gameWithCottage()
        g.reachMilestones()
        XCTAssertTrue(g.reachMilestones().isEmpty)
        XCTAssertEqual(g.board.cells.filter { $0 == flourSack }.count, 1)
    }

    func testOnAFullBoardTheFlourSackWaits() {
        var g = gameWithCottage()
        for c in Board.allCoords where g.board[c] == nil { g.board[c] = .item(Item(chain: .stone, tier: 1)) }
        let news = g.reachMilestones()
        XCTAssertEqual(news.landed, [])
        XCTAssertEqual(news.waiting, [.bakery])
        XCTAssertEqual(g.pendingGenerators, [.bakery])
        XCTAssertTrue(g.reachMilestones().isEmpty, "waiting counts as having it")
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

    func testTheOvenIsNotABlueprint() {
        XCTAssertEqual(Catalog.blueprintKinds, [.cottage])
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
}
