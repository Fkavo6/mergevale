### Task 9: Draft art in the build, portraits, and Len in the Shop

**Files:**
- Create: `App/Views/VillagerPortrait.swift`, `tools/art/draft_catalog.py`
- Create (tests): `AppTests/StoryArtTests.swift`
- Modify: `App/Model/ArtNames.swift`, `App/Model/GameModel.swift`, `App/Views/NoticeBanner.swift`, `App/Views/Palette.swift`, `App/Views/ShopSheet.swift`, `project.yml`

`tools/art/draft_catalog.py` collects the drafts of ART-01 to ART-01c into `build/art/DraftArt.xcassets`, and `project.yml` lists that folder as an optional source, so a Mac with the drafts shows them and a clone builds without (D13). `VillagerHead` and `VillagerFigure` draw a villager, with a stand-in when the picture is missing. The banner shows the speaker's head, a villager's line stays 2 seconds longer, and Len's head stands beside the Shop's title once he is in town.

- [ ] **Step 1: The tests first.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-09-draft-art-in-the-build-portraits.md --tests`

**Create `AppTests/StoryArtTests.swift`:**

```swift
import MergevaleCore
import SwiftUI
import UIKit
import XCTest
@testable import Mergevale

/// The story pictures, their names, and what shows without them (phase 5 spec section 9.2).
@MainActor
final class StoryArtTests: XCTestCase {
    func testEveryStoryPictureHasItsOwnName() {
        XCTAssertEqual(ArtNames.portrait(.mavis), "villager-mavis")
        XCTAssertEqual(ArtNames.head(.bryn, .worried), "villager-bryn-worried")
        XCTAssertEqual(ArtNames.storyPlace(.meadow), "scene-crossroads")
        XCTAssertEqual(ArtNames.storyPlace(.townHall), "scene-townhall-steps")
        XCTAssertEqual(ArtNames.story.count, 28, "six villagers with a figure and three faces, two places and two papers")
        XCTAssertEqual(Set(ArtNames.story).count, 28)
        XCTAssertTrue(Set(ArtNames.story).isDisjoint(with: SceneKind.allCases.map(ArtNames.scene)))
    }

    /// The drafts are in the build only on a Mac that has them, so without any this is skipped, not failed. With some, all
    /// must be there: a missing one would show a letter beside finished pictures.
    func testAllOrNoneOfTheStoryPicturesAreBundled() throws {
        let missing = ArtNames.story.filter { UIImage(named: $0) == nil }
        try XCTSkipIf(missing.count == ArtNames.story.count, "This build has no story art (tools/art/draft_catalog.py)")
        XCTAssertEqual(missing, [])
    }

    func testEachVillagerHasTheirOwnTint() {
        let tints = Villager.allCases.map { UIColor(Palette.villagerTint($0)) }
        XCTAssertEqual(Set(tints).count, Villager.allCases.count)
    }

    func testAVillagersLineStaysLongerThanANoticeOfTheSameLength() {
        let text = "One Plank, please. The innkeeper's reply shelf has given way again."
        let line = Notice(id: 1, kind: .villager(.mavis), text: text)
        let news = Notice(id: 2, kind: .townNews, text: text)
        XCTAssertEqual(GameModel.noticeSeconds(for: news), GameModel.noticeSeconds(for: text))
        XCTAssertEqual(GameModel.noticeSeconds(for: line), GameModel.noticeSeconds(for: text) + 2)
    }

    func testLenKeepsTheShopFromTheSecondCottageOn() {
        var g = GameState.newGame()
        XCTAssertNil(ShopSheet.keeper(in: g))
        let now = Date(timeIntervalSince1970: 3_000_000)
        for (n, x) in [1, 4].enumerated() {
            g.storage = Catalog.building(.cottage).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
            _ = g.placeBlueprint(.cottage, at: Coord(x, 6))
            for _ in 0..<4 { _ = g.addPart(fromStorage: 0, now: now) }
            if n == 0 { XCTAssertNil(ShopSheet.keeper(in: g)) }
        }
        XCTAssertNil(ShopSheet.keeper(in: g), "the second cottage is still being built")
        g.catchUp(now: now.addingTimeInterval(901))
        XCTAssertEqual(ShopSheet.keeper(in: g), .len)
    }
}
```

- [ ] **Step 2: See them fail.** `xcodegen generate -q`, then app tests `StoryArtTests`.

Expected: the build fails; one of the errors is `cannot find 'StoryArt' in scope`.

- [ ] **Step 3: The code.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-09-draft-art-in-the-build-portraits.md --code`

