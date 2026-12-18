import MergevaleCore
import UserNotifications
import XCTest
@testable import Mergevale

/// Notes through the model (phase 4 spec sections 3 and 5.2): the card asks once, the first time energy runs out or a
/// timed build starts; news waits under it; going to the background plans the notes; coming back removes them.
@MainActor
final class GameModelNotesTests: XCTestCase {
    private var folder: URL!
    private final class Clock {
        var now = Date(timeIntervalSince1970: 3_000_000)
    }
    private final class FakeNotes: NoteCenter {
        var systemAsks = 0
        var scheduled: [[PlannedNote]] = []
        var removals = 0
        /// The system prompt's answer, called by the test when it answers.
        var answerSystem: (@MainActor @Sendable () -> Void)?
        func askSystem(then answered: @escaping @MainActor @Sendable () -> Void) {
            systemAsks += 1
            answerSystem = answered
        }
        func scheduleIfAllowed(_ notes: [PlannedNote]) { scheduled.append(notes) }
        func removeAll() { removals += 1 }
        /// What `readStatus` answers, a moment later on the main actor as the system does.
        var status: NotesStatus = .asked
        func readStatus(then: @escaping @MainActor @Sendable (NotesStatus) -> Void) {
            let status = self.status
            Task { @MainActor in then(status) }
        }
    }
    /// Set by a callback the model calls on the main actor.
    @MainActor private final class Flag {
        var isSet = false
    }
    private let clock = Clock()
    private let notes = FakeNotes()
    private let store = MemoryStore()
    private let wall = Item(chain: .lumber, tier: 6)
    private let foundation = Item(chain: .stone, tier: 6)
    private let roof = Item(chain: .roofing, tier: 6)

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: folder)
    }

    // MARK: Helpers

    private var saveURL: URL { folder.appendingPathComponent("save.json") }

    /// A model on `state` with the fake note center and the shared settings store. A second one made later is the app
    /// opened again.
    private func makeModel(_ state: GameState) throws -> GameModel {
        try JSONEncoder().encode(state).write(to: saveURL)
        let clock = self.clock
        return GameModel(saveURL: saveURL, clock: { clock.now }, notes: notes, settings: store)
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

    /// A new game with its first cottage (id 1) finished at (1, 6), so energy is on and the next cottage takes 15 minutes.
    private func gameWithFirstCottage() -> GameState {
        var g = GameState.newGame()
        addBlueprint(.cottage, at: Coord(1, 6), partsIn: 4, to: &g)
        return g
    }

    /// `gameWithFirstCottage()` with energy at `points`, counted from `countedSecondsAgo` before now.
    private func game(energy points: Int, countedSecondsAgo: TimeInterval = 0) -> GameState {
        var g = gameWithFirstCottage()
        g.energy = Energy(points: points, countedSince: clock.now.addingTimeInterval(-countedSecondsAgo))
        return g
    }

    private var askedFlag: Bool? { store.object(forKey: GameModel.notesAskedKey) as? Bool }

    // MARK: The card

    func testRunningOutOfEnergyOpensTheCardAndNotNowAsksNothingMore() throws {
        let model = try makeModel(game(energy: 0, countedSecondsAgo: 28))
        model.tapCell(GameState.toolShedStart)
        XCTAssertTrue(model.isAskingAboutNotes)
        XCTAssertEqual(model.notice?.text, "Out of energy. 1 more in 1 min 32 s.")
        model.answerNotesAsk(yes: false)
        XCTAssertFalse(model.isAskingAboutNotes)
        XCTAssertEqual(notes.systemAsks, 0)
        XCTAssertEqual(askedFlag, true)
        XCTAssertEqual(model.notice?.text, "Out of energy. 1 more in 1 min 32 s.", "the banner under the card is still there")
        model.tapCell(GameState.toolShedStart)
        XCTAssertFalse(model.isAskingAboutNotes, "the card asks once")
    }

    func testYesShowsTheSystemPrompt() throws {
        let model = try makeModel(game(energy: 0, countedSecondsAgo: 28))
        model.tapCell(GameState.toolShedStart)
        model.answerNotesAsk(yes: true)
        XCTAssertEqual(notes.systemAsks, 1)
        XCTAssertFalse(model.isAskingAboutNotes)
        XCTAssertEqual(askedFlag, true)
    }

    func testATimedBuildStartingOpensTheCard() throws {
        var g = gameWithFirstCottage()
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 3, to: &g)
        let model = try makeModel(g)
        model.tapStorage(0)
        model.tapTownTile(Coord(4, 6))
        XCTAssertEqual(model.notice?.text, "The cottage is being built. Ready in 15 min.")
        XCTAssertTrue(model.isAskingAboutNotes)
    }

    func testTheFirstCottageFinishingAtOnceDoesNotOpenTheCard() throws {
        var g = GameState.newGame()
        addBlueprint(.cottage, at: Coord(1, 6), partsIn: 3, to: &g)
        let model = try makeModel(g)
        model.tapStorage(0)
        model.tapTownTile(Coord(1, 6))
        XCTAssertEqual(model.state.town.building(id: 1)?.isFinished, true)
        XCTAssertFalse(model.isAskingAboutNotes)
    }

    func testWithoutANoteCenterTheCardNeverOpens() throws {
        try JSONEncoder().encode(game(energy: 0)).write(to: saveURL)
        let clock = self.clock
        let model = GameModel(saveURL: saveURL, clock: { clock.now })
        model.tapCell(GameState.toolShedStart)
        XCTAssertFalse(model.isAskingAboutNotes)
        model.appWentToBackground()
        model.appBecameActive()
    }

    func testTheCardIsNotAskedAgainAfterStartOverOrOpeningTheAppAgain() throws {
        let model = try makeModel(game(energy: 0, countedSecondsAgo: 28))
        model.tapCell(GameState.toolShedStart)
        model.answerNotesAsk(yes: true)
        model.newGame()
        XCTAssertEqual(askedFlag, true, "Start over keeps the answer")
        let again = try makeModel(game(energy: 0, countedSecondsAgo: 28))
        again.tapCell(GameState.toolShedStart)
        XCTAssertFalse(again.isAskingAboutNotes)
        XCTAssertEqual(notes.systemAsks, 1)
    }

    func testNewsThatComesUnderTheCardWaitsAndIsToldAloneAfterIt() throws {
        var g = game(energy: 0, countedSecondsAgo: 28)
        let id = addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        if let i = g.town.buildings.firstIndex(where: { $0.id == id }) {
            g.town.buildings[i].buildEndsAt = clock.now.addingTimeInterval(30)
        }
        let model = try makeModel(g)
        model.tapCell(GameState.toolShedStart)
        XCTAssertTrue(model.isAskingAboutNotes)
        clock.now = clock.now.addingTimeInterval(31)
        model.catchUp()
        XCTAssertEqual(model.notice?.text, "Out of energy. 1 more in 1 min 32 s.", "the finish waits under the card")
        model.answerNotesAsk(yes: false)
        XCTAssertEqual(model.notice?.text, "Cottage finished!", "the old countdown is not shown again")
    }

    func testAfterYesNewsWaitsUntilTheSystemPromptIsAnswered() throws {
        var g = game(energy: 0, countedSecondsAgo: 28)
        let id = addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        if let i = g.town.buildings.firstIndex(where: { $0.id == id }) {
            g.town.buildings[i].buildEndsAt = clock.now.addingTimeInterval(30)
        }
        let model = try makeModel(g)
        model.tapCell(GameState.toolShedStart)
        clock.now = clock.now.addingTimeInterval(31)
        model.catchUp()
        model.answerNotesAsk(yes: true)
        XCTAssertFalse(model.isAskingAboutNotes, "the card goes")
        XCTAssertNotEqual(model.notice?.text, "Cottage finished!", "the system prompt still covers the screen")
        notes.answerSystem?()
        XCTAssertEqual(model.notice?.text, "Cottage finished!")
    }

    func testTheSystemAnswerDoesNotUncoverAShopOpenedMeanwhile() throws {
        var g = game(energy: 0, countedSecondsAgo: 28)
        let id = addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        if let i = g.town.buildings.firstIndex(where: { $0.id == id }) {
            g.town.buildings[i].buildEndsAt = clock.now.addingTimeInterval(30)
        }
        let model = try makeModel(g)
        model.tapCell(GameState.toolShedStart)
        model.answerNotesAsk(yes: true)
        model.setCovered(true)
        notes.answerSystem?()
        clock.now = clock.now.addingTimeInterval(31)
        model.catchUp()
        XCTAssertNotEqual(model.notice?.text, "Cottage finished!", "the Shop still covers the screen")
        model.setCovered(false)
        XCTAssertEqual(model.notice?.text, "Cottage finished!")
    }

    func testAnotherViewUncoveringDoesNotUncoverTheCard() throws {
        var g = game(energy: 0, countedSecondsAgo: 28)
        let id = addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        if let i = g.town.buildings.firstIndex(where: { $0.id == id }) {
            g.town.buildings[i].buildEndsAt = clock.now.addingTimeInterval(30)
        }
        let model = try makeModel(g)
        model.tapCell(GameState.toolShedStart)
        model.setCovered(false)
        clock.now = clock.now.addingTimeInterval(31)
        model.catchUp()
        XCTAssertNotEqual(model.notice?.text, "Cottage finished!", "the finish still waits under the card")
        model.answerNotesAsk(yes: false)
        XCTAssertEqual(model.notice?.text, "Cottage finished!")
    }

    // MARK: Background and front

    func testGoingToTheBackgroundPlansEnergyAndEveryBuildInTheOrderTheyFinish() throws {
        var g = gameWithFirstCottage()
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        g.ownedBlueprints = [.warehouse]
        addBlueprint(.warehouse, at: Coord(0, 0), partsIn: 7, to: &g)
        g.energy = Energy(points: 57, countedSince: clock.now.addingTimeInterval(-28))
        let model = try makeModel(g)
        XCTAssertEqual(model.state.town.building(id: 2)?.buildState, .beingBuilt(endsAt: clock.now.addingTimeInterval(900)))
        XCTAssertEqual(model.state.town.building(id: 3)?.buildState, .waitingForBuilder)
        model.appWentToBackground()
        XCTAssertEqual(notes.scheduled, [[
            PlannedNote(id: "energy", text: "Energy is full.", after: 92 + 42 * 120),
            PlannedNote(id: "build-2", text: "Cottage is finished.", after: 900),
            PlannedNote(id: "build-3", text: "Warehouse is finished.", after: 900 + 3600),
        ]])
    }

    func testFullEnergyAndNoBuildsPlanNoNotes() throws {
        let model = try makeModel(game(energy: 100))
        XCTAssertEqual(model.plannedNotes(), [])
        model.appWentToBackground()
        XCTAssertEqual(notes.scheduled, [[]])
    }

    func testComingBackRemovesEveryNoteAndTellsWhatFinished() throws {
        var g = gameWithFirstCottage()
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        let model = try makeModel(g)
        clock.now = clock.now.addingTimeInterval(901)
        model.appBecameActive()
        XCTAssertEqual(notes.removals, 1)
        XCTAssertEqual(model.notice?.text, "Cottage finished!")
    }

    func testALevelReachedUnderTheNotesCardShowsItsLevelCardAfterTheAnswer() throws {
        // The second cottage is being built when the third's last part goes in, so the third waits for a builder, which
        // opens the notes card. A day later both have finished: 3 cottages, level 2, found while the card still asks.
        var g = gameWithFirstCottage()
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        addBlueprint(.cottage, at: Coord(4, 0), partsIn: 3, to: &g)
        let model = try makeModel(g)
        model.tapStorage(0)
        model.tapTownTile(Coord(4, 0))
        XCTAssertTrue(model.isAskingAboutNotes)
        clock.now = clock.now.addingTimeInterval(86_400)
        model.catchUp()
        XCTAssertNil(model.levelMoment, "the level card does not open over the notes card")
        model.answerNotesAsk(yes: false)
        XCTAssertEqual(model.levelMoment?.level, 2, "it opens when the notes card closes")
        XCTAssertEqual(model.notice?.text, "All parts are in. The cottage waits for a builder.", "the news still waits")
        model.closeLevelMoment()
        XCTAssertEqual(
            model.notice?.text,
            "2 buildings finished! Town level 2! Energy refilled. The Warehouse blueprint is free to build. The Flower basket has arrived."
        )
    }

    // MARK: The Settings row (phase 5 spec section 4.4, contract D19)

    func testTheSettingsRowReadsWhetherTheSystemWasEverAsked() async throws {
        let model = try makeModel(gameWithFirstCottage())
        notes.status = .neverAsked
        let before = await model.notesStatus()
        XCTAssertEqual(before, .neverAsked)
        notes.status = .asked
        let after = await model.notesStatus()
        XCTAssertEqual(after, .asked)
    }

    func testWithoutANoteCenterTheSettingsRowOnlyOpensTheSettingsApp() async throws {
        try JSONEncoder().encode(gameWithFirstCottage()).write(to: saveURL)
        let clock = self.clock
        let model = GameModel(saveURL: saveURL, clock: { clock.now })
        let status = await model.notesStatus()
        XCTAssertEqual(status, .asked)
        model.turnOnNotes {}
        XCTAssertNil(askedFlag, "nothing is asked and nothing is kept")
    }

    func testOnlyANotDeterminedAnswerCountsAsNeverAsked() {
        XCTAssertEqual(SystemNoteCenter.status(for: .notDetermined), .neverAsked)
        XCTAssertEqual(SystemNoteCenter.status(for: .denied), .asked)
        XCTAssertEqual(SystemNoteCenter.status(for: .authorized), .asked)
        XCTAssertEqual(SystemNoteCenter.status(for: .provisional), .asked)
    }

    func testTurnOnNotesShowsTheSystemPromptAndTheCardNeverAsksAfter() throws {
        let model = try makeModel(game(energy: 0, countedSecondsAgo: 28))
        model.turnOnNotes {}
        XCTAssertEqual(notes.systemAsks, 1)
        XCTAssertEqual(askedFlag, true)
        notes.answerSystem?()
        model.tapCell(GameState.toolShedStart)
        XCTAssertEqual(model.notice?.text, "Out of energy. 1 more in 1 min 32 s.")
        XCTAssertFalse(model.isAskingAboutNotes, "the card does not ask after the system has")
    }

    func testNewsWaitsForTheSystemPromptFromSettingsAndThenForTheSheet() throws {
        var g = game(energy: 50)
        let id = addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        if let i = g.town.buildings.firstIndex(where: { $0.id == id }) {
            g.town.buildings[i].buildEndsAt = clock.now.addingTimeInterval(30)
        }
        let model = try makeModel(g)
        let answered = Flag()
        model.setCovered(true)
        model.turnOnNotes { answered.isSet = true }
        clock.now = clock.now.addingTimeInterval(31)
        model.catchUp()
        XCTAssertNotEqual(model.notice?.text, "Cottage finished!", "the system prompt covers the screen")
        notes.answerSystem?()
        XCTAssertTrue(answered.isSet, "the row hears when the prompt is answered")
        XCTAssertNotEqual(model.notice?.text, "Cottage finished!", "the Settings sheet still covers the screen")
        model.setCovered(false)
        XCTAssertEqual(model.notice?.text, "Cottage finished!")
    }

    func testTheCardAsksInTheSpecsWords() {
        XCTAssertEqual(NotesAskCard.question, "Get a note when energy is full or a build finishes?")
        XCTAssertEqual(NotesAskCard.yes, "Yes")
        XCTAssertEqual(NotesAskCard.notNow, "Not now")
    }
}
