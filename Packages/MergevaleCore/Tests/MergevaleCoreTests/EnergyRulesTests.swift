import Foundation
import XCTest
@testable import MergevaleCore

/// When energy turns on, when a new level fills it, and what a tap costs (phase 4 spec section 4.1).
final class EnergyRulesTests: XCTestCase {
    private let t0 = Date(timeIntervalSinceReferenceDate: 800_000_000)
    private let wall = Item(chain: .lumber, tier: 6)
    private let foundation = Item(chain: .stone, tier: 6)
    private let roof = Item(chain: .roofing, tier: 6)

    private func cottage(id: Int, at origin: Coord, finished: Bool = true) -> Building {
        var b = Building(id: id, kind: .cottage, origin: origin)
        b.parts = [wall, wall, foundation, roof]
        b.isFinished = finished
        b.earningSince = finished ? t0 : nil
        return b
    }

    /// A new game with `cottages` finished cottages along the top rows (ids from 1).
    private func game(cottages: Int) -> GameState {
        var g = GameState.newGame()
        let spots = [Coord(0, 0), Coord(2, 0), Coord(4, 0)]
        g.town.buildings = (0..<cottages).map { cottage(id: $0 + 1, at: spots[$0]) }
        g.town.nextBuildingID = cottages + 1
        return g
    }

    func testEnergyIsOffInANewGame() {
        var g = GameState.newGame()
        XCTAssertNil(g.energy)
        XCTAssertFalse(g.catchUp(now: t0).milestones.energyStarted)
        XCTAssertNil(g.energy)
    }

    func testTheFirstFinishedCottageTurnsEnergyOnFull() {
        var g = GameState.newGame()
        var b = cottage(id: 1, at: Coord(0, 0), finished: false)
        b.buildEndsAt = t0.addingTimeInterval(60)
        g.town.buildings = [b]
        g.town.nextBuildingID = 2
        XCTAssertFalse(g.catchUp(now: t0).milestones.energyStarted)
        XCTAssertNil(g.energy)
        let news = g.catchUp(now: t0.addingTimeInterval(61))
        XCTAssertEqual(news.finished, [1])
        XCTAssertTrue(news.milestones.energyStarted)
        XCTAssertEqual(g.energy?.points, 100)
        XCTAssertFalse(g.catchUp(now: t0.addingTimeInterval(62)).milestones.energyStarted, "only once")
    }

    func testATownWithACottageButNoEnergyHearsAboutEnergyOnTheFirstCatchUp() {
        var g = game(cottages: 1)
        let news = g.catchUp(now: t0)
        XCTAssertTrue(news.milestones.energyStarted)
        XCTAssertFalse(news.milestones.energyRefilled)
        XCTAssertEqual(g.energy, Energy.full(at: t0))
    }

    func testANewLevelFillsEnergy() {
        var g = game(cottages: 3)
        g.energy = Energy(points: 10, countedSince: t0)
        let news = g.reachMilestones(now: t0.addingTimeInterval(30))
        XCTAssertEqual(news.levels, [2])
        XCTAssertTrue(news.energyRefilled)
        XCTAssertFalse(news.energyStarted)
        XCTAssertEqual(g.energy?.points, 100)
        XCTAssertFalse(g.reachMilestones(now: t0.addingTimeInterval(40)).energyRefilled, "only with a new level")
    }

    func testEnergyStartingWithALevelInOneCallIsToldAsStartedOnly() {
        var g = game(cottages: 3)
        let news = g.reachMilestones(now: t0)
        XCTAssertEqual(news.levels, [2])
        XCTAssertTrue(news.energyStarted)
        XCTAssertFalse(news.energyRefilled)
        XCTAssertFalse(news.isEmpty)
    }
}
