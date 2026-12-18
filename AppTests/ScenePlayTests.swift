import MergevaleCore
import XCTest
@testable import Mergevale

/// Who stands on stage and what VoiceOver reads at each line of a scene, and the scene's slight motion (phase 5 spec
/// section 5.2).
@MainActor
final class ScenePlayTests: XCTestCase {
    private func play(_ scene: StoryScene, at index: Int = 0) throws -> ScenePlay {
        var play = try XCTUnwrap(ScenePlay(scene, in: .newGame()))
        for _ in 0..<index { XCTAssertTrue(play.advance()) }
        return play
    }

    // MARK: Lines

    func testASceneGoesThroughItsLinesAndStops() throws {
        var play = try play(.arrival)
        XCTAssertEqual(play.index, 0)
        XCTAssertTrue(play.advance())
        XCTAssertTrue(play.advance())
        XCTAssertTrue(play.isAtLastBeat)
        XCTAssertFalse(play.advance())
        XCTAssertEqual(play.index, 2)
    }

    func testVoiceOverReadsTheSpeakersNameAndACaptionAlone() throws {
        XCTAssertEqual(try play(.arrival).spokenText, "Tansy Platen says: I printed the town. You build it.")
        XCTAssertEqual(try play(.bell, at: 1).spokenText, "The bell rings.")
    }

    // MARK: On stage

    func testNeverMoreThanTwoVillagersAreOnStage() throws {
        for scene in StoryScene.allCases {
            var play = try play(scene)
            repeat {
                XCTAssertTrue((1...2).contains(play.onStage.count), "\(scene) line \(play.index)")
                if let who = play.beat.who { XCTAssertTrue(play.onStage.contains(who), "\(scene) line \(play.index)") }
            } while play.advance()
        }
    }

    func testTheClosingSceneShowsTheTwoWhoAreTalking() throws {
        let stages = try (0..<7).map { try play(.posterTrue, at: $0).onStage }
        XCTAssertEqual(stages, [
            [.otto, .mavis], [.otto, .mavis], [.otto, .tansy], [.mavis, .tansy], [.otto, .mavis], [.otto, .tansy],
            [.otto, .tansy],
        ])
    }

    // MARK: Taps

    func testTheBellsCaptionHoldsTapsLongest() {
        XCTAssertEqual(SceneView.tapDelay(index: 1, bell: true), 1.5)
        XCTAssertEqual(SceneView.tapDelay(index: 0, bell: false), 0.8)
        XCTAssertEqual(SceneView.tapDelay(index: 2, bell: false), 0.25)
    }

    // MARK: Motion

    func testTheBackgroundNeverPansPastItsOwnEdge() {
        // On the narrowest phone, 375 points wide, the larger background reaches this far past each side.
        let spare = 375 * (SceneMotion.backgroundScale - 1) / 2
        XCTAssertLessThan(SceneMotion.panReach + SceneMotion.backgroundShift, spare)
        XCTAssertEqual(SceneMotion.pan(at: 0), 0, accuracy: 0.001, "it starts where Reduce Motion holds it")
        for second in stride(from: 0.0, through: 60, by: 0.5) {
            XCTAssertLessThanOrEqual(abs(SceneMotion.pan(at: second)), SceneMotion.panReach + 0.001)
        }
    }

    func testABreathIsSmall() {
        for second in stride(from: 0.0, through: 10, by: 0.1) {
            XCTAssertEqual(SceneMotion.breath(at: second, index: 1), 1, accuracy: 0.0081)
        }
        XCTAssertNotEqual(SceneMotion.breath(at: 1, index: 0), SceneMotion.breath(at: 1, index: 1))
    }

    func testTheSpeakersSide() {
        XCTAssertEqual(SceneMotion.side(ofSpeaker: 0, of: 2), -1)
        XCTAssertEqual(SceneMotion.side(ofSpeaker: 1, of: 2), 1)
        XCTAssertEqual(SceneMotion.side(ofSpeaker: 0, of: 1), 0)
        XCTAssertEqual(SceneMotion.side(ofSpeaker: nil, of: 2), 0)
    }
}
