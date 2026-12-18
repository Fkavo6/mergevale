import MergevaleCore
import XCTest
@testable import Mergevale

/// Story scenes through the model (phase 5 spec section 5.2): when they start, what waits behind them, and the order of
/// everything that can cover the screen.
@MainActor
final class GameModelSceneTests: XCTestCase {
    private var folder: URL!
    private final class Clock {
        var now = Date(timeIntervalSince1970: 3_000_000)
    }
    /// A note center that answers nothing: these tests only look at whether the card asks.
    private final class QuietNotes: NoteCenter {
        func askSystem(then answered: @escaping @MainActor @Sendable () -> Void) {}
        func scheduleIfAllowed(_ notes: [PlannedNote]) {}
        func removeAll() {}
        func readStatus(then answer: @escaping @MainActor @Sendable (NotesStatus) -> Void) {}
    }
    private let clock = Clock()
    private let frame = Item(chain: .lumber, tier: 5)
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

    /// A model on `state` with the story on. The scenes in `state` that were seen stay seen.
    private func makeModel(_ state: GameState, notes: NoteCenter? = nil) throws -> GameModel {
        try JSONEncoder().encode(state).write(to: saveURL)
        let clock = self.clock
        let model = GameModel(saveURL: saveURL, clock: { clock.now }, notes: notes)
        model.beginStory()
        return model
    }

    private func saved() throws -> GameState {
        try JSONDecoder().decode(GameState.self, from: Data(contentsOf: saveURL))
    }

    /// A new game that has seen every scene except `unseen`.
    private func game(unseen: Set<StoryScene>) -> GameState {
        var g = GameState.newGame()
        g.story.seen = Set(StoryScene.allCases).subtracting(unseen)
        return g
    }

    private func parts(_ kind: BuildingKind) -> [Item] {
        Catalog.building(kind).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
    }

    /// Puts a blueprint of `kind` at `origin` with its first `partsIn` parts in and the rest in storage.
    private func addBlueprint(_ kind: BuildingKind, at origin: Coord, partsIn: Int, to g: inout GameState) {
        g.storage = parts(kind)
        guard case .placed = g.placeBlueprint(kind, at: origin) else { return XCTFail("the blueprint did not fit") }
        for _ in 0..<partsIn { _ = g.addPart(fromStorage: 0, now: clock.now) }
    }

    /// Taps through the scene on screen to its end.
    private func finishScene(_ model: GameModel) {
        let scene = model.playingScene?.scene
        for _ in 0..<20 where model.playingScene?.scene == scene { model.advanceScene() }
    }

    // MARK: Playing a scene

    func testAFreshGameOpensWithTheArrivalScene() throws {
        let model = try makeModel(.newGame())
        XCTAssertEqual(model.playingScene?.scene, .arrival)
        XCTAssertEqual(model.playingScene?.beat.text, "I printed the town. You build it.")
        XCTAssertTrue(model.isScreenCovered)
    }

    func testNoSceneStartsBeforeTheStoryIsOn() throws {
        try JSONEncoder().encode(GameState.newGame()).write(to: saveURL)
        let model = GameModel(saveURL: saveURL)
        model.catchUp()
        XCTAssertNil(model.playingScene)
        XCTAssertFalse(model.isScreenCovered)
    }

    func testTapsGoThroughTheLinesAndTheEndCountsAsSeen() throws {
        let model = try makeModel(.newGame())
        model.advanceScene()
        XCTAssertEqual(model.playingScene?.index, 1)
        XCTAssertFalse(try saved().story.seen.contains(.arrival), "a scene cut short by closing the app plays again")
        model.advanceScene()
        XCTAssertEqual(model.playingScene?.isAtLastBeat, true)
        model.advanceScene()
        XCTAssertNil(model.playingScene)
        XCTAssertTrue(try saved().story.seen.contains(.arrival))
        XCTAssertFalse(model.isScreenCovered)
    }

    func testSkipEndsTheSceneAndCountsAsSeen() throws {
        let model = try makeModel(.newGame())
        model.skipScene()
        XCTAssertNil(model.playingScene)
        XCTAssertTrue(try saved().story.seen.contains(.arrival))
        model.catchUp()
        XCTAssertNil(model.playingScene, "each scene plays once")
    }

    func testScenesDueTogetherPlayOneAfterAnotherInTheTablesOrder() throws {
        var g = game(unseen: [.bakerArrives, .welcomeBack])
        addBlueprint(.cottage, at: Coord(1, 6), partsIn: 4, to: &g)
        let model = try makeModel(g)
        XCTAssertEqual(model.playingScene?.scene, .welcomeBack)
        finishScene(model)
        XCTAssertEqual(model.playingScene?.scene, .bakerArrives)
        finishScene(model)
        XCTAssertNil(model.playingScene)
    }

    func testTheFirstTopPieceIsNamedAndItsBannerComesAfterTheScene() throws {
        var g = game(unseen: [.firstTopPiece])
        g.board[Coord(1, 1)] = .item(frame)
        g.board[Coord(2, 1)] = .item(frame)
        let model = try makeModel(g)
        model.drop(from: Coord(1, 1), to: Coord(2, 1))
        XCTAssertEqual(model.playingScene?.beat.text, "That Timber wall goes straight to the cottage plan.")
        XCTAssertNil(model.notice, "it would time out behind the scene")
        finishScene(model)
        XCTAssertEqual(model.notice?.text, "Timber wall is ready for the town.")
    }

    // MARK: What a scene waits for

