### Task 10: The scene view, and the story switched on

**Files:**
- Create: `App/Feel/SceneMotion.swift`, `App/Views/SceneView.swift`
- Create (tests): `AppTests/ScenePlayTests.swift`
- Modify: `App/Model/ScenePlay.swift`, `App/Views/RootView.swift`

Plays a scene full screen over both tabs: the place behind, at most two villagers breathing, the line box with the speaker's head and name, Skip, and the bell at its caption. All motion is pure math in `SceneMotion`; with Reduce Motion everything holds still and lines crossfade. VoiceOver moves to each new line. This task adds `model.beginStory()` to RootView, so from here on the game plays its story, first with the arrival on a fresh install.

- [ ] **Step 1: The tests first.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-10-the-scene-view-and-the-story.md --tests`

**Create `AppTests/ScenePlayTests.swift`:**

```swift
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
```

- [ ] **Step 2: See them fail.** `xcodegen generate -q`, then app tests `ScenePlayTests`.

Expected: the build fails; one of the errors is `cannot find 'SceneMotion' in scope`.

- [ ] **Step 3: The code.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-10-the-scene-view-and-the-story.md --code`

**Create `App/Feel/SceneMotion.swift`:**

```swift
import CoreGraphics
import Foundation

/// The slight motion of a story scene (phase 5 spec section 5.2), as pure math the tests can check: the background pans
/// slowly, the villagers breathe, and the layers shift a little against each other when the speaker changes. With Reduce
/// Motion the scene view draws the rest pose of each and only crossfades its lines.
enum SceneMotion {
    /// How much larger than the screen the background is drawn, so the pan and the shift never show its edge.
    static let backgroundScale: CGFloat = 1.12
    /// How far the background pans to either side, in points.
    static let panReach: CGFloat = 12
    /// One pan there and back, in seconds.
    static let panSeconds: Double = 26
    /// One breath in and out, in seconds.
    static let breathSeconds: Double = 4.2
    /// How much taller a villager is at the top of a breath.
    static let breathRise: CGFloat = 0.008
    /// The speaker's size against the others'.
    static let speakerScale: CGFloat = 1.05
    /// How dark the villager who listens gets, from 0 to 1.
    static let listenerDim: Double = 0.16
    /// How far the background moves away from the speaker's side, and the villagers toward it, in points.
    static let backgroundShift: CGFloat = 7
    static let figureShift: CGFloat = 5
    /// How long the lean, the dimming and the shift take when the speaker changes, in seconds.
    static let turnSeconds: Double = 0.45
    /// The crossfade of a line, in seconds.
    static let lineFadeSeconds: Double = 0.18

    /// How far the background has panned `seconds` after the scene began. It starts in the middle and is never farther than
    /// `panReach`.
    static func pan(at seconds: Double) -> CGFloat {
        panReach * CGFloat(sin(2 * .pi * seconds / panSeconds))
    }

    /// The height of villager number `index` on stage, against their height at rest. Each breathes a little out of step with
    /// the next one.
    static func breath(at seconds: Double, index: Int) -> CGFloat {
        1 + breathRise * CGFloat(sin(2 * .pi * (seconds / breathSeconds + Double(index) * 0.37)))
    }

    /// Where the speaker stands, from -1 (left) to 1 (right): 0 when one villager is on stage or nobody speaks.
    static func side(ofSpeaker index: Int?, of count: Int) -> CGFloat {
        guard let index, count > 1 else { return 0 }
        return CGFloat(index) / CGFloat(count - 1) * 2 - 1
    }
}
```

**Edit `App/Model/ScenePlay.swift`:**

