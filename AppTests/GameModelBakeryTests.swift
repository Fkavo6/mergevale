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

    private let ovenPiece = Item(chain: .bakery, tier: 6)
    private let ovenTile = Coord(2, 7)

    /// A new game with an oven at (2,7) beside the starting road, placed at the model clock's time with 1 basket.
    private func gameWithOven() -> (GameState, Int) {
        var g = GameState.newGame()
        g.storage = [ovenPiece]
        guard case .placed(let id) = g.placeProducer(fromStorage: 0, at: ovenTile, now: clock.now) else {
            fatalError("the oven did not fit")
        }
        return (g, id)
    }

    private func basketCount(_ state: GameState) -> Int {
        state.board.cells.filter { if case .basket? = $0 { return true } else { return false } }.count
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

    // MARK: Collecting baskets

    func testCollectingTwoBasketsPutsThemOnTheBoardAndSaysSo() throws {
        let (g, id) = gameWithOven()
        let model = try makeModel(g)
        clock.now = clock.now.addingTimeInterval(4 * 3600)
        XCTAssertEqual(model.amountWaiting(in: id), 2)
        XCTAssertTrue(model.collect(id))
        XCTAssertEqual(basketCount(model.state), 2)
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(model.notice?.text, "2 bread baskets went to the board.")
        XCTAssertEqual(model.state.coins, 0)
        XCTAssertNil(model.collectFlash, "the coin flash is for coins only")
        XCTAssertEqual(basketCount(try saved()), 2, "saved")
    }

    func testCollectingOneBasketUsesTheSingularText() throws {
        let (g, id) = gameWithOven()
        let model = try makeModel(g)
        XCTAssertTrue(model.collect(id))
        XCTAssertEqual(basketCount(model.state), 1)
        XCTAssertEqual(model.notice?.text, "Bread basket went to the board.")
    }

    func testCollectingWithAFullBoardSaysSoAndMovesNothing() throws {
        let (fresh, id) = gameWithOven()
        var g = fresh
        for c in Board.allCoords where g.board[c] == nil { g.board[c] = .item(Item(chain: .stone, tier: 1)) }
        let model = try makeModel(g)
        XCTAssertTrue(model.collect(id), "the tap was used, so the oven is not picked up")
        XCTAssertEqual(model.notice?.kind, .boardFull)
        XCTAssertEqual(model.notice?.text, "The board is full. Make room for the bread basket.")
        XCTAssertEqual(model.state.board, g.board)
        XCTAssertEqual(model.amountWaiting(in: id), 1)
    }

    func testBasketsThatFindNoCellStayInTheOvenAndTheBannerSaysTheBoardIsFull() throws {
        let (fresh, id) = gameWithOven()
        var g = fresh
        for c in Board.allCoords where g.board[c] == nil { g.board[c] = .item(Item(chain: .stone, tier: 1)) }
        g.board[Coord(0, 0)] = nil
        let model = try makeModel(g)
        clock.now = clock.now.addingTimeInterval(4 * 3600)
        XCTAssertTrue(model.collect(id))
        XCTAssertEqual(basketCount(model.state), 1)
        XCTAssertEqual(model.notice?.text, "Bread basket went to the board. The board is full.")
        XCTAssertEqual(model.amountWaiting(in: id), 1)
    }

    func testTappingAnOvenWithBasketsWaitingCollectsInsteadOfPickingIt() throws {
        let (g, id) = gameWithOven()
        let model = try makeModel(g)
        model.tapTownTile(ovenTile)
        XCTAssertEqual(model.townMode, .idle)
        XCTAssertEqual(basketCount(model.state), 1)
        XCTAssertEqual(model.amountWaiting(in: id), 0)
        model.tapTownTile(ovenTile)
        XCTAssertEqual(model.townMode, .building(id: id), "nothing waiting now, so a tap picks it for moving")
    }
}
