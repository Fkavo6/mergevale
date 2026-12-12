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
