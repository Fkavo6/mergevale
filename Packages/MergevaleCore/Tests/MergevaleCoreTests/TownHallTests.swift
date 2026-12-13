import XCTest
@testable import MergevaleCore

final class TownHallTests: XCTestCase {
    let t0 = Date(timeIntervalSinceReferenceDate: 800_000_000)
    let wall = Item(chain: .lumber, tier: 6)
    let foundation = Item(chain: .stone, tier: 6)
    let roof = Item(chain: .roofing, tier: 6)
    let parkBed = Item(chain: .garden, tier: 6)

    func parts(_ kind: BuildingKind) -> [Item] {
        Catalog.building(kind).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
    }

    /// A building of `kind` at `origin` with every part in. Finished when `finished`; otherwise waiting for a builder.
    func building(_ kind: BuildingKind, id: Int, at origin: Coord, finished: Bool = false) -> Building {
        var b = Building(id: id, kind: kind, origin: origin)
        b.parts = parts(kind)
        b.isFinished = finished
        if finished { b.earningSince = t0 }
        return b
    }

    /// A town with a finished cottage at (1,8) (so later cottages take their full time), the Flour sack handed out, and
    /// `extra` buildings after it, ids from 2.
    func game(_ extra: [Building] = []) -> GameState {
        var g = GameState()
        g.town.buildings = [building(.cottage, id: 1, at: Coord(1, 8), finished: true)] + extra
        g.town.nextBuildingID = (g.town.buildings.map(\.id).max() ?? 0) + 1
        g.ownedBlueprints = [.warehouse, .townhall]
        return g
    }

    // MARK: The second builder

    func testAFinishedTownHallGivesASecondBuilder() {
        XCTAssertEqual(game().builderCount, 1)
        XCTAssertEqual(game([building(.townhall, id: 2, at: Coord(0, 0))]).builderCount, 1, "waiting for a builder")
        XCTAssertEqual(game([building(.townhall, id: 2, at: Coord(0, 0), finished: true)]).builderCount, 2)
    }

    func testTheTownHallTakesFourHours() {
        var g = game([building(.townhall, id: 2, at: Coord(0, 0))])
        g.catchUp(now: t0)
        XCTAssertEqual(g.town.building(id: 2)?.buildState, .beingBuilt(endsAt: t0.addingTimeInterval(14_400)))
    }

    func testBuildingsWaitingForTheTownHallStartTogetherTheMomentItFinishes() {
        var g = game([building(.townhall, id: 2, at: Coord(0, 0))])
        g.catchUp(now: t0)
        g.town.buildings += [building(.cottage, id: 3, at: Coord(4, 0)), building(.cottage, id: 4, at: Coord(4, 2))]
        g.town.nextBuildingID = 5
        let hallEnds = t0.addingTimeInterval(14_400)
        XCTAssertEqual(g.catchUp(now: hallEnds.addingTimeInterval(-1)).finished, [])
        XCTAssertEqual(g.town.building(id: 3)?.buildState, .waitingForBuilder)
        XCTAssertEqual(g.town.building(id: 4)?.buildState, .waitingForBuilder)

        // The app was closed: the Town Hall finished at hallEnds, its builder and the new one both started then.
        let news = g.catchUp(now: hallEnds.addingTimeInterval(60))
        XCTAssertEqual(news.finished, [2])
        XCTAssertEqual(g.builderCount, 2)
        XCTAssertEqual(g.town.building(id: 3)?.buildState, .beingBuilt(endsAt: hallEnds.addingTimeInterval(900)))
        XCTAssertEqual(g.town.building(id: 4)?.buildState, .beingBuilt(endsAt: hallEnds.addingTimeInterval(900)),
                       "the second builder starts at the Town Hall's finish, not when the app noticed")
    }

