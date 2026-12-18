### Task 13: Level card

The full screen "Town level N" moment (spec 4.1, plan D4). Task 4 stores the moment in `model.levelMoment` and closes it with `model.closeLevelMoment()`. Task 9 plays the jingle and the success haptic from RootView. This task adds only the card, the confetti and the RootView overlay: no sound, no haptic and no model change.

**Files:**
- Create: `App/Views/Confetti.swift`
- Create: `App/Views/LevelUpCard.swift` (holds `LevelUpCard` and `LevelMomentLayer`)
- Modify: `App/Views/RootView.swift` (lines 17 to 18, the `accessibilityHidden` line; insert after line 27, the notes card's `.animation` line)
- Test: `AppTests/ViewTextTests.swift` (insert after line 182, the end of `testTheRoadButtonReadsWhatItBuysAndForHowMuch`)
- Test: `AppTests/ConfettiBurstTests.swift` (new)

- [ ] **Step 1: Write the failing tests**

In `AppTests/ViewTextTests.swift`, find:

```swift
    func testTheRoadButtonReadsWhatItBuysAndForHowMuch() {
        XCTAssertEqual(ShopSheet.roadBuyLabel, "Buy road tile, 5 coins")
    }
```

and replace it with:

```swift
    func testTheRoadButtonReadsWhatItBuysAndForHowMuch() {
        XCTAssertEqual(ShopSheet.roadBuyLabel, "Buy road tile, 5 coins")
    }

    // MARK: Level card

    func testTheLevelCardTitleNamesTheLevel() {
        XCTAssertEqual(LevelUpCard.title(level: 2), "Town level 2")
        XCTAssertEqual(LevelUpCard.title(level: 3), "Town level 3")
    }

    func testTheLevelCardClosesWithAContinueButton() {
        XCTAssertEqual(LevelUpCard.continueLabel, "Continue")
    }
```

Create `AppTests/ConfettiBurstTests.swift`:

```swift
import XCTest
@testable import Mergevale

/// The level card's confetti burst (phase 5 spec section 4.1): how long it lasts, how it fades and which way it flies.
@MainActor
final class ConfettiBurstTests: XCTestCase {
    func testTheBurstLastsOneAndAHalfSeconds() {
        XCTAssertEqual(ConfettiBurst.duration, 1.5)
        XCTAssertEqual(ConfettiBurst.pieces.count, ConfettiBurst.count)
    }

    func testThePiecesShowFullyThenFadeOverTheLastPartOfTheBurst() {
        XCTAssertEqual(ConfettiBurst.opacity(at: 0), 1)
        XCTAssertEqual(ConfettiBurst.opacity(at: 1.1), 1, accuracy: 0.0001)
        XCTAssertEqual(ConfettiBurst.opacity(at: 1.3), 0.5, accuracy: 0.0001)
        XCTAssertEqual(ConfettiBurst.opacity(at: 1.5), 0)
        XCTAssertEqual(ConfettiBurst.opacity(at: 3), 0)
    }

    func testEveryPieceIsThrownUpward() {
        for piece in ConfettiBurst.pieces {
            XCTAssertLessThan(piece.velocity.dy, 0)
        }
    }

    func testAPieceRisesThenFallsBack() {
        let piece = ConfettiBurst.pieces[0]
        let origin = CGPoint(x: 100, y: 300)
        XCTAssertEqual(piece.position(at: 0, from: origin), origin)
        XCTAssertLessThan(piece.position(at: 0.1, from: origin).y, origin.y)
        XCTAssertGreaterThan(
            piece.position(at: ConfettiBurst.duration, from: origin).y,
            piece.position(at: 0.3, from: origin).y
        )
    }
}
```

- [ ] **Step 2: Run the tests and see them fail**

Run:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/ViewTextTests -only-testing:MergevaleTests/ConfettiBurstTests 2>&1 | tail -30
```
Expected: the test build fails. The `Testing failed:` list shows `Cannot find 'LevelUpCard' in scope` and `Cannot find 'ConfettiBurst' in scope`, and the last line is `** TEST FAILED **`.

- [ ] **Step 3: Write the confetti**

Create `App/Views/Confetti.swift`:

```swift
import SwiftUI

/// The numbers behind the level card's confetti (phase 5 spec section 4.1): a burst of 1.5 seconds, thrown up from the
/// middle of the screen, falling back and fading out over its last 0.4 seconds. Each piece is worked out from its index
/// instead of at random, so the view can be rebuilt at any moment without the pieces jumping.
enum ConfettiBurst {
    /// How long one burst lasts, in seconds.
    static let duration: TimeInterval = 1.5
    /// The last part of the burst, in seconds, over which the pieces fade out.
    static let fadeTime: TimeInterval = 0.4
    /// How fast the pieces fall back, in points per second per second.
    static let gravity: Double = 900
    /// Pieces in one burst.
    static let count = 40
    /// The colors of the pieces, all from the palette.
    static let colors: [Color] = [
        Palette.bannerTop, Palette.bannerBottom, Palette.selection, Palette.topBorder, Palette.newGame, Palette.topFillTop,
    ]
    /// Every piece of the burst.
    static let pieces: [Piece] = (0..<count).map(Piece.init(index:))

    /// How strongly the pieces are drawn `t` seconds into the burst: fully, then fading over the last `fadeTime` seconds,
    /// and not at all from `duration` on.
    static func opacity(at t: TimeInterval) -> Double {
        min(1, max(0, (duration - t) / fadeTime))
    }

    /// One piece of paper: which way and how fast it is thrown, how fast it spins, its size and its color.
    struct Piece: Sendable {
        let velocity: CGVector
        let spin: Double
        let size: CGSize
        let color: Color

        /// Piece `index` of the burst. The directions fan out upward, about 70 degrees either side of straight up, in an
        /// order that mixes left and right; the speeds, spins, sizes and colors vary with the index.
        init(index: Int) {
            let spread = Double((index * 7) % ConfettiBurst.count) / Double(ConfettiBurst.count - 1) - 0.5
            let angle = -Double.pi / 2 + spread * 2.4
            let speed = 320 + Double((index * 37) % 200)
            velocity = CGVector(dx: cos(angle) * speed, dy: sin(angle) * speed)
            spin = (index.isMultiple(of: 2) ? 1 : -1) * (4 + Double(index % 5))
            size = CGSize(width: 7 + 2 * Double(index % 3), height: 4 + 2 * Double(index % 2))
            color = ConfettiBurst.colors[index % ConfettiBurst.colors.count]
        }

        /// Where the piece is `t` seconds after it left `origin`.
        func position(at t: TimeInterval, from origin: CGPoint) -> CGPoint {
            CGPoint(
                x: origin.x + velocity.dx * t,
                y: origin.y + velocity.dy * t + 0.5 * ConfettiBurst.gravity * t * t
            )
        }
    }
}

/// A short burst of confetti over the level card (phase 5 spec section 4.1). Decoration only: VoiceOver skips it, it
/// never takes a tap, and the card leaves it out with Reduce Motion. The timeline stops once the burst is over, so it
/// does not redraw every frame while the card stays open.
struct Confetti: View {
    /// When the burst started: when this view first appeared.
    @State private var start = Date()
    /// True once the burst is over and nothing is drawn any more.
    @State private var finished = false

    var body: some View {
        ZStack {
            if !finished {
                TimelineView(.animation) { timeline in
                    let t = timeline.date.timeIntervalSince(start)
                    Canvas { context, size in
                        draw(in: &context, size: size, at: t)
                    }
                }
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
        .task {
            try? await Task.sleep(for: .seconds(ConfettiBurst.duration))
            guard !Task.isCancelled else { return }
            finished = true
        }
    }

    /// Draws every piece `t` seconds into the burst, thrown from a point in the middle of the screen, a little above the
    /// center.
    private func draw(in context: inout GraphicsContext, size: CGSize, at t: TimeInterval) {
        let alpha = ConfettiBurst.opacity(at: t)
        guard alpha > 0 else { return }
        context.opacity = alpha
        let origin = CGPoint(x: size.width / 2, y: size.height * 0.4)
        for piece in ConfettiBurst.pieces {
            let point = piece.position(at: t, from: origin)
            var paper = context
            paper.translateBy(x: point.x, y: point.y)
            paper.rotate(by: .radians(piece.spin * t))
            let rect = CGRect(
                x: -piece.size.width / 2,
                y: -piece.size.height / 2,
                width: piece.size.width,
                height: piece.size.height
            )
            paper.fill(Path(rect), with: .color(piece.color))
        }
    }
}
```

- [ ] **Step 4: Write the level card**

Create `App/Views/LevelUpCard.swift`:

```swift
import SwiftUI

/// The new town level card (phase 5 spec section 4.1, phase 5A plan D4): the level number, what the level brought, and a
/// short burst of confetti. With Reduce Motion it is the same card with no confetti and no grow. It covers both screens
/// and the tab bar like the notes card, and the model counts it as a cover, so the "Town level N!" banner waits until it
/// closes. Continue, a tap anywhere once it has been up for half a second, or the VoiceOver escape gesture closes it. The
/// level jingle and the success haptic play from `RootView`, not here. The text grows with the reader's text size; when
/// the card is taller than the screen it scrolls.
struct LevelUpCard: View {
    let moment: LevelMoment
    /// Closes the card: `LevelMomentLayer` passes `GameModel.closeLevelMoment()`.
    let onClose: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AccessibilityFocusState private var titleFocused: Bool
    /// False for the first half second, so a tap that was already on its way to the board does not close the card unseen.
    @State private var acceptsTaps = false
    /// True once the card has asked to close, so a second tap while it fades out does not ask again.
    @State private var closing = false
    /// False until the card is on screen. With full motion the panel grows from 85 percent as it turns true.
    @State private var shown = false

    /// The title: "Town level 2".
    static func title(level: Int) -> String {
        "Town level \(level)"
    }

    /// The button that closes the card.
    static let continueLabel = "Continue"
    /// How long the card ignores taps after it appears.
    static let tapDelay: Duration = .milliseconds(500)
    /// When VoiceOver moves to the title: once the card has faded in, since a move set at once is often lost.
    static let focusDelay: Duration = .milliseconds(400)

    var body: some View {
        ZStack {
            // Dims the game and takes the taps meant for it. Once taps are taken, a tap here closes the card.
            Color.black.opacity(0.35)
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture { closeIfReady() }
                .accessibilityHidden(true)
            ViewThatFits(in: .vertical) {
                card
                ScrollView { card }
            }
            .frame(maxWidth: 420)
            .padding(24)
            .scaleEffect(shown || reduceMotion ? 1 : 0.85)
            // Drawn over the card, but it takes no taps, so Continue and the card still work under it.
            if FeelMotion.motion(for: .newLevel, reduceMotion: reduceMotion) == .cardWithConfetti {
                Confetti()
                    .ignoresSafeArea()
            }
        }
        .onAppear {
            withAnimation(.spring(duration: 0.35, bounce: 0.3)) { shown = true }
        }
        .task {
            try? await Task.sleep(for: Self.focusDelay)
            guard !Task.isCancelled else { return }
            titleFocused = true
        }
        .task {
            try? await Task.sleep(for: Self.tapDelay)
            guard !Task.isCancelled else { return }
            acceptsTaps = true
        }
    }

    private var card: some View {
        VStack(spacing: 14) {
            Image(systemName: "house.fill")
                .font(.system(size: 30, weight: .bold))
                .foregroundStyle(Palette.newGame)
                .accessibilityHidden(true)
            Text(Self.title(level: moment.level))
                .font(Typeface.scaled(Typeface.extraBold, size: 34, relativeTo: .largeTitle))
                .foregroundStyle(Palette.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused($titleFocused)
            ForEach(Array(moment.lines.enumerated()), id: \.offset) { _, line in
                Text(line)
                    .font(Typeface.scaled(Typeface.text, size: 17, relativeTo: .body))
                    .foregroundStyle(Palette.ink)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Button {
                closeIfReady()
            } label: {
                Text(Self.continueLabel)
                    .font(Typeface.scaled(Typeface.bold, size: 17, relativeTo: .headline))
                    .foregroundStyle(Palette.ink)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(LinearGradient(colors: [Palette.bannerTop, Palette.bannerBottom], startPoint: .top, endPoint: .bottom))
                            .shadow(color: .black.opacity(0.2), radius: 4, y: 3)
                    )
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
        }
        .padding(20)
        .background { FrostedPanel(cornerRadius: 20) }
        // A tap on the card itself closes it too; the Continue button keeps its own tap.
        .contentShape(Rectangle())
        .onTapGesture { closeIfReady() }
        // The text stops growing two sizes into the accessibility sizes, so the title still fits a phone's width in a
        // line or two. The card scrolls past that.
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        // VoiceOver stays inside the card until it is closed; the escape gesture (a two finger scrub) closes it.
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape) { closeIfReady() }
    }

    /// Closes the card once it has been up for half a second. An earlier tap does nothing, and so does a second one.
    private func closeIfReady() {
        guard acceptsTaps, !closing else { return }
        closing = true
        onClose()
    }
}

/// Shows `GameModel.levelMoment` as the level card over both screens and the tab bar (phase 5 spec section 4.1). It is a
/// view of its own so the fade belongs to the card alone and never animates the board or town change that reached the
/// level in the same update. A new moment (a level held under a cover, shown once the cover closes) gets a fresh card, so
/// its half second wait, VoiceOver focus and confetti start again.
struct LevelMomentLayer: View {
    let model: GameModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if let moment = model.levelMoment {
                LevelUpCard(moment: moment) { model.closeLevelMoment() }
                    .id(moment.id)
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: reduceMotion ? 0.15 : 0.2), value: model.levelMoment?.id)
    }
}
```

- [ ] **Step 5: Run the tests and see them pass**

Run:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/ViewTextTests -only-testing:MergevaleTests/ConfettiBurstTests 2>&1 | tail -30
```
Expected: `** TEST SUCCEEDED **`, with `Executed 4 tests, with 0 failures` for ConfettiBurstTests and 0 failures for ViewTextTests.

- [ ] **Step 6: Put the card over both tabs in RootView**

In `App/Views/RootView.swift`, find:

```swift
        // While the notes card asks, VoiceOver cannot reach the screens or the tab bar behind it.
        .accessibilityHidden(model.isAskingAboutNotes)
```

and replace it with:

```swift
        // While the notes card asks or the level card shows, VoiceOver cannot reach the screens or the tab bar behind it.
        .accessibilityHidden(model.isAskingAboutNotes || model.levelMoment != nil)
```

Then find:

```swift
        .animation(.easeOut(duration: 0.2), value: model.isAskingAboutNotes)
```

and replace it with:

```swift
        .animation(.easeOut(duration: 0.2), value: model.isAskingAboutNotes)
        // The new town level card covers both screens and the tab bar until it is closed (phase 5 spec section 4.1). The
        // model never shows it and the notes card at the same time: each one counts as a cover for the other.
        .overlay { LevelMomentLayer(model: model) }
```

The overlay goes after `.accessibilityHidden`, so VoiceOver can still reach the card itself, as it can the notes card.

- [ ] **Step 7: Run the whole app suite**

Run:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test 2>&1 | tail -30
```
Expected: `** TEST SUCCEEDED **` and 0 failures. Write down the executed test count for the Task 17 report.

- [ ] **Step 8: Manual check on the spare simulator**

Spare iPhone 17e only (E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED). Never 60D753E3.

First make a throwaway seed (never committed). It is a level 1 save with one finished cottage and a Park bed in storage, written to the app's own save file on the spare simulator. Placing the Park bed then reaches level 2 at once: 2 residents plus 5 Charm is 7 points, and level 2 starts at 6. Create `AppTests/ZZLevelSeedTemp.swift`:

```swift
import MergevaleCore
import XCTest
@testable import Mergevale

/// Throwaway, never committed: writes a level 1 save with one finished cottage and a Park bed in storage to the app's own
/// save file on the spare simulator, so placing the Park bed reaches town level 2 at once.
@MainActor
final class ZZLevelSeedTemp: XCTestCase {
    func testWriteTheLevelSeed() throws {
        var g = GameState.newGame()
        var cottage = Building(id: 1, kind: .cottage, origin: Coord(0, 0))
        cottage.parts = Catalog.building(.cottage).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
        cottage.isFinished = true
        g.town.buildings.append(cottage)
        g.town.nextBuildingID = 2
        g.catchUp(now: Date())
        g.storage = [Item(chain: .garden, tier: 6)]
        let url = GameModel.defaultSaveURL()
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(g).write(to: url, options: .atomic)
        XCTAssertEqual(g.townLevel.level, 1)
        XCTAssertEqual(g.townLevel.points, 2)
    }
}
```

Seed and open the app (this also installs the current build on the spare simulator):
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/ZZLevelSeedTemp 2>&1 | tail -5 && open -a Simulator && xcrun simctl terminate E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale; xcrun simctl launch E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale
```
Expected: `** TEST SUCCEEDED **`, then `com.dunewaterstudio.mergevale:` and a process number, and Mergevale open on the spare simulator.

Pass 1, full motion, default text size. Look at:
1. Town tab: one cottage, a Park bed in storage, "Level 1 · 2 of 6".
2. Tap the Park bed in storage, then an empty grass tile away from the cottage (the bottom right corner works). The card fades in over both tabs and the tab bar, and the panel grows from slightly smaller with a small spring. Confetti bursts up from the middle, falls and fades within about 1.5 seconds. Nothing keeps moving after that.
3. The card reads "Town level 2" in large extra bold type, then the lines from Task 4 ("Energy refilled.", "The Warehouse blueprint is free to build.", "The Flower basket has arrived."), then a gold Continue button.
4. The level jingle plays once (Task 9; Mac sound on). The simulator gives no haptic.
5. A tap within the first half second does nothing. After that, a tap on the dimmed area closes the card. Re-run the seed command, place the Park bed again and close with Continue. Do it once more and close with a tap on the card's text.
6. After the card closes, the "Town level 2! Energy refilled. ..." banner shows on the Town tab (held by Task 4) and the level line reads "Level 2 · 7 of 16". The energy pulse (Task 12) plays in the Board header, which is not on screen here, so it belongs to the Task 12 and Task 17 checks.
7. While the card shows, taps on storage, the tab bar or the board behind it do nothing.

Pass 2, Reduce Motion: on the spare simulator open the Settings app > Accessibility > Motion and turn Reduce Motion on. Re-run the seed command and place the Park bed. The same card fades in with no grow and no confetti, and the jingle still plays. Turn Reduce Motion off again.

Pass 3, largest text: run `xcrun simctl ui E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED content_size accessibility-extra-extra-extra-large`, re-run the seed command and place the Park bed. The text stops growing at the second accessibility size and lines wrap without cutting off. The card scrolls when it is taller than the screen, and Continue can be reached by scrolling. Put the size back with `xcrun simctl ui E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED content_size large`.

Accessibility Inspector (Xcode > Open Developer Tool > Accessibility Inspector, target the spare simulator) with the card up: the title has the Header trait, Continue is a Button, the confetti and the house icon are not listed, and nothing behind the card is listed.

Not checkable here: VoiceOver moving to the title after 400 ms and the two finger scrub closing the card (the simulator has no VoiceOver). List both as not verified in the Task 17 report unless they are checked on a device.

Remove the seed before committing:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && rm AppTests/ZZLevelSeedTemp.swift && xcodegen generate && git status --short
```
Expected: `ZZLevelSeedTemp.swift` is not listed. The list shows only `App/Views/RootView.swift`, `AppTests/ViewTextTests.swift`, `App/Views/Confetti.swift`, `App/Views/LevelUpCard.swift` and `AppTests/ConfettiBurstTests.swift`.

- [ ] **Step 9: Commit**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Views/Confetti.swift App/Views/LevelUpCard.swift App/Views/RootView.swift AppTests/ViewTextTests.swift AppTests/ConfettiBurstTests.swift && git commit -m "Level card: full screen new town level moment with confetti" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```

