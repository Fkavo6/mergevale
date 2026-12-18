import Foundation
import MergevaleCore
import XCTest

/// What the Goal card asks for in each state of the town (phase 5 spec sections 5.1 and 5.3).
final class GoalTests: XCTestCase {
    private let t0 = Date(timeIntervalSinceReferenceDate: 800_000_000)
    private let wall = Item(chain: .lumber, tier: 6)
    private let foundation = Item(chain: .stone, tier: 6)
    private let oven = Item(chain: .bakery, tier: 6)
    private let bed = Item(chain: .garden, tier: 6)

    /// A new game with these finished buildings, its milestones handed out, so the generators and free blueprints match.
    private func game(_ kinds: BuildingKind...) -> GameState {
        game(kinds)
    }

    private func game(_ kinds: [BuildingKind]) -> GameState {
        var g = GameState.newGame()
        for kind in kinds { add(kind, finished: true, to: &g) }
        g.catchUp(now: t0)
        return g
    }

    /// Adds a building that is finished, or that has all its parts and is being built. Tiles do not matter to the goal.
    private func add(_ kind: BuildingKind, finished: Bool, to g: inout GameState) {
        var b = Building(id: g.town.nextBuildingID, kind: kind, origin: Coord(0, 0))
        b.isFinished = finished
        if !finished {
            b.parts = b.spec.parts.flatMap { Array(repeating: $0.item, count: $0.count) }
            b.buildEndsAt = t0.addingTimeInterval(600)
        }
        g.town.nextBuildingID += 1
        g.town.buildings.append(b)
    }

    func testANewGameAsksForTheFirstCottage() {
        XCTAssertEqual(game().goal, Goal(line: .bakersCottage, step: .putDown(.cottage, cottage: 1)))
    }

    func testAnOpenBlueprintNamesItsNextPart() {
        var g = game()
        g.town.buildings = [Building(id: 1, kind: .cottage, origin: Coord(0, 0))]
        XCTAssertEqual(g.goal, Goal(line: .bakersCottage, step: .make(wall)))
        g.board[Coord(0, 0)] = .item(foundation)
        XCTAssertEqual(g.goal.step, .send(foundation), "a part on the board goes before one to make")
        g.storage = [wall]
        XCTAssertEqual(g.goal.step, .putIn(wall, .cottage), "a part in storage goes before one on the board")
        g.town.buildings[0].parts = [wall, wall]
        XCTAssertEqual(g.goal.step, .send(foundation), "a stored part the blueprint has enough of does not count")
    }

    func testEachCottageBlueprintShowsItsOwnLine() {
        for (finished, line) in [(0, PosterLine.bakersCottage), (1, .shopCottage), (2, .gardener)] {
            var g = game(Array(repeating: .cottage, count: finished))
            g.town.buildings.append(Building(id: 9, kind: .cottage, origin: Coord(0, 0)))
            XCTAssertEqual(g.goal.line, line)
        }
        var fourth = game(.cottage, .cottage, .cottage)
        fourth.town.buildings.append(Building(id: 9, kind: .cottage, origin: Coord(0, 0)))
        XCTAssertEqual(fourth.goal, Goal(line: nil, step: .make(wall)), "a fourth cottage keeps no line")
    }

    func testACottageBeingBuiltLeavesTheNextOneItsOwnLine() {
        var g = game(.cottage)
        add(.cottage, finished: false, to: &g)
        g.town.buildings.append(Building(id: 9, kind: .cottage, origin: Coord(0, 0)))
        XCTAssertEqual(g.goal.line, .gardener)
    }

    func testTheWarehouseAndTownHallBlueprintsShowTheirLines() {
        for (kind, line) in [(BuildingKind.warehouse, PosterLine.warehouse), (.townhall, .townHall)] {
            var g = game(.cottage)
            g.town.buildings.append(Building(id: 9, kind: kind, origin: Coord(0, 0)))
            XCTAssertEqual(g.goal, Goal(line: line, step: .make(wall)))
        }
    }

