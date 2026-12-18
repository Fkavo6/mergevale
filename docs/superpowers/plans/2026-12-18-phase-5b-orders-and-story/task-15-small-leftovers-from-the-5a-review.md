### Task 15: Small leftovers from the 5A review

**Files:**
- Modify: `App/Feel/IdleNudge.swift`, `App/Views/SettingsSheet.swift`
- Modify (tests): `AppTests/IdleNudgeTests.swift`, `AppTests/SystemSoundPlayerTests.swift`, `AppTests/ViewTextTests.swift`

Items 2 and 8 of `docs/sessions/logs/5A-17.md`. The idle wiggle comes back only after a touch, no longer after a tab trip, a sheet or a scene. Three tests whose names promised more than they check get honest names. The Start over question now says that the story starts again.

- [ ] **Step 1: The tests first.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-15-small-leftovers-from-the-5a-review.md --tests`

**Edit `AppTests/IdleNudgeTests.swift`:**

```diff
--- a/AppTests/IdleNudgeTests.swift
+++ b/AppTests/IdleNudgeTests.swift
@@ -49,9 +49,15 @@ final class IdleNudgeTests: XCTestCase {
         XCTAssertFalse(dragging.allowWiggle)
     }
 
-    func testANewTouchMakesNewConditionsSoTheWaitStartsAgain() {
+    /// After a wiggle, coming back from the town, a sheet or a scene starts no new wait; a touch does.
+    func testOnlyATouchStartsTheNextWait() {
+        XCTAssertTrue(idle.startWait(nudgedAt: nil))
+        XCTAssertFalse(idle.startWait(nudgedAt: idle.touches))
         var touched = idle
         touched.touches += 1
-        XCTAssertNotEqual(touched, idle)
+        XCTAssertNotEqual(touched, idle, "a change starts the view's wait again")
+        XCTAssertTrue(touched.startWait(nudgedAt: idle.touches))
+        touched.covered = true
+        XCTAssertFalse(touched.startWait(nudgedAt: idle.touches))
     }
 }
```

**Edit `AppTests/SystemSoundPlayerTests.swift`:**

```diff
--- a/AppTests/SystemSoundPlayerTests.swift
+++ b/AppTests/SystemSoundPlayerTests.swift
@@ -50,7 +50,7 @@ final class SystemSoundPlayerTests: XCTestCase {
         XCTAssertFalse(secondButton === firstButton)
     }
 
