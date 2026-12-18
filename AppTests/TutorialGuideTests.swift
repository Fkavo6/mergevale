import MergevaleCore
import SwiftUI
import XCTest
@testable import Mergevale

/// Tansy's line and where her hand points, through a whole first session (phase 5 spec section 5.4).
@MainActor
final class TutorialGuideTests: XCTestCase {
    private let plank = Item(chain: .lumber, tier: 2)
    private let wall = Item(chain: .lumber, tier: 6)
    private let foundation = Item(chain: .stone, tier: 6)
    private let text = StoryText.chapter1
    private let now = Date(timeIntervalSince1970: 3_000_000)

    private func boardLine(_ g: GameState) -> String? { TutorialGuide.line(in: g, onTownTab: false) }
    private func townLine(_ g: GameState) -> String? { TutorialGuide.line(in: g, onTownTab: true) }

    /// A new game past the tutorial's first `steps` steps, as far as the save knows.
    private func game(past steps: Int) -> GameState {
        var g = GameState.newGame()
        g.story.hasTappedToolShed = steps >= 1
        g.story.hasMerged = steps >= 2
        if steps >= 2 {
            g.orders = OrderBook(
                open: [Order(id: 1, villager: .mavis, item: plank, coins: 2, kind: .story)], nextID: 2
            )
        }
        if steps >= 3 {
            g.orders = OrderBook(nextID: 2, delivered: [.mavis])
        }
        return g
    }

    func testTheHandStartsAtTheToolShed() {
        let g = game(past: 0)
        XCTAssertEqual(boardLine(g), text.line(for: .tapToolShed, pieceMissing: false))
        XCTAssertEqual(TutorialGuide.boardTarget(in: g, picked: nil), .cell(GameState.toolShedStart))
        XCTAssertNil(townLine(g), "a step done on the board has no line on the Town tab")
        XCTAssertNil(TutorialGuide.townTarget(in: g, mode: .idle))
    }

    func testTheHandDragsOneTwigToTheOther() {
        var g = game(past: 1)
        XCTAssertEqual(boardLine(g), "Drag a Twig onto its twin. Two alike make one better.")
        XCTAssertEqual(TutorialGuide.boardTarget(in: g, picked: nil), .pair(Coord(2, 4), Coord(4, 4)))
        g.board[Coord(4, 4)] = nil
        XCTAssertEqual(TutorialGuide.boardTarget(in: g, picked: nil), .cell(GameState.toolShedStart), "one Twig needs another")
    }

    func testMavissPlankPointsAtHerCardOrBackAtTheToolShed() {
        var g = game(past: 2)
        XCTAssertEqual(boardLine(g), text.line(for: .handOverPlank, pieceMissing: true))
        XCTAssertEqual(TutorialGuide.boardTarget(in: g, picked: nil), .cell(GameState.toolShedStart))
        g.board[Coord(0, 0)] = .item(plank)
        XCTAssertEqual(boardLine(g), text.line(for: .handOverPlank, pieceMissing: false))
        XCTAssertEqual(TutorialGuide.boardTarget(in: g, picked: nil), .order(slot: 0))
    }

    func testAFirstTownPieceIsMadeThenSent() {
        var g = game(past: 3)
        XCTAssertEqual(boardLine(g), text.line(for: .makeTownPiece, pieceMissing: false))
        XCTAssertNil(TutorialGuide.boardTarget(in: g, picked: nil), "any way of making one is right")
        g.board[Coord(5, 5)] = .item(foundation)
        g.discovered.insert(foundation)
        XCTAssertEqual(boardLine(g), text.line(for: .sendToTown, pieceMissing: false))
        XCTAssertEqual(TutorialGuide.boardTarget(in: g, picked: nil), .cell(Coord(5, 5)))
        XCTAssertEqual(TutorialGuide.boardTarget(in: g, picked: Coord(5, 5)), .sendToTown)
    }

    func testTheCottageIsPutDownAndFilled() {
        var g = game(past: 3)
        g.discovered.insert(foundation)
        g.storage = [foundation]
        XCTAssertEqual(boardLine(g), "Open the Town tab and tap Build. The cottage goes first.")
        XCTAssertEqual(townLine(g), "Tap Build. The cottage goes first.")
        XCTAssertNil(TutorialGuide.boardTarget(in: g, picked: nil))
        XCTAssertEqual(TutorialGuide.townTarget(in: g, mode: .idle), .build)
        XCTAssertNil(TutorialGuide.townTarget(in: g, mode: .placing(.cottage)), "any free grass is right")

        _ = g.placeBlueprint(.cottage, at: Coord(1, 6))
        let id = g.town.blueprint?.id ?? -1
        XCTAssertEqual(townLine(g), text.lineInTown(for: .fillBlueprint, pieceMissing: false))
        XCTAssertEqual(TutorialGuide.townTarget(in: g, mode: .idle), .storage(foundation))
        XCTAssertEqual(TutorialGuide.townTarget(in: g, mode: .part(index: 0)), .building(id))
    }

    func testWhileTheCottageWaitsForPiecesTansySendsYouBackToTheBoard() {
        var g = game(past: 3)
        g.discovered.insert(foundation)
        g.storage = [foundation]
        _ = g.placeBlueprint(.cottage, at: Coord(1, 6))
        _ = g.addPart(fromStorage: 0, now: now)
        XCTAssertEqual(boardLine(g), "A cottage takes four pieces. Make the next one.")
        XCTAssertEqual(townLine(g), boardLine(g))
        XCTAssertNil(TutorialGuide.boardTarget(in: g, picked: nil))
        XCTAssertNil(TutorialGuide.townTarget(in: g, mode: .idle))

        // A second foundation is no use, a Timber wall is.
        g.board[Coord(0, 0)] = .item(foundation)
        XCTAssertNil(TutorialGuide.boardTarget(in: g, picked: nil))
        g.board[Coord(5, 5)] = .item(wall)
        XCTAssertEqual(boardLine(g), text.line(for: .sendToTown, pieceMissing: false))
        XCTAssertEqual(TutorialGuide.boardTarget(in: g, picked: nil), .cell(Coord(5, 5)))
        XCTAssertNil(townLine(g))
    }

