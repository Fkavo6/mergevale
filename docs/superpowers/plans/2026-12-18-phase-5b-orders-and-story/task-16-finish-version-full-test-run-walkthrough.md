### Task 16: Finish: version, full test run, walkthrough, docs and report

**Files:**
- Modify: `project.yml` (`MARKETING_VERSION`), `docs/HANDOFF.md` (section 3 and one line of section 4), `docs/RELEASING.md` (section 3, the tester list, the run log), `README.md` (a new last section)
- Throwaway, never committed (all under the git-ignored `build/`): `build/seed5b/`, `build/5b-seeds/`, `build/5b-uitests/`, `build/5b-walk.sh`, `build/5b-walk/`, `build/5b-walk-target.py`, `build/5b-docs-edit.py`, `build/5b-*.log`

This is the phase end step: session model Opus, `docs/sessions/procedures/phase-end.md`. The walkthrough tools below were run in the scratch copy while this plan was written, and every pass went as described.

- [ ] **Step 1: The version.** 0.6.0 is a new version, so `CURRENT_PROJECT_VERSION` stays 1.

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && sed -i '' 's/^    MARKETING_VERSION: 0\.5\.0$/    MARKETING_VERSION: 0.6.0/' project.yml && grep -n "MARKETING_VERSION:\|CURRENT_PROJECT_VERSION:" project.yml && xcodegen generate -q
git add project.yml && git commit -m "Version 0.6.0 (1) for the phase 5B tester build"
```

Expected: `MARKETING_VERSION: 0.6.0` and `CURRENT_PROJECT_VERSION: 1`. (It is committed first, because Step 5 changes `project.yml` for a while and then restores it.)

- [ ] **Step 2: Put in the walkthrough tools.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-16-finish-version-full-test-run-walkthrough.md --code && python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-16-finish-version-full-test-run-walkthrough.md --tests && chmod +x build/5b-walk.sh && mkdir -p build/5b-seeds && cp -R Packages/MergevaleCore/Package.swift Packages/MergevaleCore/Sources build/seed5b/ && git status --short
```

Expected: five `create` lines, all under `build/`, and no output from `git status`.

**Create `build/seed5b/Tests/MergevaleCoreTests/ZZWalkthroughSeed.swift`:**

