import CoreGraphics
import MergevaleCore

/// The names of the pictures in the asset catalog (`App/Resources/Assets.xcassets/Art`).
/// A piece is `piece-<chain>-<tier>`, a generator is `generator-<chain>`, a building is `building-<kind>`, there is one
/// `coin` and one bread basket, and the board and the town share one scene, the lumberyard or the quarry.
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

    /// A building picture's drawing size and the y of its front edge (the bottom of its footprint) in the drawing.
    /// The picture is drawn as wide as the footprint with its front edge on the bottom of the footprint; whatever is
    /// higher rises over the row behind.
    struct BuildingPicture: Equatable {
        let width: CGFloat
        let height: CGFloat
        let frontEdge: CGFloat
    }

    static func buildingPicture(_ kind: BuildingKind) -> BuildingPicture {
        switch kind {
        case .cottage: return BuildingPicture(width: 128, height: 144, frontEdge: 134)
        case .warehouse: return BuildingPicture(width: 192, height: 144, frontEdge: 134)
        case .oven: return BuildingPicture(width: 64, height: 64, frontEdge: 57)
        }
    }

    static let coin = "coin"

    /// The bread basket on the board.
    static let basket = "basket-bread"

    static func scene(_ kind: SceneKind) -> String {
        switch kind {
        case .lumberyard: return "scene-lumberyard"
        case .quarry: return "scene-quarry"
        }
    }
}
