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
        return GameModel(saveURL: saveURL, clock: { clock.now }, calendar: calendar)
    }

    /// Days start at midnight in GMT+14, a zone no test machine sits in, so a model that ignored this calendar for the
    /// phone's own would fail. `TimeZone(secondsFromGMT:)` keeps it the same on Linux CI.
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 14 * 3600) ?? .gmt
        return calendar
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

    // MARK: Placing the oven from storage

    private let wall = Item(chain: .lumber, tier: 6)

    private func gameWithStoredOven(storage: [Item]? = nil) -> GameState {
        var g = GameState.newGame()
        g.storage = storage ?? [ovenPiece]
        return g
    }

    func testPickingTheOvenInStorageNeedsNoBlueprintAndShowsNoBanner() throws {
        let model = try makeModel(gameWithStoredOven())
        model.tapStorage(0)
        XCTAssertEqual(model.townMode, .producer(index: 0))
        XCTAssertNil(model.notice)
        model.tapStorage(0)
        XCTAssertEqual(model.townMode, .idle, "a second tap drops the pick")
    }

    func testTappingARoadTileWithTheOvenPickedSaysItDoesNotFitAndKeepsThePick() throws {
        let model = try makeModel(gameWithStoredOven())
        model.tapStorage(0)
        model.tapTownTile(Coord(3, 8))
        XCTAssertEqual(model.notice?.kind, .notAllowed)
        XCTAssertEqual(model.notice?.text, "The Bakery oven does not fit there.")
        XCTAssertEqual(model.townMode, .producer(index: 0))
        XCTAssertEqual(model.state.storage, [ovenPiece])
        XCTAssertTrue(model.state.town.buildings.isEmpty)
    }

    func testTappingAFreeTilePlacesTheOvenAndSaves() throws {
        let model = try makeModel(gameWithStoredOven())
        model.tapStorage(0)
        model.tapTownTile(ovenTile)
        XCTAssertEqual(model.townMode, .idle)
        XCTAssertNil(model.notice)
        XCTAssertTrue(model.state.storage.isEmpty)
        let oven = try XCTUnwrap(model.state.town.buildings.first)
        XCTAssertEqual(oven.kind, .oven)
        XCTAssertEqual(oven.origin, ovenTile)
        XCTAssertTrue(oven.isFinished)
        XCTAssertEqual(model.amountWaiting(in: oven.id), 1, "a placed oven starts with 1 basket ready")
        let reloaded = try saved()
        XCTAssertEqual(reloaded.town.buildings.first?.kind, .oven, "the save file has the oven")
        XCTAssertTrue(reloaded.storage.isEmpty)
    }

    func testPlacingTheOvenWorksWhileABlueprintIsWaiting() throws {
        var g = gameWithStoredOven(storage: [wall, ovenPiece])
        XCTAssertEqual(g.placeBlueprint(.cottage, at: Coord(5, 0)), .placed(id: 1))
        let model = try makeModel(g)
        model.tapStorage(1)
        XCTAssertEqual(model.townMode, .producer(index: 1))
        XCTAssertNil(model.notice)
        model.tapTownTile(ovenTile)
        XCTAssertEqual(model.state.storage, [wall])
        XCTAssertEqual(model.state.town.buildings.map(\.kind), [.cottage, .oven])
        XCTAssertFalse(try XCTUnwrap(model.state.town.blueprint).isFinished, "the blueprint is still waiting")
    }

    func testDraggingTheOvenFromStorageOntoAFreeTilePlacesIt() throws {
        let model = try makeModel(gameWithStoredOven())
        model.dropPart(0, on: ovenTile)
        XCTAssertEqual(model.townMode, .idle)
        XCTAssertNil(model.notice)
        XCTAssertTrue(model.state.storage.isEmpty)
        XCTAssertEqual(model.state.town.buildings.first?.kind, .oven)
        XCTAssertEqual(try saved().town.buildings.first?.kind, .oven)
    }

    func testDraggingTheOvenOntoARoadSaysItDoesNotFitAndLeavesItInStorage() throws {
        let model = try makeModel(gameWithStoredOven())
        model.tapStorage(0)
        model.dropPart(0, on: Coord(3, 8))
        XCTAssertEqual(model.notice?.kind, .notAllowed)
        XCTAssertEqual(model.notice?.text, "The Bakery oven does not fit there.")
        XCTAssertEqual(model.townMode, .idle, "a drag ends the pick")
        XCTAssertEqual(model.state.storage, [ovenPiece])
    }

    func testDraggingTheOvenOffTheGridSaysItDoesNotFitAndChangesNothing() throws {
        let model = try makeModel(gameWithStoredOven())
        let before = model.state
        for c in [Coord(-1, 0), Coord(0, -1), Coord(Town.width, 0), Coord(0, Town.height), Coord(-1, Town.height)] {
            model.dropPart(0, on: c)
            XCTAssertEqual(model.notice?.kind, .notAllowed, "\(c)")
            XCTAssertEqual(model.notice?.text, "The Bakery oven does not fit there.", "\(c)")
            XCTAssertEqual(model.townMode, .idle, "\(c)")
            XCTAssertEqual(model.state, before, "\(c)")
        }
    }

    func testDraggingAPartOffTheGridChangesNothing() throws {
        var g = gameWithStoredOven(storage: [wall])
        XCTAssertEqual(g.placeBlueprint(.cottage, at: Coord(5, 0)), .placed(id: 1))
        let model = try makeModel(g)
        let before = model.state
        model.dropPart(0, on: Coord(-1, 0))
        model.dropPart(0, on: Coord(Town.width, Town.height))
        XCTAssertEqual(model.notice?.text, "Tap the blueprint to put the part in.")
        XCTAssertEqual(model.state, before)
    }

    /// A cottage blueprint at (5,0) holding 1 Timber wall, with a second wall and the oven waiting in storage.
    private func gameWithABlueprintAndTheOvenWaiting() -> GameState {
        var g = gameWithStoredOven(storage: [wall, wall, ovenPiece])
        XCTAssertEqual(g.placeBlueprint(.cottage, at: Coord(5, 0)), .placed(id: 1))
        XCTAssertEqual(g.addPart(fromStorage: 0, now: clock.now), .added(wall))
        XCTAssertEqual(g.storage, [wall, ovenPiece])
        return g
    }

    func testTheOvenPickedFromStorageNeverGoesIntoTheBlueprintOnATap() throws {
        let model = try makeModel(gameWithABlueprintAndTheOvenWaiting())
        let before = model.state
        model.tapStorage(1)
        XCTAssertEqual(model.townMode, .producer(index: 1))
        model.tapTownTile(Coord(5, 0))
        XCTAssertEqual(model.notice?.kind, .notAllowed)
        XCTAssertEqual(model.notice?.text, "The Bakery oven does not fit there.")
        XCTAssertEqual(model.state, before, "the blueprint's parts and storage are as they were")
        XCTAssertEqual(try XCTUnwrap(model.state.town.blueprint).parts, [wall])
        XCTAssertEqual(model.state.storage, [wall, ovenPiece])
        XCTAssertEqual(model.townMode, .producer(index: 1), "the pick stays, so another tile can be tried")
    }

    func testTheOvenDraggedOntoTheBlueprintNeverGoesIntoIt() throws {
        let model = try makeModel(gameWithABlueprintAndTheOvenWaiting())
        let before = model.state
        model.dropPart(1, on: Coord(6, 1))
        XCTAssertEqual(model.notice?.kind, .notAllowed)
        XCTAssertEqual(model.notice?.text, "The Bakery oven does not fit there.")
        XCTAssertEqual(model.state, before, "the blueprint's parts and storage are as they were")
        XCTAssertEqual(try XCTUnwrap(model.state.town.blueprint).parts, [wall])
        XCTAssertEqual(model.state.storage, [wall, ovenPiece])
        XCTAssertEqual(model.townMode, .idle, "a drag ends the pick")
    }

    func testAPickedTimberWallWithNoBlueprintStillSaysToPlaceOne() throws {
        let model = try makeModel(gameWithStoredOven(storage: [wall]))
        model.tapStorage(0)
        XCTAssertEqual(model.townMode, .idle)
        XCTAssertEqual(model.notice?.kind, .notAllowed)
        XCTAssertEqual(model.notice?.text, "Place a blueprint first. Tap Build.")
    }

    // MARK: No road badge

    private func finished(_ kind: BuildingKind, id: Int, at origin: Coord) -> Building {
        var b = Building(id: id, kind: kind, origin: origin)
        b.parts = Catalog.building(kind).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
        b.isFinished = true
        b.earningSince = clock.now
        return b
    }

    func testOnlyABuildingThatMakesSomethingNeedsARoad() throws {
        var g = GameState.newGame()
        g.town.buildings = [
            finished(.warehouse, id: 0, at: Coord(0, 0)),
            finished(.oven, id: 1, at: Coord(6, 0)),
            finished(.oven, id: 2, at: Coord(4, 7)),
        ]
        g.town.nextBuildingID = 3
        let model = try makeModel(g)
        XCTAssertFalse(model.needsRoad(0), "a Warehouse earns nothing, so it never shows the badge")
        XCTAssertTrue(model.needsRoad(1), "an oven off the road is not baking")
        XCTAssertFalse(model.needsRoad(2), "(4,7) touches the road at (3,7)")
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

    // MARK: Blueprints in the Build menu

    private let foundation = Item(chain: .stone, tier: 6)
    private let roof = Item(chain: .roofing, tier: 6)

    func testTheLockedBlueprintLineSaysTheGoalAndThePrice() {
        XCTAssertEqual(
            Catalog.building(.warehouse).unlockText(price: 120, levelNeeded: 2, buyableFromLevel: 1, level: 1),
            "Warehouse: free at town level 2 (you are level 1), or buy it now for 120 coins."
        )
        XCTAssertEqual(
            Catalog.building(.townhall).unlockText(price: 300, levelNeeded: 3, buyableFromLevel: 2, level: 1),
            "Town Hall: free at town level 3 (you are level 1). It can be bought from level 2."
        )
        XCTAssertEqual(
            Catalog.building(.townhall).unlockText(price: 300, levelNeeded: 3, buyableFromLevel: 2, level: 2),
            "Town Hall: free at town level 3 (you are level 2), or buy it now for 300 coins."
        )
    }

    func testBuyingTheWarehouseBlueprintWithTooFewCoinsSaysThePriceAndChangesNothing() throws {
        var g = GameState.newGame()
        g.coins = 119
        let model = try makeModel(g)
        model.buyBlueprint(.warehouse)
        XCTAssertEqual(model.notice?.kind, .notAllowed)
        XCTAssertEqual(model.notice?.text, "The Warehouse blueprint costs 120 coins.")
        XCTAssertEqual(model.state.coins, 119)
        XCTAssertFalse(model.state.ownedBlueprints.contains(.warehouse))
        XCTAssertEqual(model.townMode, .idle)
    }

    func testBuyingTheWarehouseBlueprintSpendsCoinsSavesAndGoesToPlacing() throws {
        var g = GameState.newGame()
        g.coins = 130
        let model = try makeModel(g)
        model.buyBlueprint(.warehouse)
        XCTAssertEqual(model.state.coins, 10)
        XCTAssertTrue(model.state.ownedBlueprints.contains(.warehouse))
        XCTAssertEqual(model.townMode, .placing(.warehouse))
        XCTAssertNil(model.notice, "the next step is choosing where it goes, so there is no banner")
        let reloaded = try saved()
        XCTAssertEqual(reloaded.coins, 10, "saved")
        XCTAssertTrue(reloaded.ownedBlueprints.contains(.warehouse))
    }

    func testBuyingABlueprintAlreadyOwnedOrNeverSoldDoesNothing() throws {
        var g = GameState.newGame()
        g.coins = 500
        g.ownedBlueprints = [.warehouse]
        let model = try makeModel(g)
        model.buyBlueprint(.warehouse)
        model.buyBlueprint(.cottage)
        model.buyBlueprint(.oven)
        XCTAssertEqual(model.state.coins, 500)
        XCTAssertEqual(model.townMode, .idle)
        XCTAssertNil(model.notice)
    }

    func testStartPlacingRefusesWhatTheMenuWouldNotOffer() throws {
        let unowned = try makeModel(GameState.newGame())
        unowned.startPlacing(.warehouse)
        XCTAssertEqual(unowned.townMode, .idle, "a Warehouse blueprint not owned yet")
        unowned.startPlacing(.oven)
        XCTAssertEqual(unowned.townMode, .idle, "the oven is not a blueprint")

        var owned = GameState.newGame()
        owned.ownedBlueprints = [.warehouse]
        let ready = try makeModel(owned)
        ready.startPlacing(.warehouse)
        XCTAssertEqual(ready.townMode, .placing(.warehouse))

        var built = owned
        built.town.buildings = [finished(.warehouse, id: 1, at: Coord(0, 0))]
        built.town.nextBuildingID = 2
        let already = try makeModel(built)
        already.startPlacing(.warehouse)
        XCTAssertEqual(already.townMode, .idle, "only one Warehouse in the town")
    }

    /// `finishedBefore` finished cottages along the top row, and a cottage blueprint at (0,2) holding 3 of its 4 parts
    /// with the Roof waiting in storage.
    private func gameWithLastCottagePartInStorage(finishedBefore: Int) -> GameState {
        var g = GameState.newGame()
        for i in 0..<finishedBefore {
            g.town.buildings.append(finished(.cottage, id: i + 1, at: Coord(i * 2, 0)))
        }
        g.town.nextBuildingID = finishedBefore + 1
        g.storage = [wall, wall, foundation, roof]
        XCTAssertEqual(g.placeBlueprint(.cottage, at: Coord(0, 2)), .placed(id: finishedBefore + 1))
        for _ in 0..<3 {
            _ = g.addPart(fromStorage: 0, now: clock.now)
        }
        return g
    }

    func testTheThirdCottageBannerSaysTheWarehouseBlueprintIsFree() throws {
        let model = try makeModel(gameWithLastCottagePartInStorage(finishedBefore: 2))
        XCTAssertTrue(model.state.hasGenerator(.bakery), "the Flour sack came with the first cottage")
        XCTAssertFalse(model.state.ownedBlueprints.contains(.warehouse))
        model.tapStorage(0)
        model.tapTownTile(Coord(0, 2))
        clock.now = clock.now.addingTimeInterval(86_400)
        model.catchUp()
        model.closeLevelMoment()
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(
            model.notice?.text,
            "Cottage finished! Town level 2! Energy refilled. The Warehouse blueprint is free to build. The Flower basket has arrived."
        )
        XCTAssertTrue(model.state.ownedBlueprints.contains(.warehouse))
        XCTAssertTrue(try saved().ownedBlueprints.contains(.warehouse))
    }

    func testTheSecondCottageBannerHasNoMilestoneSentence() throws {
        let model = try makeModel(gameWithLastCottagePartInStorage(finishedBefore: 1))
        model.tapStorage(0)
        model.tapTownTile(Coord(0, 2))
        clock.now = clock.now.addingTimeInterval(86_400)
        model.catchUp()
        XCTAssertEqual(model.notice?.text, "Cottage finished!")
    }

    func testFinishingTheWarehouseSaysStorageHoldsSixteen() throws {
        var g = GameState.newGame()
        g.ownedBlueprints = [.warehouse]
        g.storage = [wall, wall, wall, wall, foundation, foundation, roof]
        XCTAssertEqual(g.placeBlueprint(.warehouse, at: Coord(0, 2)), .placed(id: 1))
        for _ in 0..<6 {
            _ = g.addPart(fromStorage: 0, now: clock.now)
        }
        XCTAssertEqual(g.storageCapacity, 6)
        let model = try makeModel(g)
        model.tapStorage(0)
        model.tapTownTile(Coord(0, 2))
        clock.now = clock.now.addingTimeInterval(86_400)
        model.catchUp()
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(model.notice?.text, "Warehouse finished! Storage holds 16.")
        XCTAssertEqual(model.state.storageCapacity, 16)
        XCTAssertEqual(try saved().storageCapacity, 16)
    }

    // MARK: Building names in banners

    /// A game that owns the Warehouse blueprint, with `storage` waiting.
    private func gameOwningTheWarehouse(storage: [Item] = []) -> GameState {
        var g = GameState.newGame()
        g.ownedBlueprints = [.warehouse]
        g.storage = storage
        return g
    }

    func testTheWarehouseKeepsItsCapitalInTheBannersTheCottageWritesLowercase() throws {
        let model = try makeModel(gameOwningTheWarehouse(storage: [wall]))
        model.startPlacing(.warehouse)
        model.tapStorage(0)
        XCTAssertEqual(model.notice?.text, "Tap where the Warehouse goes first.")
        XCTAssertEqual(model.townMode, .placing(.warehouse))
        model.tapTownTile(Coord(6, 0))
        XCTAssertEqual(model.notice?.text, "The Warehouse does not fit there.", "3 tiles wide from column 6 runs off the grid")
        XCTAssertEqual(model.townMode, .placing(.warehouse))
    }

    func testAWarehouseThatHasAllItsWallsSaysSoWithACapital() throws {
        let model = try makeModel(gameOwningTheWarehouse(storage: Array(repeating: wall, count: 5)))
        model.startPlacing(.warehouse)
        model.tapTownTile(Coord(0, 2))
        for _ in 0..<5 {
            model.tapStorage(0)
            model.tapTownTile(Coord(0, 2))
        }
        XCTAssertEqual(model.notice?.text, "The Warehouse has all its Timber walls.")
        XCTAssertEqual(model.state.storage, [wall], "the fifth wall stays in storage")
    }

    // MARK: Shop pieces

    private let brick = Item(chain: .stone, tier: 3)

    func testBuyingABrickPutsItNearTheMiddleSpendsCoinsAndRaisesThePrice() throws {
        var g = GameState.newGame()
        g.coins = 100
        let model = try makeModel(g)
        XCTAssertNil(model.state.board[Coord(3, 4)], "the cell nearest the middle is free")
        XCTAssertEqual(model.price(of: brick), 15)
        model.buyPiece(brick)
        XCTAssertEqual(model.state.board[Coord(3, 4)], .item(brick))
        XCTAssertEqual(model.state.coins, 85)
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(model.notice?.text, "Brick went to the board.")
        XCTAssertEqual(model.price(of: brick), 25)
        XCTAssertEqual(try saved().coins, 85, "saved")
        XCTAssertEqual(try saved().board[Coord(3, 4)], .item(brick))
    }

    func testBuyingABrickWithTooFewCoinsSaysThePriceAndChangesNothing() throws {
        var g = GameState.newGame()
        g.coins = 14
        let model = try makeModel(g)
        model.buyPiece(brick)
        XCTAssertEqual(model.notice?.kind, .notAllowed)
        XCTAssertEqual(model.notice?.text, "Brick costs 15 coins.")
        XCTAssertEqual(model.state.coins, 14)
        XCTAssertNil(model.state.board[Coord(3, 4)])
        XCTAssertEqual(model.price(of: brick), 15)
    }

    func testBuyingWithAFullBoardSaysSoAndChangesNothing() throws {
        var g = GameState.newGame()
        g.coins = 100
        for c in Board.allCoords where g.board[c] == nil { g.board[c] = .item(Item(chain: .stone, tier: 1)) }
        let model = try makeModel(g)
        model.buyPiece(brick)
        XCTAssertEqual(model.notice?.kind, .boardFull)
        XCTAssertEqual(model.notice?.text, "The board is full. Make room first.")
        XCTAssertEqual(model.state.coins, 100)
        XCTAssertEqual(model.price(of: brick), 15)
    }

    func testAPieceTheShopDoesNotSellHasNoPriceAndBuyingItDoesNothing() throws {
        var g = GameState.newGame()
        g.coins = 100
        let model = try makeModel(g)
        let twig = Item(chain: .lumber, tier: 1)
        XCTAssertNil(model.price(of: twig))
        model.buyPiece(twig)
        XCTAssertNil(model.notice)
        XCTAssertEqual(model.state.coins, 100)
    }

    func testThePriceGoesBackToTheStartAfterMidnightOnTheModelsCalendar() throws {
        var g = GameState.newGame()
        g.coins = 100
        let model = try makeModel(g)
        // The clock starts at 17:20 GMT on 4 Feb 1970, which is 07:20 on 5 Feb in GMT+14. The next midnight there is
        // 10:00 GMT on 5 Feb (3_060_000 seconds in). A model on a GMT calendar would see the new day at 00:00 GMT,
        // 10 hours earlier.
        model.buyPiece(brick)
        XCTAssertEqual(model.price(of: brick), 25)
        let midnight = try XCTUnwrap(calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: clock.now)))
        XCTAssertEqual(midnight, Date(timeIntervalSince1970: 3_060_000), "local midnight in GMT+14")
        clock.now = midnight.addingTimeInterval(-60)
        XCTAssertEqual(model.price(of: brick), 25, "a minute before local midnight is still today")
        clock.now = midnight.addingTimeInterval(60)
        XCTAssertEqual(model.price(of: brick), 15, "a minute after local midnight is a new day")
    }

    // MARK: Scene

    func testTheSceneIsTheQuarryOnlyForAStoneFoundationOrARoof() {
        XCTAssertEqual(SceneKind(nextPart: nil), .lumberyard)
        XCTAssertEqual(SceneKind(nextPart: wall), .lumberyard)
        XCTAssertEqual(SceneKind(nextPart: foundation), .quarry)
        XCTAssertEqual(SceneKind(nextPart: roof), .quarry)
    }

    func testTheSceneFollowsTheBlueprintsNextPart() throws {
        var g = GameState.newGame()
        g.storage = [wall, wall, foundation, roof]
        let model = try makeModel(g)
        XCTAssertEqual(model.scene, .lumberyard, "no blueprint")
        model.startPlacing(.cottage)
        model.tapTownTile(Coord(0, 2))
        XCTAssertNotNil(model.state.town.blueprint)
        XCTAssertEqual(model.scene, .lumberyard, "a blueprint with no parts needs a wall")
        model.tapStorage(0)
        model.tapTownTile(Coord(0, 2))
        XCTAssertEqual(model.scene, .lumberyard, "one more wall to go")
        model.tapStorage(0)
        model.tapTownTile(Coord(0, 2))
        XCTAssertEqual(model.scene, .quarry, "both walls are in, so the foundation is next")
        model.tapStorage(0)
        model.tapTownTile(Coord(0, 2))
        XCTAssertEqual(model.scene, .quarry, "the roof is next")
        model.tapStorage(0)
        model.tapTownTile(Coord(0, 2))
        XCTAssertEqual(model.notice?.text, "Cottage finished! The Flour sack has arrived. Energy is on: each tap uses 1, and 1 comes back every 2 min.")
        XCTAssertEqual(model.scene, .lumberyard, "nothing is missing once the cottage is finished")
    }
}