```swift
import Foundation
import MergevaleCore
import XCTest

/// Throwaway, never committed: writes the phase 5B walkthrough saves into the folder in MERGEVALE_SEED_OUT.
final class ZZWalkthroughSeed: XCTestCase {
    private let now = Date()

    private func parts(_ kind: BuildingKind) -> [Item] {
        Catalog.building(kind).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
    }

    /// Puts `kind` down at `c`, fills it and, when `finished`, lets its time pass.
    private func build(_ kind: BuildingKind, at c: Coord, finished: Bool = true, in g: inout GameState) throws {
        g.ownedBlueprints.insert(kind)
        guard case .placed(let id) = g.placeBlueprint(kind, at: c) else { return XCTFail("no room for \(kind) at \(c)") }
        for part in parts(kind) {
            g.storage = [part]
            _ = g.addPart(fromStorage: 0, now: now)
        }
        if finished, let i = g.town.buildings.firstIndex(where: { $0.id == id }), !g.town.buildings[i].isFinished {
            g.town.buildings[i].buildEndsAt = now.addingTimeInterval(-1)
        }
        g.catchUp(now: now)
    }

    private func write(_ g: GameState, _ name: String) throws {
        guard let out = ProcessInfo.processInfo.environment["MERGEVALE_SEED_OUT"] else {
            throw XCTSkip("set MERGEVALE_SEED_OUT to write the walkthrough saves")
        }
        let data = try JSONEncoder().encode(g)
        XCTAssertEqual(try JSONDecoder().decode(GameState.self, from: data), g)
        try data.write(to: URL(fileURLWithPath: out).appendingPathComponent(name))
    }

    /// Save 1: one cottage finished, the second one part short, pieces for orders and a first Loaf on the board.
    func testWriteTheOrdersSave() throws {
        var g = GameState.newGame()
        try build(.cottage, at: Coord(1, 6), in: &g)
        g.story.seen.formUnion([.arrival, .firstTopPiece, .bakerArrives])
        g.orders = OrderBook(delivered: [.mavis, .tansy, .otto])
        guard case .placed = g.placeBlueprint(.cottage, at: Coord(4, 6)) else { return XCTFail("the second cottage did not fit") }
        let all = parts(.cottage)
        for part in all.dropLast() {
            g.storage = [part]
            _ = g.addPart(fromStorage: 0, now: now)
        }
        g.storage = [all[all.count - 1]]
        g.board[Coord(0, 0)] = .item(Item(chain: .bakery, tier: 1))
        g.board[Coord(5, 0)] = .item(Item(chain: .bakery, tier: 3))
        g.board[Coord(6, 0)] = .item(Item(chain: .bakery, tier: 3))
        XCTAssertNil(g.dueScene)
        XCTAssertEqual(g.goal.line, .shopCottage)
        try write(g, "orders.json")
    }

    /// Save 2: lines 1 to 6 are true, the town is at level 3, and the Town Hall finishes MERGEVALE_BELL_IN seconds from now (60
    /// when it is not set).
    func testWriteTheEndingSave() throws {
        var g = GameState.newGame()
        for c in [Coord(1, 6), Coord(4, 6), Coord(1, 4)] { try build(.cottage, at: c, in: &g) }
        g.storage = [Item(chain: .bakery, tier: 6), Item(chain: .garden, tier: 6), Item(chain: .garden, tier: 6)]
        for c in [Coord(0, 9), Coord(7, 9), Coord(7, 8)] { _ = g.placeProducer(fromStorage: 0, at: c, now: now) }
        try build(.warehouse, at: Coord(4, 4), in: &g)
        try build(.townhall, at: Coord(4, 0), finished: false, in: &g)
        guard let i = g.town.buildings.firstIndex(where: { $0.kind == .townhall }) else { return XCTFail("no Town Hall") }
        let wait = Double(ProcessInfo.processInfo.environment["MERGEVALE_BELL_IN"] ?? "") ?? 60
        g.town.buildings[i].buildEndsAt = now.addingTimeInterval(wait)
        g.story.seen = Set(StoryScene.allCases).subtracting([.onlyTheBell, .bell, .posterTrue])
        g.orders = OrderBook(nextID: 7, delivered: Set(Villager.allCases))
        XCTAssertEqual(g.townLevel.level, TownLevel.topLevel)
        XCTAssertEqual(PosterLine.allCases.filter(g.isTrue).map(\.rawValue), [1, 2, 3, 4, 5, 6])
        XCTAssertEqual(g.dueScene, .onlyTheBell)
        var later = g
        later.catchUp(now: now.addingTimeInterval(wait + 1))
        later.markSeen(.onlyTheBell)
        XCTAssertEqual(later.dueScene, .bell)
        later.markSeen(.bell)
        XCTAssertEqual(later.dueScene, .posterTrue)
        try write(g, "ending.json")
    }
}

/// Throwaway, never committed: the owner's backup save (path in MERGEVALE_BACKUP) still reads (phase 5 spec section 7).
final class ZZOwnersBackup: XCTestCase {
    func testTheOwnersBackupStillReads() throws {
        guard let path = ProcessInfo.processInfo.environment["MERGEVALE_BACKUP"] else {
            throw XCTSkip("set MERGEVALE_BACKUP to the backup's path")
        }
        let g = try JSONDecoder().decode(GameState.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
        XCTAssertEqual(g.version, GameState.currentVersion)
        XCTAssertEqual(g.finishedCottages, 0)
        XCTAssertEqual(g.dueScene, .arrival, "no finished cottage, so the story starts from the beginning")
        XCTAssertTrue(g.orders.open.isEmpty)
    }
}
```

**Create `build/5b-uitests/StoryWalk.swift`:**