-    func testASoundThatIsNotBundledStaysSilent() {
+    func testASoundThatIsNotBundledHasNoPlayer() {
         let player = SystemSoundPlayer(bundle: bundleWithNoSounds)
         XCTAssertNil(player.nextPlayer(for: .button))
         player.play(.button)
```

**Edit `AppTests/ViewTextTests.swift`:**

```diff
--- a/AppTests/ViewTextTests.swift
+++ b/AppTests/ViewTextTests.swift
@@ -188,7 +188,7 @@ final class ViewTextTests: XCTestCase {
         XCTAssertEqual(LevelUpCard.title(level: 3), "Town level 3")
     }
 
-    func testTheLevelCardClosesWithAContinueButton() {
+    func testTheLevelCardsButtonSaysContinue() {
         XCTAssertEqual(LevelUpCard.continueLabel, "Continue")
     }
 
@@ -202,10 +202,10 @@ final class ViewTextTests: XCTestCase {
         XCTAssertEqual(SettingsSheet.close, "Close")
     }
 
-    func testStartOverInSettingsAsksTheSameQuestionAsTheOldNewGameButton() {
+    func testStartOverInSettingsAsksFirstAndSaysWhatGoes() {
         XCTAssertEqual(SettingsSheet.startOver, "Start over")
         XCTAssertEqual(SettingsSheet.startOverQuestion, "Start over?")
-        XCTAssertEqual(SettingsSheet.startOverMessage, "This clears the board, the town, storage and coins.")
+        XCTAssertEqual(SettingsSheet.startOverMessage, "This clears the board, the town, storage and coins, and the story starts again.")
         XCTAssertEqual(SettingsSheet.cancel, "Cancel")
     }
 
```

- [ ] **Step 2: See them fail.** `xcodegen generate -q`, then app tests `IdleNudgeTests`, `SystemSoundPlayerTests`, `ViewTextTests`.

Expected: the build fails; one of the errors is `value of type 'IdleNudge.Conditions' has no member 'startWait'`.

- [ ] **Step 3: The code.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-15-small-leftovers-from-the-5a-review.md --code`

**Edit `App/Feel/IdleNudge.swift`:**

```diff
--- a/App/Feel/IdleNudge.swift
+++ b/App/Feel/IdleNudge.swift
@@ -2,8 +2,8 @@ import MergevaleCore
 import SwiftUI
 
 /// The rules of the idle nudge (phase 5 spec section 3 and the table in section 4.1, phase 5A plan D11): after 10 seconds
-/// of wall time with no touch on the board screen, the first two pieces that can merge wiggle once. The next touch starts
-/// a new wait, so it plays once per idle stretch. Kept out of the view so the tests can check when it may play.
+/// of wall time with no touch on the board screen, the first two pieces that can merge wiggle once. Only the next touch
+/// starts a new wait, so it plays once per idle stretch. Kept out of the view so the tests can check when it may play.
 enum IdleNudge {
     /// How long the board waits after the latest touch. Wall time, never the game clock, which holds after a restart.
     static let delay: Duration = .seconds(10)
@@ -35,13 +35,19 @@ enum IdleNudge {
         var allowWiggle: Bool {
             motion == .wiggle && boardOnScreen && appActive && !covered && !picked && !dragging
         }
+
+        /// True when a wait may start: a wiggle may play, and there was a touch since the last one. `nudgedAt` is the touch
+        /// count when the board last wiggled. A tab trip, a story scene or a sheet is not a touch.
+        func startWait(nudgedAt: Int?) -> Bool {
+            allowWiggle && touches != nudgedAt
+        }
     }
 }
 
 /// Runs the idle nudge's wait for the board (phase 5A plan D11). The wait starts again whenever the conditions change: a
 /// touch the model counts, a drag starting or ending, the board coming on screen, the app coming to the front, a cover
 /// opening or closing, a pick, or Reduce Motion. When the wait ends, the pair is found on the board as it is then, since
-/// pieces may have moved meanwhile.
+/// pieces may have moved meanwhile. After a wiggle only a touch starts the next wait.
 struct IdleNudgeTimer: ViewModifier {
     let model: GameModel
     /// True while a piece is being dragged.
@@ -54,6 +60,8 @@ struct IdleNudgeTimer: ViewModifier {
     /// True while the board is on screen. The tab bar keeps the board alive while the Town tab shows, and says so through
     /// onAppear and onDisappear (phase 5A plan D18).
     @State private var visible = false
+    /// The touch count when the board last wiggled.
+    @State private var nudgedAt: Int?
 
     func body(content: Content) -> some View {
         let conditions = IdleNudge.Conditions(
@@ -69,9 +77,10 @@ struct IdleNudgeTimer: ViewModifier {
             .onAppear { visible = true }
             .onDisappear { visible = false }
             .task(id: conditions) {
-                guard conditions.allowWiggle else { return }
+                guard conditions.startWait(nudgedAt: nudgedAt) else { return }
                 try? await Task.sleep(for: IdleNudge.delay)
                 guard !Task.isCancelled, let pair = model.state.board.firstMergeablePair() else { return }
+                nudgedAt = conditions.touches
                 onNudge(pair)
             }
     }
```

**Edit `App/Views/SettingsSheet.swift`:**

```diff
--- a/App/Views/SettingsSheet.swift
+++ b/App/Views/SettingsSheet.swift
@@ -25,7 +25,7 @@ struct SettingsSheet: View {
     static let close = "Close"
     static let startOver = "Start over"
     static let startOverQuestion = "Start over?"
-    static let startOverMessage = "This clears the board, the town, storage and coins."
+    static let startOverMessage = "This clears the board, the town, storage and coins, and the story starts again."
     static let cancel = "Cancel"
 
     /// The notes row's words: "Turn on notes" while the system has never asked, "Notification settings" after.
```

- [ ] **Step 4: The same tests pass.** Run Step 2's commands again.

Expected tests in each class, 0 failures: IdleNudgeTests 6, SystemSoundPlayerTests 7, ViewTextTests 30.

- [ ] **Step 5: Everything passes.** All core tests and all app tests (they can run at the same time).

Expected: core 328, app 552, 0 failures.

- [ ] **Step 6: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git status --short
git add App/Feel/IdleNudge.swift \
  App/Views/SettingsSheet.swift \
  AppTests/IdleNudgeTests.swift \
  AppTests/SystemSoundPlayerTests.swift \
  AppTests/ViewTextTests.swift
git commit -m "Idle nudge waits for a touch; honest test names; Start over names the story"
git status --short
```

Expected: only the files of this task, then nothing. Add your harness's attribution lines to the commit.

