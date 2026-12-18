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
        XCTAssertEqual(model.notice?.text, "Cottage finished! The Flour sack has arrived. Energy is on: each tap uses 1, and 1 comes back every 2 min.")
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
        XCTAssertEqual(model.notice?.text, "Warehouse and cottage finished! Storage holds 16.", "the second name reads inside a sentence")
    }

    func testCatchUpPastTwoBuildsOfTheSameKindCountsThem() throws {
        var g = gameWithFirstCottage()
        g.ownedBlueprints = [.warehouse]  // already owned, so only the level and the Flower basket follow
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        addBlueprint(.cottage, at: Coord(0, 0), partsIn: 4, to: &g)
        let model = try makeModel(g)
        clock.now = clock.now.addingTimeInterval(86_400)
        model.catchUp()
        model.closeLevelMoment()
        XCTAssertEqual(model.notice?.text, "2 buildings finished! Town level 2! Energy refilled. The Flower basket has arrived.")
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
        model.closeLevelMoment()
        XCTAssertEqual(model.notice?.text, "3 buildings finished! Town level 2! Energy refilled. The Flower basket has arrived.")
    }

    func testABuildingThatIsNotFinishedNeverNeedsARoad() throws {
        var g = gameWithFirstCottage()
        let building = addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        g.ownedBlueprints = [.warehouse]
        let waiting = addBlueprint(.warehouse, at: Coord(0, 0), partsIn: 7, to: &g)
        let blueprint = addBlueprint(.cottage, at: Coord(4, 0), partsIn: 1, to: &g)
        g.town.roads = []
        let model = try makeModel(g)
        XCTAssertTrue(model.needsRoad(1), "the finished cottage off the road does")
        XCTAssertFalse(model.needsRoad(building), "being built")
        XCTAssertFalse(model.needsRoad(waiting), "waiting")
        XCTAssertFalse(model.needsRoad(blueprint), "still a blueprint")
    }

    // MARK: Time on the model

    func testNextBuildEndIsTheEndOfTheBuildUnderWayAndNilWithNone() throws {
        var g = gameWithFirstCottage()
        let idle = try makeModel(g)
        XCTAssertNil(idle.nextBuildEnd)
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        let model = try makeModel(g)
        XCTAssertEqual(model.nextBuildEnd, clock.now.addingTimeInterval(900))
    }

    func testTimeLeftIsTheEndMinusTheClockForABuildingBeingBuilt() throws {
        var g = gameWithFirstCottage()
        let building = addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        let model = try makeModel(g)
        XCTAssertEqual(model.timeLeft(on: building), 900)
        clock.now = clock.now.addingTimeInterval(300)
        XCTAssertEqual(model.timeLeft(on: building), 600)
        clock.now = clock.now.addingTimeInterval(86_400)
        XCTAssertEqual(model.timeLeft(on: building), 0, "past its end it reads zero, never below")
        XCTAssertFalse(model.state.town.building(id: building)?.isFinished ?? true, "drawing never catches up")
    }

    func testTimeLeftIsNilForABlueprintAWaitingBuildingAndAFinishedOne() throws {
        var g = gameWithFirstCottage()
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        g.ownedBlueprints = [.warehouse]
        let waiting = addBlueprint(.warehouse, at: Coord(0, 0), partsIn: 7, to: &g)
        let blueprint = addBlueprint(.cottage, at: Coord(4, 0), partsIn: 1, to: &g)
        let model = try makeModel(g)
        XCTAssertEqual(model.state.town.building(id: waiting)?.buildState, .waitingForBuilder)
        XCTAssertNil(model.timeLeft(on: waiting))
        XCTAssertNil(model.timeLeft(on: blueprint))
        XCTAssertNil(model.timeLeft(on: 1), "the first cottage is finished")
        XCTAssertNil(model.timeLeft(on: 999), "no such building")
    }

    func testDrawingReadsDoNotCatchUp() throws {
        var g = gameWithFirstCottage()
        let building = addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        let model = try makeModel(g)
        clock.now = clock.now.addingTimeInterval(86_400)
        let before = model.state
        _ = model.amountWaiting(in: 1)
        _ = model.needsRoad(building)
        _ = model.timeLeft(on: building)
        _ = model.price(of: Item(chain: .lumber, tier: 1))
        XCTAssertEqual(model.state, before)
        XCTAssertNil(model.notice)
    }

    // MARK: Catching up before an action

    func testCollectingReportsABuildThatEndedFirst() throws {
        var g = gameWithFirstCottage()
        let building = addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        let model = try makeModel(g)
        XCTAssertNil(model.notice)
        clock.now = clock.now.addingTimeInterval(86_400)
        XCTAssertTrue(model.collect(1))
        // Collecting coins shows no banner of its own, so the notice is the finish the action found first.
        XCTAssertNotNil(model.collectFlash, "the coins were collected")
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(model.notice?.text, "Cottage finished!")
        XCTAssertEqual(model.state.town.building(id: building)?.isFinished, true)
        XCTAssertEqual(try saved().town.building(id: building)?.isFinished, true)
    }

    func testTappingABuildingReportsABuildThatEndedFirst() throws {
        var g = gameWithFirstCottage()
        let building = addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        let model = try makeModel(g)
        clock.now = clock.now.addingTimeInterval(86_400)
        model.tapTownTile(Coord(4, 6))
        XCTAssertEqual(model.notice?.text, "Cottage finished!")
        XCTAssertEqual(model.state.town.building(id: building)?.isFinished, true)
        XCTAssertEqual(model.townMode, .idle, "a finished cottage with coins waiting is collected, not picked")
        XCTAssertNotNil(model.collectFlash)
    }

    func testBuyingAPieceReportsABuildThatEndedFirst() throws {
        var g = gameWithFirstCottage()
        let building = addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        g.coins = 1_000
        let model = try makeModel(g)
        clock.now = clock.now.addingTimeInterval(86_400)
        model.buyPiece(Item(chain: .stone, tier: 3))
        XCTAssertEqual(model.state.town.building(id: building)?.isFinished, true)
        XCTAssertTrue(try saved().town.building(id: building)?.isFinished ?? false)
    }

    func testThePartPutInAfterABuildEndedKeepsTheFinishInItsBanner() throws {
        var g = gameWithFirstCottage()
        let second = addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        let third = addBlueprint(.cottage, at: Coord(0, 0), partsIn: 3, to: &g)
        let model = try makeModel(g)
        clock.now = clock.now.addingTimeInterval(86_400)
        model.tapStorage(0)
        model.tapTownTile(Coord(0, 0))
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(model.notice?.text, "Cottage finished! The cottage is being built. Ready in 15 min.")
        XCTAssertEqual(model.state.town.building(id: second)?.isFinished, true)
        XCTAssertEqual(model.state.town.building(id: third)?.buildState, .beingBuilt(endsAt: clock.now.addingTimeInterval(900)))
    }

    func testAPartDraggedInAfterABuildEndedKeepsTheFinishInItsBannerToo() throws {
        var g = gameWithFirstCottage()
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        addBlueprint(.cottage, at: Coord(0, 0), partsIn: 3, to: &g)
        let model = try makeModel(g)
        clock.now = clock.now.addingTimeInterval(86_400)
        model.dropPart(0, on: Coord(0, 0))
        XCTAssertEqual(model.notice?.text, "Cottage finished! The cottage is being built. Ready in 15 min.")
    }

    func testAMilestoneFoundBeforeAPartGoesInIsNotLost() throws {
        // Two cottages one after the other make three finished cottages: town level 2, which frees the Warehouse blueprint
        // and brings the Flower basket. That news is given once, so the banner for the part that goes in next carries it.
        var g = gameWithFirstCottage()
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        addBlueprint(.cottage, at: Coord(4, 0), partsIn: 4, to: &g)
        addBlueprint(.cottage, at: Coord(0, 0), partsIn: 3, to: &g)
        let model = try makeModel(g)
        clock.now = clock.now.addingTimeInterval(86_400)
        model.tapStorage(0)
        model.tapTownTile(Coord(0, 0))
        model.closeLevelMoment()
        XCTAssertEqual(
            model.notice?.text,
            "2 buildings finished! Town level 2! Energy refilled. The Warehouse blueprint is free to build. The Flower basket has arrived. The cottage is being built. Ready in 15 min."
        )
    }

    func testAPartRefusedAfterABuildEndedStillReportsTheFinish() throws {
        var g = gameWithFirstCottage()
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        addBlueprint(.cottage, at: Coord(0, 0), partsIn: 3, to: &g)
        // A Brick is no part of a cottage, so the blueprint refuses it.
        g.storage = [Item(chain: .stone, tier: 3)]
        let model = try makeModel(g)
        clock.now = clock.now.addingTimeInterval(86_400)
        model.tapStorage(0)
        model.tapTownTile(Coord(0, 0))
        XCTAssertEqual(model.notice?.kind, .notAllowed)
        XCTAssertTrue(model.notice?.text.hasPrefix("Cottage finished! ") ?? false, model.notice?.text ?? "no notice")
    }

    func testBuyingAPieceAfterABuildEndedShowsTheFinishThenTheBuyBanner() throws {
        var g = gameWithFirstCottage()
        let building = addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        g.coins = 1_000
        let model = try makeModel(g)
        clock.now = clock.now.addingTimeInterval(86_400)
        model.buyPiece(Item(chain: .stone, tier: 3))
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(model.notice?.text, "Cottage finished! Brick went to the board.")
        XCTAssertEqual(model.state.town.building(id: building)?.isFinished, true)
    }

    func testARefusedActionKeepsItsKindAndFollowsTheFinishItFound() throws {
        var g = gameWithFirstCottage()
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        let model = try makeModel(g)
        model.startPlacing(.cottage)
        XCTAssertEqual(model.townMode, .placing(.cottage))
        clock.now = clock.now.addingTimeInterval(86_400)
        model.tapTownTile(Coord(3, 8))  // a road tile: the blueprint does not fit
        XCTAssertEqual(model.notice?.kind, .notAllowed)
        XCTAssertEqual(model.notice?.text, "Cottage finished! The cottage does not fit there.")
    }

    func testSendingToTownUsesAWarehouseWhoseBuildEndedUnseen() throws {
        var g = gameWithFirstCottage()
        g.ownedBlueprints = [.warehouse]
        let warehouse = addBlueprint(.warehouse, at: Coord(0, 0), partsIn: 7, to: &g)
        g.storage = Array(repeating: Item(chain: .stone, tier: 3), count: Economy.storageSize)
        let topTier = Item(chain: .lumber, tier: 6)
        g.board[Coord(5, 1)] = .item(topTier)
        let model = try makeModel(g)
        XCTAssertEqual(model.state.town.building(id: warehouse)?.isFinished, false)
        XCTAssertEqual(model.state.storage.count, 6, "storage is full until the Warehouse is finished")
        clock.now = clock.now.addingTimeInterval(86_400)
        model.sendToTown(from: Coord(5, 1))
        XCTAssertEqual(model.state.storage.count, 7)
        XCTAssertEqual(model.state.storage.last, topTier)
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertTrue(model.notice?.text.hasPrefix("Warehouse finished! Storage holds 16.") ?? false, model.notice?.text ?? "no notice")
    }

    /// Three cottages in all, the last two with builds that end unseen, so the Warehouse blueprint is free once the town
    /// catches up. The model is made at the clock's time; the clock then moves a day on.
    private func modelWhoseThirdCottageEndedUnseen(coins: Int = 0) throws -> GameModel {
        var g = gameWithFirstCottage()
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        addBlueprint(.cottage, at: Coord(4, 0), partsIn: 4, to: &g)
        g.coins = coins
        let model = try makeModel(g)
        XCTAssertFalse(model.state.owns(.warehouse))
        clock.now = clock.now.addingTimeInterval(86_400)
        return model
    }

    func testStartingToPlaceTheWarehouseSeesTheBlueprintTheLastCottageFreed() throws {
        let model = try modelWhoseThirdCottageEndedUnseen()
        model.startPlacing(.warehouse)
        XCTAssertEqual(model.townMode, .placing(.warehouse))
        XCTAssertTrue(model.state.owns(.warehouse))
    }

    func testBuyingTheWarehouseBlueprintSpendsNothingWhenTheLastCottageFreedIt() throws {
        let model = try modelWhoseThirdCottageEndedUnseen(coins: 500)
        model.buyBlueprint(.warehouse)
        XCTAssertEqual(model.state.coins, 500, "it was free by then")
        XCTAssertTrue(model.state.owns(.warehouse))
        model.closeLevelMoment()
        XCTAssertEqual(
            model.notice?.text,
            "2 buildings finished! Town level 2! Energy refilled. The Warehouse blueprint is free to build. The Flower basket has arrived."
        )
        XCTAssertEqual(model.townMode, .placing(.warehouse), "a free blueprint goes to placing like a bought one")
    }

    func testNewsFoundByOneActionIsNotRepeatedBySomethingLater() throws {
        var g = gameWithFirstCottage()
        let building = addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        g.storage = [wall]
        g.coins = 100  // enough for the buy below whatever the cottage pays
        let model = try makeModel(g)
        clock.now = clock.now.addingTimeInterval(86_400)
        XCTAssertTrue(model.collect(building))
        XCTAssertEqual(model.notice?.text, "Cottage finished!", "collecting coins has no banner of its own, so the news stays")
        // Something that does not catch up shows a banner of its own: it carries nothing from the action before.
        model.tapStorage(0)
        XCTAssertEqual(model.notice?.kind, .notAllowed)
        XCTAssertEqual(model.notice?.text, "Place a blueprint first. Tap Build.")
        // An action that catches up and finds nothing carries nothing either.
        model.buyPiece(Item(chain: .stone, tier: 4))
        XCTAssertEqual(model.notice?.text, "Brick stack went to the board.")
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
        XCTAssertEqual(model.notice?.text, "The Flour sack has arrived. Energy is on: each tap uses 1, and 1 comes back every 2 min.")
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

    // MARK: Milestone sentences

    func testMilestoneSentencesTellTheLevelThenFreedBlueprintsThenArrivals() throws {
        // Like a 2A save: three finished cottages, no Flour sack, and the Warehouse not owned yet.
        var g = GameState.newGame()
        for (i, origin) in [Coord(0, 0), Coord(2, 0), Coord(4, 0)].enumerated() {
            var b = Building(id: i + 1, kind: .cottage, origin: origin)
            b.parts = parts(.cottage)
            b.isFinished = true
            b.earningSince = clock.now
            g.town.buildings.append(b)
        }
        g.town.nextBuildingID = 4
        let model = try makeModel(g)
        model.closeLevelMoment()
        XCTAssertEqual(
            model.notice?.text,
            "Town level 2! The Warehouse blueprint is free to build. The Flour sack has arrived. The Flower basket has arrived. Energy is on: each tap uses 1, and 1 comes back every 2 min."
        )
    }

    // MARK: Saves from 3A

    func testAVersion4SaveTellsItsTownLevelOnce() throws {
        // Three finished cottages with their milestones handed out in 3A: the Flour sack is on the board and the Warehouse
        // is owned, but 3A had no levels.
        var g = GameState.newGame()
        for (i, origin) in [Coord(0, 0), Coord(2, 0), Coord(4, 0)].enumerated() {
            var b = Building(id: i + 1, kind: .cottage, origin: origin)
            b.parts = parts(.cottage)
            b.isFinished = true
            b.earningSince = clock.now
            g.town.buildings.append(b)
        }
        g.town.nextBuildingID = 4
        g.board[Coord(2, 7)] = .generator(Generator(chain: .bakery))
        g.ownedBlueprints = [.warehouse]
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(g)) as? [String: Any])
        object["version"] = 4
        object["levelReached"] = nil
        try JSONSerialization.data(withJSONObject: object).write(to: saveURL)
        let clock = self.clock
        let first = GameModel(saveURL: saveURL, clock: { clock.now })
        first.closeLevelMoment()
        XCTAssertEqual(first.notice?.text, "Town level 2! The Flower basket has arrived. Energy is on: each tap uses 1, and 1 comes back every 2 min.", "the Warehouse is owned already")
        XCTAssertEqual(try saved().version, 6)
        XCTAssertEqual(try saved().levelReached, 2)
        let second = GameModel(saveURL: saveURL, clock: { clock.now })
        XCTAssertNil(second.notice, "told once")
    }

    // MARK: News under a sheet or dialog

    func testCatchUpNewsWaitsWhileASheetCoversTheScreen() throws {
        var g = gameWithFirstCottage()
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        let model = try makeModel(g)
        model.setCovered(true)
        clock.now = clock.now.addingTimeInterval(901)
        model.catchUp()
        XCTAssertNil(model.notice, "nothing shows under the cover")
        XCTAssertEqual(model.state.town.building(id: 2)?.isFinished, true, "the game moved on all the same")
        model.setCovered(false)
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(model.notice?.text, "Cottage finished!")
        let shown = model.notice
        model.setCovered(true)
        model.setCovered(false)
        XCTAssertEqual(model.notice, shown, "told once")
    }

    func testTwoCatchUpsUnderACoverAreToldTogether() throws {
        var g = gameWithFirstCottage()
        g.ownedBlueprints = [.warehouse]
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        addBlueprint(.warehouse, at: Coord(0, 0), partsIn: 7, to: &g)
        let model = try makeModel(g)
        model.setCovered(true)
        clock.now = clock.now.addingTimeInterval(901)
        model.catchUp()
        clock.now = clock.now.addingTimeInterval(3_600)
        model.catchUp()
        model.setCovered(false)
        XCTAssertEqual(model.notice?.text, "Cottage finished! Warehouse finished! Storage holds 16.")
    }

    func testNewsHeldUnderACoverJoinsTheBannerShownUnderItWhenItCloses() throws {
        var g = gameWithFirstCottage()
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        g.coins = 100
        let model = try makeModel(g)
        model.setCovered(true)
        clock.now = clock.now.addingTimeInterval(901)
        model.buyPiece(Item(chain: .stone, tier: 3))  // its catch-up finds the cottage finished
        XCTAssertEqual(model.notice?.text, "Brick went to the board.", "under the Shop the buy's banner stands alone")
        model.setCovered(false)
        XCTAssertEqual(model.notice?.text, "Cottage finished! Brick went to the board.")
        let shown = model.notice
        model.setCovered(true)
        model.setCovered(false)
        XCTAssertEqual(model.notice, shown, "told once")
    }

    func testNewsHeldUnderACoverIsToldAloneWhenTheBannerUnderItHasGone() throws {
        var g = gameWithFirstCottage()
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        g.coins = 100
        let model = try makeModel(g)
        model.setCovered(true)
        clock.now = clock.now.addingTimeInterval(901)
        model.buyPiece(Item(chain: .stone, tier: 3))
        let underCover = try XCTUnwrap(model.notice)
        model.dismissNotice(id: underCover.id)  // its time ran out under the Shop
        model.setCovered(false)
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(model.notice?.text, "Cottage finished!")
    }
}
