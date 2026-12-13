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
        XCTAssertEqual(model.selectedTopTierItem, wall, "the hint panel names the picked piece")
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
        XCTAssertEqual(model.notice?.text, "Storage is full. Use a piece from storage first.")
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
        XCTAssertEqual(model.notice?.text, "New piece: Stone! The Clay pit has arrived.")
        XCTAssertEqual(model.notice?.kind, .newPiece)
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
        XCTAssertEqual(model.notice?.text, "Cottage finished! The Flour sack has arrived. Energy is on: each tap uses 1, and 1 comes back every 2 min.")
        let id = try XCTUnwrap(model.state.town.buildings.first?.id)
        XCTAssertEqual(model.amountWaiting(in: id), 20)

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
        XCTAssertEqual(model.amountWaiting(in: id), 10)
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

    // MARK: Helpers for the rest

    /// A model with a finished cottage at (1, 8), built through the model, and the cottage's id.
    private func modelWithFinishedCottage(coins: Int = 0, roadStock: Int = 0) throws -> (GameModel, Int) {
        var g = newGame(storage: [wall, wall, foundation, roof])
        g.coins = coins
        g.town.roadStock = roadStock
        let model = try makeModel(g)
        model.startPlacing(.cottage)
        model.tapTownTile(Coord(1, 8))
        for _ in 0..<4 {
            model.tapStorage(0)
            model.tapTownTile(Coord(1, 8))
        }
        return (model, try XCTUnwrap(model.state.town.buildings.first?.id))
    }

    // MARK: No road

    func testAFinishedCottageNeedsARoadOnlyWhileItTouchesNone() throws {
        let (model, id) = try modelWithFinishedCottage()
        XCTAssertFalse(model.needsRoad(id), "at (1, 8) it touches the starting road")
        model.dragBuilding(id, to: Coord(5, 0))
        XCTAssertEqual(model.state.town.building(id: id)?.origin, Coord(5, 0))
        XCTAssertTrue(model.needsRoad(id), "the town shows the No road badge")
        model.dragBuilding(id, to: Coord(4, 6))
        XCTAssertFalse(model.needsRoad(id))
    }

    func testABlueprintNeverNeedsARoad() throws {
        let model = try makeModel(newGame())
        model.startPlacing(.cottage)
        model.tapTownTile(Coord(5, 0))
        let id = try XCTUnwrap(model.state.town.blueprint?.id)
        XCTAssertFalse(model.needsRoad(id), "it earns nothing yet, so no badge")
    }

    // MARK: One notice when a Clay pit lands with a send

    func testSendingWhileAClayPitWaitsShowsOneNoticeWithBothTexts() throws {
        var board = Board()
        for c in Board.allCoords {
            board[c] = .item(Item(chain: .stone, tier: 1))
        }
        board[Coord(1, 1)] = .item(wall)
        let model = try makeModel(GameState(board: board, pendingGenerators: [.roofing]))
        model.tapCell(Coord(1, 1))
        model.sendSelectedToTown()
        XCTAssertEqual(model.state.board[Coord(1, 1)], .generator(Generator(chain: .roofing)))
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(model.notice?.text, "Timber wall went to the town. The Clay pit has arrived.")
    }

    func testATopTierMergeWhileAClayPitWaitsShowsOneNoticeWithBothTexts() throws {
        var board = Board()
        for c in Board.allCoords {
            board[c] = .item(Item(chain: .stone, tier: 1))
        }
        let frame = Item(chain: .lumber, tier: 5)
        board[Coord(0, 0)] = .item(frame)
        board[Coord(1, 0)] = .item(frame)
        let lower = Set((1...5).map { Item(chain: .lumber, tier: $0) })
        let model = try makeModel(GameState(board: board, discovered: lower, pendingGenerators: [.roofing]))
        model.drop(from: Coord(0, 0), to: Coord(1, 0))
        XCTAssertEqual(model.notice?.kind, .readyForTown)
        XCTAssertEqual(model.notice?.text, "Timber wall is ready for the town. The Clay pit has arrived.")
    }

    // MARK: No blueprint yet

    func testPickingAStoredPartWithNoBlueprintSaysToPlaceOneAndDoesNotPick() throws {
        let model = try makeModel(newGame(storage: [roof]))
        model.tapStorage(0)
        XCTAssertEqual(model.townMode, .idle)
        XCTAssertEqual(model.notice?.kind, .notAllowed)
        XCTAssertEqual(model.notice?.text, "Place a blueprint first. Tap Build.")
    }

    func testDraggingAStoredPartWithNoBlueprintSaysToPlaceOne() throws {
        let model = try makeModel(newGame(storage: [roof]))
        model.dropPart(0, on: Coord(0, 0))
        XCTAssertEqual(model.notice?.kind, .notAllowed)
        XCTAssertEqual(model.notice?.text, "Place a blueprint first. Tap Build.")
        XCTAssertEqual(model.state.storage, [roof])
    }

    // MARK: Parts by drag

    func testDroppingAPartOnTheBlueprintPutsItIn() throws {
        let model = try makeModel(newGame(storage: [wall]))
        model.startPlacing(.cottage)
        model.tapTownTile(Coord(0, 0))
        model.dropPart(0, on: Coord(1, 1))
        XCTAssertTrue(model.state.storage.isEmpty)
        XCTAssertEqual(model.state.town.blueprint?.parts, [wall])
        XCTAssertEqual(try saved().town.blueprint?.parts, [wall])
        XCTAssertEqual(model.townMode, .idle)
    }

    func testDroppingAPartAwayFromTheBlueprintKeepsItInStorage() throws {
        let model = try makeModel(newGame(storage: [wall]))
        model.startPlacing(.cottage)
        model.tapTownTile(Coord(0, 0))
        model.dropPart(0, on: Coord(6, 6))
        XCTAssertEqual(model.notice?.text, "Tap the blueprint to put the part in.")
        XCTAssertEqual(model.state.storage, [wall])
    }

    // MARK: Dragging a building

    func testDraggingABuildingToAFreeSpotMovesAndSaves() throws {
        let model = try makeModel(newGame())
        model.startPlacing(.cottage)
        model.tapTownTile(Coord(0, 0))
        let id = try XCTUnwrap(model.state.town.blueprint?.id)
        model.dragBuilding(id, to: Coord(5, 2))
        XCTAssertEqual(model.state.town.building(id: id)?.origin, Coord(5, 2))
        XCTAssertEqual(try saved().town.building(id: id)?.origin, Coord(5, 2))
        XCTAssertEqual(model.townMode, .idle)
    }

    func testDraggingABuildingToASpotThatDoesNotFitLeavesItAndSaysSo() throws {
        let model = try makeModel(newGame())
        model.startPlacing(.cottage)
        model.tapTownTile(Coord(0, 0))
        let id = try XCTUnwrap(model.state.town.blueprint?.id)
        model.dragBuilding(id, to: Coord(7, 9))
        XCTAssertEqual(model.state.town.building(id: id)?.origin, Coord(0, 0))
        XCTAssertEqual(model.notice?.kind, .notAllowed)
        XCTAssertEqual(model.notice?.text, "It does not fit there.")
    }

    // MARK: What is on disk after each town change

    func testTheSavedTownFollowsPlacingFillingRoadAndMoving() throws {
        var g = newGame(storage: [wall])
        g.town.roadStock = 1
        let model = try makeModel(g)

        model.startPlacing(.cottage)
        model.tapTownTile(Coord(1, 8))
        let id = try XCTUnwrap(model.state.town.blueprint?.id)
        XCTAssertEqual(try saved().town.blueprint?.origin, Coord(1, 8), "after placing")

        model.tapStorage(0)
        model.tapTownTile(Coord(1, 8))
        XCTAssertEqual(try saved().town.blueprint?.parts, [wall], "after adding a part")
        XCTAssertTrue(try saved().storage.isEmpty)

        model.toggleRoadMode()
        model.tapTownTile(Coord(0, 0))
        XCTAssertTrue(try saved().town.roads.contains(Coord(0, 0)), "after laying road")
        XCTAssertEqual(try saved().town.roadStock, 0)
        model.toggleRoadMode()

        model.tapTownTile(Coord(1, 8))
        model.tapTownTile(Coord(5, 2))
        XCTAssertEqual(try saved().town.building(id: id)?.origin, Coord(5, 2), "after moving")
    }

    // MARK: Picking, collecting and removing

    func testPickingACottageWithCoinsWaitingPicksItInsteadOfCollecting() throws {
        let (model, id) = try modelWithFinishedCottage()
        XCTAssertEqual(model.amountWaiting(in: id), 20)
        model.pickBuilding(id)
        XCTAssertEqual(model.townMode, .building(id: id))
        XCTAssertEqual(model.state.coins, 0)
        XCTAssertEqual(model.amountWaiting(in: id), 20)
    }

    func testTappingAFinishedCottageWithNothingWaitingPicksIt() throws {
        let (model, id) = try modelWithFinishedCottage()
        model.tapTownTile(Coord(1, 8))
        XCTAssertEqual(model.state.coins, 20)
        XCTAssertEqual(model.amountWaiting(in: id), 0)
        model.tapTownTile(Coord(1, 8))
        XCTAssertEqual(model.townMode, .building(id: id))
        XCTAssertEqual(model.state.coins, 20)
    }

    func testTappingThePickedBuildingAgainDropsThePick() throws {
        let (model, id) = try modelWithFinishedCottage()
        model.pickBuilding(id)
        let noticeBefore = model.notice?.id
        model.tapTownTile(Coord(2, 9))
        XCTAssertEqual(model.notice?.id, noticeBefore, "dropping the pick is not a refused move")
        XCTAssertEqual(model.townMode, .idle)
        XCTAssertEqual(model.state.town.building(id: id)?.origin, Coord(1, 8))
        XCTAssertEqual(model.state.coins, 0)
    }

    func testARemovedBlueprintWithPartsStaysAndSaysWhy() throws {
        let model = try makeModel(newGame(storage: [wall]))
        model.startPlacing(.cottage)
        model.tapTownTile(Coord(0, 0))
        model.tapStorage(0)
        model.tapTownTile(Coord(0, 0))
        let id = try XCTUnwrap(model.state.town.blueprint?.id)
        model.tapTownTile(Coord(0, 0))
        XCTAssertEqual(model.townMode, .building(id: id))
        model.removePickedBlueprint()
        XCTAssertNotNil(model.state.town.building(id: id))
        XCTAssertEqual(model.notice?.kind, .notAllowed)
        XCTAssertEqual(model.notice?.text, "A blueprint with parts in it can move but not go away.")
    }

    // MARK: The shop

    func testBuyingRoadWithTooFewCoinsSaysThePriceAndChangesNothing() throws {
        var g = newGame()
        g.coins = Economy.roadPrice - 1
        let model = try makeModel(g)
        model.buyRoad()
        XCTAssertEqual(model.notice?.kind, .notAllowed)
        XCTAssertEqual(model.notice?.text, "A road tile costs 5 coins.")
        XCTAssertEqual(model.state.coins, Economy.roadPrice - 1)
        XCTAssertEqual(model.state.town.roadStock, 0)
    }

    // MARK: What Build offers

    func testTheBuildOfferNamesTheSizeAndTheParts() {
        XCTAssertEqual(
            Catalog.building(.cottage).offerText,
            "Cottage, 2 by 2: needs 2 Timber walls, 1 Stone foundation, 1 Roof"
        )
        // The button is short so the menu never cuts it off; the full offer is the menu's message.
        XCTAssertEqual(Catalog.building(.cottage).offerTitle, "Cottage, 2 by 2")
    }

    func testPickingAPartWhilePlacingSaysToPlaceFirst() throws {
        let model = try makeModel(newGame(storage: [roof]))
        model.startPlacing(.cottage)
        model.tapStorage(0)
        XCTAssertEqual(model.notice?.text, "Tap where the cottage goes first.")
        XCTAssertEqual(model.townMode, .placing(.cottage))
    }
}
