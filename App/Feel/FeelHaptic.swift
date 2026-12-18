import MergevaleCore
import SwiftUI

/// Which haptic a batch of feels plays (phase 5 spec section 4.2). Pure, so it is tested without a view. Kept apart from
/// `FeelMapping.swift` because `SensoryFeedback` comes from SwiftUI.
enum FeelHaptic {
    /// The haptics the game plays, weakest first, so the strongest of a batch is the largest.
    enum Kind: Comparable, CaseIterable, Sendable {
        /// A merge to tier 2, 3 or 4.
        case lightTap
        /// A merge to tier 5 or 6.
        case mediumTap
        /// A refused generator or basket tap (the spec's soft warning).
        case warning
        /// A finished building or a delivered order. The new town level card plays it too
        /// (`FeelDirector.levelMomentShown()`).
        case success

        /// The system feedback for this kind. The two taps differ in intensity as well as weight: on the iOS 27.2
        /// simulator every `SensoryFeedback.Weight` compares equal (checked 2026-12-13), so the weight alone may not
        /// tell them apart.
        var feedback: SensoryFeedback {
            switch self {
            case .lightTap:
                return .impact(weight: .light, intensity: 0.7)
            case .mediumTap:
                return .impact(weight: .medium, intensity: 1.0)
            case .warning:
                return .warning
            case .success:
                return .success
            }
        }
    }

    /// The lowest merged tier that plays the medium tap instead of the light one.
    static let mediumTapTier = 5

    /// The haptic one feel asks for, nil when it has none: spawns, sends, landings, coins and energy starting are felt
    /// through sound and motion only.
    static func kind(of event: FeelEvent) -> Kind? {
        switch event {
        case .merged(_, _, let item, _, _):
            return item.tier >= mediumTapTier ? .mediumTap : .lightTap
        case .refused:
            return .warning
        case .buildingFinished, .orderDelivered:
            return .success
        case .spawned, .sentToTown, .generatorLanded, .coinsCollected, .energyStarted:
            return nil
        }
    }

    /// The strongest haptic among `events`, nil when none asks for one. One action can log several feels, and
    /// `sensoryFeedback` plays once per change, so a batch plays only its strongest.
    static func strongest(in events: [FeelEvent]) -> Kind? {
        events.compactMap { kind(of: $0) }.max()
    }

    /// The system feedback for the strongest haptic among `events`, nil when there is none (an empty batch, or only
    /// moments without a haptic).
    static func feedback(for events: [FeelEvent]) -> SensoryFeedback? {
        strongest(in: events)?.feedback
    }
}
