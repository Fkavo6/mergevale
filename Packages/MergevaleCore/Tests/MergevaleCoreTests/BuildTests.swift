import XCTest
@testable import MergevaleCore

final class BuildTests: XCTestCase {
    let t0 = Date(timeIntervalSinceReferenceDate: 800_000_000)

    func cottageParts() -> [Item] {
        Catalog.building(.cottage).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
    }

    func testBuildTimes() {
        XCTAssertEqual(Catalog.building(.cottage).buildSeconds, 15 * 60)
        XCTAssertEqual(Catalog.building(.warehouse).buildSeconds, 60 * 60)
        XCTAssertEqual(Catalog.building(.oven).buildSeconds, 0)
        XCTAssertEqual(Economy.startingBuilders, 1)
    }

    func testABuildingsStateFollowsItsPartsAndTimer() {
        var b = Building(id: 1, kind: .cottage, origin: Coord(0, 0))
        XCTAssertEqual(b.buildState, .blueprint)
        b.parts = cottageParts()
        XCTAssertTrue(b.hasAllParts)
        XCTAssertEqual(b.buildState, .waitingForBuilder)
        b.buildEndsAt = t0
        XCTAssertEqual(b.buildState, .beingBuilt(endsAt: t0))
        b.isFinished = true
        XCTAssertEqual(b.buildState, .finished)
    }

    func testAFullBuildingIsNotTheBlueprint() {
        var g = GameState()
        var full = Building(id: 1, kind: .cottage, origin: Coord(0, 0))
        full.parts = cottageParts()
        g.town.buildings = [full]
        g.town.nextBuildingID = 2
        XCTAssertNil(g.town.blueprint)
        XCTAssertNil(g.nextNeededPart)
        XCTAssertEqual(g.placeBlueprint(.cottage, at: Coord(4, 0)), .placed(id: 2), "the next blueprint can go down")
        XCTAssertEqual(g.town.blueprint?.id, 2)
    }

    func testOnlyATrueBlueprintCanBeRemoved() {
        var g = GameState()
        var full = Building(id: 1, kind: .cottage, origin: Coord(0, 0))
        full.parts = cottageParts()
        g.town.buildings = [full]
        XCTAssertEqual(g.removeBlueprint(1), .noSuchBlueprint)
        XCTAssertEqual(g.town.buildings.count, 1)
    }
}