**Edit `App/Model/ArtNames.swift`:**

```diff
--- a/App/Model/ArtNames.swift
+++ b/App/Model/ArtNames.swift
@@ -4,7 +4,7 @@ import MergevaleCore
 /// The names of the pictures in the asset catalog (`App/Resources/Assets.xcassets/Art`).
 /// A piece is `piece-<chain>-<tier>`, a generator is `generator-<chain>`, a building is `building-<kind>`, there is one
 /// `coin`, one `energy` bolt and one bread basket, and the board and the town share one scene, the lumberyard, the
-/// quarry or the meadow.
+/// quarry or the meadow. The story's pictures have fixed names too, but may be missing from a build (`StoryArt`).
 enum ArtNames {
     static func item(_ item: Item) -> String {
         "piece-\(item.chain.rawValue)-\(item.tier)"
@@ -56,4 +56,35 @@ enum ArtNames {
         case .meadow: return "scene-meadow"
         }
     }
+
+    // MARK: Story (phase 5 spec section 9.2)
+
+    /// A villager from the waist up, for the scenes.
+    static func portrait(_ villager: Villager) -> String {
+        "villager-\(villager.rawValue)"
+    }
+
+    /// A villager's head with one of its three faces.
+    static func head(_ villager: Villager, _ face: StoryText.Face) -> String {
+        "villager-\(villager.rawValue)-\(face.rawValue)"
+    }
+
+    /// The picture behind a story scene.
+    static func storyPlace(_ place: StoryText.Place) -> String {
+        switch place {
+        case .meadow: return "scene-crossroads"
+        case .townHall: return "scene-townhall-steps"
+        }
+    }
+
+    /// The blank paper the poster's words are set on.
+    static let posterPaper = "poster-paper"
+
+    /// The second poster, folded, with a pencil ring around an empty line.
+    static let foldedPoster = "poster-folded"
+
+    /// Every story picture, for the tool that collects the drafts and the test that looks for them.
+    static let story: [String] = Villager.allCases.flatMap { villager in
+        [portrait(villager)] + StoryText.Face.allCases.map { head(villager, $0) }
+    } + StoryText.Place.allCases.map(storyPlace) + [posterPaper, foldedPoster]
 }
```

**Edit `App/Model/GameModel.swift`:**

```diff
--- a/App/Model/GameModel.swift
+++ b/App/Model/GameModel.swift
@@ -23,6 +23,15 @@ final class GameModel {
         let extra = Double(max(0, text.count - 40) / 40)
         return min(noticeSeconds + extra, longestNoticeSeconds)
     }
+    /// How much longer a villager's line stays: it is read, not glanced at.
+    static let lineExtraSeconds: Double = 2
+
+    /// How long `notice` stays: by its text, and `lineExtraSeconds` more for a villager's line.
+    static func noticeSeconds(for notice: Notice) -> Double {
+        let seconds = noticeSeconds(for: notice.text)
+        if case .villager = notice.kind { return seconds + lineExtraSeconds }
+        return seconds
+    }
     /// What the next tap on the town grid does.
     private(set) var townMode: TownMode = .idle
     /// True while the game's own card asks whether to send notes (phase 4 spec section 5.2).
```

**Edit `App/Views/NoticeBanner.swift`:**