    func testATownHallFinishingWhileClosedLetsTwoBuildsFinishInTheSameCatchUp() {
        var g = game([building(.townhall, id: 2, at: Coord(0, 0))])
        g.catchUp(now: t0)
        g.town.buildings += [building(.cottage, id: 3, at: Coord(4, 0)), building(.cottage, id: 4, at: Coord(4, 2))]
        g.town.nextBuildingID = 5
        let hallEnds = t0.addingTimeInterval(14_400)
        let news = g.catchUp(now: hallEnds.addingTimeInterval(1000))
        XCTAssertEqual(news.finished, [2, 3, 4], "both cottages end at hallEnds + 900; equal ends go by id")
        XCTAssertEqual(g.town.building(id: 3)?.earningSince, hallEnds.addingTimeInterval(900))
        XCTAssertEqual(g.town.building(id: 4)?.earningSince, hallEnds.addingTimeInterval(900))
    }

    func testWithTwoBuildersTheShorterBuildFinishesFirstWhateverItsId() {
        var g = game([building(.townhall, id: 2, at: Coord(0, 0), finished: true)])
        g.town.buildings += [building(.warehouse, id: 3, at: Coord(4, 0)), building(.cottage, id: 4, at: Coord(4, 3))]
        g.town.nextBuildingID = 5
        g.catchUp(now: t0)
        XCTAssertEqual(g.buildersBusy, 2, "both start at once")
        XCTAssertEqual(g.catchUp(now: t0.addingTimeInterval(7200)).finished, [4, 3], "the cottage (15 min) before the Warehouse (1 h)")
    }

    func testTwoBuildersFreedAtTheSameMomentStartTwoWaitingBuildings() {
        var g = game([building(.townhall, id: 2, at: Coord(0, 0), finished: true)])
        g.town.buildings += [building(.cottage, id: 3, at: Coord(4, 0)), building(.cottage, id: 4, at: Coord(6, 0))]
        g.town.nextBuildingID = 5
        g.catchUp(now: t0)
        g.town.buildings += [building(.cottage, id: 5, at: Coord(4, 2)), building(.cottage, id: 6, at: Coord(6, 2))]
        g.town.nextBuildingID = 7
        g.catchUp(now: t0.addingTimeInterval(60))
        XCTAssertEqual(g.town.building(id: 5)?.buildState, .waitingForBuilder)
        let news = g.catchUp(now: t0.addingTimeInterval(901))
        XCTAssertEqual(news.finished, [3, 4])
        XCTAssertEqual(g.town.building(id: 5)?.buildState, .beingBuilt(endsAt: t0.addingTimeInterval(1800)))
        XCTAssertEqual(g.town.building(id: 6)?.buildState, .beingBuilt(endsAt: t0.addingTimeInterval(1800)))
    }

    // MARK: Parts

    func testTheTownHallsNextPartsAreWallsFoundationsRoofsThenTheParkBed() {
        var g = game()
        g.storage = parts(.townhall)
        guard case .placed(let id) = g.placeBlueprint(.townhall, at: Coord(0, 0)) else { return XCTFail() }
        var order: [Item] = []
        while let next = g.nextNeededPart {
            order.append(next)
            guard let index = g.storage.firstIndex(of: next) else { return XCTFail("\(next) is not in storage") }
            if case .allPartsIn(let doneID, _) = g.addPart(fromStorage: index, now: t0) { XCTAssertEqual(doneID, id) }
        }
        XCTAssertEqual(order, [wall, wall, wall, wall, foundation, foundation, foundation, roof, roof, parkBed])
        XCTAssertEqual(g.town.building(id: id)?.buildState, .beingBuilt(endsAt: t0.addingTimeInterval(14_400)))
    }

    func testAParkBedGoesIntoTheTownHallAsAPartOnce() {
        var g = game()
        g.storage = [parkBed, parkBed]
        _ = g.placeBlueprint(.townhall, at: Coord(0, 0))
        XCTAssertEqual(g.addPart(fromStorage: 0, now: t0), .added(parkBed), "parts go in any order")
        XCTAssertEqual(g.addPart(fromStorage: 0, now: t0), .notNeeded(parkBed), "the Town Hall has all its Park beds")
        XCTAssertEqual(g.storage, [parkBed])
    }

    func testACottageOrWarehouseBlueprintTakesNoParkBed() {
        for kind in [BuildingKind.cottage, .warehouse] {
            var g = game()
            g.storage = [parkBed]
            _ = g.placeBlueprint(kind, at: Coord(0, 0))
            XCTAssertEqual(g.addPart(fromStorage: 0, now: t0), .notNeeded(parkBed), "\(kind)")
            XCTAssertEqual(Catalog.building(kind).needed(parkBed), 0, "\(kind) never uses one")
        }
    }

