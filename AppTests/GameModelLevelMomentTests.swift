import MergevaleCore
import XCTest
@testable import Mergevale

/// The New town level card (phase 5 spec section 4.1, decisions D4 and D5): which levels make a card, its lines, how it
/// covers the screen so the banner and the feel events found with it wait until it closes, how it waits behind a sheet,
/// and the energy pulse when a card that refilled energy closes.
@MainActor
final class GameModelLevelMomentTests: XCTestCase {
    private var folder: URL!
    private final class Clock {
        var now = Date(timeIntervalSince1970: 3_000_000)
    }
    private let clock = Clock()
    private let parkBed = Item(chain: .garden, tier: 6)
    private let roof = Item(chain: .roofing, tier: 6)
    /// The level 2 card's lines when energy was already on and the Warehouse is not owned yet.
    private let level2Lines = [
        "Energy refilled.", "The Warehouse blueprint is free to build.", "The Flower basket has arrived.",
    ]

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
    /// made from it opens with no banner and no card; then `storage` goes into storage. Each cottage is 2 points: level 2
    /// from 3 cottages, level 3 from 8.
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

    /// A model of a level 1 town with 2 finished cottages and energy on, whose third cottage (returned as `id`) is being
    /// built and ends 15 minutes after the clock's time: the catch-up after that reaches level 2. `storage` goes into
    /// storage.
    private func modelWithThirdCottageBuilding(storage: [Item] = []) throws -> (model: GameModel, id: Int) {
        var g = town(cottages: 2)
        let id = addBlueprint(.cottage, at: Coord(4, 0), partsIn: 4, to: &g)
        g.storage = storage
        return (try makeModel(g), id)
    }

    /// Where the generator of `chain` stands on the model's board.
    private func cell(of chain: ChainID, in model: GameModel) throws -> Coord {
        try XCTUnwrap(Board.allCoords.first { model.state.board[$0] == .generator(Generator(chain: chain)) })
    }

    /// Puts the stored Park bed at `index` on grass tile `c`, as a player does: pick it, then tap the tile.
    private func placeParkBed(_ index: Int, at c: Coord, in model: GameModel) {
        model.tapStorage(index)
        model.tapTownTile(c)
    }

    // MARK: A level reached by a catch-up

    func testACatchUpThatReachesALevelShowsTheCardAndHoldsTheBannerAndFeelsUntilItCloses() throws {
        let (model, id) = try modelWithThirdCottageBuilding()
        XCTAssertNil(model.levelMoment)
        clock.now = clock.now.addingTimeInterval(901)
        model.catchUp()
        let moment = try XCTUnwrap(model.levelMoment)
        XCTAssertEqual(moment.level, 2)
        XCTAssertEqual(moment.lines, level2Lines)
        XCTAssertTrue(moment.energyRefilled)
        XCTAssertTrue(model.isScreenCovered, "the card covers the screen")
        XCTAssertNil(model.notice, "the banner waits behind the card")
        XCTAssertEqual(model.feels, [], "so do the finish's sound and haptic")
        model.closeLevelMoment()
        XCTAssertNil(model.levelMoment)
        XCTAssertFalse(model.isScreenCovered)
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(
            model.notice?.text,
            "Cottage finished! Town level 2! Energy refilled. The Warehouse blueprint is free to build. The Flower basket has arrived."
        )
        let basket = try cell(of: .garden, in: model)
        XCTAssertEqual(model.feels.map(\.event), [.buildingFinished(id: id), .generatorLanded(chain: .garden, at: basket)])
    }

    func testClosingACardThatRefilledEnergyPulsesTheEnergyCountOnce() throws {
        let (model, _) = try modelWithThirdCottageBuilding()
        clock.now = clock.now.addingTimeInterval(901)
        model.catchUp()
        XCTAssertEqual(model.energyPulse, 0, "no pulse under the card")
        model.closeLevelMoment()
        XCTAssertEqual(model.energyPulse, 1)
        model.closeLevelMoment()
        XCTAssertEqual(model.energyPulse, 1, "closing again with no card does nothing")
    }

