import XCTest
@testable import MergevaleCore

final class ParkBedTests: XCTestCase {
    let t0 = Date(timeIntervalSinceReferenceDate: 800_000_000)
    let parkBed = Item(chain: .garden, tier: 6)

    func finishedCottage(id: Int, at origin: Coord) -> Building {
        var b = Building(id: id, kind: .cottage, origin: origin)
        b.parts = Catalog.building(.cottage).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
        b.isFinished = true
        b.earningSince = t0
        return b
    }

    /// A new game with the Flour sack on the board, `cottages` finished cottages along the top rows, its milestones
    /// handed out, and `parkBeds` Park beds in storage.
    func game(cottages: Int, parkBeds: Int = 1) -> GameState {
        var g = GameState.newGame()
        g.board[Coord(2, 7)] = .generator(Generator(chain: .bakery))
        for i in 0..<cottages {
            g.town.buildings.append(finishedCottage(id: i + 1, at: Coord((i % 4) * 2, (i / 4) * 2)))
        }
        g.town.nextBuildingID = cottages + 1
        g.catchUp(now: t0)
        g.storage = Array(repeating: parkBed, count: parkBeds)
        return g
    }

    func testTheParkBedPieceBecomesAParkBedOnTheTown() {
        XCTAssertEqual(Catalog.producerBuilding(for: parkBed), .parkbed)
        XCTAssertNil(Catalog.producerBuilding(for: Item(chain: .garden, tier: 5)), "below the top tier")
        XCTAssertEqual(Catalog.producerBuilding(for: Item(chain: .bakery, tier: 6)), .oven, "the oven is unchanged")
        XCTAssertNil(Catalog.producerBuilding(for: Item(chain: .lumber, tier: 6)), "a part goes into a blueprint")
    }

    func testAParkBedPlacedAsDecorIsFinishedAndRaisesCharm() {
        var g = game(cottages: 3)  // 6 points: level 2, told already
        XCTAssertEqual(g.townLevel.charm, 0)
        guard case .decorPlaced(let id, let news) = g.placeProducer(fromStorage: 0, at: Coord(7, 8), now: t0) else {
            return XCTFail("not placed")
        }
        XCTAssertTrue(news.isEmpty, "11 points is still level 2")
        XCTAssertEqual(g.storage, [])
        let bed = g.town.building(id: id)
        XCTAssertEqual(bed?.kind, .parkbed)
        XCTAssertEqual(bed?.origin, Coord(7, 8))
        XCTAssertEqual(bed?.isFinished, true)
        XCTAssertEqual(bed?.parts, [parkBed])
        XCTAssertEqual(g.townLevel.charm, 5)
        XCTAssertEqual(g.townLevel.points, 11)
    }

    func testAParkBedThatReachesALevelBringsTheLevelNews() {
        var g = game(cottages: 6)  // 12 points: level 2
        guard case .decorPlaced(_, let news) = g.placeProducer(fromStorage: 0, at: Coord(7, 8), now: t0) else {
            return XCTFail("not placed")
        }
        XCTAssertEqual(news.levels, [3], "17 points")
        XCTAssertEqual(news.unlocked, [.townhall])
        XCTAssertEqual(g.levelReached, 3)
        XCTAssertTrue(g.catchUp(now: t0).isEmpty, "told once")
    }

    func testAParkBedThatReachesALevelFillsEnergy() {
        var g = game(cottages: 6)  // 12 points: level 2, energy on
        g.energy = Energy(points: 7, countedSince: t0)
        guard case .decorPlaced(_, let news) = g.placeProducer(fromStorage: 0, at: Coord(7, 8), now: t0) else {
            return XCTFail("not placed")
        }
        XCTAssertTrue(news.energyRefilled)
        XCTAssertEqual(g.energy?.points, 100)
    }

    func testAnyNumberOfParkBedsFitOneTileEach() {
        var g = game(cottages: 3, parkBeds: 3)
        for (n, tile) in [Coord(7, 8), Coord(7, 9), Coord(6, 9)].enumerated() {
            guard case .decorPlaced = g.placeProducer(fromStorage: 0, at: tile, now: t0) else { return XCTFail("bed \(n)") }
        }
        XCTAssertEqual(g.townLevel.charm, 15)
        XCTAssertEqual(g.town.buildings.filter { $0.kind == .parkbed }.count, 3)
    }

    func testAParkBedDoesNotGoOnARoadABuildingOrOffTheGrid() {
        var g = game(cottages: 3)
        XCTAssertEqual(g.placeProducer(fromStorage: 0, at: Coord(3, 8), now: t0), .doesNotFit, "road")
        XCTAssertEqual(g.placeProducer(fromStorage: 0, at: Coord(1, 1), now: t0), .doesNotFit, "a cottage")
        XCTAssertEqual(g.placeProducer(fromStorage: 0, at: Coord(8, 0), now: t0), .doesNotFit, "off the grid")
        XCTAssertEqual(g.storage, [parkBed], "nothing changed")
    }

    func testAParkBedMakesNothingAndMovingItKeepsItsCharm() {
        var g = game(cottages: 3)
        guard case .decorPlaced(let id, _) = g.placeProducer(fromStorage: 0, at: Coord(7, 8), now: t0) else {
            return XCTFail("not placed")
        }
        XCTAssertEqual(g.amountWaiting(in: id, now: t0.addingTimeInterval(86_400)), 0)
        XCTAssertEqual(g.collect(from: id, now: t0.addingTimeInterval(86_400)), .nothingToCollect)
        XCTAssertEqual(g.moveBuilding(id, to: Coord(0, 9), now: t0), .moved)
        XCTAssertEqual(g.townLevel.charm, 5)
    }

    func testTheOvenStillPlacesAsBefore() {
        var g = game(cottages: 1, parkBeds: 0)
        g.storage = [Item(chain: .bakery, tier: 6)]
        XCTAssertEqual(g.placeProducer(fromStorage: 0, at: Coord(7, 8), now: t0), .placed(id: 2))
    }

    func testADecorParkBedReadsBackFromASave() throws {
        var g = game(cottages: 3)
        _ = g.placeProducer(fromStorage: 0, at: Coord(7, 8), now: t0)
        XCTAssertEqual(try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(g)), g)
    }
}
