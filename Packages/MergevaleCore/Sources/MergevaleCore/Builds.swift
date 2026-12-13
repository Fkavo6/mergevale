import Foundation

/// Where a building stands on its way up (phase 3 spec section 4.1).
public enum BuildState: Equatable, Sendable {
    /// Still missing parts. At most one building in the town is a blueprint.
    case blueprint
    /// Every part is in and no builder is free yet.
    case waitingForBuilder
    /// A builder is on it; it is finished at `endsAt`.
    case beingBuilt(endsAt: Date)
    /// Built: it earns, bakes or adds storage.
    case finished
}

extension Building {
    /// True when every part the blueprint needs is in.
    public var hasAllParts: Bool { parts.count >= spec.partCount }

    public var buildState: BuildState {
        if isFinished { return .finished }
        if let endsAt = buildEndsAt { return .beingBuilt(endsAt: endsAt) }
        return hasAllParts ? .waitingForBuilder : .blueprint
    }
}