```diff
--- a/App/Model/ScenePlay.swift
+++ b/App/Model/ScenePlay.swift
@@ -25,6 +25,28 @@ struct ScenePlay: Equatable, Identifiable {
     var beat: StoryText.Beat { beats[index] }
     var isAtLastBeat: Bool { index == beats.count - 1 }
 
+    /// Who is on stage at this line, at most two at a time (phase 5 spec section 5.2), in the order they stand. With a
+    /// bigger cast it is the last speaker and the one before, so the two who are talking face each other.
+    var onStage: [Villager] {
+        guard cast.count > 2 else { return cast }
+        var two: [Villager] = []
+        for beat in beats[...index].reversed() {
+            guard let who = beat.who, !two.contains(who) else { continue }
+            two.append(who)
+            if two.count == 2 { break }
+        }
+        // At the first line nobody spoke before: the next speaker already stands there.
+        for who in beats[index...].compactMap(\.who) + cast where two.count < 2 && !two.contains(who) {
+            two.append(who)
+        }
+        return cast.filter(two.contains)
+    }
+
+    /// What VoiceOver reads for this line: the speaker's name first, or the caption alone.
+    var spokenText: String {
+        beat.who.map { "\($0.name) says: \(beat.text)" } ?? beat.text
+    }
+
     /// Goes on to the next line. False at the last one, where the scene ends instead.
     mutating func advance() -> Bool {
         guard !isAtLastBeat else { return false }
```

**Edit `App/Views/RootView.swift`:**

```diff
--- a/App/Views/RootView.swift
+++ b/App/Views/RootView.swift
@@ -35,8 +35,9 @@ struct RootView: View {
                 model.townSeen()
             }
         }
-        // While the notes card asks or the level card shows, VoiceOver cannot reach the screens or the tab bar behind it.
-        .accessibilityHidden(model.isAskingAboutNotes || model.levelMoment != nil)
+        // While the notes card asks, the level card shows or a scene plays, VoiceOver cannot reach the screens or the tab bar
+        // behind it.
+        .accessibilityHidden(model.isAskingAboutNotes || model.levelMoment != nil || model.playingScene != nil)
         .tint(Palette.newGame)
         // The notes card covers both screens and the tab bar while it asks (phase 4 spec section 5.2).
         .overlay {
@@ -49,6 +50,8 @@ struct RootView: View {
         // The new town level card covers both screens and the tab bar until it is closed (phase 5 spec section 4.1). The
         // model never shows it and the notes card at the same time: each one counts as a cover for the other.
         .overlay { LevelMomentLayer(model: model) }
+        // A story scene covers both screens and the tab bar (phase 5 spec section 5.2). The model shows one cover at a time.
+        .overlay { SceneLayer(model: model, sounds: sounds) }
         // One announcement per notice, whichever screen is showing it. `initial` also reads out a banner set while the model
         // was made, before any view existed (builds that ended while the app was closed).
         .onChange(of: model.notice?.id, initial: true) {
@@ -102,6 +105,8 @@ struct RootView: View {
         .task {
             sounds.updateMusic(inFront: scenePhase != .background)
             model.appBecameActive()
+            // The screens are up, so the orders, the scenes and the tutorial may start (phase 5 spec section 5).
+            model.beginStory()
             await readWebTime()
         }
         // The next order slides in one second after a delivery; another delivery meanwhile starts the second again.
```

**Create `App/Views/SceneView.swift`:**

