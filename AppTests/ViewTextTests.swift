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

    /// A new game with `cottages` finished cottages and `parkBeds` Park beds placed as decor, its milestones handed out.
    private func town(cottages: Int, parkBeds: Int = 0) -> GameState {
        var g = GameState.newGame()
        for i in 0..<cottages {
            var b = Building(id: i + 1, kind: .cottage, origin: Coord((i % 4) * 2, (i / 4) * 2))
            b.parts = Catalog.building(.cottage).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
            b.isFinished = true
            g.town.buildings.append(b)
        }
        for j in 0..<parkBeds {
            var bed = Building(id: cottages + j + 1, kind: .parkbed, origin: Coord(7, 9 - j))
            bed.parts = [Item(chain: .garden, tier: 6)]
            bed.isFinished = true
            g.town.buildings.append(bed)
        }
        g.town.nextBuildingID = cottages + parkBeds + 1
        g.catchUp(now: Date(timeIntervalSince1970: 3_000_000))
        return g
    }

    func testAtLevel1TheMenuOffersTheCottageAndTheWarehouseAndSaysWhenTheTownHallCanBeBought() {
        let g = town(cottages: 0)
        XCTAssertEqual(
            TownToolRow.menuButtons(in: g).map(\.title),
            ["Cottage, 2 by 2", "Buy Warehouse blueprint, 120 coins"],
            "no Town Hall button below level 2"
        )
        XCTAssertEqual(TownToolRow.menuMessage(in: g), [
            "Cottage, 2 by 2: needs 2 Timber walls, 1 Stone foundation, 1 Roof",
            "Warehouse: free at town level 2 (you are level 1), or buy it now for 120 coins.",
            "Town Hall: free at town level 3 (you are level 1). It can be bought from level 2.",
        ].joined(separator: "\n"))
    }

    func testAtLevel2TheMenuOffersToBuyTheTownHall() {
        let g = town(cottages: 3)
        XCTAssertEqual(
            TownToolRow.menuButtons(in: g),
            [
                TownToolRow.MenuButton(title: "Cottage, 2 by 2", kind: .cottage, buys: false),
                TownToolRow.MenuButton(title: "Warehouse, 3 by 2", kind: .warehouse, buys: false),
                TownToolRow.MenuButton(title: "Buy Town Hall blueprint, 300 coins", kind: .townhall, buys: true),
            ]
        )
        XCTAssertEqual(TownToolRow.menuMessage(in: g), [
            "Cottage, 2 by 2: needs 2 Timber walls, 1 Stone foundation, 1 Roof",
            "Warehouse, 3 by 2: needs 4 Timber walls, 2 Stone foundations, 1 Roof",
            "Town Hall: free at town level 3 (you are level 2), or buy it now for 300 coins.",
        ].joined(separator: "\n"))
    }

    func testAtLevel3TheMenuOffersAllThreeBlueprints() {
        let g = town(cottages: 8)
        XCTAssertEqual(
            TownToolRow.menuButtons(in: g).map(\.title),
            ["Cottage, 2 by 2", "Warehouse, 3 by 2", "Town Hall, 3 by 3"]
        )
        XCTAssertTrue(
            TownToolRow.menuMessage(in: g).hasSuffix("Town Hall, 3 by 3: needs 4 Timber walls, 3 Stone foundations, 2 Roofs, 1 Park bed")
        )
    }

    // MARK: Level line

    func testTheLevelLineShowsTheLevelAndThePointsToTheNext() {
        let level1 = town(cottages: 0).townLevel
        XCTAssertEqual(TownView.levelText(level1), "Level 1 · 0 of 6")
        XCTAssertEqual(TownView.levelSpoken(level1), "Town level 1, 0 of 6 points to level 2. 0 residents, 0 Charm.")
        XCTAssertEqual(TownView.levelProgress(level1), 0)
        let level2 = town(cottages: 3, parkBeds: 1).townLevel
        XCTAssertEqual(TownView.levelText(level2), "Level 2 · 11 of 16")
        XCTAssertEqual(TownView.levelSpoken(level2), "Town level 2, 11 of 16 points to level 3. 6 residents, 5 Charm.")
        XCTAssertEqual(TownView.levelProgress(level2), 11.0 / 16.0)
    }

    func testAtTheTopLevelTheLineShowsTheLevelOnly() {
        let top = town(cottages: 4, parkBeds: 2).townLevel
        XCTAssertEqual(TownView.levelText(top), "Level 3")
        XCTAssertEqual(TownView.levelSpoken(top), "Town level 3, the top level. 8 residents, 10 Charm.")
        XCTAssertEqual(TownView.levelProgress(top), 1)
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

    func testPickingAParkBedAlsoNamesTheTownHallWhenItWantsOne() {
        let parkBed = Item(chain: .garden, tier: 6)
        var g = GameState.newGame()
        g.storage = [parkBed]
        XCTAssertEqual(instruction(.producer(index: 0), g), "Tap where the Park bed goes.")
        var hall = Building(id: g.town.nextBuildingID, kind: .townhall, origin: Coord(0, 0))
        hall.parts = Catalog.building(.townhall).parts
            .flatMap { Array(repeating: $0.item, count: $0.count) }
            .filter { $0 != parkBed }
        g.town.buildings.append(hall)
        g.town.nextBuildingID += 1
        XCTAssertEqual(
            instruction(.producer(index: 0), g),
            "Tap a grass tile for the Park bed, or the Town Hall blueprint to put it in."
        )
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

    // MARK: Level card

    func testTheLevelCardTitleNamesTheLevel() {
        XCTAssertEqual(LevelUpCard.title(level: 2), "Town level 2")
        XCTAssertEqual(LevelUpCard.title(level: 3), "Town level 3")
    }

    func testTheLevelCardsButtonSaysContinue() {
        XCTAssertEqual(LevelUpCard.continueLabel, "Continue")
    }

    // MARK: Settings

    func testTheSettingsSheetUsesTheseWords() {
        XCTAssertEqual(SettingsSheet.title, "Settings")
        XCTAssertEqual(SettingsSheet.soundEffects, "Sound effects")
        XCTAssertEqual(SettingsSheet.music, "Music")
        XCTAssertEqual(SettingsSheet.haptics, "Haptics")
        XCTAssertEqual(SettingsSheet.close, "Close")
    }

    func testStartOverInSettingsAsksFirstAndSaysWhatGoes() {
        XCTAssertEqual(SettingsSheet.startOver, "Start over")
        XCTAssertEqual(SettingsSheet.startOverQuestion, "Start over?")
        XCTAssertEqual(SettingsSheet.startOverMessage, "This clears the board, the town, storage and coins, and the story starts again.")
        XCTAssertEqual(SettingsSheet.cancel, "Cancel")
    }

    func testTheNotesRowTurnsNotesOnUntilTheSystemHasAskedThenOpensTheSettingsApp() {
        XCTAssertEqual(SettingsSheet.notesRowTitle(.neverAsked), "Turn on notes")
        XCTAssertEqual(SettingsSheet.notesRowHint(.neverAsked), "Asks whether Mergevale may send notes")
        XCTAssertEqual(SettingsSheet.notesRowTitle(.asked), "Notification settings")
        XCTAssertEqual(SettingsSheet.notesRowHint(.asked), "Opens Mergevale in the Settings app")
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

    // MARK: Coin flight (phase 5 spec section 4.1)

    func testTheBubblePointIsTheMiddleOfTheBubbleOverACottage() {
        // A 2 by 2 cottage at (2, 3) on the grid above (tiles from (40, 130)): its footprint's middle is
        // x 40 + 3 * 44 = 172. Its top edge is y 130 + 3 * 44 = 262; the bubble's 44 point frame is raised 0.55 of a
        // tile (24.2) above that, so the bubble's middle is 262 - 24.2 + 22 = 259.8.
        let cottage = Building(id: 1, kind: .cottage, origin: Coord(2, 3))
        let p = TownView.bubblePoint(for: cottage, gridFrame: frame, tileSide: 44)
        XCTAssertEqual(p.x, 172, accuracy: 0.001)
        XCTAssertEqual(p.y, 259.8, accuracy: 0.001)
    }

    func testTheBubblePointIsCenteredOverAOneTileOvenAndAThreeTileTownHall() {
        let oven = TownView.bubblePoint(
            for: Building(id: 1, kind: .oven, origin: Coord(5, 0)), gridFrame: frame, tileSide: 44
        )
        XCTAssertEqual(oven.x, 40 + 5.5 * 44, accuracy: 0.001)
        XCTAssertEqual(oven.y, 130 - 24.2 + 22, accuracy: 0.001)
        let hall = TownView.bubblePoint(
            for: Building(id: 2, kind: .townhall, origin: Coord(0, 6)), gridFrame: frame, tileSide: 44
        )
        XCTAssertEqual(hall.x, 40 + 1.5 * 44, accuracy: 0.001)
        XCTAssertEqual(hall.y, 130 + 6 * 44 - 24.2 + 22, accuracy: 0.001)
    }

    func testCoinsFlyFromTheCollectedCottageAndAGiftFromTheTownHall() {
        var town = GameState.newGame().town
        town.buildings.append(Building(id: 1, kind: .cottage, origin: Coord(0, 0)))
        town.buildings.append(Building(id: 2, kind: .townhall, origin: Coord(4, 0)))
        XCTAssertEqual(TownView.building(for: .building(id: 1), in: town)?.kind, .cottage)
        XCTAssertEqual(TownView.building(for: .gift(buildingID: 2), in: town)?.kind, .townhall)
        XCTAssertNil(
            TownView.building(for: .gift(buildingID: nil), in: town), "a gift with no Town Hall flies from nowhere"
        )
        XCTAssertNil(TownView.building(for: .building(id: 9), in: town), "a building that is gone")
    }

    func testTheTownCoinCountRollsUpOnlyForARiseWithMotionOn() {
        XCTAssertTrue(CoinCount.rollsUp(from: 100, to: 120, rollDelay: 0.5, reduceMotion: false))
        XCTAssertFalse(
            CoinCount.rollsUp(from: 120, to: 100, rollDelay: 0.5, reduceMotion: false), "a spend changes at once"
        )
        XCTAssertFalse(CoinCount.rollsUp(from: 100, to: 100, rollDelay: 0.5, reduceMotion: false))
        XCTAssertFalse(
            CoinCount.rollsUp(from: 100, to: 120, rollDelay: nil, reduceMotion: false), "the Board header and the Shop"
        )
        XCTAssertFalse(
            CoinCount.rollsUp(from: 100, to: 120, rollDelay: 0.5, reduceMotion: true),
            "Reduce Motion: the count changes at once"
        )
    }

    // MARK: Tabs (phase 5 decision D8)

    func testTheTabsAreTheBoardThenTheTownWithTheirNamesAndIcons() {
        XCTAssertEqual(RootTab.allCases, [.board, .town])
        XCTAssertEqual(RootTab.allCases.map(\.title), ["Board", "Town"])
        XCTAssertEqual(RootTab.allCases.map(\.systemImage), ["square.grid.3x3.fill", "house.fill"])
    }
}