```diff
--- a/App/Views/NoticeBanner.swift
+++ b/App/Views/NoticeBanner.swift
@@ -1,7 +1,8 @@
 import SwiftUI
 
 /// The notice just above the board: a gold gradient for good news, dark for a problem. The board view keeps its space, so
-/// the board does not jump. It clears itself after `GameModel.noticeSeconds(for:)`, longer for a longer text. Both screens
+/// the board does not jump. A villager's line shows their portrait in place of the icon. It clears itself after
+/// `GameModel.noticeSeconds(for:)`, longer for a longer text. Both screens
 /// hold one, so `RootView` posts the VoiceOver announcement once for a new notice instead of each banner doing it.
 struct NoticeBanner: View {
     let notice: Notice?
@@ -32,7 +33,7 @@ struct NoticeBanner: View {
         .allowsHitTesting(false)
         .task(id: notice?.id) {
             guard let id = notice?.id else { return }
-            try? await Task.sleep(for: .seconds(GameModel.noticeSeconds(for: notice?.text ?? "")))
+            try? await Task.sleep(for: .seconds(notice.map(GameModel.noticeSeconds(for:)) ?? 0))
             guard !Task.isCancelled else { return }
             onExpire(id)
         }
@@ -40,7 +41,7 @@ struct NoticeBanner: View {
 
     private func banner(_ notice: Notice) -> some View {
         let good = notice.kind.isGoodNews
-        return Label(notice.text, systemImage: symbol(for: notice.kind))
+        return Label { Text(notice.text) } icon: { icon(for: notice.kind) }
             .font(Typeface.scaled(Typeface.bold, size: 16, relativeTo: .subheadline))
             .lineLimit(3)
             .minimumScaleFactor(0.7)
@@ -81,6 +82,15 @@ struct NoticeBanner: View {
         }
     }
 
+    /// The speaker's head for a villager's line, the kind's symbol for anything else.
+    @ViewBuilder private func icon(for kind: Notice.Kind) -> some View {
+        if case .villager(let villager) = kind {
+            VillagerHead(villager: villager, side: 36)
+        } else {
+            Image(systemName: symbol(for: kind))
+        }
+    }
+
     private func symbol(for kind: Notice.Kind) -> String {
         switch kind {
         case .readyForTown: return "star.fill"
```

**Edit `App/Views/Palette.swift`:**

```diff
--- a/App/Views/Palette.swift
+++ b/App/Views/Palette.swift
@@ -1,3 +1,4 @@
+import MergevaleCore
 import SwiftUI
 
 /// Every color the board and header use, in one place. Fixed colors, since the app is always Light (the board sits on a
@@ -44,6 +45,21 @@ enum Palette {
     /// The border of the picked cell.
     static let selection = Color(red: 0.90, green: 0.45, blue: 0.10)
 
+    // MARK: Villagers
+
+    /// The soft color behind a villager's head, its own for each, light enough for the ink letter that stands in for a
+    /// missing picture.
+    static func villagerTint(_ villager: Villager) -> Color {
+        switch villager {
+        case .mavis: return Color(hex: 0xCFE0F2)
+        case .tansy: return Color(hex: 0xF6DC9A)
+        case .otto: return Color(hex: 0xD9DDD6)
+        case .ada: return Color(hex: 0xF3CDB6)
+        case .len: return Color(hex: 0xCBE3CF)
+        case .bryn: return Color(hex: 0xE3D3EE)
+        }
+    }
+
     // MARK: Banner
 
     /// Good news: gold, top to bottom, with ink text.
```

**Edit `App/Views/ShopSheet.swift`:**

```diff
--- a/App/Views/ShopSheet.swift
+++ b/App/Views/ShopSheet.swift
@@ -39,8 +39,18 @@ struct ShopSheet: View {
         }
     }
 
+    /// Who keeps the shop: Len, from the day he arrives (phase 5 spec section 2.2, item 8). Nil before.
+    static func keeper(in state: GameState) -> Villager? {
+        state.isInTown(.len) ? .len : nil
+    }
+
     private var header: some View {
         HStack {
+            if let keeper = Self.keeper(in: model.state) {
+                VillagerHead(villager: keeper, side: 44)
+                    .accessibilityElement()
+                    .accessibilityLabel("\(keeper.name) keeps the shop")
+            }
             Text("Shop")
                 .font(Typeface.scaled(Typeface.extraBold, size: 28, relativeTo: .title))
                 .foregroundStyle(Palette.ink)
```

