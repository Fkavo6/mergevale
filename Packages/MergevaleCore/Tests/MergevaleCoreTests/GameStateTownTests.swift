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
        XCTAssertEqual(GameState.currentVersion, 5)
    }

    // MARK: Helpers for the town

    /// A new game with the given parts already in storage.
    func game(storage: [Item]) -> GameState {
        var g = GameState.newGame()
        g.storage = storage
        return g
    }

    /// A finished cottage at `origin` (by default (1,8), touching the starting road at (3,8) on its right side),
    /// earning since `start`.
    func gameWithFinishedCottage(at origin: Coord = Coord(1, 8)) -> (GameState, Int) {
        var g = game(storage: [wall, wall, foundation, roof])
        guard case .placed(let id) = g.placeBlueprint(.cottage, at: origin) else {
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
        guard case .allPartsIn(let doneID, let news) = g.addPart(fromStorage: 0, now: at(60)) else {
            return XCTFail("the fourth part fills the blueprint")
        }
        XCTAssertEqual(doneID, 1)
        XCTAssertEqual(news.finished, [1], "the town's first cottage finishes at once")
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
        XCTAssertEqual(g.amountWaiting(in: id, now: at(10 * 3600)), 30)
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
        XCTAssertEqual(g.amountWaiting(in: id, now: at(5 * 3600)), 10, "no road now, so no more coins")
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
        XCTAssertEqual(g.amountWaiting(in: id, now: at(3600)), 10)
        XCTAssertEqual(g.collect(from: id, now: at(3600)), .collected(10))
        XCTAssertEqual(g.coins, 30)
    }

    func testCollectingFromABlueprintOrNothing() {
        var g = GameState.newGame()
        guard case .placed(let id) = g.placeBlueprint(.cottage, at: Coord(0, 0)) else { return XCTFail() }
        XCTAssertEqual(g.collect(from: id, now: start), .noSuchBuilding)
        XCTAssertEqual(g.collect(from: 77, now: start), .noSuchBuilding)
        XCTAssertEqual(g.amountWaiting(in: 77, now: start), 0)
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

    // MARK: Road and time

    func testLayingRoadSettlesFirstSoTheTimeBeforeIsNotPaid() {
        var (g, id) = gameWithFinishedCottage(at: Coord(5, 0))
        _ = g.collect(from: id, now: start)
        g.town.roadStock = 1
        XCTAssertEqual(g.layRoad(at: Coord(5, 2), now: at(7200)), .laid, "touches the cottage from below")
        XCTAssertEqual(g.amountWaiting(in: id, now: at(7200 + 3600)), 10, "only the hour after the road, not the 3 hours")
    }

    func testMovingOntoARoadPaysNothingForTheTimeBefore() {
        var (g, id) = gameWithFinishedCottage(at: Coord(5, 0))
        _ = g.collect(from: id, now: start)
        XCTAssertEqual(g.moveBuilding(id, to: Coord(1, 8), now: at(7200)), .moved)
        XCTAssertEqual(g.amountWaiting(in: id, now: at(7200 + 3600)), 10, "only the hour after the move, not the 3 hours")
    }

    func testPartCoinTimeIsKeptOnTheRoadAndDroppedWhenTheRoadIsLost() {
        var (g, id) = gameWithFinishedCottage()
        _ = g.collect(from: id, now: start)
        XCTAssertEqual(g.liftRoad(at: Coord(3, 9), now: at(300)), .lifted)
        XCTAssertEqual(g.liftRoad(at: Coord(3, 8), now: at(300)), .lifted, "the 300 seconds so far are not a whole coin yet")
        XCTAssertEqual(g.town.roadStock, 2)
        XCTAssertEqual(g.layRoad(at: Coord(3, 8), now: at(1000)), .laid)
        XCTAssertEqual(g.amountWaiting(in: id, now: at(1060)), 0, "the 300 part seconds were dropped, so only 60 count")
        XCTAssertEqual(g.amountWaiting(in: id, now: at(1360)), 1, "360 seconds after the road came back")
    }
}
