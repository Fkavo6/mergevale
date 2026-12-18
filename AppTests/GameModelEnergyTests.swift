import MergevaleCore
import XCTest
@testable import Mergevale

/// Phase 4A through the model: the tap refusal, reading energy from the clock, the energy banner and the milestone
/// sentences.
@MainActor
final class GameModelEnergyTests: XCTestCase {
    private var folder: URL!
    private final class Clock {
        var now = Date(timeIntervalSince1970: 3_000_000)
    }
    private let clock = Clock()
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

    private var saveURL: URL { folder.appendingPathComponent("save.json") }

    private func makeModel(_ state: GameState) throws -> GameModel {
        try JSONEncoder().encode(state).write(to: saveURL)
        let clock = self.clock
        return GameModel(saveURL: saveURL, clock: { clock.now })
    }

    private func saved() throws -> GameState {
        try JSONDecoder().decode(GameState.self, from: Data(contentsOf: saveURL))
    }

    private func finishedCottage(id: Int, at origin: Coord) -> Building {
        var b = Building(id: id, kind: .cottage, origin: origin)
        b.parts = [wall, wall, foundation, roof]
        b.isFinished = true
        b.earningSince = clock.now
        return b
    }

    /// A new game with one finished cottage and its milestones handed out, so energy is on; then energy is set to `points`,
    /// counted from `countedSecondsAgo` before now.
    private func game(energy points: Int, countedSecondsAgo: TimeInterval = 0) -> GameState {
        var g = GameState.newGame()
        g.town.buildings = [finishedCottage(id: 1, at: Coord(1, 6))]
        g.town.nextBuildingID = 2
        _ = g.catchUp(now: clock.now)
        g.energy = Energy(points: points, countedSince: clock.now.addingTimeInterval(-countedSecondsAgo))
        return g
    }

    func testTappingAGeneratorWithNoEnergySaysWhenTheNextPointComes() throws {
        let model = try makeModel(game(energy: 0, countedSecondsAgo: 28))
        let before = model.state
        try FileManager.default.removeItem(at: saveURL)
        model.tapCell(GameState.toolShedStart)
        XCTAssertEqual(model.notice?.kind, .notAllowed)
        XCTAssertEqual(model.notice?.text, "Out of energy. 1 more in 1 min 32 s.")
        XCTAssertEqual(model.state, before)
        XCTAssertFalse(FileManager.default.fileExists(atPath: saveURL.path), "a refused tap saves nothing")
    }

    func testTappingTheEnergyCountWhenFullSaysSo() throws {
        let model = try makeModel(game(energy: 100))
        XCTAssertEqual(model.energyNow(), EnergyReading(points: 100, nextIn: nil, fullIn: nil))
        model.tapEnergy()
        XCTAssertEqual(model.notice?.kind, .energy)
        XCTAssertEqual(model.notice?.text, "Energy is full.")
    }

    func testTappingTheEnergyCountBeforeEnergyIsOnSaysNothing() throws {
        let model = try makeModel(GameState.newGame())
        model.tapEnergy()
        XCTAssertNil(model.notice)
    }

    func testATapUsesEnergyAndIsSaved() throws {
        let model = try makeModel(game(energy: 5))
        model.tapCell(GameState.toolShedStart)
        XCTAssertEqual(model.state.energy?.points, 4)
        XCTAssertEqual(try saved().energy?.points, 4)
    }

    func testEnergyNowReadsTheClockWithoutChangingTheGame() throws {
        let model = try makeModel(game(energy: 57, countedSecondsAgo: 28))
        let before = model.state
        XCTAssertEqual(model.energyNow(), EnergyReading(points: 57, nextIn: 92, fullIn: 92 + 42 * 120))
        clock.now += 92
        XCTAssertEqual(model.energyNow()?.points, 58)
        XCTAssertEqual(model.state, before)
    }

    func testEnergyNowIsNilBeforeEnergyIsOn() throws {
        let model = try makeModel(GameState.newGame())
        XCTAssertNil(model.energyNow())
    }

    func testTappingTheEnergyCountSaysWhenItIsFull() throws {
        let model = try makeModel(game(energy: 57, countedSecondsAgo: 28))
        model.tapEnergy()
        XCTAssertEqual(model.notice?.kind, .energy)
        XCTAssertEqual(model.notice?.text, "Energy 57 of 100. Full in 1 h 26 min.")
    }

    func testACottageFinishingTurnsEnergyOnAndSaysSo() throws {
        var g = GameState.newGame()
        var b = Building(id: 1, kind: .cottage, origin: Coord(1, 6))
        b.parts = [wall, wall, foundation, roof]
        b.buildEndsAt = clock.now.addingTimeInterval(-60)
        g.town.buildings = [b]
        g.town.nextBuildingID = 2
        let model = try makeModel(g)
        XCTAssertEqual(
            model.notice?.text,
            "Cottage finished! The Flour sack has arrived. Energy is on: each tap uses 1, and 1 comes back every 2 min."
        )
        XCTAssertEqual(model.state.energy?.points, 100)
    }

    func testNewGameTurnsEnergyOff() throws {
        let model = try makeModel(game(energy: 40))
        model.newGame()
        XCTAssertNil(model.state.energy)
        XCTAssertNil(try saved().energy)
        XCTAssertNil(model.energyNow())
    }

    func testANewLevelSaysEnergyRefilledRightAfterTheLevel() throws {
        var g = game(energy: 10)
        g.town.buildings += [finishedCottage(id: 2, at: Coord(3, 0)), finishedCottage(id: 3, at: Coord(5, 0))]
        g.town.nextBuildingID = 4
        let model = try makeModel(g)
        XCTAssertEqual(model.state.energy?.points, 100)
        model.closeLevelMoment()
        let text = model.notice?.text ?? "no banner"
        XCTAssertTrue(text.hasPrefix("Town level 2! Energy refilled. "), text)
    }
}