**Create `App/Views/VillagerPortrait.swift`:**

```swift
import MergevaleCore
import SwiftUI
import UIKit

/// Which story pictures are in this build. The art is drafts until Flynn approves it, and drafts are never committed
/// (`tools/art/draft_catalog.py`), so every view that shows one draws a simple stand-in when it is missing.
@MainActor
enum StoryArt {
    /// What was looked up before, so a view redrawn every frame does not search the bundle again.
    private static var known: [String: Bool] = [:]

    /// True when the picture `name` is in the app.
    static func has(_ name: String) -> Bool {
        if let answer = known[name] { return answer }
        let answer = UIImage(named: name) != nil
        known[name] = answer
        return answer
    }
}

/// A villager's head in a round frame, for the order cards, the banner, the poster and the line box of a scene (phase 5
/// spec sections 5.1 and 5.2). Without its picture it shows the first letter of their name. Decorative: the view around it
/// says who it is.
struct VillagerHead: View {
    let villager: Villager
    var face: StoryText.Face = .calm
    /// The frame's width and height, in points.
    let side: CGFloat

    var body: some View {
        let name = ArtNames.head(villager, face)
        Circle()
            .fill(Palette.villagerTint(villager))
            .overlay {
                if StoryArt.has(name) {
                    Image(decorative: name)
                        .resizable()
                        .scaledToFit()
                        .padding(side * 0.04)
                } else {
                    Text(villager.firstName.prefix(1))
                        .font(Typeface.fixed(Typeface.bold, size: side * 0.5))
                        .foregroundStyle(Palette.ink)
                }
            }
            .clipShape(Circle())
            .overlay(Circle().strokeBorder(.white.opacity(0.9), lineWidth: max(1.5, side * 0.04)))
            .frame(width: side, height: side)
            .accessibilityHidden(true)
            .allowsHitTesting(false)
    }
}

/// A villager from the waist up, standing in a scene (phase 5 spec section 5.2). It is as large as the room it gets allows,
/// and stands on the bottom of it, since the picture is cut at the waist. Without its picture a round frame with the first
/// letter stands in. Decorative.
struct VillagerFigure: View {
    let villager: Villager
    /// The stand-in frame's size, in points.
    private let standInSide: CGFloat = 130

    var body: some View {
        let name = ArtNames.portrait(villager)
        Group {
            if StoryArt.has(name) {
                Image(decorative: name)
                    .resizable()
                    .scaledToFit()
            } else {
                VillagerHead(villager: villager, side: standInSide)
                    .padding(.bottom, 34)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}
```

**Edit `project.yml`:**

```diff
--- a/project.yml
+++ b/project.yml
@@ -29,6 +29,10 @@ targets:
           - Info.plist
           # Where each sound came from: kept beside the sounds in the repo, left out of the app.
           - Resources/Sounds/SOURCES.md
+      # The story art drafts, only on a Mac that has them (tools/art/draft_catalog.py). Never committed; a clone without
+      # them builds and shows simple stand-ins.
+      - path: build/art/DraftArt.xcassets
+        optional: true
     info:
       path: App/Info.plist
       properties:
```

**Create `tools/art/draft_catalog.py`:**