```swift
import XCTest

/// Throwaway, never committed: drives the phase 5B walkthrough and saves screenshots to the folder in SHOTS.
final class StoryWalk: XCTestCase {
    private let app = XCUIApplication()
    private var shots: String { ProcessInfo.processInfo.environment["SHOTS"] ?? "/tmp" }
    private var pass: String { ProcessInfo.processInfo.environment["PASS"] ?? "x" }
    private var count = 0

    private func shot(_ name: String) {
        count += 1
        let file = "\(shots)/\(pass)-\(String(format: "%02d", count))-\(name).png"
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: file))
    }

    private func pause(_ seconds: Double) { usleep(useconds_t(seconds * 1_000_000)) }

    private func tapMiddle() { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4)).tap() }

    private func button(_ start: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", start)).firstMatch
    }

    private var toolShed: XCUIElement { app.buttons["Tool shed. Tap for Lumber pieces."] }

    /// The center of a board cell, from the Tool shed's frame (column 2, row 8).
    private func cell(_ column: Int, _ row: Int) -> XCUICoordinate {
        let f = toolShed.frame
        let pitch = f.width + 6
        return app.coordinate(withNormalizedOffset: .zero).withOffset(
            CGVector(dx: f.midX + CGFloat(column - 2) * pitch, dy: f.midY + CGFloat(row - 8) * pitch)
        )
    }

    /// Hands over through the visible button on a villager's card.
    private func handOver(to name: String) {
        button(name).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85)).tap()
    }

    /// A fresh install: the arrival scene, the tutorial to Mavis's Plank, the next order and the poster.
    func testNewGame() {
        app.launch()
        pause(1.5); shot("arrival")
        for i in 2...3 { tapMiddle(); pause(0.9); shot("arrival-line-\(i)") }
        tapMiddle(); pause(1); shot("tutorial-tool-shed")
        toolShed.tap(); pause(0.9); shot("tutorial-merge")
        cell(2, 4).press(forDuration: 0.05, thenDragTo: cell(4, 4)); pause(1); shot("tutorial-plank")
        handOver(to: "Mavis Trot"); pause(0.25); shot("delivery"); pause(1.6); shot("next-order")
        button("Poster:").tap(); pause(1); shot("poster")
    }

    /// orders.json: a delivery, the first Loaf, then the last part of the second cottage: Otto's scene before the notes card.
    func testOrders() {
        app.launch()
        pause(1.5); shot("start")
        handOver(to: "Ada Kett")
        for i in 1...3 { shot("delivery-\(i)") }
        pause(1.2); shot("next-order")
        cell(5, 0).press(forDuration: 0.05, thenDragTo: cell(6, 0)); pause(1.5); shot("first-loaf")
        tapMiddle(); pause(1); tapMiddle(); pause(1); shot("after-the-scene")
        app.tabBars.buttons["Town"].tap(); pause(0.8); shot("town")
        button("Roof, 1 in storage").tap(); pause(0.3)
        button("Cottage blueprint").tap(); pause(1.6); shot("second-cottage-started")
        tapMiddle(); pause(1); tapMiddle(); pause(1.2); shot("notes-card")
    }

    /// ending.json: Tansy's short note, the Town Hall finishing on the board, the bell and the closing scene.
    func testEnding() {
        app.launch()
        pause(1.5); shot("only-the-bell")
        tapMiddle(); pause(1); shot("board")
        for _ in 0..<60 where !app.buttons["Skip"].exists { pause(1) }
        pause(1); shot("bell")
        for i in 1...11 { tapMiddle(); pause(1.7); shot("after-\(i)") }
    }
}
```

**Create `build/5b-walk.sh`:**

```zsh
#!/bin/zsh
# Throwaway, never committed: runs one walkthrough pass on the spare simulator, from a fresh install.
# usage: build/5b-walk.sh <pass name> <test> [save file]
ROOT=${ROOT:-/Users/flynnkavanaugh/Documents/GitHub/mergevale}
BUILD=/Users/flynnkavanaugh/Documents/GitHub/mergevale/build
U=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED
B=com.dunewaterstudio.mergevale
cd $ROOT && mkdir -p $BUILD/5b-walk
common=(-project Mergevale.xcodeproj -scheme StoryWalk -destination "platform=iOS Simulator,id=$U" -derivedDataPath $BUILD/dd-5b)
xcodebuild $common build-for-testing > $BUILD/5b-walk/$1-build.log 2>&1 || { grep error: $BUILD/5b-walk/$1-build.log; exit 1; }
xcrun simctl bootstatus $U -b > /dev/null
xcrun simctl uninstall $U $B 2>/dev/null
xcrun simctl install $U $BUILD/dd-5b/Build/Products/Debug-iphonesimulator/Mergevale.app
if [[ -n "$3" ]]; then
  folder="$(xcrun simctl get_app_container $U $B data)/Library/Application Support"
  mkdir -p "$folder" && cp "$3" "$folder/mergevale-save.json"
fi
TEST_RUNNER_SHOTS=$BUILD/5b-walk TEST_RUNNER_PASS=$1 \
  xcodebuild $common -only-testing:StoryWalk/StoryWalk/$2 test-without-building > $BUILD/5b-walk/$1.log 2>&1
grep -E "error:|TEST|Executed" $BUILD/5b-walk/$1.log | sort -u | tail -4
```

**Create `build/5b-walk-target.py`:**