    func testASceneWaitsForADragToEnd() throws {
        var g = game(unseen: [.bakerArrives])
        addBlueprint(.cottage, at: Coord(1, 6), partsIn: 3, to: &g)
        let model = try makeModel(g)
        model.setDragging(true)
        model.dropPart(0, on: Coord(1, 6))
        XCTAssertTrue(model.state.town.buildings[0].isFinished)
        XCTAssertNil(model.playingScene)
        model.setDragging(false)
        XCTAssertEqual(model.playingScene?.scene, .bakerArrives)
    }

    func testASceneWaitsForASheetToClose() throws {
        var g = game(unseen: [.arrival])
        g.story.hasMerged = true
        try JSONEncoder().encode(g).write(to: saveURL)
        let model = GameModel(saveURL: saveURL)
        model.setCovered(true)
        model.beginStory()
        XCTAssertNil(model.playingScene)
        model.setCovered(false)
        XCTAssertEqual(model.playingScene?.scene, .arrival)
    }

    func testAVillagersLineGoesBackInTheQueueForAScene() throws {
        var g = game(unseen: [.firstTopPiece])
        g.story.hasMerged = true
        g.board[Coord(1, 1)] = .item(frame)
        g.board[Coord(2, 1)] = .item(frame)
        let model = try makeModel(g)
        XCTAssertEqual(model.notice?.kind, .villager(.mavis))
        g = model.state
        model.tapOrder(try XCTUnwrap(g.orders.open.first).id)
        model.setCovered(true)
        model.drop(from: Coord(1, 1), to: Coord(2, 1))
        model.tapOrder(try XCTUnwrap(g.orders.open.first).id)
        model.setCovered(false)
        XCTAssertEqual(model.playingScene?.scene, .firstTopPiece)
        XCTAssertNil(model.notice)
        finishScene(model)
        XCTAssertEqual(model.notice?.kind, .villager(.mavis))
    }

    // MARK: The order of everything

    /// The last part of the second cottage reaches no level, so this is the case of spec section 5.2: Otto's scene first,
    /// then the notes card, then the banner.
    func testTheSceneComesBeforeTheNotesCardAndTheBannerComesLast() throws {
        var g = game(unseen: [.secondCottageStarted])
        addBlueprint(.cottage, at: Coord(1, 6), partsIn: 4, to: &g)
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 3, to: &g)
        let model = try makeModel(g, notes: QuietNotes())
        model.tapStorage(0)
        model.tapTownTile(Coord(4, 6))
        XCTAssertEqual(model.playingScene?.scene, .secondCottageStarted)
        XCTAssertFalse(model.isAskingAboutNotes)
        finishScene(model)
        XCTAssertTrue(model.isAskingAboutNotes)
        XCTAssertNil(model.notice)
        model.answerNotesAsk(yes: false)
        XCTAssertFalse(model.isAskingAboutNotes)
        XCTAssertEqual(model.notice?.text, "The cottage is being built. Ready in 15 min.")
    }

    func testTheLevelCardComesBeforeTheScene() throws {
        var g = game(unseen: [.gardenerArrives])
        addBlueprint(.cottage, at: Coord(1, 6), partsIn: 4, to: &g)
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        clock.now += Catalog.building(.cottage).buildSeconds + 1
        g.catchUp(now: clock.now)
        addBlueprint(.cottage, at: Coord(0, 0), partsIn: 4, to: &g)
        let model = try makeModel(g)
        XCTAssertNil(model.playingScene)
        clock.now += Catalog.building(.cottage).buildSeconds + 1
        model.catchUp()
        XCTAssertEqual(model.levelMoment?.level, 2)
        XCTAssertNil(model.playingScene)
        let pulse = model.energyPulse
        model.closeLevelMoment()
        XCTAssertEqual(model.playingScene?.scene, .gardenerArrives)
        XCTAssertEqual(model.energyPulse, pulse, "the energy count is still covered")
        XCTAssertNil(model.notice)
        finishScene(model)
        XCTAssertEqual(model.energyPulse, pulse + 1)
        XCTAssertEqual(model.notice?.text.hasPrefix("Cottage finished! Town level 2!"), true)
    }

    func testClosingTheLevelCardOntoAHeldMomentIsLoud() throws {
        var g = game(unseen: [])
        addBlueprint(.cottage, at: Coord(1, 6), partsIn: 4, to: &g)
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        clock.now += Catalog.building(.cottage).buildSeconds + 1
        g.catchUp(now: clock.now)
        addBlueprint(.cottage, at: Coord(0, 0), partsIn: 4, to: &g)
        let model = try makeModel(g)
        model.setCovered(true)
        clock.now += Catalog.building(.cottage).buildSeconds + 1
        model.catchUp()
        model.setCovered(false)
        XCTAssertNotNil(model.levelMoment)
        XCTAssertTrue(model.closeWasLoud, "the level card's own jingle plays as the sheet closes")
        model.closeLevelMoment()
        XCTAssertTrue(model.closeWasLoud, "the finished cottage's jingle waited behind the card")
        model.setCovered(true)
        model.setCovered(false)
        XCTAssertFalse(model.closeWasLoud)
    }

    func testStartOverPlaysTheArrivalAgain() throws {
        let model = try makeModel(.newGame())
        finishScene(model)
        model.setCovered(true)
        model.newGame()
        XCTAssertNil(model.playingScene, "Settings is still open")
        model.setCovered(false)
        XCTAssertEqual(model.playingScene?.scene, .arrival)
    }
}
