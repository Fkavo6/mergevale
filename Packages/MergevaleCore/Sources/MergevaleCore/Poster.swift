/// The eight lines of Tansy's poster, in printed order (phase 5 spec section 5.3). Whether a line is true is worked out from
/// the town (`GameState.isTrue`), never saved. Finished buildings are never removed, so a true line stays true.
public enum PosterLine: Int, CaseIterable, Sendable {
    case bakersCottage = 1
    case shopCottage
    case bread
    case gardener
    case park
    case warehouse
    case townHall
    case bell

    /// The printed words.
    public var text: String {
        switch self {
        case .bakersCottage: return "A cottage for the baker"
        case .shopCottage: return "A roadside cottage for the shop"
        case .bread: return "The finest bread in three valleys"
        case .gardener: return "Room for a gardener"
        case .park: return "A park in flower"
        case .warehouse: return "A warehouse for town supplies"
        case .townHall: return "A town hall at the crossroads"
        case .bell: return "A bell you can hear from either road"
        }
    }
}

extension GameState {
    /// True when the town has a finished building of `kind`.
    public func hasFinished(_ kind: BuildingKind) -> Bool {
        town.buildings.contains { $0.kind == kind && $0.isFinished }
    }

    /// True when the town has kept the poster's `line` (phase 5 spec section 5.3).
    public func isTrue(_ line: PosterLine) -> Bool {
        switch line {
        case .bakersCottage: return finishedCottages >= 1
        case .shopCottage: return finishedCottages >= 2
        case .bread: return hasFinished(.oven)
        case .gardener: return townLevel.level >= 2
        case .park: return hasFinished(.parkbed)
        case .warehouse: return hasFinished(.warehouse)
        case .townHall, .bell: return hasFinished(.townhall)
        }
    }

    /// True when all eight lines are.
    public var posterIsTrue: Bool {
        PosterLine.allCases.allSatisfy(isTrue)
    }
}