```python
# Throwaway: adds the StoryWalk UI test target to project.yml. `git checkout -- project.yml` takes it out again.
import pathlib
import sys

path = pathlib.Path(sys.argv[1]) / "project.yml"
text = path.read_text()
assert text.count("\nschemes:\n  Mergevale:\n") == 1
path.write_text(text.replace("\nschemes:\n  Mergevale:\n", """
  StoryWalk:
    type: bundle.ui-testing
    platform: iOS
    sources:
      - path: /Users/flynnkavanaugh/Documents/GitHub/mergevale/build/5b-uitests
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.dunewaterstudio.mergevale.walk
        GENERATE_INFOPLIST_FILE: YES
    dependencies:
      - target: Mergevale

schemes:
  StoryWalk:
    build:
      targets:
        Mergevale: all
        StoryWalk: all
    test:
      config: Debug
      targets:
        - StoryWalk
  Mergevale:
"""))
```

**Create `build/5b-docs-edit.py`:**

```python
import os

core, app, day = os.environ["CORE"], os.environ["APP"], os.environ["DAY"]
assert core.isdigit() and app.isdigit(), "CORE and APP must be the counts from Step 3"
assert len(day) == 10, "DAY must be today's date from date +%F"


def edit(path, pairs):
    text = open(path).read()
    for old, new in pairs:
        assert text.count(old) == 1, (path, text.count(old), old[:70])
        text = text.replace(old, new)
    open(path, "w").write(text)


edit("docs/HANDOFF.md", [
    ("## 3. Current state (2026-12-14)\n\n",
     f"## 3. Current state ({day})\n\n"
     "- Phase 5B (orders, story scenes, chapter 1, tutorial): built on `phase-5b`, cut from `main`. Villagers with order "
     "cards and Tansy's poster as the Goal card replace the hint panel; 15 story scenes from the arrival to the closing "
     "scene; a tutorial led by Tansy; save version 7. The story art is AI drafts that stay out of git, so a clone shows "
     "simple stand-ins until Flynn approves the art. Step 5B-RL pushes it and merges it into `main` once CI passes; step "
     f"5B-TF uploads 0.6.0 (1). Tests: core {core}, app {app}.\n"),
    ("- What it lacks (Flynn: \"a little more polished\"): no characters or story, no haptics, no sound, only 6 small "
     "animations, a big hint panel instead of goals, an empty board at the start, code drawn art.",
     "- Since 5A and 5B: haptics, sounds, motion, Settings, orders, the poster, chapter 1 and the tutorial (README has the "
     "player's view). What it still lacks: an overgrown board at the start and the new painted look (5C), a music loop."),
])

edit("docs/RELEASING.md", [
    ("## 3. Archive\n\n",
     "## 3. Archive\n\n"
     "The story art is drafts until Flynn approves it, and drafts never leave the Mac (phase 5B plan, D13). Until then, take "
     "them out of the project before archiving, and put them back after the upload:\n\n"
     "```\n"
     "mv build/art/DraftArt.xcassets build/art/DraftArt-aside.xcassets; xcodegen generate -q   # before\n"
     "mv build/art/DraftArt-aside.xcassets build/art/DraftArt.xcassets; xcodegen generate -q   # after\n"
     "```\n\n"
     "The app then shows a colored circle with the first letter for each villager. Check the archive: "
     "`xcrun assetutil --info build/Mergevale.xcarchive/Products/Applications/Mergevale.app/Assets.car | grep -c villager-` "
     "prints 0. With any other number, do not upload: put the drafts aside and archive again.\n\n"),
    ("\n## Run log\n\n",
     "\nOn the 0.6.0 build (phase 5B), also try:\n\n"
     "- Start over from Settings: the arrival scene plays, then Tansy shows the first steps with a pointing hand until the "
     "first cottage is finished. Other taps work all the time.\n"
     "- Order cards above the board: make the piece, tap Hand over. The piece flies to the card, coins fly to the count, and "
     "the next card slides in. Tap a card anywhere else: the villager says what it is for.\n"
     "- The Goal card says what to do next. Tap it: the whole poster opens, with a tick for each line that is true.\n"
     "- Scenes play when something happens in the town. Tap to go on, or Skip. Each plays once. The bell sounds when the "
     "Town Hall is finished.\n"
     "- A town from an older build opens with one short welcome back scene, no tutorial, and keeps everything.\n"
     "- Turn on Reduce Motion: scenes hold still, lines crossfade, a handed over piece fades out, the hand holds still.\n"
     "- VoiceOver: each line is read with the speaker's name; an order card reads who, their line, what it pays and whether "
     "the piece is there.\n"
     "\n## Run log\n\n"
     f"{day} (branch `phase-5b`, 0.6.0 (1), not archived):\n"
     f"- Core {core} tests and app {app} tests, 0 failures, on the spare iPhone 17e simulator (E4EC7AA6).\n"
     "- Walkthrough on the spare iPhone 17e from a fresh install and from two seeded saves, at three text sizes, with Reduce "
     "Motion off and on (phase 5B plan, Task 16). Sounds by ear, haptics and VoiceOver need a real phone.\n\n"),
])

