import MergevaleCore
import XCTest
@testable import Mergevale

/// The words of the whole poster (phase 5 spec section 5.1).
@MainActor
final class PosterSheetTests: XCTestCase {
    func testEachLineIsReadWithTrueOrNotYet() {
        XCTAssertEqual(PosterSheet.spoken(.bakersCottage, isTrue: true), "A cottage for the baker, true")
        XCTAssertEqual(PosterSheet.spoken(.bell, isTrue: false), "A bell you can hear from either road, not yet")
    }

    func testEachCopySaysWhetherTheOrderWasHandedOver() {
        XCTAssertEqual(PosterSheet.spoken(.mavis, ticked: true), "Mavis Trot, order handed over")
        XCTAssertEqual(PosterSheet.spoken(.tansy, ticked: false), "Tansy Platen, order not handed over yet")
    }

    func testOnlyVillagersInTownHaveACopy() {
        var g = GameState.newGame()
        XCTAssertEqual(PosterSheet.copies(in: g), [.mavis, .tansy])
        g.discovered.insert(Item(chain: .stone, tier: 6))
        XCTAssertEqual(PosterSheet.copies(in: g), [.mavis, .tansy, .otto])
    }

    func testThePostersHeadlineIsTheTownsNameAndNoLineRepeatsIt() {
        XCTAssertFalse(TownName.current.isEmpty)
        for line in PosterLine.allCases {
            XCTAssertFalse(line.text.localizedCaseInsensitiveContains(TownName.current))
        }
    }
}
