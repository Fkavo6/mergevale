import Foundation
import XCTest
@testable import MergevaleCore

final class BlueprintTests: XCTestCase {
    let wall = Item(chain: .lumber, tier: 6)
    let foundation = Item(chain: .stone, tier: 6)
    let roof = Item(chain: .roofing, tier: 6)
    let start = Date(timeIntervalSince1970: 2_000_000)

    /// Finishes a building of `kind` at `origin` by filling it from storage. The blueprint must be allowed.
    func build(_ kind: BuildingKind, at origin: Coord, in g: inout GameState) {
        let spec = Catalog.building(kind)
        g.storage = spec.parts.flatMap { Array(repeating: $0.item, count: $0.count) }
        let id = g.town.nextBuildingID
        XCTAssertEqual(g.placeBlueprint(kind, at: origin), .placed(id: id))
        for _ in 0..<spec.partCount { _ = g.addPart(fromStorage: 0, now: start) }
    }

    func testWarehouseSpecMatchesTheSpec() {
        let w = Catalog.building(.warehouse)
        XCTAssertEqual(w.name, "Warehouse")
        XCTAssertEqual(w.width, 3)
        XCTAssertEqual(w.height, 2)
        XCTAssertEqual(w.parts, [PartNeed(item: wall, count: 4), PartNeed(item: foundation, count: 2), PartNeed(item: roof, count: 1)])
        XCTAssertEqual(w.output, .nothing)
        XCTAssertFalse(w.makesSomething)
        XCTAssertEqual(Economy.warehouseStorage, 10)
    }

    func testAFinishedWarehouseRaisesStorageTo16() {
        var g = GameState.newGame()
        g.ownedBlueprints = [.warehouse]
        XCTAssertEqual(g.storageCapacity, 6)
        build(.warehouse, at: Coord(0, 0), in: &g)
        XCTAssertEqual(g.storageCapacity, 16)
        g.storage = Array(repeating: wall, count: 15)
        g.board[Coord(0, 0)] = .item(roof)
        XCTAssertEqual(g.sendToTown(from: Coord(0, 0)), .sent(roof))
        g.board[Coord(0, 0)] = .item(roof)
        XCTAssertEqual(g.sendToTown(from: Coord(0, 0)), .storageFull, "16 is the limit")
    }

    func testAWarehouseBlueprintDoesNotRaiseStorage() {
        var g = GameState.newGame()
        g.ownedBlueprints = [.warehouse]
        _ = g.placeBlueprint(.warehouse, at: Coord(0, 0))
        XCTAssertEqual(g.storageCapacity, 6)
    }

    func testAWarehouseMakesNothingOverTime() {
        var g = GameState.newGame()
        g.ownedBlueprints = [.warehouse]
        build(.warehouse, at: Coord(0, 0), in: &g)
        let id = g.town.buildings.last!.id
        XCTAssertEqual(g.amountWaiting(in: id, now: start.addingTimeInterval(99 * 3600)), 0)
        XCTAssertEqual(g.collect(from: id, now: start), .nothingToCollect)
    }
}
