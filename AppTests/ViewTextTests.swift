import MergevaleCore
import XCTest
@testable import Mergevale

/// The exact words the town and shop views show and read aloud, and the drop point math, kept out of the views so they
/// can be tested.
final class ViewTextTests: XCTestCase {
    private let wall = Item(chain: .lumber, tier: 6)
    private let oven = Item(chain: .bakery, tier: 6)

    // MARK: Build menu

    func testTheBuyButtonNamesTheBlueprintAndThePrice() {
        XCTAssertEqual(Catalog.building(.warehouse).buyTitle(price: 120), "Buy Warehouse blueprint, 120 coins")
    }

    // MARK: Tool row

    private func instruction(_ mode: TownMode, _ state: GameState = GameState.newGame()) -> String {
        TownToolRow.instruction(for: mode, in: state)
    }

    func testTheIdleTextDependsOnWhetherABlueprintIsWaiting() {
        XCTAssertEqual(instruction(.idle), "Build a cottage, then fill it with parts from storage.")
        var g = GameState.newGame()
        XCTAssertEqual(g.placeBlueprint(.cottage, at: Coord(5, 0)), .placed(id: 1))
        XCTAssertEqual(
            instruction(.idle, g),
            "One blueprint at a time. Tap a part in storage, then the blueprint."
        )
    }

    func testPlacingTheCottageKeepsItsLowercaseText() {
        XCTAssertEqual(instruction(.placing(.cottage)), "Tap where the cottage goes.")
    }

    func testPlacingTheWarehouseKeepsItsCapitalName() {
        XCTAssertEqual(instruction(.placing(.warehouse)), "Tap where the Warehouse goes.")
    }

    func testPickingAStoredPartNamesIt() {
        var g = GameState.newGame()
        g.storage = [wall]
        XCTAssertEqual(instruction(.part(index: 0), g), "Tap the blueprint to put the Timber wall in.")
        XCTAssertEqual(instruction(.part(index: 4), g), "Tap the blueprint to put the part in.")
    }

    func testPickingTheOvenInStorageSaysWhereTheBakeryOvenGoes() {
        var g = GameState.newGame()
        g.storage = [oven]
        XCTAssertEqual(instruction(.producer(index: 0), g), "Tap where the Bakery oven goes.")
        XCTAssertEqual(instruction(.producer(index: 4), g), "Tap where the piece goes.")
    }

    func testMovingAndRoadModesHaveTheirOwnText() {
        XCTAssertEqual(instruction(.building(id: 1)), "Tap where it should go.")
        var g = GameState.newGame()
        g.town.roadStock = 3
        XCTAssertEqual(
            instruction(.road, g),
            "Tap grass to lay road, a road to lift it. Road left: 3."
        )
    }

    // MARK: Storage

    func testTheStorageHeaderSaysHowFullItIs() {
        XCTAssertEqual(StorageRow.header(count: 9, capacity: 16), "Storage 9 of 16")
        XCTAssertEqual(StorageRow.header(count: 0, capacity: 6), "Storage 0 of 6")
    }

    func testAStorageSlotReadsItsKindAndCount() {
        XCTAssertEqual(
            StorageRow.slotLabel(StorageGroup(item: wall, count: 3, firstIndex: 0)),
            "Timber wall, 3 in storage"
        )
    }

    // MARK: Shop

    func testTheRoadButtonReadsWhatItBuysAndForHowMuch() {
        XCTAssertEqual(ShopSheet.roadBuyLabel, "Buy road tile, 5 coins")
    }

    // MARK: Drop point

    /// A 400 by 500 grid view at (16, 100) with 44 point tiles: the tiles are 352 by 440, so they start at (40, 130).
    private let frame = CGRect(x: 16, y: 100, width: 400, height: 500)

    func testAPointOnATileGivesThatTile() {
        XCTAssertEqual(TownView.tile(at: CGPoint(x: 40 + 88 + 1, y: 130 + 132 + 1), gridFrame: frame, tileSide: 44), Coord(2, 3))
        XCTAssertEqual(TownView.tile(at: CGPoint(x: 41, y: 131), gridFrame: frame, tileSide: 44), Coord(0, 0))
    }

    func testAPointInTheSpareRoomLeftOrAboveTheTilesGivesATileOffTheGrid() {
        // Less than a tile left of the first column: truncating toward zero would wrongly give column 0.
        XCTAssertEqual(TownView.tile(at: CGPoint(x: 30, y: 200), gridFrame: frame, tileSide: 44), Coord(-1, 1))
        XCTAssertEqual(TownView.tile(at: CGPoint(x: 100, y: 110), gridFrame: frame, tileSide: 44), Coord(1, -1))
    }

    func testAPointInTheSpareRoomRightOrBelowTheTilesGivesATileOffTheGrid() {
        XCTAssertEqual(TownView.tile(at: CGPoint(x: 395, y: 200), gridFrame: frame, tileSide: 44), Coord(Town.width, 1))
        XCTAssertEqual(TownView.tile(at: CGPoint(x: 100, y: 580), gridFrame: frame, tileSide: 44), Coord(1, Town.height))
    }

    func testAPointOutsideTheGridViewGivesNoTile() {
        XCTAssertNil(TownView.tile(at: CGPoint(x: 5, y: 200), gridFrame: frame, tileSide: 44))
        XCTAssertNil(TownView.tile(at: CGPoint(x: 100, y: 99), gridFrame: frame, tileSide: 44))
        XCTAssertNil(TownView.tile(at: CGPoint(x: 100, y: 200), gridFrame: .zero, tileSide: 44), "the frame is not measured yet")
        XCTAssertNil(TownView.tile(at: CGPoint(x: 100, y: 200), gridFrame: frame, tileSide: 0))
    }
}
