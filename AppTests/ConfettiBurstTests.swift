import XCTest
@testable import Mergevale

/// The level card's confetti burst (phase 5 spec section 4.1): how long it lasts, how it fades and which way it flies.
@MainActor
final class ConfettiBurstTests: XCTestCase {
    func testTheBurstLastsOneAndAHalfSeconds() {
        XCTAssertEqual(ConfettiBurst.duration, 1.5)
        XCTAssertEqual(ConfettiBurst.pieces.count, ConfettiBurst.count)
    }

    func testThePiecesShowFullyThenFadeOverTheLastPartOfTheBurst() {
        XCTAssertEqual(ConfettiBurst.opacity(at: 0), 1)
        XCTAssertEqual(ConfettiBurst.opacity(at: 1.1), 1, accuracy: 0.0001)
        XCTAssertEqual(ConfettiBurst.opacity(at: 1.3), 0.5, accuracy: 0.0001)
        XCTAssertEqual(ConfettiBurst.opacity(at: 1.5), 0)
        XCTAssertEqual(ConfettiBurst.opacity(at: 3), 0)
    }

    func testEveryPieceIsThrownUpward() {
        for piece in ConfettiBurst.pieces {
            XCTAssertLessThan(piece.velocity.dy, 0)
        }
    }

    func testAPieceRisesThenFallsBack() {
        let piece = ConfettiBurst.pieces[0]
        let origin = CGPoint(x: 100, y: 300)
        XCTAssertEqual(piece.position(at: 0, from: origin), origin)
        XCTAssertLessThan(piece.position(at: 0.1, from: origin).y, origin.y)
        XCTAssertGreaterThan(
            piece.position(at: ConfettiBurst.duration, from: origin).y,
            piece.position(at: 0.3, from: origin).y
        )
    }
}
