import MergevaleCore
import XCTest
@testable import Mergevale

/// The touches the idle nudge counts (phase 5 spec section 3, phase 5A plan D11): every board action and every board touch
/// that changes nothing starts the 10 second wait again.
@MainActor
final class GameModelTouchTests: XCTestCase {
    private var folder: URL!
    private let wall = Item(chain: .lumber, tier: 6)

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: folder)
    }

    /// A model that starts from `state`, saved where a real game saves.
    private func makeModel(_ state: GameState = GameState.newGame()) throws -> GameModel {
        let url = folder.appendingPathComponent("save.json")
        try JSONEncoder().encode(state).write(to: url)
        return GameModel(saveURL: url)
    }

    func testNoTouchIsCountedWhenTheGameOpens() throws {
        let model = try makeModel()
        XCTAssertEqual(model.touchCount, 0)
    }

    func testNoteTouchCountsOneMoreTouch() throws {
        let model = try makeModel()
        model.noteTouch()
        model.noteTouch()
        XCTAssertEqual(model.touchCount, 2)
    }

    func testANewGameCountsAsATouch() throws {
        let model = try makeModel()
        model.newGame()
        XCTAssertEqual(model.touchCount, 1)
    }

    func testATapOnAnEmptyCellCountsAsATouchThoughItChangesNothing() throws {
        let model = try makeModel()
        model.tapCell(Coord(0, 0))
        XCTAssertEqual(model.touchCount, 1)
        XCTAssertNil(model.selected)
    }

    func testPickingAndMovingByTapEachCountATouch() throws {
        let model = try makeModel()
        model.tapCell(Coord(2, 4))
        model.tapCell(Coord(4, 4))
        XCTAssertEqual(model.touchCount, 2)
        model.pick(Coord(4, 4))
        XCTAssertEqual(model.touchCount, 3)
        model.pick(Coord(0, 0))
        XCTAssertEqual(model.touchCount, 4, "a long press on an empty cell still counts")
    }

    func testADropCountsATouch() throws {
        let model = try makeModel()
        model.drop(from: Coord(2, 4), to: Coord(4, 4))
        XCTAssertEqual(model.touchCount, 1)
    }

    func testATapOnAGeneratorCountsATouch() throws {
        let model = try makeModel()
        model.tapCell(GameState.toolShedStart)
        XCTAssertEqual(model.touchCount, 1)
    }

    func testATapOnTheEnergyCountCountsATouchEvenBeforeEnergyIsOn() throws {
        let model = try makeModel()
        model.tapEnergy()
        XCTAssertEqual(model.touchCount, 1)
    }

    func testSendingAPieceToTheTownCountsATouch() throws {
        var g = GameState.newGame()
        g.board[Coord(1, 1)] = .item(wall)
        let model = try makeModel(g)
        model.tapCell(Coord(1, 1))
        model.sendSelectedToTown()
        XCTAssertEqual(model.touchCount, 2)
        XCTAssertEqual(model.state.storage, [wall])
    }
}