    func testABreadBasketDropsFlowersWhileTheTownHallNeedsItsParkBed() {
        var g = game()
        g.storage = parts(.townhall).filter { $0 != parkBed }
        _ = g.placeBlueprint(.townhall, at: Coord(0, 0))
        while !g.storage.isEmpty { _ = g.addPart(fromStorage: 0, now: t0) }
        XCTAssertEqual(g.nextNeededPart, parkBed)
        g.board[Coord(0, 0)] = .basket(Basket())
        var rng = SeededRNG(seed: 1)
        XCTAssertEqual(g.tap(Coord(0, 0), now: .distantPast, rng: &rng), .spawned(at: Coord(1, 0), item: Item(chain: .garden, tier: 2)))
    }

    func testAFinishedTownHallMakesNothingAndReadsBackFromASave() throws {
        var g = game([building(.townhall, id: 2, at: Coord(0, 0), finished: true)])
        XCTAssertEqual(g.collect(from: 2, now: t0.addingTimeInterval(86_400)), .nothingToCollect)
        let decoded = try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(g))
        XCTAssertEqual(decoded, g)
    }

    // MARK: Saves and a full storage

    func testATownHallBlueprintHoldingOnlyItsParkBedReadsBackFromASave() throws {
        var hall = Building(id: 2, kind: .townhall, origin: Coord(0, 0))
        hall.parts = [parkBed]
        var g = game([hall])
        let decoded = try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(g))
        XCTAssertEqual(decoded, g)
        XCTAssertEqual(decoded.town.building(id: 2)?.buildState, .blueprint)
        XCTAssertEqual(decoded.nextNeededPart, wall, "walls first, whatever is already in")
        XCTAssertEqual(g.removeBlueprint(2), .hasParts)
    }

    /// With storage full, a piece the open blueprint still needs (more than storage already holds of it) is still sent,
    /// so a full storage of other parts can never strand a blueprint that cannot be removed.
    func testAFullStorageStillTakesAPieceTheOpenBlueprintNeeds() {
        var hall = Building(id: 2, kind: .townhall, origin: Coord(0, 0))
        hall.parts = parts(.townhall).filter { $0 != parkBed }
        var g = game([hall])
        g.storage = Array(repeating: wall, count: g.storageCapacity)
        g.board[Coord(0, 0)] = .item(parkBed)
        g.board[Coord(1, 0)] = .item(parkBed)
        g.board[Coord(2, 0)] = .item(roof)
        XCTAssertEqual(g.sendToTown(from: Coord(2, 0)), .storageFull, "a Roof the Town Hall no longer needs")
        XCTAssertEqual(g.sendToTown(from: Coord(0, 0)), .sent(parkBed), "the Park bed it still needs")
        XCTAssertEqual(g.storage.count, g.storageCapacity + 1)
        XCTAssertEqual(g.sendToTown(from: Coord(1, 0)), .storageFull, "storage already holds the one it needs")
    }

    /// The exception lets storage go one over its size, never more: the next needed part waits until the first goes in.
    func testAFullStorageTakesOnlyOneNeededPieceOverItsSize() throws {
        let oven = Item(chain: .bakery, tier: 6)
        var hall = Building(id: 2, kind: .townhall, origin: Coord(0, 0))
        hall.parts = [wall]
        var g = game([hall])
        g.storage = Array(repeating: oven, count: g.storageCapacity)
        g.board[Coord(0, 0)] = .item(wall)
        g.board[Coord(1, 0)] = .item(foundation)
        XCTAssertEqual(g.sendToTown(from: Coord(0, 0)), .sent(wall))
        XCTAssertEqual(g.storage.count, g.storageCapacity + 1)
        XCTAssertEqual(
            try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(g)), g,
            "a save holding one over reads back whole"
        )
        XCTAssertEqual(g.sendToTown(from: Coord(1, 0)), .storageFull, "already one over")
        _ = g.addPart(fromStorage: g.storage.count - 1, now: t0)
        XCTAssertEqual(g.sendToTown(from: Coord(1, 0)), .sent(foundation), "room for one over again")
    }
}
