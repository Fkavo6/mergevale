import MergevaleCore
import XCTest
@testable import Mergevale

/// Chapter 1's text file has every line the story asks for, within the spec's limits (phase 5 spec sections 5.1 to 5.4).
final class StoryTextTests: XCTestCase {
    private let text = StoryText.chapter1

    private var everyLine: [String] {
        text.scenes.values.flatMap { $0.beats.map(\.text) }
            + text.orders.values.flatMap { [$0.story] + $0.fillers }
            + text.tutorial.values.flatMap { [$0.goal, $0.line, $0.lineInTown, $0.lineWhileMissing].compactMap { $0 } }
            + [text.secondPosterLine]
    }

    func testEverySceneHasItsLines() throws {
        XCTAssertEqual(Set(text.scenes.keys), Set(StoryScene.allCases.map(\.rawValue)))
        for scene in StoryScene.allCases {
            let written = try XCTUnwrap(text.scenes[scene.rawValue])
            let spoken = written.beats.filter { $0.who != nil }
            XCTAssertTrue((1...(scene == .posterTrue ? 8 : 3)).contains(spoken.count), "\(scene) has \(spoken.count) lines")
            for beat in spoken {
                XCTAssertTrue(written.cast.contains(try XCTUnwrap(beat.who)), "\(scene): a speaker is not on stage")
                XCTAssertNotNil(beat.face, "\(scene): \(beat.text)")
            }
        }
    }

    func testOnlyTheBellSceneRings() {
        let ringing = text.scenes.filter { $0.value.beats.contains { $0.bell == true } }.keys
        XCTAssertEqual(Array(ringing), ["bell"])
        XCTAssertEqual(text.scenes["bell"]?.beats.first { $0.bell == true }?.text, "The bell rings.")
        XCTAssertNil(text.scenes["bell"]?.beats.first { $0.bell == true }?.who, "a caption, so it works with the sound off")
    }

    func testEveryVillagerHasAStoryLineAndThreeFillers() throws {
        XCTAssertEqual(Set(text.orders.keys), Set(Villager.allCases.map(\.rawValue)))
        for villager in Villager.allCases {
            let lines = try XCTUnwrap(text.orders[villager.rawValue])
            XCTAssertEqual(lines.fillers.count, 3)
            for line in [lines.story] + lines.fillers {
                XCTAssertTrue(line.hasPrefix("One {piece}, please. "), line)
            }
        }
    }

    func testEveryTutorialStepHasItsWords() {
        XCTAssertEqual(Set(text.tutorial.keys), Set(TutorialStep.allCases.map(\.rawValue)))
        XCTAssertEqual(text.goal(for: .handOverPlank), "Hand Mavis her Plank")
        XCTAssertNotEqual(
            text.line(for: .handOverPlank, pieceMissing: true), text.line(for: .handOverPlank, pieceMissing: false)
        )
        XCTAssertEqual(
            text.line(for: .mergeTwigs, pieceMissing: true), text.line(for: .mergeTwigs, pieceMissing: false)
        )
        XCTAssertNil(text.goal(for: .fillBlueprint), "the Goal card names the next part itself")
        XCTAssertNil(text.lineInTown(for: .mergeTwigs, pieceMissing: false), "done on the board")
        XCTAssertEqual(text.lineInTown(for: .placeBlueprint, pieceMissing: false), "Tap Build. The cottage goes first.")
        XCTAssertEqual(
            text.lineInTown(for: .fillBlueprint, pieceMissing: true), text.line(for: .fillBlueprint, pieceMissing: true)
        )
    }

    func testLinesNameThePiece() {
        var g = GameState.newGame()
        g.discovered.insert(Item(chain: .stone, tier: 6))
        XCTAssertEqual(
            text.beats(for: .firstTopPiece, in: g).first?.text, "That Stone foundation goes straight to the cottage plan."
        )
        let story = Order(id: 1, villager: .mavis, item: Item(chain: .lumber, tier: 2), coins: 2, kind: .story)
        XCTAssertEqual(text.line(for: story), "One Plank, please. The innkeeper's reply shelf has given way again.")
        let lines = (3...5).map { id in
            text.line(for: Order(id: id, villager: .ada, item: Item(chain: .bakery, tier: 3), coins: 4, kind: .filler))
        }
        XCTAssertEqual(Set(lines).count, 3, "filler lines take turns")
        XCTAssertTrue(lines.allSatisfy { $0.hasPrefix("One Dough, please. ") })
    }

    /// No placeholder is left over, no dash longer than a hyphen, and no line names the game (spec section 2.2, item 9).
    func testEveryLineIsClean() {
        for line in everyLine {
            let filled = line.replacingOccurrences(of: "{piece}", with: "")
            XCTAssertFalse(filled.contains("{") || filled.contains("}"), line)
            XCTAssertFalse(line.contains("\u{2013}") || line.contains("\u{2014}"), line)
            XCTAssertFalse(line.localizedCaseInsensitiveContains("mergevale"), line)
            XCTAssertFalse(line.localizedCaseInsensitiveContains("printwick"), line)
            XCTAssertLessThanOrEqual(line.count, 100, line)
        }
    }
}
