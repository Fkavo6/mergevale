import MergevaleCore
import XCTest
@testable import Mergevale

/// The bakery through the model: bread baskets on the board and ovens in the town.
@MainActor
final class GameModelBakeryTests: XCTestCase {
    private var folder: URL!
    private final class Clock {
        var now = Date(timeIntervalSince1970: 3_000_000)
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
        return GameModel(saveURL: saveURL, clock: { clock.now })
    }

    private func saved() throws -> GameState {
        try JSONDecoder().decode(GameState.self, from: Data(contentsOf: saveURL))
    }

    private func tier(of occupant: Occupant?) -> Int? {
        if case .item(let item)? = occupant { return item.tier }
        return nil
    }

    // MARK: Bread basket

    func testTappingABasketDropsAPieceAndSaves() throws {
        var board = Board()
        board[Coord(0, 0)] = .basket(Basket())
        let model = try makeModel(GameState(board: board))
        model.tapCell(Coord(0, 0))
        XCTAssertEqual(model.state.board[Coord(0, 0)], .basket(Basket(pieces: 3)))
        XCTAssertEqual(tier(of: model.state.board[Coord(1, 0)]), 2)
        XCTAssertNil(model.selected, "a basket is tapped, not picked")
        XCTAssertEqual(try saved().board[Coord(0, 0)], .basket(Basket(pieces: 3)), "the count survives a reload")
        XCTAssertEqual(tier(of: try saved().board[Coord(1, 0)]), 2)
    }

    func testTappingABasketOnAFullBoardSaysSoAndKeepsTheBasket() throws {
        var board = Board()
        for c in Board.allCoords { board[c] = .item(Item(chain: .stone, tier: 1)) }
        board[Coord(3, 3)] = .basket(Basket(pieces: 2))
        let model = try makeModel(GameState(board: board))
        model.tapCell(Coord(3, 3))
        XCTAssertEqual(model.notice?.kind, .boardFull)
        XCTAssertEqual(model.state.board[Coord(3, 3)], .basket(Basket(pieces: 2)))
        XCTAssertNil(model.selected)
    }
}
