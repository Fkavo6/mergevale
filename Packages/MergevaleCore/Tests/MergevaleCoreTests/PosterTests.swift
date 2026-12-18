import MergevaleCore
import XCTest

/// The villagers and the poster's lines (phase 5 spec section 5.3).
final class PosterTests: XCTestCase {
    /// A finished building of `kind`. Only the kind matters here, so every one sits on the same tile.
    private func finished(_ kind: BuildingKind, id: Int) -> Building {
        var b = Building(id: id, kind: kind, origin: Coord(0, 0))
        b.isFinished = true
        return b
    }

    private func game(_ kinds: [BuildingKind], discovered: Set<Item> = []) -> GameState {
        let buildings = kinds.enumerated().map { finished($0.element, id: $0.offset + 1) }
        return GameState(discovered: discovered, town: Town(buildings: buildings, nextBuildingID: kinds.count + 1))
    }

    private func trueLines(_ g: GameState) -> [Int] {
        PosterLine.allCases.filter(g.isTrue).map(\.rawValue)
    }

    func testEachLineIsTrueOnlyForItsOwnBuildings() {
        XCTAssertEqual(trueLines(game([])), [])
        XCTAssertEqual(trueLines(game([.cottage])), [1])
        XCTAssertEqual(trueLines(game([.cottage, .cottage])), [1, 2])
        XCTAssertEqual(trueLines(game([.cottage, .cottage, .cottage])), [1, 2, 4])
        XCTAssertEqual(trueLines(game([.oven])), [3])
        XCTAssertEqual(trueLines(game([.warehouse])), [6])
        XCTAssertEqual(trueLines(game([.townhall])), [7, 8])
        // One Park bed is 5 points, one short of level 2.
        XCTAssertEqual(trueLines(game([.parkbed])), [5])
    }

    func testAnUnfinishedBuildingKeepsNoLine() {
        var g = game([.cottage, .cottage])
        g.town.buildings[1].isFinished = false
        XCTAssertEqual(trueLines(g), [1])
    }

    func testThePosterIsTrueWithAllEightLinesEvenBelowLevel3() {
        let all = game([.cottage, .cottage, .cottage, .oven, .parkbed, .warehouse, .townhall])
        XCTAssertTrue(all.posterIsTrue)
        XCTAssertEqual(all.townLevel.points, 11, "the smallest town that keeps every line")
        XCTAssertEqual(all.townLevel.level, 2)
        XCTAssertFalse(game([.cottage, .cottage, .cottage, .oven, .warehouse, .townhall]).posterIsTrue)
    }

    func testVillagersArriveWithTheirMoments() {
        func inTown(_ g: GameState) -> [Villager] { Villager.allCases.filter(g.isInTown) }
        XCTAssertEqual(inTown(GameState.newGame()), [.mavis, .tansy])
        XCTAssertEqual(inTown(game([], discovered: [Item(chain: .stone, tier: 6)])), [.mavis, .tansy, .otto])
        XCTAssertEqual(inTown(game([.cottage])), [.mavis, .tansy, .ada])
        XCTAssertEqual(inTown(game([.cottage, .cottage])), [.mavis, .tansy, .ada, .len])
        XCTAssertEqual(inTown(game([.cottage, .cottage, .cottage])), [.mavis, .tansy, .ada, .len, .bryn])
    }

    func testTheFirstTopPieceGoesByChainOrder() {
        XCTAssertNil(game([], discovered: [Item(chain: .lumber, tier: 5)]).firstTopPiece)
        let roofThenStone: Set<Item> = [Item(chain: .roofing, tier: 6), Item(chain: .stone, tier: 6)]
        XCTAssertEqual(game([], discovered: roofThenStone).firstTopPiece, Item(chain: .stone, tier: 6))
    }

    func testStoryOrdersAskForTheSpecPieces() {
        let wanted = Villager.allCases.map { "\($0.firstName) \($0.storyItem.name)" }
        XCTAssertEqual(wanted, ["Mavis Plank", "Tansy Twig", "Otto Pebble", "Ada Wheat", "Len Board stack", "Bryn Bud"])
        for villager in Villager.allCases {
            XCTAssertTrue(villager.orderChains.contains(villager.storyItem.chain), "\(villager) orders from an own chain")
        }
    }
}
