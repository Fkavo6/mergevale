import MergevaleCore
import SwiftUI
import XCTest
@testable import Mergevale

/// Where a handed over piece and its coins fly (phase 5 spec sections 4.1 and 5.1).
@MainActor
final class DeliveryMotionTests: XCTestCase {
    /// A board with 44 point cells, 16 points in from the left and 200 down.
    private let board = CGRect(x: 16, y: 200, width: 7 * 44 + 6 * 6, height: 9 * 44 + 8 * 6)
    private let row = CGRect(x: 16, y: 90, width: 358, height: 75)
    private let plank = Item(chain: .lumber, tier: 2)

    func testTheCellsCenterOnTheScreenFollowsTheBoardsFrame() {
        XCTAssertEqual(DeliveryMotion.side(in: board), 44, accuracy: 0.001)
        XCTAssertEqual(DeliveryMotion.center(of: Coord(0, 0), in: board), CGPoint(x: 38, y: 222))
        XCTAssertEqual(DeliveryMotion.center(of: Coord(6, 8), in: board), CGPoint(x: 16 + 6 * 50 + 22, y: 200 + 8 * 50 + 22))
    }

    func testTheCardsSitAtTheRowsRightEnd() {
        XCTAssertEqual(OrderRow.cardCenter(slot: 0, places: 1, in: row), CGPoint(x: 374 - 38, y: 127.5))
        XCTAssertEqual(OrderRow.cardCenter(slot: 1, places: 2, in: row), CGPoint(x: 374 - 38, y: 127.5))
        XCTAssertEqual(OrderRow.cardCenter(slot: 0, places: 2, in: row), CGPoint(x: 374 - 38 - 84, y: 127.5))
    }

    func testThePieceFliesToTheCardAndShrinksToItsSizeThere() {
        let card = CGPoint(x: 336, y: 127.5)
        let ghost = DeliveryMotion.piece(
            feel: 7, item: plank, from: Coord(0, 0), card: card, board: board, reduceMotion: false
        )
        guard case .piece(let item, let from, let to, let seconds, let endScale, let fades) = ghost.kind else {
            return XCTFail("not a piece")
        }
        XCTAssertEqual(item, plank)
        XCTAssertEqual(from, CGPoint(x: 38, y: 222))
        XCTAssertEqual(to, card)
        XCTAssertEqual(seconds, DeliveryMotion.pieceSeconds)
        XCTAssertEqual(endScale, 34 / (44 * CellView.artShare), accuracy: 0.001)
        XCTAssertFalse(fades)
    }

    func testWithReduceMotionThePieceFadesWhereItWas() {
        let ghost = DeliveryMotion.piece(
            feel: 7, item: plank, from: Coord(2, 3), card: .zero, board: board, reduceMotion: true
        )
        guard case .piece(_, let from, let to, _, let endScale, let fades) = ghost.kind else { return XCTFail("not a piece") }
        XCTAssertEqual(from, to)
        XCTAssertEqual(endScale, 1)
        XCTAssertTrue(fades)
    }

    func testCoinsLandOnTheCoinPictureOfTheCount() {
        XCTAssertEqual(CoinFlight.landing(in: CGRect(x: 250, y: 60, width: 70, height: 32)), CGPoint(x: 267, y: 76))
    }
}
