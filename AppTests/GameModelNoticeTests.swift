import MergevaleCore
import XCTest
@testable import Mergevale

/// The notice above the board: what each event shows, and that it stays until it runs out or a newer one replaces it.
@MainActor
final class GameModelNoticeTests: XCTestCase {
    private var folder: URL!

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: folder)
    }

    // MARK: Helpers

    private let toolShed = GameState.toolShedStart
    private let quarryCart = GameState.quarryCartStart
    private let frame = Item(chain: .lumber, tier: 5)
    private let twig = Item(chain: .lumber, tier: 1)

    /// A model that starts from `state`, saved where a real game saves.
    private func makeModel(_ state: GameState) throws -> GameModel {
        let url = folder.appendingPathComponent("save.json")
        try JSONEncoder().encode(state).write(to: url)
        return GameModel(saveURL: url)
    }

    /// Both generators, plus the given items.
    private func state(_ items: [Coord: Item], discovered: Set<Item> = []) -> GameState {
        var board = Board()
        board[toolShed] = .generator(Generator(chain: .lumber))
        board[quarryCart] = .generator(Generator(chain: .stone))
        for (c, item) in items {
            board[c] = .item(item)
        }
        return GameState(board: board, discovered: discovered)
    }

    /// Two Frames side by side, every lower Lumber tier already made.
    private func twoFrames() -> GameState {
        let lower = Set((1...5).map { Item(chain: .lumber, tier: $0) })
        return state([Coord(2, 4): frame, Coord(4, 4): frame], discovered: lower)
    }

    // MARK: What each event shows

    func testTopTierMergeShowsReadyForTownNotice() throws {
        let model = try makeModel(twoFrames())
        model.drop(from: Coord(2, 4), to: Coord(4, 4))
        XCTAssertEqual(model.notice?.kind, .readyForTown)
        XCTAssertEqual(model.notice?.text, "Timber wall is ready for the town.")
    }

    func testTopTierMergeByTwoTapsShowsReadyForTownNotice() throws {
        let model = try makeModel(twoFrames())
        model.tapCell(Coord(2, 4))
        model.tapCell(Coord(4, 4))
        XCTAssertEqual(model.notice?.kind, .readyForTown)
    }

    func testFirstPlankShowsNewPieceNotice() throws {
        let model = try makeModel(state([Coord(2, 4): twig, Coord(4, 4): twig], discovered: [twig]))
        model.drop(from: Coord(2, 4), to: Coord(4, 4))
        XCTAssertEqual(model.notice?.kind, .newPiece)
        XCTAssertEqual(model.notice?.text, "New piece: Plank!")
    }

    func testMergeIntoAKnownPieceShowsNoNotice() throws {
        let plank = Item(chain: .lumber, tier: 2)
        let model = try makeModel(state([Coord(2, 4): twig, Coord(4, 4): twig], discovered: [twig, plank]))
        model.drop(from: Coord(2, 4), to: Coord(4, 4))
        XCTAssertNil(model.notice)
    }

    func testFullBoardShowsBoardFullNotice() throws {
        var items: [Coord: Item] = [:]
        for c in Board.allCoords where c != toolShed && c != quarryCart {
            items[c] = Item(chain: .stone, tier: 1)
        }
        let model = try makeModel(state(items))
        model.tapCell(toolShed)
        XCTAssertEqual(model.notice?.kind, .boardFull)
        XCTAssertEqual(model.notice?.text, "The board is full. Merge or move pieces to make room.")
    }

    func testTheFirstCottageBannerAlsoAnnouncesTheFlourSack() throws {
        // A cottage blueprint at (1,6) with 3 parts in and the 4th part (a Roof) waiting in storage.
        var g = state([:])
        g.storage = [Item(chain: .lumber, tier: 6), Item(chain: .lumber, tier: 6), Item(chain: .stone, tier: 6), Item(chain: .roofing, tier: 6)]
        _ = g.placeBlueprint(.cottage, at: Coord(1, 6))
        for _ in 0..<3 {
            _ = g.addPart(fromStorage: 0, now: Date(timeIntervalSince1970: 2_000_000))
        }
        let model = try makeModel(g)
        model.tapStorage(0)
        model.tapTownTile(Coord(1, 6))
        XCTAssertEqual(model.notice?.text, "Cottage finished! The Flour sack has arrived. Energy is on: each tap uses 1, and 1 comes back every 2 min.")
        XCTAssertTrue(model.state.hasGenerator(.bakery))
    }

    func testFailedSaveShowsSaveFailedNotice() throws {
        // The save folder is a file, so the game cannot be written.
        let blocker = folder.appendingPathComponent("blocker")
        try Data().write(to: blocker)
        let model = GameModel(saveURL: blocker.appendingPathComponent("save.json"))
        model.drop(from: Coord(2, 4), to: Coord(4, 4))
        XCTAssertEqual(model.notice?.kind, .saveFailed)
        XCTAssertEqual(model.notice?.text, "Could not save the game.")
    }

    // MARK: It stays while the player keeps playing

    func testNoticeStaysWhenThePlayerPicksAPiece() throws {
        let model = try makeModel(twoFrames())
        model.drop(from: Coord(2, 4), to: Coord(4, 4))
        let shown = model.notice
        model.tapCell(Coord(4, 4))
        XCTAssertEqual(model.notice, shown)
    }

    func testNoticeStaysWhenThePlayerTapsAGenerator() throws {
        let model = try makeModel(twoFrames())
        model.drop(from: Coord(2, 4), to: Coord(4, 4))
        let shown = model.notice
        model.tapCell(toolShed)
        XCTAssertEqual(model.notice, shown)
    }

    func testNoticeStaysAfterAPlainMove() throws {
        let model = try makeModel(twoFrames())
        model.drop(from: Coord(2, 4), to: Coord(4, 4))
        let shown = model.notice
        model.drop(from: Coord(4, 4), to: Coord(0, 0))
        XCTAssertEqual(model.notice, shown)
    }

    func testNoticeStaysWhenThePlayerPicksUpAGenerator() throws {
        let model = try makeModel(twoFrames())
        model.drop(from: Coord(2, 4), to: Coord(4, 4))
        let shown = model.notice
        model.pick(toolShed)
        XCTAssertEqual(model.notice, shown)
    }

    // MARK: Running out and being replaced

    func testNewerNoticeReplacesTheOlderOne() throws {
        let model = try makeModel(state([Coord(0, 0): twig, Coord(1, 0): twig, Coord(5, 0): frame, Coord(6, 0): frame], discovered: [twig, frame]))
        model.drop(from: Coord(0, 0), to: Coord(1, 0))
        let first = try XCTUnwrap(model.notice)
        model.drop(from: Coord(5, 0), to: Coord(6, 0))
        let second = try XCTUnwrap(model.notice)
        XCTAssertEqual(second.kind, .readyForTown)
        XCTAssertNotEqual(first.id, second.id)
    }

    func testDismissingTheShownNoticeClearsIt() throws {
        let model = try makeModel(twoFrames())
        model.drop(from: Coord(2, 4), to: Coord(4, 4))
        let shown = try XCTUnwrap(model.notice)
        model.dismissNotice(id: shown.id)
        XCTAssertNil(model.notice)
    }

    func testDismissingAnOlderNoticeKeepsTheNewerOne() throws {
        let model = try makeModel(state([Coord(0, 0): twig, Coord(1, 0): twig, Coord(5, 0): frame, Coord(6, 0): frame], discovered: [twig, frame]))
        model.drop(from: Coord(0, 0), to: Coord(1, 0))
        let first = try XCTUnwrap(model.notice)
        model.drop(from: Coord(5, 0), to: Coord(6, 0))
        model.dismissNotice(id: first.id)
        XCTAssertEqual(model.notice?.kind, .readyForTown)
    }

    func testNewGameClearsTheNotice() throws {
        let model = try makeModel(twoFrames())
        model.drop(from: Coord(2, 4), to: Coord(4, 4))
        model.newGame()
        XCTAssertNil(model.notice)
    }

    // MARK: How long a notice stays

    func testALongNoticeStaysLonger() {
        func text(_ count: Int) -> String { String(repeating: "a", count: count) }
        XCTAssertEqual(GameModel.noticeSeconds(for: ""), 3)
        XCTAssertEqual(GameModel.noticeSeconds(for: text(40)), 3)
        XCTAssertEqual(GameModel.noticeSeconds(for: text(79)), 3, "a second for each full 40 past the first 40")
        XCTAssertEqual(GameModel.noticeSeconds(for: text(80)), 4)
        XCTAssertEqual(GameModel.noticeSeconds(for: text(104)), 4)
        XCTAssertEqual(GameModel.noticeSeconds(for: text(120)), 5)
        XCTAssertEqual(GameModel.noticeSeconds(for: text(239)), 7)
        XCTAssertEqual(GameModel.noticeSeconds(for: text(240)), 8)
        XCTAssertEqual(GameModel.noticeSeconds(for: text(1_000)), 8, "at most 8 seconds")
    }
}
