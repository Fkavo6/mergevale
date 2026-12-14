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