readme = open("README.md").read().rstrip("\n")
assert "## Orders and the story (phase 5B)" not in readme
readme += """

## Orders and the story (phase 5B)

- Tansy's poster has eight lines about the town. The Goal card above the board shows the next one that is not true yet and what to do for it. Tap it to open the whole poster.
- Villagers ask for pieces on up to two order cards. When the piece is on the board the card shows Hand over; it takes the piece and pays 1, 2, 4, 8 or 16 coins for tier 1 to 5. Each villager's first order is part of the story. Other orders come once energy is on, only for pieces whose generator is on the board.
- Chapter 1 is 15 short scenes, from the arrival to the closing scene when all eight lines are true and the town is at level 3. A scene waits for a drag or an open sheet to end. What the villagers say is in `App/Resources/Story/chapter-1.json`.
- In a new game Tansy shows the first steps with a pointing hand until the first cottage is finished. Start over plays it again.
- Saves are version 7. An older save with a finished cottage skips the tutorial and the scenes it has passed, and gets one welcome back scene.
- The villagers' pictures are drafts that are not in this repo. Without them the app shows a colored circle with the first letter.
"""
open("README.md", "w").write(readme)
print("docs updated: core", core, "app", app, "on", day)
```

- [ ] **Step 3: Every test, with the logs kept.** The two commands can run at the same time.

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale/Packages/MergevaleCore && swift test 2>&1 | tee ../../build/5b-core-tests.log | grep "Executed" | tail -1
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' -derivedDataPath build/dd-5b test 2>&1 | tee build/5b-app-tests.log | grep -E "error:|Executed|TEST (SUCCEEDED|FAILED)" | tail -5
```

Expected: core 328 and app 552, 0 failures.

- [ ] **Step 4: Flynn's backup still reads, and the seeds.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && MERGEVALE_BACKUP=$PWD/build/saves/flynn-iphone17-save-2026-12-12.json MERGEVALE_SEED_OUT=$PWD/build/5b-seeds MERGEVALE_BELL_IN=50 swift test --package-path build/seed5b 2>&1 | grep "Executed" | tail -1 && ls build/5b-seeds
```

Expected: `Executed 3 tests, with 0 failures`, then `ending.json` and `orders.json`. (The backup is only read.)

- [ ] **Step 5: Add the walkthrough's test target for a while.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && python3 build/5b-walk-target.py . && xcodegen generate -q && git status --short
```

Expected: ` M project.yml`. It is restored in Step 9. Never commit it.

- [ ] **Step 6: Is the draft art in?** `ls -d build/art/DraftArt.xcassets` shows the folder (Task 9 made it). Without it the walkthrough shows the stand-ins; that is fine too, say so in the run log.

- [ ] **Step 7: Passes A to C, full motion, large text.** Each pass installs fresh, runs about 20 to 40 seconds and leaves numbered screenshots in `build/5b-walk/`. Make the ending save right before its pass: its Town Hall finishes 50 seconds after the save is written. If the pass shows the bell too early or not at all, change `MERGEVALE_BELL_IN`.

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && U=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED
xcrun simctl bootstatus $U -b > /dev/null; xcrun simctl ui $U content_size large
build/5b-walk.sh a testNewGame
build/5b-walk.sh b testOrders $PWD/build/5b-seeds/orders.json
MERGEVALE_SEED_OUT=$PWD/build/5b-seeds MERGEVALE_BELL_IN=50 swift test --package-path build/seed5b --filter ZZWalkthroughSeed 2>&1 | grep "Executed" | tail -1
build/5b-walk.sh c testEnding $PWD/build/5b-seeds/ending.json
```

Expected: `** TEST EXECUTE SUCCEEDED **` three times. Look at every picture:
  - A: the arrival with three lines; "Tap the Tool shed" on the Goal card and from Tansy, the hand on the Tool shed; the hand dragging one Twig to the other; Mavis's card with Hand over and the hand on it; the Plank and the coins in flight; Tansy's Twig order with her line in the banner; the whole poster, no line ticked, Mavis's copy ticked.
  - B: Ada's Wheat and a filler order; the Wheat flying to Ada's place while the other card stays where it is; the next card; Ada's first loaf scene right after the merge; in the town the last part goes in, then Otto's scene, and only after it the notes card.
  - C: "Nearly there. Only the bell now."; the Goal card counting the Town Hall down; the line ticked; the bell scene with "The bell rings." while the villagers are faded; Mavis's gift; the closing scene with "A footbridge at the crossing" on the folded poster; then the "Town Hall finished!" banner and a Goal card with no poster line.

- [ ] **Step 8: Passes D to F: Reduce Motion, and two more text sizes.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && U=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED
xcrun simctl spawn $U defaults write com.apple.Accessibility ReduceMotionEnabled -bool true
build/5b-walk.sh d testNewGame
xcrun simctl spawn $U defaults write com.apple.Accessibility ReduceMotionEnabled -bool false
xcrun simctl ui $U content_size extra-extra-extra-large
build/5b-walk.sh e testNewGame
xcrun simctl ui $U content_size accessibility-extra-large
build/5b-walk.sh f testNewGame
xcrun simctl ui $U content_size large
```

