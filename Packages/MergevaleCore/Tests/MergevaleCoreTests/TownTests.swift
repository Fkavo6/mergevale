import XCTest
@testable import MergevaleCore

final class TownTests: XCTestCase {
    private func town(roads: Set<Coord> = [], buildings: [Building] = []) -> Town {
        Town(roads: roads, roadStock: 0, buildings: buildings, nextBuildingID: 100)
    }

    func testNewTownHasTheStartingRoadAndNothingElse() {
        let t = Town()
        XCTAssertEqual(t.roads, Economy.startingRoad)
        XCTAssertEqual(t.roadStock, 0)
        XCTAssertTrue(t.buildings.isEmpty)
        XCTAssertNil(t.blueprint)
        XCTAssertEqual(Town.width, 8)
        XCTAssertEqual(Town.height, 10)
        XCTAssertEqual(Town.allCoords.count, 80)
    }

    func testBuildingCoversItsFootprint() {
        let b = Building(id: 1, kind: .cottage, origin: Coord(4, 2))
        XCTAssertEqual(Set(b.tiles), [Coord(4, 2), Coord(5, 2), Coord(4, 3), Coord(5, 3)])
        XCTAssertTrue(b.covers(Coord(5, 3)))
        XCTAssertFalse(b.covers(Coord(6, 3)))
        XCTAssertEqual(town(buildings: [b]).building(at: Coord(5, 2))?.id, 1)
        XCTAssertNil(town(buildings: [b]).building(at: Coord(0, 0)))
    }

    func testFitsOnlyOnEmptyTilesInsideTheGrid() {
        let other = Building(id: 1, kind: .cottage, origin: Coord(0, 0))
        let t = town(roads: [Coord(5, 5)], buildings: [other])
        XCTAssertTrue(t.fits(.cottage, at: Coord(2, 0)))
        XCTAssertFalse(t.fits(.cottage, at: Coord(1, 0)), "overlaps the other cottage")
        XCTAssertFalse(t.fits(.cottage, at: Coord(4, 4)), "covers a road")
        XCTAssertFalse(t.fits(.cottage, at: Coord(7, 0)), "runs off the right edge")
        XCTAssertFalse(t.fits(.cottage, at: Coord(0, 9)), "runs off the bottom edge")
        XCTAssertFalse(t.fits(.cottage, at: Coord(-1, 3)), "starts off the grid")
    }

    func testABuildingFitsOverItsOwnTilesWhenMoving() {
        let b = Building(id: 7, kind: .cottage, origin: Coord(2, 2))
        let t = town(buildings: [b])
        XCTAssertFalse(t.fits(.cottage, at: Coord(3, 2)))
        XCTAssertTrue(t.fits(.cottage, at: Coord(3, 2), ignoring: 7))
    }

    func testTouchesRoadBySideNotByCorner() {
        let b = Building(id: 1, kind: .cottage, origin: Coord(1, 1))
        XCTAssertTrue(town(roads: [Coord(3, 1)], buildings: [b]).touchesRoad(b), "right side")
        XCTAssertTrue(town(roads: [Coord(1, 3)], buildings: [b]).touchesRoad(b), "below")
        XCTAssertTrue(town(roads: [Coord(0, 2)], buildings: [b]).touchesRoad(b), "left side")
        XCTAssertTrue(town(roads: [Coord(2, 0)], buildings: [b]).touchesRoad(b), "above")
        XCTAssertFalse(town(roads: [Coord(3, 3)], buildings: [b]).touchesRoad(b), "corner only")
        XCTAssertFalse(town(roads: [Coord(0, 0)], buildings: [b]).touchesRoad(b), "corner only")
        XCTAssertFalse(town(roads: [Coord(5, 5)], buildings: [b]).touchesRoad(b))
    }

    func testBlueprintIsTheUnfinishedBuilding() {
        var done = Building(id: 1, kind: .cottage, origin: Coord(0, 0))
        done.isFinished = true
        let open = Building(id: 2, kind: .cottage, origin: Coord(4, 0))
        XCTAssertEqual(town(buildings: [done, open]).blueprint?.id, 2)
        XCTAssertNil(town(buildings: [done]).blueprint)
    }

    func testStillNeedsCountsWhatIsAlreadyIn() {
        var b = Building(id: 1, kind: .cottage, origin: Coord(0, 0))
        let wall = Item(chain: .lumber, tier: 6)
        XCTAssertEqual(b.stillNeeds(wall), 2)
        b.parts = [wall]
        XCTAssertEqual(b.stillNeeds(wall), 1)
        XCTAssertEqual(b.stillNeeds(Item(chain: .stone, tier: 6)), 1)
        XCTAssertEqual(b.stillNeeds(Item(chain: .stone, tier: 5)), 0)
    }
}
