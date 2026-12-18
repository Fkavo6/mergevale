import CoreGraphics
import Foundation

/// The pointing hand's motion (phase 5 spec section 5.4), as pure math the tests can check: it taps the place it points at
/// over and over, or drags from one piece to the other. With Reduce Motion it holds still (`rest`).
enum HandMotion {
    struct Pose: Equatable {
        /// How far along the drag the hand is: 0 on the first piece, 1 on the second.
        var along: CGFloat
        /// 1 when the fingertip touches, 0 when it is lifted.
        var press: CGFloat
        var opacity: Double
    }

    /// The hand at rest, its fingertip on the place.
    static let rest = Pose(along: 0, press: 1, opacity: 1)

    /// One tap, in seconds.
    static let tapSeconds: Double = 1.4
    /// One drag and the wait before the next, in seconds.
    static let dragSeconds: Double = 2.6

    static func tap(at seconds: Double) -> Pose {
        Pose(along: 0, press: CGFloat(0.5 + 0.5 * cos(2 * .pi * seconds / tapSeconds)), opacity: 1)
    }

    /// Down on the first piece, across to the second, up and away, then a short wait with no hand.
    static func drag(at seconds: Double) -> Pose {
        let t = seconds.truncatingRemainder(dividingBy: dragSeconds)
        return Pose(
            along: ease(part(t, from: 0.45, to: 1.45)),
            press: t < 1.75 ? part(t, from: 0, to: 0.3) : 1 - part(t, from: 1.75, to: 2.05),
            opacity: Double(min(part(t, from: 0, to: 0.2), 1 - part(t, from: 1.8, to: 2.1)))
        )
    }

    /// How far `t` is from `start` to `end`, held between 0 and 1.
    private static func part(_ t: Double, from start: Double, to end: Double) -> CGFloat {
        CGFloat(min(max((t - start) / (end - start), 0), 1))
    }

    /// Slow at both ends.
    private static func ease(_ x: CGFloat) -> CGFloat {
        x * x * (3 - 2 * x)
    }
}
