import MergevaleCore
import XCTest
@testable import Mergevale

/// While the game clock holds after a restart (phase 4 spec section 5.1), game time is the held time, so an action that
/// starts a timer, spends energy or depends on the day would gain the hold's gap when it ends. Such actions wait, with a
/// banner; merges and picking pieces do not use the time and go on.
@MainActor
final class GameModelClockHoldTests: XCTestCase {
    private var folder: URL!

    private final class Clock {
        var now = Date(timeIntervalSince1970: 3_000_000)
        var holds = true
    }

    private let clock = Clock()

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
        return GameModel(saveURL: saveURL, clock: { clock.now }, clockHolds: { clock.holds })
    }

    private func parts(_ kind: BuildingKind) -> [Item] {
        Catalog.building(kind).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
    }

    /// A new game with its first cottage finished (energy on) and a second cottage blueprint at (4, 6) holding 3 of its 4
    /// parts; the fourth is in storage. Returns the state and the blueprint's id.
    private func gameWithAPartToPutIn() -> (GameState, Int) {
        var g = GameState.newGame()
        g.storage = parts(.cottage)
        _ = g.placeBlueprint(.cottage, at: Coord(1, 6))
        for _ in 0..<4 { _ = g.addPart(fromStorage: 0, now: clock.now) }
        g.storage = parts(.cottage)
        guard case .placed(let id) = g.placeBlueprint(.cottage, at: Coord(4, 6)) else {
            XCTFail("the blueprint did not fit")
            return (g, 0)
        }
        for _ in 0..<3 { _ = g.addPart(fromStorage: 0, now: clock.now) }
        return (g, id)
    }

    func testAGeneratorTapWaitsAndUsesNoEnergy() throws {
        let (g, _) = gameWithAPartToPutIn()
        let model = try makeModel(g)
        let before = model.state
        model.tapCell(GameState.toolShedStart)
        XCTAssertEqual(model.notice?.text, GameModel.clockHoldsText)
        XCTAssertEqual(model.notice?.kind, .notAllowed)
        XCTAssertEqual(model.state, before)
        clock.holds = false
        model.tapCell(GameState.toolShedStart)
        XCTAssertEqual(model.state.energy?.points, before.energy.map { $0.points - 1 })
    }

    func testTheLastPartWaitsSoTheBuildIsNotStampedWithTheHeldTime() throws {
        let (g, id) = gameWithAPartToPutIn()
        let model = try makeModel(g)
        model.dropPart(0, on: Coord(4, 6))
        XCTAssertEqual(model.notice?.text, GameModel.clockHoldsText)
        XCTAssertEqual(model.state.storage.count, 1)
        model.tapStorage(0)
        model.tapTownTile(Coord(4, 6))
        XCTAssertEqual(model.state.storage.count, 1, "the tap on the blueprint waits too")
        clock.holds = false
        model.dropPart(0, on: Coord(4, 6))
        XCTAssertEqual(model.state.storage.count, 0)
        XCTAssertEqual(model.state.town.building(id: id)?.buildState, .beingBuilt(endsAt: clock.now.addingTimeInterval(900)))
    }

    func testBuyingAPieceWaits() throws {
        var (g, _) = gameWithAPartToPutIn()
        g.coins = 1_000
        let model = try makeModel(g)
        model.buyPiece(Item(chain: .stone, tier: 3))
        XCTAssertEqual(model.notice?.text, GameModel.clockHoldsText)
        XCTAssertEqual(model.state.coins, 1_000)
    }

    func testCollectingABubbleWaits() throws {
        // A full bubble starts earning again from the moment it is emptied, so emptied at the held time it would fill
        // again at once when the hold ends.
        let (g, _) = gameWithAPartToPutIn()
        let cottage = try XCTUnwrap(g.town.buildings.first { $0.kind == .cottage && $0.isFinished }?.id)
        clock.now = clock.now.addingTimeInterval(3_600)
        let model = try makeModel(g)
        XCTAssertGreaterThan(model.amountWaiting(in: cottage), 0)
        let coins = model.state.coins
        XCTAssertTrue(model.collect(cottage), "the tap was used, so the cottage is not picked up for moving")
        XCTAssertEqual(model.notice?.text, GameModel.clockHoldsText)
        XCTAssertEqual(model.state.coins, coins)
        clock.holds = false
        XCTAssertTrue(model.collect(cottage))
        XCTAssertGreaterThan(model.state.coins, coins)
    }

    func testBuyingABlueprintWaits() throws {
        var (g, _) = gameWithAPartToPutIn()
        g.coins = 1_000
        let model = try makeModel(g)
        model.buyBlueprint(.warehouse)
        XCTAssertEqual(model.notice?.text, GameModel.clockHoldsText)
        XCTAssertEqual(model.state.coins, 1_000)
    }

    func testMergingAndPickingPiecesGoOn() throws {
        var (g, _) = gameWithAPartToPutIn()
        let a = Coord(0, 0), b = Coord(1, 0)
        g.board[a] = .item(Item(chain: .lumber, tier: 1))
        g.board[b] = .item(Item(chain: .lumber, tier: 1))
        let model = try makeModel(g)
        model.tapCell(a)
        model.tapCell(b)
        XCTAssertEqual(model.state.board[b], .item(Item(chain: .lumber, tier: 2)))
        XCTAssertNotEqual(model.notice?.text, GameModel.clockHoldsText)
    }
}
