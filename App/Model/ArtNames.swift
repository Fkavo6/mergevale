import CoreGraphics
import MergevaleCore

/// The names of the pictures in the asset catalog (`App/Resources/Assets.xcassets/Art`).
/// A piece is `piece-<chain>-<tier>`, a generator is `generator-<chain>`, a building is `building-<kind>`, there is one
/// `coin`, one `energy` bolt and one bread basket, and the board and the town share one scene, the lumberyard, the
/// quarry or the meadow. The story's pictures have fixed names too, but may be missing from a build (`StoryArt`).
enum ArtNames {
    static func item(_ item: Item) -> String {
        "piece-\(item.chain.rawValue)-\(item.tier)"
    }

    static func generator(_ generator: Generator) -> String {
        "generator-\(generator.chain.rawValue)"
    }

    /// A building's picture. The oven and the Park bed on the town are the same drawings as their top tier pieces.
    static func building(_ kind: BuildingKind) -> String {
        switch kind {
        case .oven: return item(Item(chain: .bakery, tier: 6))
        case .parkbed: return item(Item(chain: .garden, tier: 6))
        case .cottage, .warehouse, .townhall: return "building-\(kind.rawValue)"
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
        case .oven, .parkbed: return BuildingPicture(width: 64, height: 64, frontEdge: 57)
        case .townhall: return BuildingPicture(width: 192, height: 208, frontEdge: 198)
        }
    }

    static let coin = "coin"

    /// The bolt beside the energy count.
    static let energy = "energy"

    /// The bread basket on the board.
    static let basket = "basket-bread"

    static func scene(_ kind: SceneKind) -> String {
        switch kind {
        case .lumberyard: return "scene-lumberyard"
        case .quarry: return "scene-quarry"
        case .meadow: return "scene-meadow"
        }
    }

    // MARK: Story (phase 5 spec section 9.2)

    /// A villager from the waist up, for the scenes.
    static func portrait(_ villager: Villager) -> String {
        "villager-\(villager.rawValue)"
    }

    /// A villager's head with one of its three faces.
    static func head(_ villager: Villager, _ face: StoryText.Face) -> String {
        "villager-\(villager.rawValue)-\(face.rawValue)"
    }

    /// The picture behind a story scene.
    static func storyPlace(_ place: StoryText.Place) -> String {
        switch place {
        case .meadow: return "scene-crossroads"
        case .townHall: return "scene-townhall-steps"
        }
    }

    /// The blank paper the poster's words are set on.
    static let posterPaper = "poster-paper"

    /// The second poster, folded, with a pencil ring around an empty line.
    static let foldedPoster = "poster-folded"

    /// Every story picture, for the tool that collects the drafts and the test that looks for them.
    static let story: [String] = Villager.allCases.flatMap { villager in
        [portrait(villager)] + StoryText.Face.allCases.map { head(villager, $0) }
    } + StoryText.Place.allCases.map(storyPlace) + [posterPaper, foldedPoster]
}
