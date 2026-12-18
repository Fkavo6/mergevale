import MergevaleCore
import XCTest
@testable import Mergevale

/// When the idle nudge may wiggle two pieces (phase 5 spec section 3 and section 4.1, phase 5A plan D11).
@MainActor
final class IdleNudgeTests: XCTestCase {
    /// The board on screen, the app in front, full motion, nothing covering it and nothing picked or dragged.
    private let idle = IdleNudge.Conditions(
        touches: 3, motion: .wiggle, boardOnScreen: true, appActive: true, covered: false, picked: false, dragging: false
    )

    func testTheNudgeWaitsTenSecondsAndWigglesSixDegreesForHalfASecond() {
        XCTAssertEqual(IdleNudge.delay, .seconds(10))
        XCTAssertEqual(IdleNudge.peakDegrees, 6)
        XCTAssertEqual(IdleNudge.wiggleSeconds, 0.5)
    }

    func testAnIdleBoardOnScreenMayWiggle() {
        XCTAssertTrue(idle.allowWiggle)
    }

    func testReduceMotionTurnsTheNudgeOff() {
        var c = idle
        c.motion = FeelMotion.motion(for: .idleNudge, reduceMotion: true)
        XCTAssertFalse(c.allowWiggle)
        c.motion = FeelMotion.motion(for: .idleNudge, reduceMotion: false)
        XCTAssertTrue(c.allowWiggle, "full motion is the wiggle")
    }

    func testNoWiggleWhileTheTownTabShowsOrTheAppIsAway() {
        var offScreen = idle
        offScreen.boardOnScreen = false
        XCTAssertFalse(offScreen.allowWiggle)
        var away = idle
        away.appActive = false
        XCTAssertFalse(away.allowWiggle)
    }

    func testNoWiggleUnderACoverWhileAPieceIsPickedOrDuringADrag() {
        var covered = idle
        covered.covered = true
        XCTAssertFalse(covered.allowWiggle)
        var picked = idle
        picked.picked = true
        XCTAssertFalse(picked.allowWiggle)
        var dragging = idle
        dragging.dragging = true
        XCTAssertFalse(dragging.allowWiggle)
    }

    /// After a wiggle, coming back from the town, a sheet or a scene starts no new wait; a touch does.
    func testOnlyATouchStartsTheNextWait() {
        XCTAssertTrue(idle.startWait(nudgedAt: nil))
        XCTAssertFalse(idle.startWait(nudgedAt: idle.touches))
        var touched = idle
        touched.touches += 1
        XCTAssertNotEqual(touched, idle, "a change starts the view's wait again")
        XCTAssertTrue(touched.startWait(nudgedAt: idle.touches))
        touched.covered = true
        XCTAssertFalse(touched.startWait(nudgedAt: idle.touches))
    }
}
