### Task 11: The whole poster as a sheet

**Files:**
- Create: `App/Model/TownName.swift`, `App/Views/PosterSheet.swift`
- Create (tests): `AppTests/PosterSheetTests.swift`
- Modify: `App/Views/ContentView.swift`, `App/Views/Palette.swift`
- Modify (tests): `AppTests/PaletteTests.swift`

The poster's eight lines with a tick for each true one, and the portraits of the villagers in town, ticked once their story order is delivered (spec 5.1). The words are live text over the paper picture. The town's name now comes from `TownName.current` (D17). The Goal card opens this sheet from Task 12 on.

- [ ] **Step 1: The tests first.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-11-the-whole-poster-as-a-sheet.md --tests`

**Edit `AppTests/PaletteTests.swift`:**

```diff
--- a/AppTests/PaletteTests.swift
+++ b/AppTests/PaletteTests.swift
@@ -1,3 +1,4 @@
+import MergevaleCore
 import SwiftUI
 import UIKit
 import XCTest
@@ -48,6 +49,19 @@ final class PaletteTests: XCTestCase {
         XCTAssertGreaterThanOrEqual(contrast(Palette.ink, skyCream), 4.5)
     }
 
+    /// The letter that stands in for a villager's missing picture, on their tint (phase 5 spec section 9.2).
+    func testInkIsReadableOnEveryVillagersTint() {
+        for villager in Villager.allCases {
+            XCTAssertGreaterThanOrEqual(contrast(Palette.ink, Palette.villagerTint(villager)), 4.5, "\(villager)")
+        }
+    }
+
+    /// The tick is a picture, not text, so it needs 3 to 1 against the paper and the panels.
+    func testTheTrueTickStandsOutOnThePaper() {
+        XCTAssertGreaterThanOrEqual(contrast(Palette.trueTick, Palette.paper), 3)
+        XCTAssertGreaterThanOrEqual(contrast(Palette.trueTick, Palette.topFillTop), 3)
+    }
+
     func testHintIsReadableOnTheSky() {
         XCTAssertGreaterThanOrEqual(contrast(Palette.hint, skyBlue), 4.5)
         XCTAssertGreaterThanOrEqual(contrast(Palette.hint, skyCream), 4.5)
```

**Create `AppTests/PosterSheetTests.swift`:**

```swift
import MergevaleCore
import XCTest
@testable import Mergevale

/// The words of the whole poster (phase 5 spec section 5.1).
@MainActor
final class PosterSheetTests: XCTestCase {
    func testEachLineIsReadWithTrueOrNotYet() {
        XCTAssertEqual(PosterSheet.spoken(.bakersCottage, isTrue: true), "A cottage for the baker, true")
        XCTAssertEqual(PosterSheet.spoken(.bell, isTrue: false), "A bell you can hear from either road, not yet")
    }

    func testEachCopySaysWhetherTheOrderWasHandedOver() {
        XCTAssertEqual(PosterSheet.spoken(.mavis, ticked: true), "Mavis Trot, order handed over")
        XCTAssertEqual(PosterSheet.spoken(.tansy, ticked: false), "Tansy Platen, order not handed over yet")
    }

    func testOnlyVillagersInTownHaveACopy() {
        var g = GameState.newGame()
        XCTAssertEqual(PosterSheet.copies(in: g), [.mavis, .tansy])
        g.discovered.insert(Item(chain: .stone, tier: 6))
        XCTAssertEqual(PosterSheet.copies(in: g), [.mavis, .tansy, .otto])
    }

    func testThePostersHeadlineIsTheTownsNameAndNoLineRepeatsIt() {
        XCTAssertFalse(TownName.current.isEmpty)
        for line in PosterLine.allCases {
            XCTAssertFalse(line.text.localizedCaseInsensitiveContains(TownName.current))
        }
    }
}
```

- [ ] **Step 2: See them fail.** `xcodegen generate -q`, then app tests `PaletteTests`, `PosterSheetTests`.

Expected: the build fails; one of the errors is `cannot find 'PosterSheet' in scope`.

- [ ] **Step 3: The code.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-11-the-whole-poster-as-a-sheet.md --code`

**Create `App/Model/TownName.swift`:**

```swift
/// The town's name, in one place (phase 5 spec section 2.2, item 9): the game's title over the board and the poster's
/// headline. The rename to the picked name changes this one string. No story line contains it.
enum TownName {
    static let current = "Mergevale"
}
```

**Edit `App/Views/ContentView.swift`:**

```diff
--- a/App/Views/ContentView.swift
+++ b/App/Views/ContentView.swift
@@ -16,7 +16,7 @@ struct ContentView: View {
             // and the title shrinks to half size when the row is tight. The gear took New game's 44 point slot, so the
             // row is as wide as before (contract D7); Start over is in the Settings sheet now.
             HStack(spacing: 8) {
-                Text("Mergevale")
+                Text(TownName.current)
                     .font(Typeface.scaled(Typeface.extraBold, size: 31, relativeTo: .title))
                     .foregroundStyle(Palette.ink)
                     .lineLimit(1)
```

**Edit `App/Views/Palette.swift`:**

```diff
--- a/App/Views/Palette.swift
+++ b/App/Views/Palette.swift
@@ -13,6 +13,9 @@ enum Palette {
     /// The Settings gear, the text buttons (Shop, Close, the Settings rows) and the tab bar's tint.
     static let newGame = Color(hex: 0x7A3D1C)
 
+    /// The tick on a true poster line and on a piece an order can have, on paper and on the panels.
+    static let trueTick = Color(hex: 0x3F7D3A)
+
     // MARK: Scene and tray
 
     /// Shows under the scene picture, and as the whole background if the picture is missing.
```

**Create `App/Views/PosterSheet.swift`:**

```swift
import MergevaleCore
import SwiftUI

/// Tansy's whole poster (phase 5 spec section 5.1), opened from the Goal card: the town's name, the eight lines with the true
/// ones ticked, and below them the villagers in town, each ticked once their own order was handed over (their copy of the
/// poster). The words are live text over a paper picture, so they follow the reader's text size, and VoiceOver reads each
/// line with "true" or "not yet".
struct PosterSheet: View {
    let state: GameState
    @Environment(\.dismiss) private var dismiss

    static let close = "Close"
    static let copiesTitle = "Who has a copy"

    /// What VoiceOver reads for `line`: "A cottage for the baker, true".
    static func spoken(_ line: PosterLine, isTrue: Bool) -> String {
        "\(line.text), \(isTrue ? "true" : "not yet")"
    }

    /// What VoiceOver reads for a villager's copy.
    static func spoken(_ villager: Villager, ticked: Bool) -> String {
        ticked ? "\(villager.name), order handed over" : "\(villager.name), order not handed over yet"
    }

    /// The villagers below the lines: everyone in town, in the order they came.
    static func copies(in state: GameState) -> [Villager] {
        Villager.allCases.filter(state.isInTown)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                poster
                copies
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        // Stays put while the poster scrolls.
        .safeAreaInset(edge: .top, spacing: 0) {
            HStack {
                Spacer()
                Button(Self.close) { dismiss() }
                    .font(Typeface.scaled(Typeface.bold, size: 16, relativeTo: .callout))
                    .foregroundStyle(Palette.newGame)
                    .frame(minWidth: 44, minHeight: 44)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .background(Palette.paper)
        }
        .background(Palette.paper)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    private var poster: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(TownName.current)
                .font(Typeface.scaled(Typeface.extraBold, size: 34, relativeTo: .largeTitle))
                .foregroundStyle(Palette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .frame(maxWidth: .infinity)
                .accessibilityAddTraits(.isHeader)
            ForEach(PosterLine.allCases, id: \.self) { line in
                row(line)
            }
        }
        // Inside the printed border of the paper picture.
        .padding(.horizontal, 36)
        .padding(.top, 48)
        .padding(.bottom, 44)
        .frame(maxWidth: .infinity)
        .background { paper }
    }

    /// The paper stretches to the words, so larger text gets a longer poster.
    @ViewBuilder private var paper: some View {
        if StoryArt.has(ArtNames.posterPaper) {
            Image(decorative: ArtNames.posterPaper)
                .resizable()
                .shadow(color: .black.opacity(0.18), radius: 6, y: 4)
        } else {
            RoundedRectangle(cornerRadius: 6)
                .fill(Palette.topFillTop)
                .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(Palette.newGame.opacity(0.4), lineWidth: 2).padding(12))
                .shadow(color: .black.opacity(0.18), radius: 6, y: 4)
        }
    }

    private func row(_ line: PosterLine) -> some View {
        let isTrue = state.isTrue(line)
        return HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: isTrue ? "checkmark.circle.fill" : "circle")
                .font(Typeface.scaled(Typeface.bold, size: 17, relativeTo: .body))
                .foregroundStyle(isTrue ? Palette.trueTick : Palette.hint.opacity(0.5))
            Text(line.text)
                .font(Typeface.scaled(Typeface.text, size: 17, relativeTo: .body))
                .foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Self.spoken(line, isTrue: isTrue))
    }

    private var copies: some View {
        VStack(spacing: 10) {
            Text(Self.copiesTitle)
                .font(Typeface.scaled(Typeface.bold, size: 17, relativeTo: .headline))
                .foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 88), spacing: 12)], spacing: 14) {
                ForEach(Self.copies(in: state), id: \.self) { villager in
                    copy(of: villager)
                }
            }
        }
    }

    private func copy(of villager: Villager) -> some View {
        let ticked = state.orders.delivered.contains(villager)
        return VStack(spacing: 4) {
            VillagerHead(villager: villager, face: ticked ? .happy : .calm, side: 64)
                .overlay(alignment: .bottomTrailing) {
                    if ticked {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(.white, Palette.trueTick)
                    }
                }
            Text(villager.firstName)
                .font(Typeface.scaled(Typeface.text, size: 15, relativeTo: .subheadline))
                .foregroundStyle(Palette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Self.spoken(villager, ticked: ticked))
    }
}
```

- [ ] **Step 4: The same tests pass.** Run Step 2's commands again.

Expected tests in each class, 0 failures: PaletteTests 11, PosterSheetTests 4.

- [ ] **Step 5: Everything passes.** All core tests and all app tests (they can run at the same time).

Expected: core 328, app 527, 0 failures.

- [ ] **Step 6: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git status --short
git add App/Model/TownName.swift \
  App/Views/ContentView.swift \
  App/Views/Palette.swift \
  App/Views/PosterSheet.swift \
  AppTests/PaletteTests.swift \
  AppTests/PosterSheetTests.swift
git commit -m "The poster sheet, and one place for the town's name"
git status --short
```

Expected: only the files of this task, then nothing. Add your harness's attribution lines to the commit.

