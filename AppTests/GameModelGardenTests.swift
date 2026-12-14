import MergevaleCore
import XCTest
@testable import Mergevale

/// Phase 3B through the model: the Town Hall blueprint, its second builder and its daily gift, and where a Park bed goes.
@MainActor
final class GameModelGardenTests: XCTestCase {
    private var folder: URL!
    private final class Clock {
        var now = Date(timeIntervalSince1970: 3_000_000)
    }
    private let clock = Clock()
    private let parkBed = Item(chain: .garden, tier: 6)
    /// Where the tests put the Town Hall: 3 by 3 from (0,4), clear of the cottages and the road.
    private let hallTile = Coord(0, 4)

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: folder)
    }

    // MARK: Helpers

    private var saveURL: URL { folder.appendingPathComponent("save.json") }

    /// Days start at midnight in GMT+14, as in `GameModelBakeryTests`: the clock's 3,000,000 seconds is 07:20 on 5 Feb
    /// 1970 there, and the next midnight is at 3,060,000.
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 14 * 3600) ?? .gmt
        return calendar
    }

    private func makeModel(_ state: GameState, clockHolds: Bool = false) throws -> GameModel {
        try JSONEncoder().encode(state).write(to: saveURL)
        let clock = self.clock
        return GameModel(saveURL: saveURL, clock: { clock.now }, calendar: calendar, clockHolds: { clockHolds })
    }

    private func saved() throws -> GameState {
        try JSONDecoder().decode(GameState.self, from: Data(contentsOf: saveURL))
    }

    private func parts(_ kind: BuildingKind) -> [Item] {
        Catalog.building(kind).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
    }

    private func finished(_ kind: BuildingKind, id: Int, at origin: Coord) -> Building {
        var b = Building(id: id, kind: kind, origin: origin)
        b.parts = parts(kind)
        b.isFinished = true
        b.earningSince = clock.now
        return b
    }

    /// A new game with `cottages` finished cottages along the top rows (ids from 1), its milestones handed out, so a model
    /// made from it opens with no banner; then `storage` goes into storage.
    private func town(cottages: Int, storage: [Item] = []) -> GameState {
        var g = GameState.newGame()
        for i in 0..<cottages {
            g.town.buildings.append(finished(.cottage, id: i + 1, at: Coord((i % 4) * 2, (i / 4) * 2)))
        }
        g.town.nextBuildingID = cottages + 1
        g.catchUp(now: clock.now)
        g.storage = storage
        return g
    }

    /// Puts a blueprint of `kind` at `origin` and fills it through the core, leaving out the parts in `missing`. Storage is
    /// kept as it was. Returns the blueprint's id.
    @discardableResult
    private func addBlueprint(_ kind: BuildingKind, at origin: Coord, missing: [Item] = [], to g: inout GameState) -> Int {
        let kept = g.storage
        g.ownedBlueprints.insert(kind)
        guard case .placed(let id) = g.placeBlueprint(kind, at: origin) else {
            XCTFail("the \(kind) blueprint did not fit")
            return 0
        }
        var partsIn = parts(kind)
        for item in missing {
            partsIn.remove(at: partsIn.firstIndex(of: item)!)
        }
        g.storage = partsIn
        while !g.storage.isEmpty {
            _ = g.addPart(fromStorage: 0, now: clock.now)
        }
        g.storage = kept
        return id
    }

    /// A level 2 town (3 cottages) with a finished Town Hall at (0,4).
    private func townWithFinishedHall() -> (GameState, Int) {
        var g = town(cottages: 3)
        let id = g.town.nextBuildingID
        g.town.buildings.append(finished(.townhall, id: id, at: hallTile))
        g.town.nextBuildingID += 1
        return (g, id)
    }

    // MARK: Level 3 and the Town Hall blueprint

    func testLevel3FreesTheTownHallBlueprint() throws {
        var g = town(cottages: 7)  // 14 points: level 2
        addBlueprint(.cottage, at: Coord(6, 2), to: &g)  // the eighth, ready in 15 minutes
        let model = try makeModel(g)
        XCTAssertNil(model.notice)
        clock.now = clock.now.addingTimeInterval(901)
        model.catchUp()
        model.closeLevelMoment()
        XCTAssertEqual(model.notice?.text, "Cottage finished! Town level 3! Energy refilled. The Town Hall blueprint is free to build.")
        XCTAssertTrue(try saved().owns(.townhall))
    }

    func testTheTownHallCannotBeBoughtAtLevel1() throws {
        var g = town(cottages: 1)
        g.coins = 1_000
        let model = try makeModel(g)
        model.buyBlueprint(.townhall)
        XCTAssertEqual(model.state.coins, 1_000)
        XCTAssertFalse(model.state.owns(.townhall))
        XCTAssertEqual(model.townMode, .idle)
    }

    // MARK: The Town Hall

    func testTheTownHallFinishingSaysThereIsASecondBuilder() throws {
        var g = town(cottages: 3)
        addBlueprint(.townhall, at: hallTile, to: &g)  // all parts in: 4 hours
        let model = try makeModel(g)
        XCTAssertEqual(model.state.builderCount, 1)
        clock.now = clock.now.addingTimeInterval(4 * 3600 + 1)
        model.catchUp()
        XCTAssertEqual(model.notice?.text, "Town Hall finished! You have a second builder.")
        XCTAssertEqual(model.state.builderCount, 2)
    }

    func testTheSceneIsTheMeadowWhileTheTownHallNeedsItsParkBed() throws {
        var g = town(cottages: 3)
        addBlueprint(.townhall, at: hallTile, missing: [parkBed], to: &g)
        let model = try makeModel(g)
        XCTAssertEqual(model.state.nextNeededPart, parkBed)
        XCTAssertEqual(model.scene, .meadow)
    }

    // MARK: Where a Park bed goes (spec 5.2)

    func testAParkBedTappedOntoGrassIsPlacedAsDecorWithNoBanner() throws {
        let model = try makeModel(town(cottages: 3, storage: [parkBed]))
        model.tapStorage(0)
        XCTAssertEqual(model.townMode, .producer(index: 0))
        model.tapTownTile(Coord(7, 9))
        XCTAssertNil(model.notice, "11 points is still level 2, so there is nothing to tell")
        XCTAssertEqual(model.townMode, .idle)
        XCTAssertEqual(model.state.town.building(at: Coord(7, 9))?.kind, .parkbed)
        XCTAssertEqual(model.state.townLevel.charm, 5)
        XCTAssertEqual(try saved().townLevel.charm, 5)
    }

    func testAParkBedDraggedOntoGrassIsPlacedToo() throws {
        let model = try makeModel(town(cottages: 3, storage: [parkBed]))
        model.dropPart(0, on: Coord(7, 9))
        XCTAssertEqual(model.state.town.building(at: Coord(7, 9))?.kind, .parkbed)
        XCTAssertEqual(model.state.storage, [])
    }

    func testAParkBedThatReachesALevelShowsTheLevelNews() throws {
        let model = try makeModel(town(cottages: 6, storage: [parkBed]))  // 12 points: level 2
        model.tapStorage(0)
        model.tapTownTile(Coord(7, 9))
        model.closeLevelMoment()
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(model.notice?.text, "Town level 3! Energy refilled. The Town Hall blueprint is free to build.")
    }

    func testAParkBedTappedOntoTheTownHallBlueprintGoesInAsItsLastPart() throws {
        var g = town(cottages: 3, storage: [parkBed])
        let id = addBlueprint(.townhall, at: hallTile, missing: [parkBed], to: &g)
        let model = try makeModel(g)
        model.tapStorage(0)
        model.tapTownTile(Coord(1, 5))
        XCTAssertEqual(model.notice?.text, "The Town Hall is being built. Ready in 4 h.")
        XCTAssertEqual(model.state.town.building(id: id)?.buildState, .beingBuilt(endsAt: clock.now.addingTimeInterval(14_400)))
        XCTAssertEqual(model.state.townLevel.charm, 0, "a Park bed in the Town Hall is a part, not Charm")
    }

    func testAParkBedDraggedOntoTheTownHallBlueprintGoesInToo() throws {
        var g = town(cottages: 3, storage: [parkBed])
        let id = addBlueprint(.townhall, at: hallTile, missing: [parkBed, Item(chain: .lumber, tier: 6)], to: &g)
        let model = try makeModel(g)
        model.dropPart(0, on: Coord(2, 6))
        XCTAssertEqual(model.state.town.building(id: id)?.parts.filter { $0 == parkBed }.count, 1)
        XCTAssertNil(model.notice)
    }

    func testAParkBedOnATownHallThatHasItsParkBedIsRefused() throws {
        var g = town(cottages: 3, storage: [parkBed])
        addBlueprint(.townhall, at: hallTile, missing: [Item(chain: .lumber, tier: 6)], to: &g)
        let model = try makeModel(g)
        model.tapStorage(0)
        model.tapTownTile(hallTile)
        XCTAssertEqual(model.notice?.kind, .notAllowed)
        XCTAssertEqual(model.notice?.text, "The Town Hall has all its Park beds.")
        XCTAssertEqual(model.state.storage, [parkBed])
    }

    func testAParkBedOnACottageOrWarehouseBlueprintIsRefused() throws {
        for (kind, text) in [(BuildingKind.cottage, "The cottage does not use Park beds."), (.warehouse, "The Warehouse does not use Park beds.")] {
            var g = town(cottages: 3, storage: [parkBed])
            addBlueprint(kind, at: hallTile, missing: [Item(chain: .roofing, tier: 6)], to: &g)
            let model = try makeModel(g)
            model.tapStorage(0)
            model.tapTownTile(hallTile)
            XCTAssertEqual(model.notice?.kind, .notAllowed)
            XCTAssertEqual(model.notice?.text, text)
            XCTAssertEqual(model.state.storage, [parkBed])
            XCTAssertEqual(model.townMode, .idle)
        }
    }

    func testAParkBedOnARoadOrABuildingDoesNotFit() throws {
        let model = try makeModel(town(cottages: 3, storage: [parkBed]))
        model.tapStorage(0)
        model.tapTownTile(Coord(3, 8))
        XCTAssertEqual(model.notice?.text, "The Park bed does not fit there.")
        XCTAssertEqual(model.townMode, .producer(index: 0), "the pick stays for another tile")
        model.tapTownTile(Coord(1, 1))
        XCTAssertEqual(model.notice?.text, "The Park bed does not fit there.", "a finished cottage")
        model.dropPart(0, on: Coord(-1, 2))
        XCTAssertEqual(model.notice?.text, "The Park bed does not fit there.", "off the grid")
        XCTAssertEqual(model.state.storage, [parkBed])
    }

    // MARK: The daily gift (spec 5.5)

    func testAPartSentOverAFullStorageIsKeptAfterTheAppOpensAgain() throws {
        let wall = Item(chain: .lumber, tier: 6)
        var g = town(cottages: 3)
        _ = addBlueprint(.townhall, at: hallTile, missing: [parkBed], to: &g)
        g.storage = Array(repeating: wall, count: g.storageCapacity)
        g.board[Coord(0, 0)] = .item(parkBed)
        let model = try makeModel(g)
        model.tapCell(Coord(0, 0))
        model.sendSelectedToTown()
        let expected = Array(repeating: wall, count: g.storageCapacity) + [parkBed]
        XCTAssertEqual(model.state.storage, expected)
        let clock = self.clock
        let reopened = GameModel(saveURL: saveURL, clock: { clock.now }, calendar: calendar)
        XCTAssertEqual(reopened.state.storage, expected, "7 of 6 survives the save")
    }

    func testTheTownHallTileSaysItsGiftIsReadyUntilItIsCollected() throws {
        let (g, id) = townWithFinishedHall()
        let model = try makeModel(g)
        let hall = try XCTUnwrap(model.state.town.building(id: id))
        let place = "column \(hall.origin.x + 1), row \(hall.origin.y + 1)"
        XCTAssertEqual(
            TownGridView.tileLabel(hall.origin, building: hall, model: model),
            "Town Hall, gift ready to collect, \(place)"
        )
        model.collectGift()
        XCTAssertEqual(TownGridView.tileLabel(hall.origin, building: hall, model: model), "Town Hall, \(place)")
    }

    func testTheGiftWaitsWhileTheClockHoldsAfterARestart() throws {
        var (g, _) = townWithFinishedHall()
        g.coins = 10
        let model = try makeModel(g, clockHolds: true)
        model.collectGift()
        XCTAssertEqual(model.notice?.text, GameModel.clockHoldsText)
        XCTAssertEqual(model.state.coins, 10, "a gift on the held day and another after the hold would be two")
    }

    func testAFinishedTownHallHasAGiftThatGives25CoinsAndABreadBasket() throws {
        var (g, _) = townWithFinishedHall()
        g.coins = 10
        let model = try makeModel(g)
        XCTAssertTrue(model.giftIsReady)
        model.collectGift()
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(model.notice?.text, "Gift: 25 coins and a bread basket.")
        XCTAssertEqual(model.state.coins, 35)
        XCTAssertEqual(model.state.board[Economy.boardMiddle], .basket(Basket()))
        XCTAssertFalse(model.giftIsReady)
        XCTAssertEqual(try saved().coins, 35)
        XCTAssertNotNil(try saved().lastGiftDay)
    }

    func testTappingTheTownHallCollectsTheGiftThenPicksItUp() throws {
        let (g, id) = townWithFinishedHall()
        let model = try makeModel(g)
        model.tapTownTile(Coord(1, 5))
        XCTAssertEqual(model.notice?.text, "Gift: 25 coins and a bread basket.")
        XCTAssertEqual(model.townMode, .idle)
        model.tapTownTile(Coord(1, 5))
        XCTAssertEqual(model.townMode, .building(id: id), "no gift now, so a tap picks it for moving")
    }

    func testOnAFullBoardTheGiftWaits() throws {
        var (g, _) = townWithFinishedHall()
        for c in Board.allCoords where g.board[c] == nil {
            g.board[c] = .item(Item(chain: .lumber, tier: 1))
        }
        let model = try makeModel(g)
        model.collectGift()
        XCTAssertEqual(model.notice?.kind, .boardFull)
        XCTAssertEqual(model.notice?.text, "The board is full. Make room for the gift.")
        XCTAssertEqual(model.state.coins, 0)
        XCTAssertTrue(model.giftIsReady)
    }

    func testTheNextGiftIsReadyAfterMidnightOnTheModelsCalendar() throws {
        let model = try makeModel(townWithFinishedHall().0)
        model.collectGift()
        clock.now = Date(timeIntervalSince1970: 3_060_000 - 60)
        XCTAssertFalse(model.giftIsReady, "a minute before local midnight is still today")
        clock.now = Date(timeIntervalSince1970: 3_060_000 + 60)
        XCTAssertTrue(model.giftIsReady, "a minute after local midnight is a new day")
    }
}
