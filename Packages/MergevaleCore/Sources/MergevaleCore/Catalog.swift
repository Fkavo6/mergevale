/// The merge chains in the game: all five in the spec (section 3) from phase 3B.
public enum ChainID: String, Codable, CaseIterable, Sendable {
    case lumber
    case stone
    case roofing
    case bakery
    case garden
}

/// What a chain's top tier becomes once it leaves the board (spec section 3).
public enum PieceKind: String, Codable, Sendable {
    /// Fills a slot in a building blueprint (walls, foundations, roofs).
    case buildingPart
    /// Sends pieces or coins back to the board on a timer.
    case producer
    /// Raises Town Charm.
    case decor
}

/// One merge chain: its tiers from 1 (lowest) to the top tier.
public struct Chain: Sendable {
    public let id: ChainID
    public let name: String
    /// Index 0 is tier 1. The last name is the top tier, the piece that goes to the town.
    public let tierNames: [String]
    public let townPieceKind: PieceKind

    /// The highest tier. Two items of this tier do not merge.
    public var topTier: Int { tierNames.count }

    /// The display name of a tier. `tier` must be in `1...topTier`.
    public func name(ofTier tier: Int) -> String {
        precondition((1...topTier).contains(tier), "tier out of range")
        return tierNames[tier - 1]
    }
}

/// What a generator of a chain drops when tapped.
public struct GeneratorSpec: Sendable {
    public let chain: ChainID
    public let name: String
    /// Relative weight per tier. Index 0 is tier 1. Never reaches the top tier.
    public let dropWeights: [Int]
}

/// Fixed game content. Every lookup is a `switch`, so a new chain fails to compile until it is filled in here.
public enum Catalog {
    public static func chain(_ id: ChainID) -> Chain {
        switch id {
        case .lumber:
            return Chain(
                id: .lumber,
                name: "Lumber",
                tierNames: ["Twig", "Plank", "Board stack", "Beam", "Frame", "Timber wall"],
                townPieceKind: .buildingPart
            )
        case .stone:
            return Chain(
                id: .stone,
                name: "Stone",
                tierNames: ["Pebble", "Stone", "Brick", "Brick stack", "Arch", "Stone foundation"],
                townPieceKind: .buildingPart
            )
        case .roofing:
            return Chain(
                id: .roofing,
                name: "Roofing",
                tierNames: ["Clay", "Tile", "Tile stack", "Gutter", "Roof frame", "Roof"],
                townPieceKind: .buildingPart
            )
        case .bakery:
            return Chain(
                id: .bakery,
                name: "Bakery",
                tierNames: ["Wheat", "Flour", "Dough", "Loaf", "Pastry tray", "Bakery oven"],
                townPieceKind: .producer
            )
        case .garden:
            return Chain(
                id: .garden,
                name: "Garden",
                tierNames: ["Bud", "Flower", "Bouquet", "Planter", "Flower bed", "Park bed"],
                townPieceKind: .decor
            )
        }
    }

    public static func generator(_ id: ChainID) -> GeneratorSpec {
        switch id {
        case .lumber:
            return GeneratorSpec(chain: .lumber, name: "Tool shed", dropWeights: [85, 15])
        case .stone:
            return GeneratorSpec(chain: .stone, name: "Quarry cart", dropWeights: [85, 15])
        case .roofing:
            return GeneratorSpec(chain: .roofing, name: "Clay pit", dropWeights: [85, 15])
        case .bakery:
            return GeneratorSpec(chain: .bakery, name: "Flour sack", dropWeights: [85, 15])
        case .garden:
            return GeneratorSpec(chain: .garden, name: "Flower basket", dropWeights: [85, 15])
        }
    }
}
