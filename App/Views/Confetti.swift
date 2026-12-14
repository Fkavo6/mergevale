import SwiftUI

/// The numbers behind the level card's confetti (phase 5 spec section 4.1): a burst of 1.5 seconds, thrown up from the
/// middle of the screen, falling back and fading out over its last 0.4 seconds. Each piece is worked out from its index
/// instead of at random, so the view can be rebuilt at any moment without the pieces jumping.
enum ConfettiBurst {
    /// How long one burst lasts, in seconds.
    static let duration: TimeInterval = 1.5
    /// The last part of the burst, in seconds, over which the pieces fade out.
    static let fadeTime: TimeInterval = 0.4
    /// How fast the pieces fall back, in points per second per second.
    static let gravity: Double = 900
    /// Pieces in one burst.
    static let count = 40
    /// The colors of the pieces, all from the palette.
    static let colors: [Color] = [
        Palette.bannerTop, Palette.bannerBottom, Palette.selection, Palette.topBorder, Palette.newGame, Palette.topFillTop,
    ]
    /// Every piece of the burst.
    static let pieces: [Piece] = (0..<count).map(Piece.init(index:))

    /// How strongly the pieces are drawn `t` seconds into the burst: fully, then fading over the last `fadeTime` seconds,
    /// and not at all from `duration` on.
    static func opacity(at t: TimeInterval) -> Double {
        min(1, max(0, (duration - t) / fadeTime))
    }

    /// One piece of paper: which way and how fast it is thrown, how fast it spins, its size and its color.
    struct Piece: Sendable {
        let velocity: CGVector
        let spin: Double
        let size: CGSize
        let color: Color

        /// Piece `index` of the burst. The directions fan out upward, about 70 degrees either side of straight up, in an
        /// order that mixes left and right; the speeds, spins, sizes and colors vary with the index.
        init(index: Int) {
            let spread = Double((index * 7) % ConfettiBurst.count) / Double(ConfettiBurst.count - 1) - 0.5
            let angle = -Double.pi / 2 + spread * 2.4
            let speed = 320 + Double((index * 37) % 200)
            velocity = CGVector(dx: cos(angle) * speed, dy: sin(angle) * speed)
            spin = (index.isMultiple(of: 2) ? 1 : -1) * (4 + Double(index % 5))
            size = CGSize(width: 7 + 2 * Double(index % 3), height: 4 + 2 * Double(index % 2))
            color = ConfettiBurst.colors[index % ConfettiBurst.colors.count]
        }

        /// Where the piece is `t` seconds after it left `origin`.
        func position(at t: TimeInterval, from origin: CGPoint) -> CGPoint {
            CGPoint(
                x: origin.x + velocity.dx * t,
                y: origin.y + velocity.dy * t + 0.5 * ConfettiBurst.gravity * t * t
            )
        }
    }
}

/// A short burst of confetti over the level card (phase 5 spec section 4.1). Decoration only: VoiceOver skips it, it
/// never takes a tap, and the card leaves it out with Reduce Motion. The timeline stops once the burst is over, so it
/// does not redraw every frame while the card stays open.
struct Confetti: View {
    /// When the burst started: when this view first appeared.
    @State private var start = Date()
    /// True once the burst is over and nothing is drawn any more.
    @State private var finished = false

    var body: some View {
        ZStack {
            if !finished {
                TimelineView(.animation) { timeline in
                    let t = timeline.date.timeIntervalSince(start)
                    Canvas { context, size in
                        draw(in: &context, size: size, at: t)
                    }
                }
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
        .task {
            try? await Task.sleep(for: .seconds(ConfettiBurst.duration))
            guard !Task.isCancelled else { return }
            finished = true
        }
    }

    /// Draws every piece `t` seconds into the burst, thrown from a point in the middle of the screen, a little above the
    /// center.
    private func draw(in context: inout GraphicsContext, size: CGSize, at t: TimeInterval) {
        let alpha = ConfettiBurst.opacity(at: t)
        guard alpha > 0 else { return }
        context.opacity = alpha
        let origin = CGPoint(x: size.width / 2, y: size.height * 0.4)
        for piece in ConfettiBurst.pieces {
            let point = piece.position(at: t, from: origin)
            var paper = context
            paper.translateBy(x: point.x, y: point.y)
            paper.rotate(by: .radians(piece.spin * t))
            let rect = CGRect(
                x: -piece.size.width / 2,
                y: -piece.size.height / 2,
                width: piece.size.width,
                height: piece.size.height
            )
            paper.fill(Path(rect), with: .color(piece.color))
        }
    }
}