```python
#!/usr/bin/env python3
"""Collect the story art drafts into an asset catalog the app build picks up (phase 5B plan, D13).

Reads the character cutouts in build/art/characters/cutout/ (made by tools/art/cutout.py), the two scene backgrounds in
build/art/scenes/ and the two paper pieces in build/art/scenes/cutout/. Writes build/art/DraftArt.xcassets, which
project.yml lists as an optional source: a Mac that has the drafts builds the app with them, and a fresh clone or the CI
builds it without them (the app then draws its own simple stand-ins). Everything here is an AI draft and stays in build/
(never committed). Approved shipping art goes into App/Resources instead, under the same names.

Usage: build/venv/bin/python tools/art/draft_catalog.py
Needs Pillow (installed in build/venv; not a project dependency).
"""
import json
import pathlib
import shutil
import sys

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[2]
ART = ROOT / "build" / "art"
OUT = ART / "DraftArt.xcassets"
VILLAGERS = ["mavis", "tansy", "otto", "ada", "len", "bryn"]
FACES = ["calm", "happy", "worried"]
INFO = {"author": "xcode", "version": 1}


def pictures():
    """Catalog name, source file and the tallest height in pixels worth keeping."""
    cut = ART / "characters" / "cutout"
    for who in VILLAGERS:
        yield f"villager-{who}", cut / f"{who}-portrait.png", 1020
        for face in FACES:
            yield f"villager-{who}-{face}", cut / f"{who}-head-{face}.png", 360
    yield "scene-crossroads", ART / "scenes" / "meadow.png", 1536
    yield "scene-townhall-steps", ART / "scenes" / "townhall-steps.png", 1536
    yield "poster-paper", ART / "scenes" / "cutout" / "poster-paper.png", 1377
    yield "poster-folded", ART / "scenes" / "cutout" / "folded-poster.png", 869


def write_set(name, source, max_height):
    folder = OUT / f"{name}.imageset"
    folder.mkdir(parents=True)
    with Image.open(source) as im:
        if im.height > max_height:
            im = im.resize((round(im.width * max_height / im.height), max_height), Image.LANCZOS)
        if name.startswith("scene-"):
            file = f"{name}.jpg"
            im.convert("RGB").save(folder / file, quality=88)
        else:
            file = f"{name}.png"
            im.save(folder / file, optimize=True)
    # One file for every screen scale: the views size the pictures themselves.
    contents = {"images": [{"filename": file, "idiom": "universal"}], "info": INFO}
    (folder / "Contents.json").write_text(json.dumps(contents, indent=2) + "\n")


def main():
    wanted = list(pictures())
    missing = [str(source.relative_to(ROOT)) for _, source, _ in wanted if not source.exists()]
    if missing:
        sys.exit("Missing drafts, nothing written:\n" + "\n".join(missing))
    if OUT.exists():
        shutil.rmtree(OUT)
    OUT.mkdir(parents=True)
    (OUT / "Contents.json").write_text(json.dumps({"info": INFO}, indent=2) + "\n")
    for name, source, max_height in wanted:
        write_set(name, source, max_height)
    size = sum(f.stat().st_size for f in OUT.rglob("*") if f.is_file())
    print(f"{len(wanted)} pictures, {size / 1_000_000:.1f} MB in {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
```

- [ ] **Step 4: The same tests pass.** Run Step 2's commands again.

Expected tests in each class, 0 failures: StoryArtTests 5.

- [ ] **Step 4b: Make the draft catalog on this Mac.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && build/venv/bin/python tools/art/draft_catalog.py && { git status --short | grep DraftArt; echo "not in git: $?"; }
```

Expected: `28 pictures` with their size, then `not in git: 1` (git does not see the catalog). With neither line the script failed. Then `xcodegen generate -q` again, so the project picks it up. Where `build/art/` has no drafts, skip this step: the app builds, and one test that checks the pictures is skipped.

- [ ] **Step 5: Everything passes.** All core tests and all app tests (they can run at the same time).

Expected: core 328, app 513, 0 failures. Without the drafts on this Mac, one of them is skipped.

- [ ] **Step 6: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git status --short
git add App/Model/ArtNames.swift \
  App/Model/GameModel.swift \
  App/Views/NoticeBanner.swift \
  App/Views/Palette.swift \
  App/Views/ShopSheet.swift \
  App/Views/VillagerPortrait.swift \
  AppTests/StoryArtTests.swift \
  project.yml \
  tools/art/draft_catalog.py
git commit -m "Villager portraits from an optional draft catalog; Len in the Shop"
git status --short
```

Expected: only the files of this task, then nothing. Add your harness's attribution lines to the commit.

