import MergevaleCore
import SwiftUI

/// The motion of handing a piece over (phase 5 spec sections 4.1 and 5.1), as pure math the tests can check: the piece flies
/// from its cell to the order's card, then coins fly from the card to the count. With Reduce Motion the piece fades out where
/// it was and the count changes at once.
enum DeliveryMotion {
    /// The piece's flight to the card, in seconds. The coins leave as it lands.
    static let pieceSeconds: Double = 0.35

    /// The cell side of a board drawn in `frame`.
    static func side(in frame: CGRect) -> CGFloat {
        (frame.width - BoardGeometry.gap * CGFloat(Board.width - 1)) / CGFloat(Board.width)
    }

    /// The center of cell `c` of a board drawn in `frame`.
    static func center(of c: Coord, in frame: CGRect) -> CGPoint {
        let inBoard = BoardGeometry.center(c, side: side(in: frame))
        return CGPoint(x: frame.minX + inBoard.x, y: frame.minY + inBoard.y)
    }

    /// The flying piece for a delivery: from its cell to the card, shrinking to the size it has there, or fading out in its
    /// cell with Reduce Motion.
    static func piece(
        feel id: Int, item: Item, from c: Coord, card: CGPoint, board: CGRect, reduceMotion: Bool
    ) -> BoardGhost {
        let start = center(of: c, in: board)
        let key = BoardGhost.Key(feel: id, slot: 0)
        guard FeelMotion.motion(for: .handOver, reduceMotion: reduceMotion) == .flyToCard else {
            return BoardGhost(id: key, kind: .piece(
                item: item, from: start, to: start, seconds: BoardMotion.fadeSeconds, endScale: 1, fades: true
            ))
        }
        let size = side(in: board) * CellView.artShare
        return BoardGhost(id: key, kind: .piece(
            item: item, from: start, to: card, seconds: pieceSeconds, endScale: size > 0 ? 34 / size : 1, fades: false
        ))
    }
}

/// Draws the deliveries in flight over the whole board screen. It reads the feel log, so the game never waits for it, and
/// skips what was logged before it appeared. Decorative: hidden from VoiceOver, takes no taps.
struct DeliveryFlights: View {
    let model: GameModel
    /// Where the board, the order row and the coin count are, in this view's space.
    let frames: [Spot: CGRect]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The newest feel handled.
    @State private var cursor = 0
    @State private var pieces: [BoardGhost] = []
    @State private var coins: [CoinFlight] = []

    var body: some View {
        ZStack {
            ForEach(pieces) { piece in
                BoardGhostView(ghost: piece, side: frames[.board].map(DeliveryMotion.side(in:)) ?? 0)
            }
            ForEach(coins) { flight in
                CoinFlightView(flight: flight) {
                    coins.removeAll { $0.id == flight.id }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear { cursor = model.feels.last?.id ?? cursor }
        .onChange(of: model.feels.last?.id) { play() }
    }

    private func play() {
        let fresh = model.feels.filter { $0.id > cursor }
        cursor = model.feels.last?.id ?? cursor
        guard let board = frames[.board], let row = frames[.orderRow], let count = frames[.coins] else { return }
        for feel in fresh {
            guard case .orderDelivered(let from, let item, let slot, _) = feel.event else { continue }
            // The card has gone, but its place is still there.
            let card = OrderRow.cardCenter(slot: slot, places: max(model.orderPlaces.count, slot + 1), in: row)
            let piece = DeliveryMotion.piece(
                feel: feel.id, item: item, from: from, card: card, board: board, reduceMotion: reduceMotion
            )
            pieces.append(piece)
            Task {
                try? await Task.sleep(for: .seconds(piece.kind.seconds + 0.1))
                pieces.removeAll { $0.id == piece.id }
            }
            if FeelMotion.motion(for: .collectCoins, reduceMotion: reduceMotion) == .coinFlightAndRoll {
                coins.append(CoinFlight(
                    id: feel.id, from: card, to: CoinFlight.landing(in: count), delay: DeliveryMotion.pieceSeconds
                ))
            }
        }
    }
}
