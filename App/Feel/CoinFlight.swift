import CoreGraphics
import SwiftUI

/// Coins on their way to a coin count (phase 5 spec section 4.1): from a collect bubble or the gift in the town, or from an
/// order's card above the board. Both points are in the space the flight's layer is drawn in.
struct CoinFlight: Identifiable, Equatable {
    let id: Int
    let from: CGPoint
    let to: CGPoint
    /// Seconds before the first coin leaves.
    var delay: Double = 0

    /// How long a coin takes to the count. The count's roll waits this long, so it turns as they land.
    static let seconds: Double = 0.5
    /// Coins in one flight. They leave one after another.
    static let coins = 3
    /// Seconds between two coins of one flight.
    static let gap: Double = 0.07

    /// Where a flight lands: the coin picture in the count's pill, 5 points of padding plus half its 24 point width from the
    /// left edge.
    static func landing(in count: CGRect) -> CGPoint {
        CGPoint(x: count.minX + 17, y: count.midY)
    }
}

/// The coins of one flight. `onLanded` runs when the last one lands. Decorative: hidden from VoiceOver, takes no taps.
struct CoinFlightView: View {
    let flight: CoinFlight
    let onLanded: () -> Void

    var body: some View {
        ForEach(0..<CoinFlight.coins, id: \.self) { i in
            FlyingCoin(
                from: flight.from,
                to: flight.to,
                delay: flight.delay + Double(i) * CoinFlight.gap,
                isLast: i == CoinFlight.coins - 1,
                onLanded: onLanded
            )
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// One coin flying to the count. Across and up move on different curves (slow then fast across, fast then slow up), so the
/// coin rises first and swings into the count. It shows only once it leaves.
private struct FlyingCoin: View {
    let from: CGPoint
    let to: CGPoint
    /// Seconds before this coin leaves, so the coins of one flight go one after another.
    let delay: Double
    /// True for the last coin of a flight: its landing ends the flight.
    let isLast: Bool
    /// Called when the last coin lands.
    let onLanded: () -> Void
    @State private var across: CGFloat = 0
    @State private var up: CGFloat = 0
    @State private var hasLeft = false

    var body: some View {
        Image(decorative: ArtNames.coin)
            .resizable()
            .scaledToFit()
            .frame(width: 22, height: 22)
            .opacity(hasLeft ? 1 : 0)
            .position(from)
            .offset(x: across)
            .offset(y: up)
            .onAppear {
                withAnimation(.linear(duration: 0.05).delay(delay)) {
                    hasLeft = true
                }
                withAnimation(.easeIn(duration: CoinFlight.seconds).delay(delay)) {
                    across = to.x - from.x
                }
                withAnimation(.easeOut(duration: CoinFlight.seconds).delay(delay)) {
                    up = to.y - from.y
                } completion: {
                    if isLast { onLanded() }
                }
            }
    }
}