```swift
import MergevaleCore
import SwiftUI

/// One story scene (phase 5 spec section 5.2): the place, one or two villagers from the waist up, and the line box with the
/// speaker's head and name. A tap anywhere goes on; Skip ends the scene. The picture moves slightly: the background pans,
/// the villagers breathe, the speaker comes forward and the other dims. With Reduce Motion all of it holds still and the
/// lines crossfade. The same view carries on when the next scene follows at once, so the board never flashes between them.
struct SceneView: View {
    let play: ScenePlay
    /// The circled line of the second poster, shown on the prop.
    let secondPosterLine: String
    /// Called for a tap on the scene: the next line, or the end.
    let onAdvance: () -> Void
    let onSkip: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// When the scene came up, for the pan and the breathing.
    @State private var began = Date()
    /// False for a moment after each line appears, so a tap on its way to the board, or a quick second tap, does not skip
    /// a line unread.
    @State private var acceptsTaps = false
    @AccessibilityFocusState private var lineFocused: Bool

    static let skipLabel = "Skip"
    /// How long a new line ignores taps, in seconds.
    static let lineDelay: Double = 0.25
    /// How long the first line ignores them: the scene is still fading in.
    static let firstLineDelay: Double = 0.8
    /// How long the bell's caption ignores them, so its first ring is heard.
    static let bellDelay: Double = 1.5
    /// When VoiceOver moves to a new line. A move set at once is often lost.
    static let focusDelay: Double = 0.4

    /// How long taps wait at line `index`, which may be the bell's.
    static func tapDelay(index: Int, bell: Bool) -> Double {
        if bell { return bellDelay }
        return index == 0 ? firstLineDelay : lineDelay
    }

    /// The scene and its line, so every new line starts its waits again.
    private struct LineKey: Hashable {
        let scene: StoryScene
        let index: Int
    }

    private var lineKey: LineKey { LineKey(scene: play.scene, index: play.index) }

    var body: some View {
        ZStack {
            // The place fills the whole screen, under the status bar and the home indicator; the rest stays inside.
            GeometryReader { geo in
                moving { seconds in place(size: geo.size, seconds: seconds) }
            }
            .ignoresSafeArea()
            VStack(spacing: 0) {
                skipButton
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(.horizontal, 16)
                if play.beat.prop == .secondPoster {
                    secondPoster
                        .padding(.top, 20)
                        .transition(.opacity)
                }
                Spacer(minLength: 12)
                // The villagers stand on the line box, so a long line or large text never hides a face.
                moving { seconds in figures(seconds: seconds) }
                    .frame(minHeight: 90, maxHeight: 260)
                    .padding(.bottom, -figureOverlap)
                lineBox
                    .padding(.horizontal, 16)
            }
            .padding(.top, 8)
            .padding(.bottom, 20)
            .animation(.easeOut(duration: SceneMotion.lineFadeSeconds), value: play.beat.prop)
        }
        .background { Palette.paper.ignoresSafeArea() }
        .contentShape(Rectangle())
        .onTapGesture { advance() }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape) { onSkip() }
        .task(id: lineKey) {
            acceptsTaps = false
            try? await Task.sleep(for: .seconds(Self.tapDelay(index: play.index, bell: play.beat.bell == true)))
            guard !Task.isCancelled else { return }
            acceptsTaps = true
        }
        .task(id: lineKey) {
            lineFocused = false
            try? await Task.sleep(for: .seconds(Self.focusDelay))
            guard !Task.isCancelled else { return }
            lineFocused = true
        }
    }

    private func advance() {
        guard acceptsTaps else { return }
        onAdvance()
    }

    // MARK: The picture

    /// How far the line box reaches up over the villagers' cut edge, in points.
    private let figureOverlap: CGFloat = 30

    /// Which of the villagers on stage speaks, counted from the left, nil for a caption.
    private var speaker: Int? { play.beat.who.flatMap { play.onStage.firstIndex(of: $0) } }

    /// -1 while the villager on the left speaks, 1 for the right, 0 for one alone, a caption and Reduce Motion.
    private var side: CGFloat {
        reduceMotion ? 0 : SceneMotion.side(ofSpeaker: speaker, of: play.onStage.count)
    }

    /// Draws `content` again about 30 times a second with the seconds since the scene came up; once, at 0, with Reduce
    /// Motion.
    private func moving(@ViewBuilder _ content: @escaping (Double) -> some View) -> some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { context in
            content(reduceMotion ? 0 : context.date.timeIntervalSince(began))
        }
        .animation(
            .easeInOut(duration: reduceMotion ? SceneMotion.lineFadeSeconds : SceneMotion.turnSeconds), value: lineKey
        )
        .accessibilityHidden(true)
    }

    /// The place's picture, or the game's own meadow in a build without the story art. A little larger than the screen, it
    /// pans slowly and moves away from the speaker's side.
    private func place(size: CGSize, seconds: Double) -> some View {
        let name = ArtNames.storyPlace(play.place)
        return Image(decorative: StoryArt.has(name) ? name : ArtNames.scene(.meadow))
            .resizable()
            .scaledToFill()
            .frame(width: size.width, height: size.height)
            .scaleEffect(SceneMotion.backgroundScale)
            .offset(x: SceneMotion.pan(at: seconds) - side * SceneMotion.backgroundShift)
            .clipped()
    }

    /// The one or two villagers on stage.
    private func figures(seconds: Double) -> some View {
        HStack(alignment: .bottom, spacing: -14) {
            ForEach(Array(play.onStage.enumerated()), id: \.element) { index, villager in
                figure(villager, index: index, seconds: seconds)
                    .transition(.opacity)
            }
        }
        .offset(x: side * SceneMotion.figureShift)
        // Nobody speaks over the bell: the villagers step back for its caption.
        .opacity(play.beat.who == nil ? 0.35 : 1)
    }

    private func figure(_ villager: Villager, index: Int, seconds: Double) -> some View {
        let speaks = speaker == index
        let listens = speaker != nil && !speaks
        let size = speaks && !reduceMotion ? SceneMotion.speakerScale : 1
        return VillagerFigure(villager: villager)
            .brightness(listens ? -SceneMotion.listenerDim : 0)
            .scaleEffect(
                x: size,
                y: size * (reduceMotion ? 1 : SceneMotion.breath(at: seconds, index: index)),
                anchor: .bottom
            )
            .zIndex(speaks ? 1 : 0)
    }

    // MARK: The words

    /// The speaker's head and name with their line, or the caption alone. One VoiceOver element that goes on when activated.
    private var lineBox: some View {
        HStack(alignment: .top, spacing: 12) {
            if let who = play.beat.who {
                VillagerHead(villager: who, face: play.beat.face ?? .calm, side: 58)
            }
            VStack(alignment: play.beat.who == nil ? .center : .leading, spacing: 4) {
                if let who = play.beat.who {
                    Text(who.name)
                        .font(Typeface.scaled(Typeface.bold, size: 15, relativeTo: .subheadline))
                        .foregroundStyle(Palette.newGame)
                }
                Text(play.beat.text)
                    .font(Typeface.scaled(Typeface.text, size: 18, relativeTo: .body))
                    .foregroundStyle(Palette.ink)
                    .multilineTextAlignment(play.beat.who == nil ? .center : .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, minHeight: 58, alignment: play.beat.who == nil ? .center : .topLeading)
        }
        .id(lineKey)
        .transition(.opacity)
        .animation(.easeOut(duration: SceneMotion.lineFadeSeconds), value: lineKey)
        .padding(16)
        // Room for the arrow under the last line.
        .padding(.bottom, 16)
        .overlay(alignment: .bottomTrailing) {
            Image(systemName: "chevron.right.circle.fill")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(Palette.newGame.opacity(acceptsTaps ? 0.9 : 0.25))
                .padding(10)
                .accessibilityHidden(true)
        }
        .background { FrostedPanel(cornerRadius: 20) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(play.spokenText + (play.beat.prop == .secondPoster ? " The circled line reads: \(secondPosterLine)." : ""))
        .accessibilityHint(play.isAtLastBeat ? "Ends the scene" : "Next line")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { advance() }
        .accessibilityFocused($lineFocused)
    }

    private var skipButton: some View {
        Button(Self.skipLabel) { onSkip() }
            .font(Typeface.scaled(Typeface.bold, size: 16, relativeTo: .callout))
            .foregroundStyle(Palette.newGame)
            .padding(.horizontal, 16)
            .frame(minHeight: 44)
            .background { FrostedPanel(cornerRadius: 22, shadowRadius: 5, shadowY: 2) }
            .buttonStyle(PressFeel())
            .accessibilityHint("Ends the scene")
    }

    /// Tansy's other poster with one line in a pencil ring. Only that line shows: it is the hook for chapter 2. The words are
    /// live text over the paper. VoiceOver reads them with the spoken line.
    private var secondPoster: some View {
        let hasArt = StoryArt.has(ArtNames.foldedPoster)
        return Color.clear
            .aspectRatio(1432 / 869, contentMode: .fit)
            .overlay {
                if hasArt {
                    Image(decorative: ArtNames.foldedPoster)
                        .resizable()
                        .scaledToFit()
                } else {
                    RoundedRectangle(cornerRadius: 6).fill(Palette.topFillTop)
                    Ellipse().stroke(Palette.hint, lineWidth: 2).padding(.horizontal, 14).padding(.vertical, 66)
                }
            }
            .overlay {
                // The ring's middle is a touch below the paper's.
                Text(secondPosterLine)
                    .font(Typeface.scaled(Typeface.bold, size: 19, relativeTo: .body))
                    .foregroundStyle(Palette.ink)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 44)
                    .offset(y: 4)
            }
            .frame(maxWidth: 330)
            .shadow(color: .black.opacity(0.25), radius: 8, y: 5)
            .accessibilityHidden(true)
            .allowsHitTesting(false)
    }
}

/// Shows `GameModel.playingScene` over both screens and the tab bar, and rings the bell where the text says so. A view of its
/// own, like `LevelMomentLayer`, so its fade never animates the board. The first scene fades in a moment late, so the merge or
/// the finished building that brought it is seen first.
struct SceneLayer: View {
    let model: GameModel
    let sounds: ViewSounds

    var body: some View {
        ZStack {
            if let play = model.playingScene {
                SceneView(play: play, secondPosterLine: StoryText.chapter1.secondPosterLine) {
                    model.advanceScene()
                } onSkip: {
                    model.skipScene()
                    // One tap, one sound: a moment that waited behind the scene may have played its own.
                    if !model.closeWasLoud {
                        sounds.play(.button)
                    }
                }
                .transition(.asymmetric(
                    insertion: .opacity.animation(.easeOut(duration: 0.35).delay(0.45)),
                    removal: .opacity.animation(.easeOut(duration: 0.25))
                ))
            }
        }
        .animation(.easeOut(duration: 0.3), value: model.playingScene == nil)
        .onChange(of: model.playingScene) { _, play in
            if play?.beat.bell == true {
                sounds.play(.bell)
            }
        }
    }
}
```