    func testTwoLevelsInOneCatchUpMakeOneCardForTheHighestWithEveryLine() throws {
        // 8 cottages are 16 points, but the save has handed out only level 1: the launch catch-up crosses levels 2 and 3.
        var g = town(cottages: 1)
        for i in 1..<8 {
            g.town.buildings.append(finished(.cottage, id: i + 1, at: Coord((i % 4) * 2, (i / 4) * 2)))
        }
        g.town.nextBuildingID = 9
        let model = try makeModel(g)
        let moment = try XCTUnwrap(model.levelMoment, "the card is ready before any view exists")
        XCTAssertEqual(moment.level, 3)
        XCTAssertEqual(moment.lines, [
            "Energy refilled.", "The Warehouse blueprint is free to build.", "The Town Hall blueprint is free to build.",
            "The Flower basket has arrived.",
        ])
        XCTAssertNil(model.notice)
        model.closeLevelMoment()
        XCTAssertNil(model.levelMoment, "one card, not two")
        XCTAssertEqual(
            model.notice?.text,
            "Town level 2! Town level 3! Energy refilled. The Warehouse blueprint is free to build. The Town Hall blueprint is free to build. The Flower basket has arrived."
        )
    }

    func testAnActionsOwnFeelIsLoggedAtOnceWhileWhatItsCatchUpFoundWaitsBehindTheCard() throws {
        // The first cottage sits by the road at (1, 6) with coins waiting; the second and third finish unseen.
        var g = GameState.newGame()
        addBlueprint(.cottage, at: Coord(1, 6), partsIn: 4, to: &g)
        let second = addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        let third = addBlueprint(.cottage, at: Coord(4, 0), partsIn: 4, to: &g)
        let model = try makeModel(g)
        clock.now = clock.now.addingTimeInterval(86_400)
        XCTAssertTrue(model.collect(1))
        let coins = try XCTUnwrap(model.collectFlash?.amount)
        XCTAssertEqual(model.levelMoment?.level, 2)
        XCTAssertEqual(model.feels.map(\.event), [.coinsCollected(amount: coins, source: .building(id: 1))])
        XCTAssertNil(model.notice)
        model.closeLevelMoment()
        let basket = try cell(of: .garden, in: model)
        XCTAssertEqual(model.feels.map(\.event), [
            .coinsCollected(amount: coins, source: .building(id: 1)),
            .buildingFinished(id: second),
            .buildingFinished(id: third),
            .generatorLanded(chain: .garden, at: basket),
        ])
        XCTAssertEqual(
            model.notice?.text,
            "2 buildings finished! Town level 2! Energy refilled. The Warehouse blueprint is free to build. The Flower basket has arrived."
        )
    }

    // MARK: The two news paths that do not catch up

    func testAParkBedThatReachesALevelShowsTheCardBeforeItsBanner() throws {
        let model = try makeModel(town(cottages: 6, storage: [parkBed]))  // 12 points: level 2
        placeParkBed(0, at: Coord(7, 9), in: model)
        XCTAssertEqual(model.state.town.building(at: Coord(7, 9))?.kind, .parkbed)
        let moment = try XCTUnwrap(model.levelMoment)
        XCTAssertEqual(moment.level, 3)
        XCTAssertEqual(moment.lines, ["Energy refilled.", "The Town Hall blueprint is free to build."])
        XCTAssertNil(model.notice, "the banner waits behind the card")
        model.closeLevelMoment()
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(model.notice?.text, "Town level 3! Energy refilled. The Town Hall blueprint is free to build.")
        XCTAssertEqual(model.feels, [], "a level alone logs no feel event")
    }

