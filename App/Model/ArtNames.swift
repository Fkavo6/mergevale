import MergevaleCore

/// The names of the pictures in the asset catalog (`App/Resources/Assets.xcassets/Art`).
/// A piece is `piece-<chain>-<tier>`, a generator is `generator-<chain>`, and the board sits on one scene.
enum ArtNames {
    static func item(_ item: Item) -> String {
        "piece-\(item.chain.rawValue)-\(item.tier)"
    }

    static func generator(_ generator: Generator) -> String {
        "generator-\(generator.chain.rawValue)"
    }

    static let scene = "scene-lumberyard"
}
