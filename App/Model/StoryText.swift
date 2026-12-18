import Foundation
import MergevaleCore

/// Every word the villagers say in chapter 1, read from `App/Resources/Story/chapter-1.json`, so a line can change without
/// touching code (phase 5 spec section 8). The core decides when a scene plays; this file only says what is said.
/// `{piece}` in a line stands for a piece's name.
struct StoryText: Decodable, Equatable {
    /// The face a portrait wears while it speaks.
    enum Face: String, Codable, CaseIterable {
        case calm, happy, worried
    }

    /// The picture behind a scene.
    enum Place: String, Codable, CaseIterable {
        case meadow, townHall
    }

    /// Something shown in front of the portraits.
    enum Prop: String, Codable {
        /// Tansy's other poster, folded, with one line circled in pencil: the hook for chapter 2.
        case secondPoster
    }

    /// One tap's worth of a scene: a spoken line, or a caption when nobody speaks.
    struct Beat: Codable, Equatable {
        /// Nil for a caption.
        var who: Villager?
        var face: Face?
        var text: String
        /// True where the Town Hall bell sounds.
        var bell: Bool?
        var prop: Prop?
    }

    struct SceneText: Codable, Equatable {
        let place: Place
        /// The villagers on stage, in the order they stand.
        let cast: [Villager]
        let beats: [Beat]
    }

    struct OrderText: Codable, Equatable {
        let story: String
        let fillers: [String]
    }

    struct TutorialText: Codable, Equatable {
        /// The step in a few words, for the Goal card. Nil where the card's own next part says it better: which piece the
        /// cottage waits for.
        let goal: String?
        /// What Tansy says above the board.
        let line: String
        /// What she says on the Town tab, for the steps done there.
        let lineInTown: String?
        /// What she says while the piece the step needs is missing.
        let lineWhileMissing: String?
    }

    let scenes: [String: SceneText]
    /// The circled line on the second poster.
    let secondPosterLine: String
    let orders: [String: OrderText]
    let tutorial: [String: TutorialText]

    /// Chapter 1 from the app's bundle. `StoryTextTests` checks that it reads and has every line, so a build that passed its
    /// tests always has it.
    static let chapter1: StoryText = {
        guard let url = Bundle.main.url(forResource: "chapter-1", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let text = try? JSONDecoder().decode(StoryText.self, from: data) else {
            fatalError("chapter-1.json is missing or cannot be read")
        }
        return text
    }()

    /// The beats of `scene`, with the piece just made named in them.
    func beats(for scene: StoryScene, in state: GameState) -> [Beat] {
        let piece = state.firstTopPiece?.name ?? "piece"
        return (scenes[scene.rawValue]?.beats ?? []).map { beat in
            var named = beat
            named.text = beat.text.replacingOccurrences(of: "{piece}", with: piece)
            return named
        }
    }

    /// What the villager says with `order`. Filler lines take turns by the order's number, so one order always says the same.
    func line(for order: Order) -> String {
        guard let text = orders[order.villager.rawValue] else { return "One \(order.item.name), please." }
        let line = order.kind == .story || text.fillers.isEmpty ? text.story : text.fillers[order.id % text.fillers.count]
        return line.replacingOccurrences(of: "{piece}", with: order.item.name)
    }

    /// The tutorial step in a few words, for the Goal card. Nil where the card's own next part says it.
    func goal(for step: TutorialStep) -> String? {
        tutorial[step.rawValue]?.goal
    }

    /// What Tansy says above the board for `step`. `pieceMissing` is true while the piece the step needs is not there:
    /// Mavis's Plank, or a piece the cottage takes.
    func line(for step: TutorialStep, pieceMissing: Bool) -> String {
        guard let text = tutorial[step.rawValue] else { return "" }
        return pieceMissing ? text.lineWhileMissing ?? text.line : text.line
    }

    /// What she says on the Town tab, nil for a step that is done on the board.
    func lineInTown(for step: TutorialStep, pieceMissing: Bool) -> String? {
        guard let text = tutorial[step.rawValue], let line = text.lineInTown else { return nil }
        return pieceMissing ? text.lineWhileMissing ?? line : line
    }
}
