import Foundation
import XCTest
@testable import MergevaleCore

final class SaveUpgradeTests: XCTestCase {
    private let wall = #"{"item":{"_0":{"chain":"lumber","tier":6}}}"#
    private let twig = #"{"item":{"_0":{"tier":1,"chain":"lumber"}}}"#
    private let pebble = #"{"item":{"_0":{"chain":"stone","tier":1}}}"#
    private let shed = #"{"generator":{"_0":{"chain":"lumber"}}}"#
    private let cart = #"{"generator":{"_0":{"chain":"stone"}}}"#
    private let pit = #"{"generator":{"_0":{"chain":"roofing"}}}"#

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
        XCTAssertEqual(game.version, 3)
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

    func testAFinishedCottageWithAFractionalStartTimeRoundTrips() throws {
        let start = Date(timeIntervalSince1970: 2_000_000)
        let wallItem = Item(chain: .lumber, tier: 6)
        let foundation = Item(chain: .stone, tier: 6)
        let roof = Item(chain: .roofing, tier: 6)
        var game = GameState.newGame()
        game.storage = [wallItem, wallItem, foundation, roof]
        _ = game.placeBlueprint(.cottage, at: Coord(1, 8))
        let finishedAt = start.addingTimeInterval(0.25)
        for _ in 0..<4 {
            _ = game.addPart(fromStorage: 0, now: finishedAt)
        }
        game.reachMilestones()  // the app does this when a building is finished; reading a save does it too
        XCTAssertEqual(game.town.buildings.first?.isFinished, true)
        XCTAssertEqual(game.town.buildings.first?.earningSince, finishedAt)
        let decoded = try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(game))
        XCTAssertEqual(decoded, game)
        XCTAssertEqual(decoded.town.buildings.first?.earningSince, finishedAt)
    }

    func testAWaitingGeneratorLandsAfterASendToTown() {
        let wallItem = Item(chain: .lumber, tier: 6)
        let wallCell = Coord(5, 3)
        var board = Board()
        for c in Board.allCoords {
            board[c] = .item(Item(chain: .stone, tier: 1))
        }
        board[wallCell] = .item(wallItem)
        var game = GameState(board: board, pendingGenerators: [.roofing])
        XCTAssertEqual(game.landPendingGenerators(), [], "the board is full, so it waits")
        XCTAssertEqual(game.sendToTown(from: wallCell), .sent(wallItem))
        XCTAssertEqual(game.landPendingGenerators(), [GeneratorLanding(chain: .roofing, at: wallCell)])
        XCTAssertEqual(game.board[wallCell], .generator(Generator(chain: .roofing)))
        XCTAssertTrue(game.pendingGenerators.isEmpty)
    }

    func testAPhase2SaveIsNotUpgradedAgain() throws {
        var game = GameState.newGame()
        game.board[GameState.clayPitStart] = nil
        let decoded = try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(game))
        XCTAssertNil(decoded.board[GameState.clayPitStart], "a version 2 save gets no second Clay pit")
        XCTAssertTrue(decoded.pendingGenerators.isEmpty)
    }

    /// A phase 2A save written by hand: version 2, with no `ownedBlueprints` or `shop` key. `cells` maps a cell index
    /// (y * 7 + x) to its JSON. With a cottage it holds a finished cottage (id 1, bubble 12) and a blueprint (id 2)
    /// with one Timber wall; without, the town has no buildings.
    private func phase2ASave(withCottage: Bool = true) -> Data {
        let onBoard = [30: twig, 58: shed, 59: pit, 60: cart]
        let cells = (0..<63).map { onBoard[$0] ?? "null" }.joined(separator: ",")
        let wallPart = #"{"chain":"lumber","tier":6}"#
        let foundationPart = #"{"chain":"stone","tier":6}"#
        let roofPart = #"{"chain":"roofing","tier":6}"#
        let cottage = #"{"id":1,"kind":"cottage","origin":{"x":1,"y":6},"parts":[\#(wallPart),\#(wallPart),\#(foundationPart),\#(roofPart)],"isFinished":true,"bubble":12,"earningSince":750000000}"#
        let blueprint = #"{"id":2,"kind":"cottage","origin":{"x":4,"y":6},"parts":[\#(wallPart)],"isFinished":false,"bubble":0}"#
        let buildings = withCottage ? "\(cottage),\(blueprint)" : ""
        let nextID = withCottage ? 3 : 1
        let roads = #"[{"x":3,"y":7},{"x":3,"y":8},{"x":3,"y":9}]"#
        let town = #"{"roads":\#(roads),"roadStock":2,"buildings":[\#(buildings)],"nextBuildingID":\#(nextID)}"#
        let discovered = #"[{"chain":"lumber","tier":1},{"chain":"lumber","tier":6},{"chain":"stone","tier":6},{"chain":"roofing","tier":6}]"#
        let json = #"{"version":2,"board":{"cells":[\#(cells)]},"discovered":\#(discovered),"town":\#(town),"storage":[\#(roofPart)],"coins":35,"pendingGenerators":[]}"#
        return Data(json.utf8)
    }

    func testA2ASaveLoadsUnchangedPlusTheFlourSack() throws {
        let game = try JSONDecoder().decode(GameState.self, from: phase2ASave())
        XCTAssertEqual(game.version, 3)
        XCTAssertEqual(game.coins, 35)
        XCTAssertEqual(game.storage, [Item(chain: .roofing, tier: 6)])
        XCTAssertEqual(game.town.roads, [Coord(3, 7), Coord(3, 8), Coord(3, 9)])
        XCTAssertEqual(game.town.roadStock, 2)
        XCTAssertEqual(game.town.buildings.map(\.id), [1, 2])
        XCTAssertEqual(game.town.building(id: 1)?.bubble, 12)
        XCTAssertEqual(game.town.building(id: 2)?.parts, [Item(chain: .lumber, tier: 6)])
        XCTAssertEqual(game.town.nextBuildingID, 3)
        let cottage = game.town.building(id: 1)
        XCTAssertEqual(cottage?.isFinished, true)
        XCTAssertEqual(cottage?.origin, Coord(1, 6))
        XCTAssertEqual(cottage?.parts, [
            Item(chain: .lumber, tier: 6), Item(chain: .lumber, tier: 6),
            Item(chain: .stone, tier: 6), Item(chain: .roofing, tier: 6),
        ])
        XCTAssertEqual(cottage?.earningSince, Date(timeIntervalSinceReferenceDate: 750_000_000), "the fixture's value")
        XCTAssertEqual(game.town.building(id: 2)?.isFinished, false)
        XCTAssertEqual(game.town.building(id: 2)?.origin, Coord(4, 6))
        XCTAssertEqual(game.board[Coord(2, 8)], .generator(Generator(chain: .lumber)))
        XCTAssertEqual(game.board[Coord(3, 8)], .generator(Generator(chain: .roofing)))
        XCTAssertEqual(game.board[Coord(4, 8)], .generator(Generator(chain: .stone)))
        XCTAssertEqual(game.discovered, [
            Item(chain: .lumber, tier: 1), Item(chain: .lumber, tier: 6),
            Item(chain: .stone, tier: 6), Item(chain: .roofing, tier: 6),
        ], "the fixture's four pieces, none added by the upgrade")
        XCTAssertTrue(game.pendingGenerators.isEmpty)
        XCTAssertEqual(game.board[Coord(2, 4)], .item(Item(chain: .lumber, tier: 1)))
        XCTAssertEqual(game.board[Coord(2, 7)], .generator(Generator(chain: .bakery)), "the Flour sack, nearest (3,8)")
        XCTAssertEqual(game.board.emptyCount, 63 - 5)
        XCTAssertTrue(game.ownedBlueprints.isEmpty)
        XCTAssertEqual(game.shop, ShopLedger())
    }

    func testA2ASaveWithNoCottageGainsNothing() throws {
        let game = try JSONDecoder().decode(GameState.self, from: phase2ASave(withCottage: false))
        XCTAssertFalse(game.hasGenerator(.bakery))
        XCTAssertEqual(game.board.emptyCount, 63 - 4)
    }

    func testASaveWithThreeFinishedCottagesGainsTheWarehouseWhenRead() throws {
        var game = GameState.newGame()
        for (i, origin) in [Coord(1, 6), Coord(4, 6), Coord(1, 8)].enumerated() {
            var cottage = Building(id: i + 1, kind: .cottage, origin: origin)
            cottage.isFinished = true
            game.town.buildings.append(cottage)
        }
        game.town.nextBuildingID = 4
        XCTAssertTrue(game.ownedBlueprints.isEmpty, "nothing hands it out before the save is read")
        let decoded = try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(game))
        XCTAssertEqual(decoded.ownedBlueprints, [.warehouse])
        XCTAssertTrue(decoded.hasGenerator(.bakery))
    }
}
