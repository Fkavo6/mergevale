import MergevaleCore

/// The names of the pictures in the asset catalog (`App/Resources/Assets.xcassets/Art`).
/// A piece is `piece-<chain>-<tier>`, a generator is `generator-<chain>`, a building is `building-<kind>`, there is one
/// `coin` and one bread basket, and the board and the town sit on one scene.
enum ArtNames {
    static func item(_ item: Item) -> String {
        "piece-\(item.chain.rawValue)-\(item.tier)"
    }

    static func generator(_ generator: Generator) -> String {
        "generator-\(generator.chain.rawValue)"
    }

    /// A building's picture. The oven on the town is the same drawing as the Bakery oven piece.
    static func building(_ kind: BuildingKind) -> String {
        switch kind {
        case .oven: return item(Item(chain: .bakery, tier: 6))
        default: return "building-\(kind.rawValue)"
        }
    }

    static let coin = "coin"

    /// The bread basket on the board.
    static let basket = "basket-bread"

    static let scene = "scene-lumberyard"
}
