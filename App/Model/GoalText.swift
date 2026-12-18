import Foundation
import MergevaleCore

/// The Goal card's words (phase 5 spec section 5.1): the poster line that is not true yet, and what makes it true next.
/// Pure, so every town state is tested without a view.
enum GoalText {
    /// The two texts of the card. `line` is the poster line it shows, nil once the poster has none to show.
    struct Card: Equatable {
        let line: PosterLine?
        let title: String
        let next: String
    }

    /// The card for `state`. `timeLeft` is the seconds left on the building the goal waits for, nil when it waits for none.
    /// While the tutorial runs, the card says its step, so the card and Tansy never ask for different things (spec 5.4).
    static func card(for state: GameState, timeLeft: TimeInterval? = nil) -> Card {
        let goal = state.goal
        let next = state.tutorialStep.flatMap(StoryText.chapter1.goal(for:)) ?? next(for: goal.step, timeLeft: timeLeft)
        return Card(line: goal.line, title: title(for: goal), next: next)
    }

    /// The poster line, or, with none left, what the town still grows toward.
    static func title(for goal: Goal) -> String {
        if let line = goal.line { return line.text }
        if case .reachTopLevel = goal.step { return "Grow the town to level \(TownLevel.topLevel)" }
        return "Grow the town"
    }

    /// What to do next, short enough for two lines beside two order cards (measured; phase 5B plan, decision D6).
    static func next(for step: GoalStep, timeLeft: TimeInterval? = nil) -> String {
        switch step {
        case .make(let item):
            return "Next: a \(item.name), from the \(Catalog.generator(item.chain).name)"
        case .send(let item):
            return "Send the \(item.name) to the town"
        case .putIn(let item, let kind):
            return "Put the \(item.name) in the \(Catalog.building(kind).nameInSentence)"
        case .place(let item):
            return "Place the \(item.name) in the town"
        case .putDown(let kind, let cottage):
            return "Put \(article(kind, cottage: cottage)) \(Catalog.building(kind).nameInSentence) blueprint down"
        case .getBlueprint(let kind, let price, let level):
            return "\(Catalog.building(kind).name) blueprint: \(price) coins, or free at level \(level)"
        case .wait(let kind, _):
            let name = Catalog.building(kind).nameInSentence
            guard let timeLeft else { return "The \(name) waits for a builder" }
            return "The \(name) is being built: \(BuildTime.short(timeLeft)) left"
        case .reachTopLevel(let points):
            return "\(points) \(points == 1 ? "point" : "points") left. A cottage gives 2, a Park bed 5."
        }
    }

    /// "the", or which cottage it is: the second and third have their own poster lines, and any later one is another.
    private static func article(_ kind: BuildingKind, cottage: Int?) -> String {
        guard kind == .cottage else { return "the" }
        switch cottage {
        case 1: return "the"
        case 2: return "a second"
        case 3: return "a third"
        default: return "another"
        }
    }
}
