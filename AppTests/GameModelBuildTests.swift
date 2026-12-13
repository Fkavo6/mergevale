import MergevaleCore
import XCTest
@testable import Mergevale

/// Builders through the model: the banners for the last part, what a part may be put into, and catching up.
@MainActor
final class GameModelBuildTests: XCTestCase {
    private var folder: URL!
    private final class Clock {
        var now = Date(timeIntervalSince1970: 3_000_000)
    }
    private let clock = Clock()
    private let wall = Item(chain: .lumber, tier: 6)

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: folder)
    }

    // MARK: Helpers

    private var saveURL: URL { folder.appendingPathComponent("save.json") }

    private func makeModel(_ state: GameState) throws -> GameModel {
        try JSONEncoder().encode(state).write(to: saveURL)
        let clock = self.clock
        return GameModel(saveURL: saveURL, clock: { clock.now })
    }

    private func saved() throws -> GameState {
        try JSONDecoder().decode(GameState.self, from: Data(contentsOf: saveURL))
    }

    private func parts(_ kind: BuildingKind) -> [Item] {
        Catalog.building(kind).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
    }

    /// Puts a blueprint of `kind` at `origin` and fills it with `partsIn` parts through the core, at the clock's time. The
    /// parts not put in stay in storage, so the model can put them in. Returns the blueprint's id.
    @discardableResult
    private func addBlueprint(_ kind: BuildingKind, at origin: Coord, partsIn: Int, to g: inout GameState) -> Int {
        g.storage = parts(kind)
        guard case .placed(let id) = g.placeBlueprint(kind, at: origin) else {
            XCTFail("the blueprint did not fit")
            return 0
        }
        for _ in 0..<partsIn { _ = g.addPart(fromStorage: 0, now: clock.now) }
        return id
    }

    /// A new game with its first cottage (id 1) finished at (1, 6), so the next cottage takes its full build time.
    private func gameWithFirstCottage() -> GameState {
        var g = GameState.newGame()
        addBlueprint(.cottage, at: Coord(1, 6), partsIn: 4, to: &g)
        return g
    }

    // MARK: The last part

    func testTheLastPartOfASecondCottageShowsTheBuildBannerAndSavesTheEnd() throws {
        var g = gameWithFirstCottage()
        let id = addBlueprint(.cottage, at: Coord(4, 6), partsIn: 3, to: &g)
        let model = try makeModel(g)
        model.tapStorage(0)
        model.tapTownTile(Coord(4, 6))
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(model.notice?.text, "The cottage is being built. Ready in 15 min.")
        XCTAssertNil(model.state.town.blueprint)
        let endsAt = clock.now.addingTimeInterval(900)
        XCTAssertEqual(model.state.town.building(id: id)?.buildState, .beingBuilt(endsAt: endsAt))
        XCTAssertEqual(try saved().town.building(id: id)?.buildEndsAt, endsAt)
    }

    func testTheLastPartOfTheFirstCottageStillFinishesItAtOnce() throws {
        var g = GameState.newGame()
        let id = addBlueprint(.cottage, at: Coord(1, 6), partsIn: 3, to: &g)
        let model = try makeModel(g)
        model.tapStorage(0)
        model.tapTownTile(Coord(1, 6))
        XCTAssertEqual(model.notice?.text, "Cottage finished! The Flour sack has arrived.")
        XCTAssertEqual(model.state.town.building(id: id)?.isFinished, true)
        XCTAssertTrue(model.state.hasGenerator(.bakery))
    }

    func testTheLastWarehousePartWhileACottageIsBeingBuiltSaysItWaits() throws {
        var g = gameWithFirstCottage()
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        g.ownedBlueprints = [.warehouse]
        let id = addBlueprint(.warehouse, at: Coord(0, 0), partsIn: 6, to: &g)
        let model = try makeModel(g)
        model.tapStorage(0)
        model.tapTownTile(Coord(0, 0))
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(model.notice?.text, "All parts are in. The Warehouse waits for a builder.")
        XCTAssertEqual(model.state.town.building(id: id)?.buildState, .waitingForBuilder)
        XCTAssertNil(model.state.town.blueprint)
    }

    // MARK: What a part may go into

    func testAPartTappedOntoABuildingBeingBuiltDoesNotGoIntoTheBlueprintElsewhere() throws {
        var g = gameWithFirstCottage()
        let building = addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        let blueprint = addBlueprint(.cottage, at: Coord(0, 0), partsIn: 0, to: &g)
        let model = try makeModel(g)
        model.tapStorage(0)
        XCTAssertEqual(model.townMode, .part(index: 0))
        let before = model.state
        model.tapTownTile(Coord(4, 6))
        XCTAssertEqual(model.notice?.kind, .notAllowed)
        XCTAssertEqual(model.notice?.text, "Tap the blueprint to put the part in.")
        XCTAssertEqual(model.state, before, "storage and parts are as they were")
        XCTAssertEqual(model.state.storage.count, 4)
        XCTAssertEqual(model.state.town.building(id: blueprint)?.parts, [])
        XCTAssertEqual(model.state.town.building(id: building)?.parts.count, 4)
    }

    func testAPartDraggedOntoABuildingBeingBuiltStaysInStorage() throws {
        var g = gameWithFirstCottage()
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        addBlueprint(.cottage, at: Coord(0, 0), partsIn: 0, to: &g)
        let model = try makeModel(g)
        let before = model.state
        model.dropPart(0, on: Coord(4, 6))
        XCTAssertEqual(model.notice?.text, "Tap the blueprint to put the part in.")
        XCTAssertEqual(model.state, before)
    }

    func testABuildingBeingBuiltCannotBeRemoved() throws {
        var g = gameWithFirstCottage()
        let id = addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        let model = try makeModel(g)
        model.pickBuilding(id)
        XCTAssertEqual(model.townMode, .building(id: id))
        model.removePickedBlueprint()
        XCTAssertNotNil(model.state.town.building(id: id))
        XCTAssertEqual(model.townMode, .idle)
        XCTAssertNotNil(try saved().town.building(id: id))
    }

    // MARK: Catching up

    func testCatchUpPastTheBuildFinishesTheCottageAndSaves() throws {
        var g = gameWithFirstCottage()
        let id = addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        let model = try makeModel(g)
        XCTAssertNil(model.notice)
        clock.now = clock.now.addingTimeInterval(86_400)
        model.catchUp()
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(model.notice?.text, "Cottage finished!")
        XCTAssertEqual(model.state.town.building(id: id)?.isFinished, true)
        let reloaded = try saved().town.building(id: id)
        XCTAssertEqual(reloaded?.isFinished, true)
        XCTAssertNil(reloaded?.buildEndsAt)
    }

    func testCatchUpWithNothingDueShowsNothingAndDoesNotRewriteTheSave() throws {
        var g = gameWithFirstCottage()
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        let model = try makeModel(g)
        XCTAssertNil(model.notice)
        let bytes = try Data(contentsOf: saveURL)
        try FileManager.default.removeItem(at: saveURL)
        clock.now = clock.now.addingTimeInterval(600)
        model.catchUp()
        XCTAssertNil(model.notice, "ten minutes in, the 15 minute build is not due")
        XCTAssertFalse(FileManager.default.fileExists(atPath: saveURL.path), "nothing changed, so nothing was written")
        try bytes.write(to: saveURL)
    }

    func testCatchUpPastACottageAndTheWarehouseBehindItSaysBoth() throws {
        var g = gameWithFirstCottage()
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        g.ownedBlueprints = [.warehouse]
        addBlueprint(.warehouse, at: Coord(0, 0), partsIn: 7, to: &g)
        let model = try makeModel(g)
        XCTAssertNil(model.notice)
        clock.now = clock.now.addingTimeInterval(86_400)
        model.catchUp()
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(model.notice?.text, "Cottage and Warehouse finished! Storage holds 16.")
        XCTAssertEqual(try saved().storageCapacity, 16)
    }

    func testTheNamesFollowTheOrderTheBuildsFinished() throws {
        var g = gameWithFirstCottage()
        g.ownedBlueprints = [.warehouse]
        addBlueprint(.warehouse, at: Coord(0, 0), partsIn: 7, to: &g)
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        let model = try makeModel(g)
        clock.now = clock.now.addingTimeInterval(86_400)
        model.catchUp()
        XCTAssertEqual(model.notice?.text, "Warehouse and Cottage finished! Storage holds 16.")
    }

    func testCatchUpPastTwoBuildsOfTheSameKindCountsThem() throws {
        var g = gameWithFirstCottage()
        g.ownedBlueprints = [.warehouse]  // already owned, so no milestone sentence follows
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        addBlueprint(.cottage, at: Coord(0, 0), partsIn: 4, to: &g)
        let model = try makeModel(g)
        clock.now = clock.now.addingTimeInterval(86_400)
        model.catchUp()
        XCTAssertEqual(model.notice?.text, "2 buildings finished!")
    }

    func testCatchUpPastThreeBuildsCountsThem() throws {
        var g = gameWithFirstCottage()
        g.ownedBlueprints = [.warehouse]
        for origin in [Coord(4, 6), Coord(0, 0), Coord(4, 0)] {
            addBlueprint(.cottage, at: origin, partsIn: 4, to: &g)
        }
        let model = try makeModel(g)
        clock.now = clock.now.addingTimeInterval(86_400)
        model.catchUp()
        XCTAssertEqual(model.notice?.text, "3 buildings finished!")
    }

    // MARK: Reading a save

    func testOpeningASaveWhoseBuildEndedWhileClosedReportsItAndSavesIt() throws {
        var g = gameWithFirstCottage()
        let id = addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        clock.now = clock.now.addingTimeInterval(3600)
        let model = try makeModel(g)
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(model.notice?.text, "Cottage finished!")
        XCTAssertEqual(model.state.town.building(id: id)?.isFinished, true)
        let reloaded = try saved().town.building(id: id)
        XCTAssertEqual(reloaded?.isFinished, true)
        XCTAssertNil(reloaded?.buildEndsAt)
    }

    func testOpeningAVersion2SaveWithAFinishedCottageBringsTheFlourSackWithABanner() throws {
        var g = GameState.newGame()
        var cottage = Building(id: 1, kind: .cottage, origin: Coord(1, 6))
        cottage.parts = parts(.cottage)
        cottage.isFinished = true
        cottage.earningSince = clock.now
        g.town.buildings = [cottage]
        g.town.nextBuildingID = 2
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(g)) as? [String: Any])
        object["version"] = 2
        try JSONSerialization.data(withJSONObject: object).write(to: saveURL)
        let clock = self.clock
        let model = GameModel(saveURL: saveURL, clock: { clock.now })
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(model.notice?.text, "The Flour sack has arrived.")
        XCTAssertTrue(model.state.hasGenerator(.bakery))
        XCTAssertEqual(model.state.board[Coord(2, 7)], .generator(Generator(chain: .bakery)))
        XCTAssertTrue(try saved().hasGenerator(.bakery), "the new state was saved")
    }

    func testOpeningASaveWithABuildingOffTheGridStartsANewGameAndKeepsTheFile() throws {
        var g = GameState.newGame()
        var cottage = Building(id: 1, kind: .cottage, origin: Coord(7, 9))
        cottage.parts = parts(.cottage)
        cottage.isFinished = true
        g.town.buildings = [cottage]
        g.town.nextBuildingID = 2
        let bad = try JSONEncoder().encode(g)
        try bad.write(to: saveURL)
        let clock = self.clock
        let model = GameModel(saveURL: saveURL, clock: { clock.now })
        XCTAssertEqual(model.state, GameState.newGame())
        XCTAssertNil(model.notice)
        let corrupt = saveURL.appendingPathExtension("corrupt")
        XCTAssertEqual(try Data(contentsOf: corrupt), bad, "the unreadable save is kept as it was")
    }
}
