### Task 15: Idle nudge

After 10 seconds of wall time with no touch on the board screen, the first two pieces that can merge (Task 1's `Board.firstMergeablePair()`) wiggle once (spec 3 and 4.1, plan D11). The model counts touches. A view modifier waits, checks and hands the pair to BoardView, which turns those two cells a little either way and back. The nudge is off with Reduce Motion. It is skipped while something covers the screen, while a piece is picked, during a drag, while the Town tab shows and while the app is in the background.

**Files:**
- Modify: `App/Model/GameModel.swift` (insert after line 29, `isAskingAboutNotes`; first line of `tapCell` at 121 to 122, `pick` at 152 to 153, `drop` at 158 to 159, `newGame` at 163 to 164; insert before line 173, the doc comment of `setCovered`; `sendSelectedToTown` at 219 to 220; `tapEnergy` at 567 to 568) Line numbers here are from the start of 5A; after Tasks 2 to 4 they are about: tapCell 148, pick 189, drop 195, newGame 200, the setCovered doc comment 218, sendSelectedToTown 290, tapEnergy 701. Match by the quoted text.
- Create: `App/Feel/IdleNudge.swift` (holds `IdleNudge` and `IdleNudgeTimer`)
- Modify: `App/Views/BoardView.swift` (Task 11's version of the file, matched by text: insert after the `drag` state; insert after the end of the `GeometryReader`; insert after the cell's `.frame(width: side, height: side)`; replace the drag's `.onEnded` block)
- Test: `AppTests/GameModelTouchTests.swift` (new)
- Test: `AppTests/IdleNudgeTests.swift` (new)

- [ ] **Step 1: Write the failing model tests**

Create `AppTests/GameModelTouchTests.swift`:

```swift
import MergevaleCore
import XCTest
@testable import Mergevale

/// The touches the idle nudge counts (phase 5 spec section 3, phase 5A plan D11): every board action and every board touch
/// that changes nothing starts the 10 second wait again.
@MainActor
final class GameModelTouchTests: XCTestCase {
    private var folder: URL!
    private let wall = Item(chain: .lumber, tier: 6)

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: folder)
    }

    /// A model that starts from `state`, saved where a real game saves.
    private func makeModel(_ state: GameState = GameState.newGame()) throws -> GameModel {
        let url = folder.appendingPathComponent("save.json")
        try JSONEncoder().encode(state).write(to: url)
        return GameModel(saveURL: url)
    }

    func testNoTouchIsCountedWhenTheGameOpens() throws {
        let model = try makeModel()
        XCTAssertEqual(model.touchCount, 0)
    }

    func testNoteTouchCountsOneMoreTouch() throws {
        let model = try makeModel()
        model.noteTouch()
        model.noteTouch()
        XCTAssertEqual(model.touchCount, 2)
    }

    func testANewGameCountsAsATouch() throws {
        let model = try makeModel()
        model.newGame()
        XCTAssertEqual(model.touchCount, 1)
    }

    func testATapOnAnEmptyCellCountsAsATouchThoughItChangesNothing() throws {
        let model = try makeModel()
        model.tapCell(Coord(0, 0))
        XCTAssertEqual(model.touchCount, 1)
        XCTAssertNil(model.selected)
    }

    func testPickingAndMovingByTapEachCountATouch() throws {
        let model = try makeModel()
        model.tapCell(Coord(2, 4))
        model.tapCell(Coord(4, 4))
        XCTAssertEqual(model.touchCount, 2)
        model.pick(Coord(4, 4))
        XCTAssertEqual(model.touchCount, 3)
        model.pick(Coord(0, 0))
        XCTAssertEqual(model.touchCount, 4, "a long press on an empty cell still counts")
    }

    func testADropCountsATouch() throws {
        let model = try makeModel()
        model.drop(from: Coord(2, 4), to: Coord(4, 4))
        XCTAssertEqual(model.touchCount, 1)
    }

    func testATapOnAGeneratorCountsATouch() throws {
        let model = try makeModel()
        model.tapCell(GameState.toolShedStart)
        XCTAssertEqual(model.touchCount, 1)
    }

    func testATapOnTheEnergyCountCountsATouchEvenBeforeEnergyIsOn() throws {
        let model = try makeModel()
        model.tapEnergy()
        XCTAssertEqual(model.touchCount, 1)
    }

    func testSendingAPieceToTheTownCountsATouch() throws {
        var g = GameState.newGame()
        g.board[Coord(1, 1)] = .item(wall)
        let model = try makeModel(g)
        model.tapCell(Coord(1, 1))
        model.sendSelectedToTown()
        XCTAssertEqual(model.touchCount, 2)
        XCTAssertEqual(model.state.storage, [wall])
    }
}
```

- [ ] **Step 2: Run the model tests and see them fail**

Run:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/GameModelTouchTests 2>&1 | tail -30
```
Expected: the test build fails. The `Testing failed:` list shows `Value of type 'GameModel' has no member 'touchCount'` and `Value of type 'GameModel' has no member 'noteTouch'`, and the last line is `** TEST FAILED **`.

- [ ] **Step 3: Count touches in the model**

Eight edits in `App/Model/GameModel.swift`. Each quoted text occurs once. Tasks 2 to 4 changed the code around some of them but not these lines.

Find:

```swift
    /// True while the game's own card asks whether to send notes (phase 4 spec section 5.2).
    private(set) var isAskingAboutNotes = false
```

Replace with:

```swift
    /// True while the game's own card asks whether to send notes (phase 4 spec section 5.2).
    private(set) var isAskingAboutNotes = false
    /// Touches on the board screen so far, for the idle nudge (phase 5 spec section 3, phase 5A plan D11). Every board
    /// action counts one, and so does a board touch that reaches no action; the board waits 10 seconds after the latest
    /// before two pieces that can merge wiggle. Not saved.
    private(set) var touchCount = 0
```

Find:

```swift
    func tapCell(_ c: Coord) {
        if let from = selected {
```

Replace with:

```swift
    func tapCell(_ c: Coord) {
        noteTouch()
        if let from = selected {
```

Find:

```swift
    func pick(_ c: Coord) {
        guard state.board[c] != nil else { return }
```

Replace with:

```swift
    func pick(_ c: Coord) {
        noteTouch()
        guard state.board[c] != nil else { return }
```

Find:

```swift
    func drop(from a: Coord, to b: Coord) {
        selected = nil
```

Replace with:

```swift
    func drop(from a: Coord, to b: Coord) {
        noteTouch()
        selected = nil
```

Find:

```swift
    func newGame() {
        state = GameState.newGame()
```

Replace with:

```swift
    func newGame() {
        noteTouch()
        state = GameState.newGame()
```

Find:

```swift
    /// Called by the views when a sheet or dialog opens over the screen (`true`) and when it closes (`false`). Closing tells
```

Replace with:

```swift
    /// Counts a touch on the board screen, so the idle nudge waits 10 seconds again (phase 5 spec section 3, phase 5A plan
    /// D11). The board actions call it themselves; the board view calls it for a touch that reaches no action, like a drag
    /// that ends in a gap.
    func noteTouch() {
        touchCount += 1
    }

    /// Called by the views when a sheet or dialog opens over the screen (`true`) and when it closes (`false`). Closing tells
```

Find:

```swift
    func sendSelectedToTown() {
        guard let c = selected else { return }
```

Replace with:

```swift
    func sendSelectedToTown() {
        noteTouch()
        guard let c = selected else { return }
```

(`sendToTown(from:)`, the VoiceOver action, calls `sendSelectedToTown()`, so it counts too.)

Find:

```swift
    func tapEnergy() {
        guard let reading = energyNow() else { return }
```

Replace with:

```swift
    func tapEnergy() {
        noteTouch()
        guard let reading = energyNow() else { return }
```

- [ ] **Step 4: Run the model tests and see them pass**

Run:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/GameModelTouchTests 2>&1 | tail -30
```
Expected: `Executed 9 tests, with 0 failures` and `** TEST SUCCEEDED **`.

- [ ] **Step 5: Commit the model part**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Model/GameModel.swift AppTests/GameModelTouchTests.swift && git commit -m "Idle nudge: count board touches in the model" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```

- [ ] **Step 6: Write the failing nudge rule tests**

Create `AppTests/IdleNudgeTests.swift`:

```swift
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

    func testANewTouchMakesNewConditionsSoTheWaitStartsAgain() {
        var touched = idle
        touched.touches += 1
        XCTAssertNotEqual(touched, idle)
    }
}
```

- [ ] **Step 7: Run the nudge rule tests and see them fail**

Run:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/IdleNudgeTests 2>&1 | tail -30
```
Expected: the test build fails. The `Testing failed:` list shows `Cannot find 'IdleNudge' in scope`, and the last line is `** TEST FAILED **`.

- [ ] **Step 8: Write the nudge rules and the timer**

Create `App/Feel/IdleNudge.swift`:

```swift
import MergevaleCore
import SwiftUI

/// The rules of the idle nudge (phase 5 spec section 3 and the table in section 4.1, phase 5A plan D11): after 10 seconds
/// of wall time with no touch on the board screen, the first two pieces that can merge wiggle once. The next touch starts
/// a new wait, so it plays once per idle stretch. Kept out of the view so the tests can check when it may play.
enum IdleNudge {
    /// How long the board waits after the latest touch. Wall time, never the game clock, which holds after a restart.
    static let delay: Duration = .seconds(10)
    /// The furthest a wiggling piece turns either way, in degrees.
    static let peakDegrees: Double = 6
    /// How long one wiggle lasts, in seconds.
    static let wiggleSeconds: Double = 0.5

    /// What decides whether the board may wiggle, read when a wait starts. A change in any of them starts the wait again,
    /// so they hold for the whole wait and are still true when it ends.
    struct Conditions: Equatable {
        /// Touches the model has counted (`GameModel.touchCount`).
        var touches: Int
        /// The idle nudge's motion for the Reduce Motion setting: `.wiggle`, or `.none` with Reduce Motion on.
        var motion: FeelMotion.Motion
        /// True while the board is on screen: the Board tab shows.
        var boardOnScreen: Bool
        /// True while the app is in front.
        var appActive: Bool
        /// True while a sheet, a dialog, the notes card or the level card covers the screen.
        var covered: Bool
        /// True while a piece is picked.
        var picked: Bool
        /// True while a piece is being dragged.
        var dragging: Bool

        /// True when a wiggle may play: full motion, the board on screen, the app in front, nothing covering the screen, no
        /// piece picked and no drag under way.
        var allowWiggle: Bool {
            motion == .wiggle && boardOnScreen && appActive && !covered && !picked && !dragging
        }
    }
}

/// Runs the idle nudge's wait for the board (phase 5A plan D11). The wait starts again whenever the conditions change: a
/// touch the model counts, a drag starting or ending, the board coming on screen, the app coming to the front, a cover
/// opening or closing, a pick, or Reduce Motion. When the wait ends, the pair is found on the board as it is then, since
/// pieces may have moved meanwhile.
struct IdleNudgeTimer: ViewModifier {
    let model: GameModel
    /// True while a piece is being dragged.
    let dragging: Bool
    /// Called with the two cells to wiggle.
    let onNudge: (MergeablePair) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    /// True while the board is on screen. The tab bar keeps the board alive while the Town tab shows, and says so through
    /// onAppear and onDisappear (phase 5A plan D18).
    @State private var visible = false

    func body(content: Content) -> some View {
        let conditions = IdleNudge.Conditions(
            touches: model.touchCount,
            motion: FeelMotion.motion(for: .idleNudge, reduceMotion: reduceMotion),
            boardOnScreen: visible,
            appActive: scenePhase == .active,
            covered: model.isScreenCovered,
            picked: model.selected != nil,
            dragging: dragging
        )
        return content
            .onAppear { visible = true }
            .onDisappear { visible = false }
            .task(id: conditions) {
                guard conditions.allowWiggle else { return }
                try? await Task.sleep(for: IdleNudge.delay)
                guard !Task.isCancelled, let pair = model.state.board.firstMergeablePair() else { return }
                onNudge(pair)
            }
    }
}
```

- [ ] **Step 9: Run the nudge rule tests and see them pass**

Run:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/IdleNudgeTests 2>&1 | tail -30
```
Expected: `Executed 6 tests, with 0 failures` and `** TEST SUCCEEDED **`.

- [ ] **Step 10: Wiggle the pair on the board**

Four edits in `App/Views/BoardView.swift`. First check the anchors are still there after Task 11:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && grep -c "@GestureState private var drag: DragInfo?" App/Views/BoardView.swift; grep -c "\.frame(width: geo.size.width, height: geo.size.height)" App/Views/BoardView.swift; grep -c "^        \.frame(width: side, height: side)$" App/Views/BoardView.swift; grep -c "^                \.onEnded { value in$" App/Views/BoardView.swift; grep -c "let target = BoardGeometry.coord(at: value.location, side: side) else { return }" App/Views/BoardView.swift
```
Expected: `1` five times. These greps check the leading spaces too, so a `1` means the Find blocks below match Task 11's file exactly. If Task 11 changed one of these lines, apply that edit at the same place in the new code:
- the state goes next to `drag`;
- the modifier goes right after the `GeometryReader`'s closing brace;
- the wiggle goes right after the cell's `.frame(width: side, height: side)`, outside Task 11's keyframe animator;
- the `noteTouch()` call goes in the branch of the drag's `onEnded` that returns without a drop.

Find:

```swift
    /// Resets by itself when the gesture ends or is cancelled (a call, the app leaving), so a piece never stays lifted.
    @GestureState private var drag: DragInfo?
```

Replace with:

```swift
    /// Resets by itself when the gesture ends or is cancelled (a call, the app leaving), so a piece never stays lifted.
    @GestureState private var drag: DragInfo?
    /// How many times each cell has wiggled for the idle nudge (phase 5A plan D11). A cell's count is its wiggle's
    /// trigger and only goes up, so each nudge plays once and a redraw never plays it again.
    @State private var wiggles: [Coord: Int] = [:]
```

Find:

```swift
            .frame(width: geo.size.width, height: geo.size.height)
        }
```

Replace with:

```swift
            .frame(width: geo.size.width, height: geo.size.height)
        }
        // After 10 seconds with no touch, the first two pieces that can merge wiggle once (phase 5 spec section 3).
        .modifier(IdleNudgeTimer(model: model, dragging: drag != nil) { pair in
            wiggles[pair.first, default: 0] += 1
            wiggles[pair.second, default: 0] += 1
        })
```

Find:

```swift
        .frame(width: side, height: side)
```

Replace with:

```swift
        .frame(width: side, height: side)
        // The idle nudge's wiggle: the cell turns a little either way and back, in half a second. Taps and drags work
        // as usual while it plays.
        .keyframeAnimator(initialValue: 0.0, trigger: wiggles[c, default: 0]) { content, degrees in
            content.rotationEffect(.degrees(degrees))
        } keyframes: { _ in
            KeyframeTrack {
                CubicKeyframe(IdleNudge.peakDegrees, duration: IdleNudge.wiggleSeconds * 0.2)
                CubicKeyframe(-IdleNudge.peakDegrees, duration: IdleNudge.wiggleSeconds * 0.25)
                CubicKeyframe(IdleNudge.peakDegrees * 0.5, duration: IdleNudge.wiggleSeconds * 0.2)
                CubicKeyframe(-IdleNudge.peakDegrees * 0.25, duration: IdleNudge.wiggleSeconds * 0.15)
                CubicKeyframe(0, duration: IdleNudge.wiggleSeconds * 0.2)
            }
        }
```

Find:

```swift
                .onEnded { value in
                    guard model.state.board[c] != nil,
                          let target = BoardGeometry.coord(at: value.location, side: side) else { return }
                    model.drop(from: c, to: target)
                }
```

Replace with:

```swift
                .onEnded { value in
                    guard model.state.board[c] != nil,
                          let target = BoardGeometry.coord(at: value.location, side: side) else {
                        // A drag from an empty cell, or one that ends in a gap or off the board, moves nothing, but it
                        // is still a touch, so the idle nudge waits again.
                        model.noteTouch()
                        return
                    }
                    model.drop(from: c, to: target)
                }
```

A tap, a long press and a drop already count through `tapCell`, `pick` and `drop`, so the tap and long press closures stay as they are. The trigger only ever goes up, so the wiggle never plays on appear or when the board redraws. There is no broad `.animation(_:value:)`.

- [ ] **Step 11: Run the whole app suite**

Run:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test 2>&1 | tail -30
```
Expected: `** TEST SUCCEEDED **` and 0 failures, with 15 more tests than after Task 14 (9 in GameModelTouchTests, 6 in IdleNudgeTests). No existing test changes.

- [ ] **Step 12: Manual check on the spare simulator**

Spare iPhone 17e only (E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED). Never 60D753E3. The suite run in Step 11 installed the current build. Open it:
```bash
open -a Simulator && xcrun simctl terminate E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale; xcrun simctl launch E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale
```
Expected: `com.dunewaterstudio.mergevale:` and a process number.

Look at, on the Board tab:
1. Tap New game (the arrow in the header; Task 16 later moves it into Settings) and confirm Start over. Touch nothing. About 10 seconds later the two Twigs (fifth row, third and fifth columns) each turn a little left and right once, in about half a second, and sit still. Wait 20 more seconds: no second wiggle.
2. Tap an empty cell. About 10 seconds later the Twigs wiggle again.
3. Tap a Twig to pick it and wait 15 seconds: no wiggle while it is picked. Tap the same Twig again to drop the pick: about 10 seconds later they wiggle.
4. Press and drag a Twig, then hold it still for 15 seconds: no wiggle. Let go over a gap between cells: the piece goes back, and about 10 seconds later they wiggle.
5. Tap New game and leave the Start over question open for 15 seconds: no wiggle under it. Tap Cancel: about 10 seconds later they wiggle.
6. Switch to the Town tab for 15 seconds, then back to Board: the wiggle comes about 10 seconds after coming back, not at once.
7. Tap a wiggling Twig, or start dragging it in the middle of a wiggle: the tap and the drag work as usual.
8. Merge the two Twigs: with no pair left, nothing wiggles. Tap the Tool shed a few times: 10 seconds after the last tap, the first pair in reading order (top row first, left to right) wiggles.
9. Turn Reduce Motion on (Settings app > Accessibility > Motion), come back and wait 20 seconds: nothing wiggles. Turn it off again.

- [ ] **Step 13: Commit**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Feel/IdleNudge.swift App/Views/BoardView.swift AppTests/IdleNudgeTests.swift && git commit -m "Idle nudge: wiggle the first mergeable pair after 10 seconds idle" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```


