import MergevaleCore
import XCTest
@testable import Mergevale

/// The Goal card's words for every step and some whole towns (phase 5 spec section 5.1).
final class GoalTextTests: XCTestCase {
    private let wall = Item(chain: .lumber, tier: 6)
    private let foundation = Item(chain: .stone, tier: 6)
    private let oven = Item(chain: .bakery, tier: 6)

    func testEveryStepSaysWhatToDo() {
        let expected: [(GoalStep, String)] = [
            (.make(wall), "Next: a Timber wall, from the Tool shed"),
            (.make(foundation), "Next: a Stone foundation, from the Quarry cart"),
            (.make(oven), "Next: a Bakery oven, from the Flour sack"),
            (.send(wall), "Send the Timber wall to the town"),
            (.putIn(wall, .cottage), "Put the Timber wall in the cottage"),
            (.putIn(wall, .warehouse), "Put the Timber wall in the Warehouse"),
            (.place(oven), "Place the Bakery oven in the town"),
            (.putDown(.cottage, cottage: 1), "Put the cottage blueprint down"),
            (.putDown(.cottage, cottage: 2), "Put a second cottage blueprint down"),
            (.putDown(.cottage, cottage: 3), "Put a third cottage blueprint down"),
            (.putDown(.cottage, cottage: nil), "Put another cottage blueprint down"),
            (.putDown(.warehouse, cottage: nil), "Put the Warehouse blueprint down"),
            (.getBlueprint(.warehouse, price: 120, freeAtLevel: 2), "Warehouse blueprint: 120 coins, or free at level 2"),
            (.getBlueprint(.townhall, price: 300, freeAtLevel: 3), "Town Hall blueprint: 300 coins, or free at level 3"),
            (.reachTopLevel(points: 5), "5 points left. A cottage gives 2, a Park bed 5."),
            (.reachTopLevel(points: 1), "1 point left. A cottage gives 2, a Park bed 5."),
        ]
        for (step, text) in expected {
            XCTAssertEqual(GoalText.next(for: step), text)
        }
    }

    func testABuildUnderWaySaysTheTimeLeft() {
        let end = Date(timeIntervalSince1970: 3_000_000)
        XCTAssertEqual(
            GoalText.next(for: .wait(.townhall, endsAt: end), timeLeft: 3 * 3600 + 12 * 60),
            "The Town Hall is being built: 3 h 12 min left"
        )
        XCTAssertEqual(GoalText.next(for: .wait(.cottage, endsAt: end), timeLeft: 0), "The cottage is being built: under 1 min left")
        XCTAssertEqual(GoalText.next(for: .wait(.cottage, endsAt: nil)), "The cottage waits for a builder")
    }

    func testTheTitleIsThePosterLineOrWhatTheTownGrowsToward() {
        XCTAssertEqual(GoalText.title(for: Goal(line: .bread, step: .make(oven))), "The finest bread in three valleys")
        XCTAssertEqual(GoalText.title(for: Goal(line: nil, step: .reachTopLevel(points: 2))), "Grow the town to level 3")
        XCTAssertEqual(GoalText.title(for: Goal(line: nil, step: .putDown(.cottage, cottage: nil))), "Grow the town")
    }

    /// The card and Tansy say the same thing while the tutorial runs (spec section 5.4).
    func testTheTutorialsStepIsTheCardsNextStep() {
        var g = GameState.newGame()
        XCTAssertEqual(
            GoalText.card(for: g),
            GoalText.Card(line: .bakersCottage, title: "A cottage for the baker", next: "Tap the Tool shed")
        )
        g.story.hasTappedToolShed = true
        XCTAssertEqual(GoalText.card(for: g).next, "Drag two Twigs together")
    }

    /// While the cottage fills, the card names the next part.
    func testTheTutorialsLastStepNamesTheNextPart() {
        var g = GameState.newGame()
        g.story.hasTappedToolShed = true
        g.story.hasMerged = true
        g.orders = OrderBook(delivered: [.mavis])
        g.discovered.insert(wall)
        g.storage = [wall]
        _ = g.placeBlueprint(.cottage, at: Coord(1, 6))
        XCTAssertEqual(g.tutorialStep, .fillBlueprint)
        XCTAssertEqual(GoalText.card(for: g).next, "Put the Timber wall in the cottage")
        _ = g.addPart(fromStorage: 0, now: Date(timeIntervalSince1970: 3_000_000))
        XCTAssertEqual(GoalText.card(for: g).next, "Next: a Timber wall, from the Tool shed")
    }

    func testAfterTheTutorialTheCardSaysTheTownsNextStep() {
        var g = GameState.newGame()
        g.storage = Catalog.building(.cottage).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
        _ = g.placeBlueprint(.cottage, at: Coord(1, 6))
        for _ in 0..<4 { _ = g.addPart(fromStorage: 0, now: Date(timeIntervalSince1970: 3_000_000)) }
        XCTAssertNil(g.tutorialStep)
        XCTAssertEqual(
            GoalText.card(for: g),
            GoalText.Card(
                line: .shopCottage, title: "A roadside cottage for the shop", next: "Put a second cottage blueprint down"
            )
        )
    }
}