    func testTheFinishedCottageEndsIt() {
        var g = game(past: 3)
        g.storage = Catalog.building(.cottage).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
        _ = g.placeBlueprint(.cottage, at: Coord(1, 6))
        for _ in 0..<4 { _ = g.addPart(fromStorage: 0, now: now) }
        XCTAssertNil(boardLine(g))
        XCTAssertNil(townLine(g))
        XCTAssertNil(TutorialGuide.boardTarget(in: g, picked: nil))
        XCTAssertNil(TutorialGuide.townTarget(in: g, mode: .idle))
    }

    // MARK: The hand

    func testTheHandsPointsComeFromTheMarkedPlaces() throws {
        let frames: [Spot: CGRect] = [
            .board: CGRect(x: 16, y: 200, width: 7 * 44 + 6 * 6, height: 9 * 44 + 8 * 6),
            .orderRow: CGRect(x: 16, y: 90, width: 358, height: 75),
            .build: CGRect(x: 200, y: 600, width: 44, height: 44),
            .storage(foundation): CGRect(x: 24, y: 700, width: 44, height: 44),
            .townGrid: CGRect(x: 16, y: 80, width: 358, height: 440),
        ]
        let pair = try XCTUnwrap(BoardTutorialHand.points(for: .pair(Coord(0, 0), Coord(6, 0)), frames: frames, places: 1))
        XCTAssertEqual(pair.from, CGPoint(x: 38, y: 222))
        XCTAssertEqual(pair.to, CGPoint(x: 338, y: 222))
        let card = try XCTUnwrap(BoardTutorialHand.points(for: .order(slot: 0), frames: frames, places: 1))
        XCTAssertEqual(card.from, CGPoint(x: 336, y: 151))
        XCTAssertNil(BoardTutorialHand.points(for: .order(slot: 0), frames: frames, places: 0), "no card shows")
        XCTAssertNil(BoardTutorialHand.points(for: .sendToTown, frames: frames, places: 1), "the button does not show")

        var g = GameState.newGame()
        _ = g.placeBlueprint(.cottage, at: Coord(1, 6))
        let id = try XCTUnwrap(g.town.blueprint?.id)
        func town(_ target: TutorialGuide.Target) -> CGPoint? {
            TownTutorialHand.point(for: target, frames: frames, town: g.town, tileSide: 44)
        }
        XCTAssertEqual(town(.build), CGPoint(x: 222, y: 622))
        XCTAssertEqual(town(.storage(foundation)), CGPoint(x: 46, y: 722))
        // The grid is 352 wide, centered in 358, so it starts at 19. A cottage is 2 by 2.
        XCTAssertEqual(town(.building(id)), CGPoint(x: 19 + 2 * 44, y: 80 + 7 * 44))
    }

    func testTheHandTapsAndDragsAndStartsEachRoundTheSame() {
        XCTAssertEqual(HandMotion.tap(at: 0).press, 1, accuracy: 0.001)
        XCTAssertEqual(HandMotion.tap(at: HandMotion.tapSeconds / 2).press, 0, accuracy: 0.001)
        XCTAssertEqual(HandMotion.drag(at: 0.45), HandMotion.Pose(along: 0, press: 1, opacity: 1))
        XCTAssertEqual(HandMotion.drag(at: 1.5), HandMotion.Pose(along: 1, press: 1, opacity: 1))
        XCTAssertEqual(HandMotion.drag(at: 2.4).opacity, 0, accuracy: 0.001)
        XCTAssertEqual(HandMotion.drag(at: 1).along, HandMotion.drag(at: 1 + HandMotion.dragSeconds).along, accuracy: 0.001)
        for step in 0...100 {
            let pose = HandMotion.drag(at: Double(step) * 0.05)
            XCTAssertTrue((0...1).contains(pose.along) && (0...1).contains(pose.press) && (0...1).contains(pose.opacity))
        }
    }

    // MARK: The model

    /// Nothing shows until the screens have started the story, and the merge moves Tansy on.
    func testTheModelStartsAndMovesTheTutorial() {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let model = GameModel(saveURL: url)
        XCTAssertNil(model.tutorialLine(onTownTab: false))
        XCTAssertNil(model.tutorialBoardTarget)
        model.beginStory()
        model.skipScene()
        XCTAssertEqual(model.tutorialLine(onTownTab: false), text.line(for: .tapToolShed, pieceMissing: false))
        model.tapCell(GameState.toolShedStart)
        XCTAssertEqual(model.tutorialLine(onTownTab: false), text.line(for: .mergeTwigs, pieceMissing: false))
        model.drop(from: Coord(2, 4), to: Coord(4, 4))
        XCTAssertEqual(model.tutorialLine(onTownTab: false), text.line(for: .handOverPlank, pieceMissing: false))
        XCTAssertEqual(model.tutorialBoardTarget, .order(slot: 0))
        model.handOver(model.state.orders.open[0].id)
        XCTAssertEqual(model.tutorialLine(onTownTab: false), text.line(for: .makeTownPiece, pieceMissing: false))
        model.newGame()
        XCTAssertNotNil(model.playingScene, "Start over plays the first scene again")
        XCTAssertEqual(model.tutorialLine(onTownTab: false), text.line(for: .tapToolShed, pieceMissing: false))
    }
}
