import CoreGraphics
import Foundation

/// The slight motion of a story scene (phase 5 spec section 5.2), as pure math the tests can check: the background pans
/// slowly, the villagers breathe, and the layers shift a little against each other when the speaker changes. With Reduce
/// Motion the scene view draws the rest pose of each and only crossfades its lines.
enum SceneMotion {
    /// How much larger than the screen the background is drawn, so the pan and the shift never show its edge.
    static let backgroundScale: CGFloat = 1.12
    /// How far the background pans to either side, in points.
    static let panReach: CGFloat = 12
    /// One pan there and back, in seconds.
    static let panSeconds: Double = 26
    /// One breath in and out, in seconds.
    static let breathSeconds: Double = 4.2
    /// How much taller a villager is at the top of a breath.
    static let breathRise: CGFloat = 0.008
    /// The speaker's size against the others'.
    static let speakerScale: CGFloat = 1.05
    /// How dark the villager who listens gets, from 0 to 1.
    static let listenerDim: Double = 0.16
    /// How far the background moves away from the speaker's side, and the villagers toward it, in points.
    static let backgroundShift: CGFloat = 7
    static let figureShift: CGFloat = 5
    /// How long the lean, the dimming and the shift take when the speaker changes, in seconds.
    static let turnSeconds: Double = 0.45
    /// The crossfade of a line, in seconds.
    static let lineFadeSeconds: Double = 0.18

    /// How far the background has panned `seconds` after the scene began. It starts in the middle and is never farther than
    /// `panReach`.
    static func pan(at seconds: Double) -> CGFloat {
        panReach * CGFloat(sin(2 * .pi * seconds / panSeconds))
    }

    /// The height of villager number `index` on stage, against their height at rest. Each breathes a little out of step with
    /// the next one.
    static func breath(at seconds: Double, index: Int) -> CGFloat {
        1 + breathRise * CGFloat(sin(2 * .pi * (seconds / breathSeconds + Double(index) * 0.37)))
    }

    /// Where the speaker stands, from -1 (left) to 1 (right): 0 when one villager is on stage or nobody speaks.
    static func side(ofSpeaker index: Int?, of count: Int) -> CGFloat {
        guard let index, count > 1 else { return 0 }
        return CGFloat(index) / CGFloat(count - 1) * 2 - 1
    }
}