Look for: D: the hand rests on its place in every picture, the handed over Plank fades in its cell and no coins fly. E and F: every line whole in the scene's box, no button cut off, the card row no taller than the old hint panel's room, the board as large as in pass A.

- [ ] **Step 9: Take the test target out again, and clean the simulator.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git checkout -- project.yml && xcodegen generate -q && git status --short
for b in com.dunewaterstudio.mergevale com.dunewaterstudio.mergevale.walk.xctrunner; do xcrun simctl uninstall E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED $b; done
```

Expected: no changed files.

- [ ] **Step 10: What VoiceOver would read.** The pictures cannot show it. Read the labels in code for a scene (`ScenePlay.spokenText`), an order card (`OrderCard.spoken`), the poster (`PosterSheet.spoken`) and Tansy's line (`TutorialSlot.spoken`), and check with the Accessibility Inspector on the simulator if a person is there. Len's label in the Shop ("Len Vale keeps the shop") sits around a picture that is hidden from VoiceOver, so look at that one first. VoiceOver on a phone stays on Flynn's list; say so.

- [ ] **Step 11: The compliance scan and the whole branch review.**

```bash
bash ~/.claude/hooks/app-store-compliance-guard.sh /Users/flynnkavanaugh/Documents/GitHub/mergevale 2>&1 | tail -20
```

Expected: 0 critical. Then one Sonnet agent reads `git diff main...phase-5b` against spec sections 2.2, 3, 4.1, 5 and 7 and lists bugs first. Fix every important finding in its own commit, test first, then run Step 3 again. The rest goes into the log.

- [ ] **Step 12: The docs, with the counts.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && CORE=$(grep -Eo "Executed [0-9]+ tests?" build/5b-core-tests.log | tail -1 | grep -Eo "[0-9]+") APP=$(grep -Eo "Executed [0-9]+ tests?" build/5b-app-tests.log | tail -1 | grep -Eo "[0-9]+") DAY=$(date +%F) python3 build/5b-docs-edit.py && grep -n "$(printf '\xe2\x80\x94')\|$(printf '\xe2\x80\x93')" docs/HANDOFF.md docs/RELEASING.md README.md; echo "dashes: $?"
```

Expected: `docs updated: core N app M on <today>` with Step 3's numbers, then `dashes: 1` (none found). If a walkthrough picture did not look as listed, add one plain line about it to the new run log entry.

- [ ] **Step 13: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add docs/HANDOFF.md docs/RELEASING.md README.md && git commit -m "Docs: phase 5B checks, tester list and how to play" && git status --short
```

Expected: the commit, then nothing.

- [ ] **Step 14: The phase report, the brain note and the handoff** (procedure `phase-end.md`, items 3 to 5). The report: what changed, the counts, what the walkthrough showed, what was not checked (sounds by ear, haptics, VoiceOver, iOS 17, a real phone), the small differences from the spec (D6, D7, D11, D13), and what is next: 5B-RL, then 5B-TF, with Flynn's art approval deciding whether the tester build shows the pictures or the stand-ins; then 2 to 4 options with the recommended one first. After it, the brain update (item 4; with no `brain-update` skill in the session, append to the Mergevale brain note yourself) and a copy of `docs/HANDOFF.md` in `~/Desktop/Handoff/` (item 5).

