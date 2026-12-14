import SwiftUI

/// A small burst of sparkles over a piece that was just merged (phase 5 spec section 4.1): a few gold and orange stars fly
/// out from the middle of the cell, grow, then shrink and fade. A higher tier sends them a little farther. Decorative:
/// hidden from VoiceOver and never takes a tap.
struct Sparkle: View {
    /// The tier of the merged piece.
    let tier: Int
    /// The cell side, in points.
    let side: CGFloat
    /// How far the burst has run: 0 at the start, where nothing shows yet, and 1 at the end, where it is gone.
    let progress: Double

    /// How many stars one burst has.
    static let count = 6

    var body: some View {
        let reach = Self.reach(tier: tier, side: side) * CGFloat(min(max(progress, 0), 1))
        ZStack {
            ForEach(0..<Self.count, id: \.self) { i in
                let angle = Self.angle(of: i)
                Image(systemName: "sparkle")
                    .font(.system(size: side * 0.24, weight: .bold))
                    .foregroundStyle(i.isMultiple(of: 2) ? Palette.topBorder : Palette.selection)
                    .scaleEffect(Self.starScale(at: progress))
                    .offset(x: cos(angle) * reach, y: sin(angle) * reach)
            }
        }
        .opacity(Self.opacity(at: progress))
        .frame(width: side, height: side)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    /// The direction of star `i`, in radians: spread evenly around the circle and turned a little, so no star points
    /// straight up.
    static func angle(of i: Int) -> CGFloat {
        CGFloat(i) / CGFloat(count) * 2 * .pi + 0.35
    }

    /// How far the stars fly from the middle of the cell: just past its edge, a little farther for a higher tier.
    static func reach(tier: Int, side: CGFloat) -> CGFloat {
        side * (0.42 + 0.03 * CGFloat(tier))
    }

    /// A star's size at `progress`: nothing at the start and the end, full size halfway.
    static func starScale(at progress: Double) -> CGFloat {
        CGFloat(sin(Double.pi * min(max(progress, 0), 1)))
    }

    /// How much of the burst shows at `progress`: all of it for the first half, then less until nothing at the end.
    static func opacity(at progress: Double) -> Double {
        progress < 0.5 ? 1 : max(0, 2 - 2 * progress)
    }
}