    func testAParkBedLevelAfterAFinishTheTapFoundKeepsTheFinishInTheBannerAfterTheCard() throws {
        // 5 cottages (10 points, level 2) and a sixth that ends unseen: the tap's catch-up finishes it (12 points, still
        // level 2) and shows its banner, then the Park bed reaches level 3 and the card covers that banner.
        var g = town(cottages: 5)
        let sixth = addBlueprint(.cottage, at: Coord(2, 2), partsIn: 4, to: &g)
        g.storage = [parkBed]
        let model = try makeModel(g)
        clock.now = clock.now.addingTimeInterval(901)
        placeParkBed(0, at: Coord(7, 9), in: model)
        XCTAssertEqual(model.levelMoment?.level, 3)
        XCTAssertEqual(model.notice?.text, "Cottage finished!", "shown before the card opened")
        XCTAssertEqual(model.feels.map(\.event), [.buildingFinished(id: sixth)], "the finish came before the card")
        model.closeLevelMoment()
        XCTAssertEqual(
            model.notice?.text,
            "Cottage finished! Town level 3! Energy refilled. The Town Hall blueprint is free to build.",
            "the banner reads as it did before the card existed"
        )
    }

    func testTheFirstCottageThatReachesALevelShowsTheCardBeforeItsBanner() throws {
        // A Park bed's 5 Charm with no cottage is level 1. The first cottage takes no time, so its last part finishes it
        // at once: 7 points, level 2, and energy turns on (it is not refilled).
        var g = GameState.newGame()
        g.storage = [parkBed]
        guard case .decorPlaced = g.placeProducer(fromStorage: 0, at: Coord(7, 9), now: clock.now) else {
            return XCTFail("the Park bed did not fit")
        }
        let id = addBlueprint(.cottage, at: Coord(1, 6), partsIn: 3, to: &g)
        XCTAssertEqual(g.storage, [roof])
        let model = try makeModel(g)
        XCTAssertNil(model.levelMoment)
        model.tapStorage(0)
        model.tapTownTile(Coord(1, 6))
        let moment = try XCTUnwrap(model.levelMoment)
        XCTAssertEqual(moment.level, 2)
        XCTAssertEqual(moment.lines, [
            "The Warehouse blueprint is free to build.", "The Flour sack has arrived.", "The Flower basket has arrived.",
            EnergyText.started,
        ])
        XCTAssertFalse(moment.energyRefilled)
        XCTAssertNil(model.notice)
        XCTAssertEqual(model.feels, [])
        model.closeLevelMoment()
        XCTAssertEqual(model.energyPulse, 0, "energy turned on, it was not refilled, so nothing pulses")
        XCTAssertEqual(
            model.notice?.text,
            "Cottage finished! Town level 2! The Warehouse blueprint is free to build. The Flour sack has arrived. The Flower basket has arrived. Energy is on: each tap uses 1, and 1 comes back every 2 min."
        )
        let sack = try cell(of: .bakery, in: model)
        let basket = try cell(of: .garden, in: model)
        XCTAssertEqual(model.feels.map(\.event), [
            .buildingFinished(id: id),
            .generatorLanded(chain: .bakery, at: sack),
            .generatorLanded(chain: .garden, at: basket),
            .energyStarted,
        ])
    }

    // MARK: Behind another cover

    func testALevelReachedWhileTheShopIsOpenShowsItsCardWhenTheShopCloses() throws {
        let (model, id) = try modelWithThirdCottageBuilding()
        model.setCovered(true)
        clock.now = clock.now.addingTimeInterval(901)
        model.catchUp()
        XCTAssertNil(model.levelMoment, "a card would show behind the sheet")
        XCTAssertNil(model.notice)
        model.setCovered(false)
        XCTAssertEqual(model.levelMoment?.level, 2, "the card comes first")
        XCTAssertEqual(model.levelMoment?.lines, level2Lines)
        XCTAssertTrue(model.isScreenCovered)
        XCTAssertNil(model.notice, "then the banner")
        XCTAssertEqual(model.feels, [])
        model.closeLevelMoment()
        XCTAssertEqual(
            model.notice?.text,
            "Cottage finished! Town level 2! Energy refilled. The Warehouse blueprint is free to build. The Flower basket has arrived."
        )
        XCTAssertEqual(model.feels.first?.event, .buildingFinished(id: id))
        XCTAssertEqual(model.energyPulse, 1)
    }

