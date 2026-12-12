import MergevaleCore
import XCTest
@testable import Mergevale

/// The town through the model: taps, notices, saving and the clock.
@MainActor
final class GameModelTownTests: XCTestCase {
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

    private func newGame(storage: [Item] = []) -> GameState {
        var g = GameState.newGame()
        g.storage = storage
        return g
    }

    // MARK: Send to town

    func testSendToTownAppearsOnlyForAPickedTopTierPiece() throws {
        var g = newGame()
        g.board[Coord(1, 1)] = .item(wall)
        let model = try makeModel(g)
        XCTAssertFalse(model.canSendSelected)
        model.tapCell(Coord(2, 4))
        XCTAssertFalse(model.canSendSelected, "a Twig")
        model.tapCell(Coord(2, 4))
        model.tapCell(Coord(1, 1))
        XCTAssertTrue(model.canSendSelected)
    }

    func testSendingToTownFillsStorageSavesAndSaysSo() throws {
        var g = newGame()
        g.board[Coord(1, 1)] = .item(wall)
        let model = try makeModel(g)
        model.tapCell(Coord(1, 1))
        model.sendSelectedToTown()
        XCTAssertNil(model.selected)
        XCTAssertEqual(model.state.storage, [wall])
        XCTAssertNil(model.state.board[Coord(1, 1)])
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(model.notice?.text, "Timber wall went to the town.")
        XCTAssertEqual(try saved().storage, [wall])
    }

    func testFullStorageSaysWhy() throws {
        var g = newGame(storage: Array(repeating: roof, count: Economy.storageSize))
        g.board[Coord(1, 1)] = .item(wall)
        let model = try makeModel(g)
        model.tapCell(Coord(1, 1))
        model.sendSelectedToTown()
        XCTAssertEqual(model.notice?.kind, .notAllowed)
        XCTAssertEqual(model.notice?.text, "Storage is full. Put a part in the blueprint first.")
        XCTAssertEqual(model.state.board[Coord(1, 1)], .item(wall))
    }

    func testAWaitingClayPitArrivesWhenAMergeFreesACell() throws {
        var board = Board()
        for c in Board.allCoords {
            board[c] = .item(Item(chain: .stone, tier: 1))
        }
        let model = try makeModel(GameState(board: board, pendingGenerators: [.roofing]))
        model.drop(from: Coord(0, 0), to: Coord(1, 0))
        XCTAssertEqual(model.state.board[Coord(0, 0)], .generator(Generator(chain: .roofing)))
        XCTAssertEqual(model.notice?.text, "The Clay pit has arrived.")
    }

    // MARK: The whole loop

    func testBuildCollectBuyAndLayRoad() throws {
        let model = try makeModel(newGame(storage: [wall, wall, foundation, roof]))

        model.startPlacing(.cottage)
        XCTAssertEqual(model.townMode, .placing(.cottage))
        model.tapTownTile(Coord(1, 8))
        XCTAssertEqual(model.townMode, .idle)
        XCTAssertNotNil(model.state.town.blueprint)

        for _ in 0..<4 {
            model.tapStorage(0)
            model.tapTownTile(Coord(1, 8))
        }
        XCTAssertEqual(model.notice?.text, "Cottage finished!")
        let id = try XCTUnwrap(model.state.town.buildings.first?.id)
        XCTAssertEqual(model.coinsWaiting(in: id), 20)

        model.tapTownTile(Coord(2, 9))
        XCTAssertEqual(model.state.coins, 20)
        XCTAssertEqual(model.collectFlash?.amount, 20)

        model.buyRoad()
        XCTAssertEqual(model.state.coins, 15)
        XCTAssertEqual(model.state.town.roadStock, 1)

        model.toggleRoadMode()
        model.tapTownTile(Coord(0, 0))
        XCTAssertTrue(model.state.town.roads.contains(Coord(0, 0)))
        model.tapTownTile(Coord(0, 0))
        XCTAssertFalse(model.state.town.roads.contains(Coord(0, 0)), "a second tap lifts it")
        model.toggleRoadMode()
        XCTAssertEqual(model.townMode, .idle)

        clock.now = clock.now.addingTimeInterval(3600)
        XCTAssertEqual(model.coinsWaiting(in: id), 10)
        XCTAssertEqual(try saved().coins, 15)
    }

    func testRoadModeWithNoStockSaysWhereToGetMore() throws {
        let model = try makeModel(newGame())
        model.toggleRoadMode()
        model.tapTownTile(Coord(0, 0))
        XCTAssertEqual(model.notice?.text, "No road left. Buy more in the Shop.")
    }

    func testAPartTappedAwayFromTheBlueprintSaysWhereToTap() throws {
        let model = try makeModel(newGame(storage: [roof]))
        model.startPlacing(.cottage)
        model.tapTownTile(Coord(0, 0))
        model.tapStorage(0)
        XCTAssertEqual(model.townMode, .part(index: 0))
        model.tapTownTile(Coord(6, 6))
        XCTAssertEqual(model.notice?.text, "Tap the blueprint to put the part in.")
        XCTAssertEqual(model.state.storage, [roof])
    }

    func testAPartTheBlueprintDoesNotNeed() throws {
        let model = try makeModel(newGame(storage: [roof, roof]))
        model.startPlacing(.cottage)
        model.tapTownTile(Coord(0, 0))
        model.tapStorage(0)
        model.tapTownTile(Coord(0, 0))
        model.tapStorage(0)
        model.tapTownTile(Coord(0, 0))
        XCTAssertEqual(model.notice?.text, "The cottage has all its Roofs.")
    }

    func testMovingABuildingByTwoTaps() throws {
        let model = try makeModel(newGame())
        model.startPlacing(.cottage)
        model.tapTownTile(Coord(0, 0))
        model.tapTownTile(Coord(1, 1))
        let id = try XCTUnwrap(model.state.town.blueprint?.id)
        XCTAssertEqual(model.townMode, .building(id: id))
        model.tapTownTile(Coord(5, 0))
        XCTAssertEqual(model.state.town.building(id: id)?.origin, Coord(5, 0))
        XCTAssertEqual(model.townMode, .idle)
    }

    func testABlueprintThatDoesNotFitSaysSo() throws {
        let model = try makeModel(newGame())
        model.startPlacing(.cottage)
        model.tapTownTile(Coord(7, 0))
        XCTAssertEqual(model.notice?.text, "The cottage does not fit there.")
        XCTAssertEqual(model.townMode, .placing(.cottage))
    }

    func testRemovingThePickedEmptyBlueprint() throws {
        let model = try makeModel(newGame())
        model.startPlacing(.cottage)
        model.tapTownTile(Coord(0, 0))
        model.tapTownTile(Coord(0, 0))
        model.removePickedBlueprint()
        XCTAssertTrue(model.state.town.buildings.isEmpty)
        XCTAssertEqual(model.townMode, .idle)
    }

    func testNewGameClearsTheTownAndCoins() throws {
        var g = newGame(storage: [roof])
        g.coins = 40
        let model = try makeModel(g)
        model.toggleRoadMode()
        model.newGame()
        XCTAssertEqual(model.state.coins, 0)
        XCTAssertTrue(model.state.storage.isEmpty)
        XCTAssertEqual(model.state.town, Town())
        XCTAssertEqual(model.townMode, .idle)
    }
}