- [ ] **Step 4: The same tests pass.** Run Step 2's commands again.

Expected tests in each class, 0 failures: ScenePlayTests 8.

- [ ] **Step 4b: See it once, in this task's own build.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && U=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED && B=com.dunewaterstudio.mergevale
xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination "platform=iOS Simulator,id=$U" -derivedDataPath build/dd-5b build 2>&1 | tail -2
xcrun simctl bootstatus $U -b > /dev/null; xcrun simctl uninstall $U $B
xcrun simctl install $U build/dd-5b/Build/Products/Debug-iphonesimulator/Mergevale.app && xcrun simctl launch $U $B
sleep 4; mkdir -p build/5b-shots && xcrun simctl io $U screenshot build/5b-shots/task-10.png
xcrun simctl terminate $U $B; xcrun simctl uninstall $U $B
```

Expected: `** BUILD SUCCEEDED **`, a process id, and a picture (look at it) of the arrival scene: Tansy and Mavis on the crossroads, "I printed the town. You build it." A fresh install always starts with it.

- [ ] **Step 5: Everything passes.** All core tests and all app tests (they can run at the same time).

Expected: core 328, app 521, 0 failures.

- [ ] **Step 6: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git status --short
git add App/Feel/SceneMotion.swift \
  App/Model/ScenePlay.swift \
  App/Views/RootView.swift \
  App/Views/SceneView.swift \
  AppTests/ScenePlayTests.swift
git commit -m "Story scenes on screen, and the story switched on"
git status --short
```

Expected: only the files of this task, then nothing. Add your harness's attribution lines to the commit.