    func testLinesComeInPrintedOrderPastTheOnesBeingBuilt() {
        var g = game(.cottage)
        XCTAssertEqual(g.goal, Goal(line: .shopCottage, step: .putDown(.cottage, cottage: 2)))
        add(.cottage, finished: false, to: &g)
        XCTAssertEqual(g.goal, Goal(line: .bread, step: .make(oven)), "line 2 is being built, so line 3 is next")
        g.board[Coord(0, 0)] = .item(oven)
        XCTAssertEqual(g.goal.step, .send(oven))
        g.storage = [oven]
        XCTAssertEqual(g.goal.step, .place(oven))
    }

    func testBreadWaitsForTheFlourSackOnTheBoard() {
        var g = game(.cottage, .cottage)
        for c in Board.allCoords where g.board[c] == .generator(Generator(chain: .bakery)) { g.board[c] = nil }
        g.pendingGenerators = [.bakery]
        XCTAssertEqual(g.goal, Goal(line: .gardener, step: .putDown(.cottage, cottage: 3)))
    }

    func testTheWarehouseIsBoughtBeforeLevel2AndFreeAfter() {
        var early = game(.cottage, .cottage, .oven)
        add(.cottage, finished: false, to: &early)
        XCTAssertEqual(early.goal, Goal(line: .warehouse, step: .getBlueprint(.warehouse, price: 120, freeAtLevel: 2)))
        let later = game(.cottage, .cottage, .cottage, .oven, .parkbed)
        XCTAssertEqual(later.goal, Goal(line: .warehouse, step: .putDown(.warehouse, cottage: nil)))
    }

    func testAParkBedComesFromTheFlowerBasket() {
        XCTAssertEqual(game(.cottage, .cottage, .cottage, .oven).goal, Goal(line: .park, step: .make(bed)))
    }

    func testTheTownHallIsBoughtAtLevel2AndFreeAtLevel3() {
        let level2 = game(.cottage, .cottage, .cottage, .oven, .parkbed, .warehouse)
        XCTAssertEqual(level2.goal, Goal(line: .townHall, step: .getBlueprint(.townhall, price: 300, freeAtLevel: 3)))
        let level3 = game(.cottage, .cottage, .cottage, .oven, .parkbed, .parkbed, .warehouse)
        XCTAssertEqual(level3.goal, Goal(line: .townHall, step: .putDown(.townhall, cottage: nil)))
    }

    func testWithOnlyBuildsLeftTheCardWaitsForTheFirstOne() {
        var g = game(.cottage, .cottage, .cottage, .oven, .parkbed, .warehouse)
        add(.townhall, finished: false, to: &g)
        XCTAssertEqual(g.goal, Goal(line: .townHall, step: .wait(.townhall, endsAt: t0.addingTimeInterval(600))))
        g.town.buildings[g.town.buildings.count - 1].buildEndsAt = nil
        XCTAssertEqual(g.goal.step, .wait(.townhall, endsAt: nil), "waiting for a builder")
    }

    func testAllLinesTrueShowsThePointsThenPlainCottages() {
        let level2 = game(.cottage, .cottage, .cottage, .oven, .parkbed, .warehouse, .townhall)
        XCTAssertEqual(level2.goal, Goal(line: nil, step: .reachTopLevel(points: 5)))
        let level3 = game(.cottage, .cottage, .cottage, .oven, .parkbed, .parkbed, .warehouse, .townhall)
        XCTAssertEqual(level3.goal, Goal(line: nil, step: .putDown(.cottage, cottage: nil)))
    }

    func testTheGoalNamesAPieceWhenOnlyAWaitingGeneratorIsLeft() {
        var g = game(.cottage, .cottage, .cottage, .parkbed, .warehouse, .townhall)
        for c in Board.allCoords where g.board[c] == .generator(Generator(chain: .bakery)) { g.board[c] = nil }
        g.pendingGenerators = [.bakery]
        XCTAssertEqual(g.goal, Goal(line: .bread, step: .make(oven)))
    }
}
