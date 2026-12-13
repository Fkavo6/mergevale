import MergevaleCore
import XCTest
@testable import Mergevale

/// What VoiceOver reads for each building on the town: finished ones, and ones a builder is on or that wait for one.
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

    func testAParkBedReadsItsCharm() {
        XCTAssertEqual(label(.parkbed, waiting: 0), "Park bed, 5 Charm, column 3, row 8")
    }

    func testTheTownHallReadsItsName() {
        XCTAssertEqual(label(.townhall, waiting: 0), "Town Hall, column 3, row 8")
    }

    func testTheTownHallSaysWhenItsGiftIsReady() {
        XCTAssertEqual(
            TownGridView.finishedLabel(finished(.townhall), waiting: 0, needsRoad: false, place: place, giftReady: true),
            "Town Hall, gift ready to collect, column 3, row 8"
        )
    }

    // MARK: Buildings under way

    private func underWay(_ kind: BuildingKind) -> Building {
        var b = Building(id: 2, kind: kind, origin: Coord(1, 6))
        b.parts = Catalog.building(kind).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
        return b
    }

    func testABuildingBeingBuiltReadsTheTimeLeftInWords() {
        XCTAssertEqual(
            TownGridView.buildLabel(underWay(.cottage), timeLeft: 840, place: "column 2, row 7"),
            "Cottage, being built, ready in 14 minutes, column 2, row 7"
        )
        XCTAssertEqual(
            TownGridView.buildLabel(underWay(.cottage), timeLeft: 30, place: "column 2, row 7"),
            "Cottage, being built, ready in under 1 minute, column 2, row 7"
        )
        XCTAssertEqual(
            TownGridView.buildLabel(underWay(.warehouse), timeLeft: 3900, place: "column 2, row 7"),
            "Warehouse, being built, ready in 1 hour 5 minutes, column 2, row 7"
        )
    }

    func testAWaitingBuildingSaysItWaitsForABuilder() {
        XCTAssertEqual(
            TownGridView.buildLabel(underWay(.warehouse), timeLeft: nil, place: "column 5, row 8"),
            "Warehouse, all parts in, waiting for a builder, column 5, row 8"
        )
    }
}
