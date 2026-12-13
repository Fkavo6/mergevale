import MergevaleCore
import XCTest
@testable import Mergevale

/// What VoiceOver reads for each finished building on the town.
final class TownGridLabelsTests: XCTestCase {
    private let place = "column 3, row 8"

    private func finished(_ kind: BuildingKind) -> Building {
        var b = Building(id: 1, kind: kind, origin: Coord(2, 7))
        b.isFinished = true
        return b
    }

    private func label(_ kind: BuildingKind, waiting: Int, needsRoad: Bool = false) -> String {
        TownGridView.finishedLabel(finished(kind), waiting: waiting, needsRoad: needsRoad, place: place)
    }

    func testTheCottageReadsCoinsAsBefore() {
        XCTAssertEqual(label(.cottage, waiting: 20), "Cottage, 20 coins to collect, column 3, row 8")
        XCTAssertEqual(
            label(.cottage, waiting: 20, needsRoad: true),
            "Cottage, 20 coins to collect, no road, not earning, column 3, row 8"
        )
    }

    func testTheOvenReadsBreadBasketsAndSaysNotBakingOffTheRoad() {
        XCTAssertEqual(label(.oven, waiting: 2), "Bakery oven, 2 bread baskets to collect, column 3, row 8")
        XCTAssertEqual(label(.oven, waiting: 1), "Bakery oven, 1 bread basket to collect, column 3, row 8")
        XCTAssertEqual(label(.oven, waiting: 0), "Bakery oven, 0 bread baskets to collect, column 3, row 8")
        XCTAssertEqual(
            label(.oven, waiting: 1, needsRoad: true),
            "Bakery oven, 1 bread basket to collect, no road, not baking, column 3, row 8"
        )
    }

    func testTheWarehouseReadsItsStorage() {
        XCTAssertEqual(label(.warehouse, waiting: 0), "Warehouse, storage for 10 more, column 3, row 8")
    }
}
