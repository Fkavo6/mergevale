import Foundation
import XCTest
@testable import MergevaleCore

final class BakeryTests: XCTestCase {
    let wall = Item(chain: .lumber, tier: 6)
    let foundation = Item(chain: .stone, tier: 6)
    let roof = Item(chain: .roofing, tier: 6)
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
}
