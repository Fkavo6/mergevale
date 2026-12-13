import XCTest
@testable import MergevaleCore

final class TownLevelTests: XCTestCase {
    /// A finished building of `kind` at `origin`, with every part in.
    func finished(_ kind: BuildingKind, id: Int, at origin: Coord) -> Building {
        var b = Building(id: id, kind: kind, origin: origin)
        b.parts = Catalog.building(kind).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
        b.isFinished = true
        return b
    }

    /// A town with `cottages` finished cottages along the top rows and `parkBeds` Park beds placed as decor on row 9.
    func town(cottages: Int, parkBeds: Int = 0) -> Town {
        var buildings: [Building] = []
        for i in 0..<cottages {
            buildings.append(finished(.cottage, id: buildings.count + 1, at: Coord((i % 4) * 2, (i / 4) * 2)))
        }
        for i in 0..<parkBeds {
            buildings.append(finished(.parkbed, id: buildings.count + 1, at: Coord(i, 9)))
        }
        return Town(roads: [], buildings: buildings, nextBuildingID: buildings.count + 1)
    }

    func testANewTownIsLevel1WithNoPoints() {
        let level = TownLevel(town: Town())
        XCTAssertEqual(level.residents, 0)
        XCTAssertEqual(level.charm, 0)
        XCTAssertEqual(level.points, 0)
        XCTAssertEqual(level.level, 1)
        XCTAssertEqual(level.nextLevelPoints, 6)
        XCTAssertEqual(TownLevel.topLevel, 3)
    }

    func testEachFinishedCottageBringsTwoResidents() {
        let level = TownLevel(town: town(cottages: 2))
        XCTAssertEqual(level.residents, 4)
        XCTAssertEqual(level.points, 4)
        XCTAssertEqual(level.level, 1)
    }

    func testEachParkBedBringsFiveCharm() {
        let level = TownLevel(town: town(cottages: 1, parkBeds: 2))
        XCTAssertEqual(level.charm, 10)
        XCTAssertEqual(level.points, 12)
    }

    func testLevelsStartAt6And16Points() {
        XCTAssertEqual(TownLevel(town: town(cottages: 2, parkBeds: 0)).level, 1, "4 points")
        XCTAssertEqual(TownLevel(town: town(cottages: 3)).level, 2, "6 points")
        XCTAssertEqual(TownLevel(town: town(cottages: 3)).nextLevelPoints, 16)
        XCTAssertEqual(TownLevel(town: town(cottages: 3, parkBeds: 1)).level, 2, "11 points")
        XCTAssertEqual(TownLevel(town: town(cottages: 3, parkBeds: 2)).level, 3, "16 points")
        XCTAssertNil(TownLevel(town: town(cottages: 3, parkBeds: 2)).nextLevelPoints, "the top level")
        XCTAssertEqual(TownLevel(town: town(cottages: 8)).level, 3, "16 points from cottages alone")
    }

    func testOnlyFinishedCottagesCount() {
        var t = town(cottages: 1)
        var blueprint = Building(id: 2, kind: .cottage, origin: Coord(4, 4))
        blueprint.parts = [Item(chain: .lumber, tier: 6)]
        var full = Building(id: 3, kind: .cottage, origin: Coord(4, 6))
        full.parts = Catalog.building(.cottage).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
        full.buildEndsAt = Date(timeIntervalSinceReferenceDate: 800_000_000)
        t.buildings += [blueprint, full]
        XCTAssertEqual(TownLevel(town: t).residents, 2, "a blueprint and a cottage being built have no residents yet")
    }

    func testAParkBedInsideATownHallIsAPartNotCharm() {
        var t = town(cottages: 0)
        t.buildings.append(finished(.townhall, id: 1, at: Coord(0, 0)))
        t.nextBuildingID = 2
        XCTAssertEqual(TownLevel(town: t).charm, 0)
    }

    func testTheGameStateReadsItsTownsLevel() {
        var g = GameState()
        g.town = town(cottages: 3)
        XCTAssertEqual(g.townLevel.level, 2)
        XCTAssertEqual(g.townLevel, TownLevel(town: g.town))
    }

    // MARK: Level news

    let t0 = Date(timeIntervalSinceReferenceDate: 800_000_000)
    let flowerBasket = Occupant.generator(Generator(chain: .garden))

    /// A new game with the Flour sack already on the board at (2,7) and `cottages` finished cottages along the top rows.
    func game(cottages: Int) -> GameState {
        var g = GameState.newGame()
        g.board[Coord(2, 7)] = .generator(Generator(chain: .bakery))
        g.town = town(cottages: cottages)
        g.town.roads = Economy.startingRoad
        return g
    }

    func testReachingLevel2IsToldOnceAndBringsTheFlowerBasket() {
        var g = game(cottages: 3)
        XCTAssertEqual(g.levelReached, 1)
        let news = g.catchUp(now: t0)
        XCTAssertEqual(news.milestones.levels, [2])
        XCTAssertEqual(g.levelReached, 2)
        XCTAssertEqual(news.milestones.landed, [GeneratorLanding(chain: .garden, at: Coord(3, 7))],
                       "nearest (3,8), which holds the Clay pit; (2,7) holds the Flour sack")
        XCTAssertEqual(g.board[Coord(3, 7)], flowerBasket)
        XCTAssertTrue(g.catchUp(now: t0).isEmpty, "only once")
    }

    func testBelowLevel2ThereIsNoLevelNewsAndNoFlowerBasket() {
        var g = game(cottages: 2)
        g.energy = Energy.full(at: t0)
        XCTAssertTrue(g.catchUp(now: t0).isEmpty)
        XCTAssertFalse(g.hasGenerator(.garden))
        XCTAssertEqual(g.levelReached, 1)
    }

    func testOneCatchUpCanCrossTwoLevels() {
        var g = game(cottages: 8)
        let news = g.catchUp(now: t0)
        XCTAssertEqual(news.milestones.levels, [2, 3], "each level crossed, lowest first")
        XCTAssertEqual(g.levelReached, 3)
        XCTAssertEqual(news.milestones.landed.map(\.chain), [.garden])
    }

    func testOnAFullBoardTheFlowerBasketWaits() {
        var g = game(cottages: 3)
        for c in Board.allCoords where g.board[c] == nil { g.board[c] = .item(Item(chain: .stone, tier: 1)) }
        let news = g.catchUp(now: t0)
        XCTAssertEqual(news.milestones.levels, [2])
        XCTAssertEqual(news.milestones.landed, [])
        XCTAssertEqual(news.milestones.waiting, [.garden])
        XCTAssertEqual(g.pendingGenerators, [.garden])
        XCTAssertTrue(g.catchUp(now: t0).isEmpty, "waiting counts as having it")
    }

    func testTheFlourSackAndTheFlowerBasketCanArriveTogether() {
        var g = game(cottages: 3)
        g.board[Coord(2, 7)] = nil  // like a 2A save: finished cottages and no Flour sack yet
        let news = g.catchUp(now: t0)
        XCTAssertEqual(news.milestones.landed, [
            GeneratorLanding(chain: .bakery, at: Coord(2, 7)),
            GeneratorLanding(chain: .garden, at: Coord(3, 7)),
        ])
    }
}
