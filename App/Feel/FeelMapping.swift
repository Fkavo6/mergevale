import Foundation
import MergevaleCore

/// The sound each feel event plays (phase 5 spec section 4.3). Pure, so it is tested without audio; `FeelDirector`
/// plays what it returns when the Sound effects switch is on.
enum FeelSound {
    /// The five merge pitches, one per tier from 2 to 6 (decision D14).
    static let mergeSounds: Set<SoundName> = [.merge2, .merge3, .merge4, .merge5, .merge6]

    /// The sounds for one batch of events (what one action or one catch-up emitted), in the order of their events. Each
    /// kind of sound plays once per batch, at its first event: two buildings finishing together play one jingle, and a
    /// second merge in the batch adds no second merge sound. A merge plays the pitch of the tier it made. A landed
    /// generator and energy starting play nothing.
    static func cues(for events: [FeelEvent]) -> [SoundName] {
        var cues: [SoundName] = []
        for event in events {
            guard let cue = cue(for: event) else { continue }
            if cues.contains(where: { sameKind($0, cue) }) { continue }
            cues.append(cue)
        }
        return cues
    }

    /// The sound for one event, nil for an event that plays none.
    static func cue(for event: FeelEvent) -> SoundName? {
        switch event {
        case .spawned:
            return .generatorTap
        case .refused:
            return .refused
        case .merged(_, _, let item, _, _):
            return .merge(tier: item.tier)
        case .sentToTown:
            return .sendToTown
        case .coinsCollected:
            return .coins
        case .orderDelivered:
            return .orderDelivered
        case .buildingFinished:
            return .buildingFinished
        case .generatorLanded, .energyStarted:
            return nil
        }
    }

    /// True when `a` and `b` are the same kind of sound: the same sound, or two merge pitches.
    private static func sameKind(_ a: SoundName, _ b: SoundName) -> Bool {
        a == b || (mergeSounds.contains(a) && mergeSounds.contains(b))
    }
}

/// Which motion each moment plays, in full and with Reduce Motion on (phase 5 spec section 4.1). Pure, so the table is
/// tested row by row without a view. The Board, Town and level card views ask it instead of deciding on their own.
enum FeelMotion {
    /// The moments of the spec 4.1 table, and handing a piece to a villager (phase 5 spec section 5.1).
    enum Moment: CaseIterable {
        /// A generator or bread basket tap dropped a piece.
        case generatorTap
        /// A generator or bread basket tap was refused.
        case refusedTap
        /// Two pieces merged.
        case merge
        /// A top tier piece went to the town.
        case sendToTown
        /// Coins came in from a cottage bubble, the Town Hall gift or an order.
        case collectCoins
        /// A piece went to a villager for their order.
        case handOver
        /// A new town level refilled the energy.
        case energyRefilled
        /// A town building finished.
        case buildingFinished
        /// The town reached a new level.
        case newLevel
        /// Ten seconds passed without a touch.
        case idleNudge
    }

    /// The motions the views know how to play.
    enum Motion: Equatable {
        /// The piece arcs from the generator to its cell, and the generator squashes a little.
        case arcAndSquash
        /// The piece fades in where it lands.
        case fadeIn
        /// The generator shakes once.
        case shake
        /// No motion. The banner tells it, as before phase 5.
        case none
        /// Both pieces pull together and the new piece pops with a small sparkle, bigger for a higher tier
        /// (`mergePop(tier:)`).
        case pullAndPop
        /// The piece flies toward the Town tab, which gets a number badge (phase 5 decision D8: the system tab bar
        /// cannot bounce, so the bounce waits for the 5C tab bar).
        case flyToTab
        /// The piece fades out and the Town tab gets its number badge.
        case fadeOutWithBadge
        /// The piece flies to the order's card and is gone when it gets there.
        case flyToCard
        /// The piece fades out where it was.
        case fadeOut
        /// Coins fly to the coin count, which rolls up.
        case coinFlightAndRoll
        /// The coin count changes at once.
        case instantCount
        /// The energy count pulses.
        case pulse
        /// A dust puff, and the building settles in.
        case puffAndSettle
        /// A plain fade.
        case fade
        /// The full screen level card with a short burst of confetti.
        case cardWithConfetti
        /// The same card without confetti.
        case card
        /// Two pieces that can merge wiggle once.
        case wiggle
    }

    /// The motion for `moment`: the spec 4.1 table's Full column, or its Reduce Motion column when `reduceMotion` is on.
    static func motion(for moment: Moment, reduceMotion: Bool) -> Motion {
        switch moment {
        case .generatorTap:
            return reduceMotion ? .fadeIn : .arcAndSquash
        case .refusedTap:
            return reduceMotion ? .none : .shake
        case .merge:
            return reduceMotion ? .fadeIn : .pullAndPop
        case .sendToTown:
            return reduceMotion ? .fadeOutWithBadge : .flyToTab
        case .collectCoins:
            return reduceMotion ? .instantCount : .coinFlightAndRoll
        case .handOver:
            return reduceMotion ? .fadeOut : .flyToCard
        case .energyRefilled:
            return reduceMotion ? .none : .pulse
        case .buildingFinished:
            return reduceMotion ? .fade : .puffAndSettle
        case .newLevel:
            return reduceMotion ? .card : .cardWithConfetti
        case .idleNudge:
            return reduceMotion ? .none : .wiggle
        }
    }

    /// The new piece's peak scale in a merge pop: 1.12 plus 0.02 for each tier, so a tier 4 piece peaks at 1.2 (the
    /// spec's "1.0 to 1.2 to 1.0") and a higher tier pops bigger (1.16 for tier 2, 1.24 for tier 6).
    static func mergePop(tier: Int) -> CGFloat {
        1.12 + 0.02 * CGFloat(tier)
    }
}
