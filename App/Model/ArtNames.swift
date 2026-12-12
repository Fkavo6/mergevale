import MergevaleCore

/// The names of the pictures in the asset catalog (`App/Resources/Assets.xcassets/Art`).
/// A piece is `piece-<chain>-<tier>`, a generator is `generator-<chain>`, a building is `building-<kind>`, there is one
/// `coin`, and the board and the town sit on one scene.
enum ArtNames {
    static func item(_ item: Item) -> String {
        "piece-\(item.chain.rawValue)-\(item.tier)"
    }

    static func generator(_ generator: Generator) -> String {
        "generator-\(generator.chain.rawValue)"
    }

    static func building(_ kind: BuildingKind) -> String {
        "building-\(kind.rawValue)"
    }

    static let coin = "coin"

    static let scene = "scene-lumberyard"
}