    func testTwoLevelsReachedUnderOneCoverMakeOneCardForTheHighest() throws {
        // Level 2 from the third cottage, then two Park beds: 6 + 10 = 16 points, level 3. All while the Shop is open.
        let (model, _) = try modelWithThirdCottageBuilding(storage: [parkBed, parkBed])
        model.setCovered(true)
        clock.now = clock.now.addingTimeInterval(901)
        model.catchUp()
        placeParkBed(0, at: Coord(7, 9), in: model)
        placeParkBed(0, at: Coord(6, 9), in: model)
        XCTAssertEqual(model.state.townLevel.level, 3)
        XCTAssertNil(model.levelMoment)
        model.setCovered(false)
        let moment = try XCTUnwrap(model.levelMoment)
        XCTAssertEqual(moment.level, 3)
        XCTAssertEqual(moment.lines, level2Lines + ["The Town Hall blueprint is free to build."], "each line once")
        XCTAssertTrue(moment.energyRefilled)
        XCTAssertNil(model.notice)
        model.closeLevelMoment()
        XCTAssertNil(model.levelMoment, "one card, not two")
        XCTAssertEqual(
            model.notice?.text,
            "Cottage finished! Town level 2! Energy refilled. The Warehouse blueprint is free to build. The Flower basket has arrived. Town level 3! Energy refilled. The Town Hall blueprint is free to build."
        )
        XCTAssertEqual(model.energyPulse, 1)
    }

    func testALevelReachedWhileACardShowsGetsItsOwnCardAfterIt() throws {
        let (model, _) = try modelWithThirdCottageBuilding(storage: [parkBed, parkBed])
        clock.now = clock.now.addingTimeInterval(901)
        model.catchUp()
        let first = try XCTUnwrap(model.levelMoment)
        XCTAssertEqual(first.level, 2)
        placeParkBed(0, at: Coord(7, 9), in: model)
        placeParkBed(0, at: Coord(6, 9), in: model)
        XCTAssertEqual(model.levelMoment, first, "the card showing does not change under the player")
        model.closeLevelMoment()
        let second = try XCTUnwrap(model.levelMoment)
        XCTAssertEqual(second.level, 3)
        XCTAssertEqual(second.lines, ["Energy refilled.", "The Town Hall blueprint is free to build."])
        XCTAssertNotEqual(second.id, first.id)
        XCTAssertNil(model.notice, "the banner still waits")
        XCTAssertEqual(model.energyPulse, 0, "the second card still covers the energy count")
        model.closeLevelMoment()
        XCTAssertEqual(
            model.notice?.text,
            "Cottage finished! Town level 2! Energy refilled. The Warehouse blueprint is free to build. The Flower basket has arrived. Town level 3! Energy refilled. The Town Hall blueprint is free to build."
        )
        XCTAssertEqual(model.energyPulse, 1, "one pulse, once the count can be seen")
        XCTAssertFalse(model.isScreenCovered)
    }

    // MARK: A new game

    func testANewGameDropsTheCardAndUncoversTheScreen() throws {
        let (model, _) = try modelWithThirdCottageBuilding()
        clock.now = clock.now.addingTimeInterval(901)
        model.catchUp()
        XCTAssertNotNil(model.levelMoment)
        model.newGame()
        XCTAssertNil(model.levelMoment)
        XCTAssertFalse(model.isScreenCovered)
        XCTAssertNil(model.notice, "the old town's news is not told")
        XCTAssertEqual(model.feels, [])
        model.closeLevelMoment()
        XCTAssertEqual(model.energyPulse, 0, "closing with no card does nothing")
        model.tapCell(Coord(2, 4))
        model.tapCell(Coord(4, 4))
        XCTAssertEqual(model.notice?.text, "New piece: Plank!", "banners show at once again")
    }

    func testANewGameDropsALevelThatWaitedBehindASheet() throws {
        let (model, _) = try modelWithThirdCottageBuilding()
        model.setCovered(true)
        clock.now = clock.now.addingTimeInterval(901)
        model.catchUp()
        model.newGame()
        model.setCovered(false)
        XCTAssertNil(model.levelMoment, "the old town's level does not show in the new game")
        XCTAssertNil(model.notice)
        XCTAssertFalse(model.isScreenCovered)
    }
}
