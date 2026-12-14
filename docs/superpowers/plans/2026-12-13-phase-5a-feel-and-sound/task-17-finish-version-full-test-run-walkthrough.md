### Task 17: Finish: version, full test run, walkthrough, docs and report

**Files:**
- Modify: `project.yml` (line 15, `MARKETING_VERSION`), `docs/HANDOFF.md` (section 3, lines 32-40), `docs/RELEASING.md` (line 5 the Status paragraph, lines 102-103, a new tester list and run log entry at line 109 `## Run log`), `README.md` (lines 88 and 96, which name the old Start over question and the round arrow)
- Throwaway, never committed (all under the gitignored `build/`): `build/seedpkg/` (a copy of the core package with one extra test file that writes the walkthrough save), `build/5a-*.log`, `build/5a-shots/`, `build/5a-docs-edit.py`, `build/walkthrough-save.json`

- [ ] **Step 1: Raise the version for the 5A tester build (next minor after 0.4.0).**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && grep -n "MARKETING_VERSION:\|CURRENT_PROJECT_VERSION:" project.yml
```

Expected: `15:    MARKETING_VERSION: 0.4.0` and `16:    CURRENT_PROJECT_VERSION: 1`. Then:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && sed -i '' 's/^    MARKETING_VERSION: 0\.4\.0$/    MARKETING_VERSION: 0.5.0/' project.yml && grep -n "MARKETING_VERSION:" project.yml && xcodegen generate
```

Expected: `15:    MARKETING_VERSION: 0.5.0`, then `Created project at ...`. `CURRENT_PROJECT_VERSION` stays 1: 0.5.0 is a new version, so build 1 is allowed.

- [ ] **Step 2: Run every core test and keep the log.**

```bash
mkdir -p /Users/flynnkavanaugh/Documents/GitHub/mergevale/build && cd /Users/flynnkavanaugh/Documents/GitHub/mergevale/Packages/MergevaleCore && swift test 2>&1 | tee /Users/flynnkavanaugh/Documents/GitHub/mergevale/build/5a-core-tests.log | tail -3
```

Expected: `Executed N tests, with 0 failures`, N above 273 (Task 1 added the pair finder tests).

- [ ] **Step 3: Run every app test and keep the log.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test 2>&1 | tee build/5a-app-tests.log | tail -5
```

Expected: `Executed M tests, with 0 failures` and `** TEST SUCCEEDED **`, M above 279.

- [ ] **Step 4: Read the two counts out of the logs.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && CORE=$(grep -Eo "Executed [0-9]+ tests?" build/5a-core-tests.log | tail -1 | grep -Eo "[0-9]+") && APP=$(grep -Eo "Executed [0-9]+ tests?" build/5a-app-tests.log | tail -1 | grep -Eo "[0-9]+") && echo "core $CORE app $APP"
```

Expected: `core N app M` with the numbers from Steps 2 and 3. Steps 12 and 15 use them.

- [ ] **Step 5: The owner's backup still reads, and the walkthrough save tool.** Copy the core package into `build/` (gitignored), so nothing is added to the repo:

```bash
rm -rf /Users/flynnkavanaugh/Documents/GitHub/mergevale/build/seedpkg && mkdir -p /Users/flynnkavanaugh/Documents/GitHub/mergevale/build/seedpkg/Tests/MergevaleCoreTests && cp -R /Users/flynnkavanaugh/Documents/GitHub/mergevale/Packages/MergevaleCore/Package.swift /Users/flynnkavanaugh/Documents/GitHub/mergevale/Packages/MergevaleCore/Sources /Users/flynnkavanaugh/Documents/GitHub/mergevale/build/seedpkg/
```

Create `build/seedpkg/Tests/MergevaleCoreTests/ZZWalkthroughSeed.swift`:

```swift
import Foundation
import MergevaleCore
import XCTest

/// Throwaway, never committed: writes the phase 5A walkthrough save to the path in MERGEVALE_SEED_OUT, and checks it.
final class ZZWalkthroughSeed: XCTestCase {
    func testWriteTheWalkthroughSave() throws {
        guard let out = ProcessInfo.processInfo.environment["MERGEVALE_SEED_OUT"] else {
            throw XCTSkip("set MERGEVALE_SEED_OUT to write the walkthrough save")
        }
        let now = Date()
        let cottageParts = Catalog.building(.cottage).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
        var g = GameState.newGame()
        // Two tier 5 Lumber pieces (they merge into a Timber wall to send to town) and two tier 2 Stone pieces.
        g.board[Coord(0, 0)] = .item(Item(chain: .lumber, tier: 5))
        g.board[Coord(1, 0)] = .item(Item(chain: .lumber, tier: 5))
        g.board[Coord(5, 0)] = .item(Item(chain: .stone, tier: 2))
        g.board[Coord(6, 0)] = .item(Item(chain: .stone, tier: 2))
        // The first cottage at (1, 6) finishes at once with 20 coins in its bubble; energy turns on, the Flour sack lands.
        g.storage = cottageParts
        guard case .placed = g.placeBlueprint(.cottage, at: Coord(1, 6)) else { return XCTFail("the first cottage did not fit") }
        for _ in 0..<4 { _ = g.addPart(fromStorage: 0, now: now) }
        g.catchUp(now: now)
        // A second cottage at (4, 6), finishing 5 minutes from now, so it finishes while the Town tab is on screen.
        g.storage = cottageParts
        guard case .placed(let second) = g.placeBlueprint(.cottage, at: Coord(4, 6)) else { return XCTFail("the second cottage did not fit") }
        for _ in 0..<4 { _ = g.addPart(fromStorage: 0, now: now) }
        guard let i = g.town.buildings.firstIndex(where: { $0.id == second }) else { return XCTFail("no second cottage") }
        g.town.buildings[i].buildEndsAt = now.addingTimeInterval(300)
        // A Park bed in storage: on grass it adds 5 Charm to the first cottage's 2 residents, so town level 2.
        g.storage = [Item(chain: .garden, tier: 6)]
        // 4 energy: four generator taps, then the fifth is refused.
        g.energy = Energy(points: 4, countedSince: now)

        // The save works as the walkthrough needs.
        XCTAssertEqual(g.townLevel.level, 1)
        var collecting = g
        XCTAssertEqual(collecting.collect(from: 1, now: now), .collected(20))
        var placing = g
        guard case .decorPlaced(_, let news) = placing.placeProducer(fromStorage: 0, at: Coord(0, 9), now: now) else {
            return XCTFail("the Park bed did not go on grass")
        }
        XCTAssertEqual(news.levels, [2])
        let data = try JSONEncoder().encode(g)
        XCTAssertEqual(try JSONDecoder().decode(GameState.self, from: data), g)
        try data.write(to: URL(fileURLWithPath: out))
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
        XCTAssertNil(g.energy, "the backup has no finished cottage, so energy is off")
    }
}
```

Run the backup check:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale/build/seedpkg && MERGEVALE_BACKUP=/Users/flynnkavanaugh/Documents/GitHub/mergevale/build/saves/flynn-iphone17-save-2026-12-12.json swift test --filter ZZOwnersBackup 2>&1 | tail -3
```

Expected: `Executed 1 test, with 0 failures`. (Both throwaway tests were run against today's core while this plan was written and passed; the seed's Park bed reached level 2 on tile (0, 9).)

- [ ] **Step 6: The App Store compliance scan (spec section 11).**

```bash
bash ~/.claude/hooks/app-store-compliance-guard.sh /Users/flynnkavanaugh/Documents/GitHub/mergevale 2>&1 | tail -20
```

Expected: 0 critical. Record the high and medium findings and the rule pack line for the report.

- [ ] **Step 6b: Whole branch review (spec section 11).** Run the superpowers:requesting-code-review skill on `git diff phase-5...phase-5a`. Fix every important finding in its own commit (tests first, as in the tasks), rerun Steps 2 to 4 after the last fix, and list the rest in the Step 15 report.

- [ ] **Step 7: Set up the walkthrough on the spare iPhone 17e only.** Never boot, install on, erase or name any other simulator; Flynn's iPhone 17 with his save is off limits.

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' -derivedDataPath build/dd-5a build 2>&1 | tail -3
open -a Simulator --args -CurrentDeviceUDID E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED
xcrun simctl ui E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED content_size large
mkdir -p /Users/flynnkavanaugh/Documents/GitHub/mergevale/build/5a-shots
```

Expected: `** BUILD SUCCEEDED **` and the Simulator app showing the iPhone 17e (E4EC7AA6). In that simulator's Settings app, Accessibility, Motion: Reduce Motion is off. Drive each pass by hand or with a throwaway UI test as in 4A and 4B (never committed). If a `simctl launch` quits within seconds (seen while this plan was written, cause not found; see Task 16 Step 28), use the throwaway UI test. Take a screenshot at each point named below with `xcrun simctl io E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED screenshot /Users/flynnkavanaugh/Documents/GitHub/mergevale/build/5a-shots/<pass>-<n>.png`.

- [ ] **Step 8: Pass A, a new game with full motion.**

```bash
xcrun simctl uninstall E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale
xcrun simctl install E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED /Users/flynnkavanaugh/Documents/GitHub/mergevale/build/dd-5a/Build/Products/Debug-iphonesimulator/Mergevale.app
xcrun simctl launch E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale
```

A fresh install starts a new game. Look at:
  - The header: title, coins and the gear (no energy count before the first cottage).
  - Tap the Tool shed 5 times: each piece arcs from the generator to its cell while the generator squashes.
  - Drag one of the two starting Twigs onto the other: the new piece pops with a sparkle. Pick two equal pieces with taps: they pull together, then the pop.
  - Settings: Sound effects and Haptics switches, no Music switch, "Turn on notes", Start over. Start over, confirm: the sheet closes and the board is new.

- [ ] **Step 9: Pass B, the seeded save with full motion.** Write the save right before launching: its second cottage finishes 5 minutes after the save is written.

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale/build/seedpkg && MERGEVALE_SEED_OUT=/Users/flynnkavanaugh/Documents/GitHub/mergevale/build/walkthrough-save.json swift test --filter ZZWalkthroughSeed 2>&1 | tail -2
xcrun simctl terminate E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale
C=$(xcrun simctl get_app_container E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale data) && mkdir -p "$C/Library/Application Support" && cp /Users/flynnkavanaugh/Documents/GitHub/mergevale/build/walkthrough-save.json "$C/Library/Application Support/mergevale-save.json"
xcrun simctl launch E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale
```

Expected: `Executed 1 test, with 0 failures` (`terminate` may say there was nothing to terminate), then a process id. The save goes to `Library/Application Support/mergevale-save.json` in the data container (`GameModel.defaultSaveURL()`). Look at, in this order:
  - Board: the energy count reads 4, the coins 0, two tier 5 Lumber pieces top left and two tier 2 Stone pieces top right.
  - Leave the board alone for 10 seconds: two pieces that can merge wiggle once. Touch the board and wait again: one more wiggle, not a stream.
  - Merge the two tier 5 Lumber pieces by taps: pull, a bigger pop, "Timber wall is ready for the town." Pick it, Send to town: a copy flies down and to the right, past the board's bottom edge toward the Town tab's side, shrinks and fades; the Town tab shows a 1 badge.
  - Tap the Tool shed 4 times (arcs), then a fifth time: the Tool shed shakes once, "Out of energy. 1 more in ..." shows and the notes card opens (first time). Not now closes it.
  - Merge the two Stone pieces by drag: a pop, no pull.
  - Town tab: the badge is gone. Tap the first cottage's coin bubble: coins fly to the coin count, which rolls up to 20.
  - Stay on the Town tab until the second cottage's chip reaches 0: a dust puff, the cottage settles in, then "Cottage finished!". If it finished before you reached the Town tab (it then just shows finished, D9), run Step 9's four commands again and go straight to the Town tab.
  - Tap the Park bed in storage, then the grass tile at the bottom left: the level card "Town level 2" with "Energy refilled.", the Warehouse line and the Flower basket line, with confetti. A tap within the first half second does nothing. Continue closes it and the "Town level 2!" banner shows. Open the Board tab: the energy count pulses once.
  - Shop: opens and closes; a buy button shrinks while pressed. Build: the menu opens and closes.

- [ ] **Step 10: Pass C, Reduce Motion.** In the simulator's Settings app, Accessibility, Motion, turn Reduce Motion on. Then repeat Step 9's four commands (a fresh save, so the cottage timer starts again) and the same list. Look for the Reduce Motion column of spec section 4.1 instead:
  - A generator tap: the piece fades in, no arc, no squash; a refused tap: no shake, the banner as before.
  - A merge: the new piece fades in, no pull, no pop, no sparkle.
  - Send to town: the piece fades out where it was and the Town tab gets the badge.
  - Coins: the count changes at once, no flying coins.
  - The finished cottage fades in, no puff; no energy pulse when you next open the Board tab.
  - The level card has no confetti and does not grow in.
  - No idle wiggle after 10 seconds; buttons do not shrink when pressed.
  Turn Reduce Motion off again afterwards.

- [ ] **Step 11: Pass D, large text.** With the app on the board, run `xcrun simctl ui E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED content_size extra-extra-extra-large`, then `content_size accessibility-extra-extra-extra-large`, and at each size look at: the header (the counts whole, the gear 44 points, the title not cut to "Merg..."), the Settings sheet (rows whole, scrolls at half height), the level card from a fresh Step 9 save (scrolls rather than cuts off). Then `xcrun simctl ui E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED content_size large`. Last, a short VoiceOver pass with the Accessibility Inspector (Xcode, Open Developer Tool, Accessibility Inspector, target the simulator): the gear reads "Settings", each Settings row reads its name and on or off, the level card's title is read first when it opens and Continue is reachable, and the confetti, dust puff and sparkle are not read at all.

- [ ] **Step 12: Update the docs with the counts.** Create `build/5a-docs-edit.py`:

```python
import os

core, app, day = os.environ["CORE"], os.environ["APP"], os.environ["DAY"]
assert core.isdigit() and app.isdigit(), "CORE and APP must be the counts from Task 17 Step 4"
assert len(day) == 10, "DAY must be today's date from date +%F"


def edit(path, pairs):
    text = open(path).read()
    for old, new in pairs:
        assert text.count(old) == 1, (path, old[:70])
        text = text.replace(old, new)
    open(path, "w").write(text)


edit("docs/HANDOFF.md", [
    ("## 3. Current state (2026-12-13)\n\n",
     "## 3. Current state (2026-12-13)\n\n"
     "- Phase 5A (feel and sound): built on `phase-5a`, cut from `phase-5`, not pushed. Motion for every moment in spec "
     "section 4.1 with its Reduce Motion version, haptics, Kenney sound effects, the Settings sheet behind the gear (Start "
     "over moved into it), and the Town tab badge. No music loop yet (the ElevenLabs batch needs Flynn's yes), so the "
     "Music switch is hidden. Waiting for Flynn's review; push, merge and the TestFlight upload each need his yes.\n"),
    ("- Tests: core 273 and app 279, all passing on the Mac. GitHub Actions runs the core tests (`core-tests`).",
     f"- Tests: core {core} and app {app} on `phase-5a`, all passing on the Mac (core 273 and app 279 on `main`). GitHub "
     "Actions runs the core tests (`core-tests`); it has not run on `phase-5a`, which is not pushed."),
    ("- Version in `project.yml`: `MARKETING_VERSION` 0.4.0, `CURRENT_PROJECT_VERSION` 1. The next upload must raise the build number.",
     "- Version in `project.yml` on `phase-5a`: `MARKETING_VERSION` 0.5.0, `CURRENT_PROJECT_VERSION` 1 (a new version, "
     "so build 1 is allowed). Not archived or uploaded."),
])

edit("docs/RELEASING.md", [
    ("The earlier 0.1.0 (1) archive from `phase-2a-town` and 0.2.0 (1) archive from `phase-2b` were never uploaded (see the run log).",
     "The earlier 0.1.0 (1) archive from `phase-2a-town` and 0.2.0 (1) archive from `phase-2b` were never uploaded (see the run log). "
     "0.5.0 (1) (phase 5A, feel and sound) is built on `phase-5a`, not archived; archiving and uploading it each need Flynn's yes."),
    ("- New game is now the round arrow at the top right; it still asks before starting over.",
     "- Start over is in Settings (the gear at the top right of the board, from 0.5.0); it still asks before starting over."),
    ("Not now does not ask again, also after New game.",
     "Not now does not ask again, also after Start over."),
    ("\n## Run log\n\n",
     "\nOn the 0.5.0 build (phase 5A), also try:\n\n"
     "- Tap a generator: the piece arcs to its cell and the generator squashes. Merge two pieces: they pull together and the "
     "new one pops with a sparkle, bigger for higher tiers. Each has its sound, and a merge to tier 5 or 6 a stronger tap.\n"
     "- Tap a generator with no energy or a full board: it shakes once, with a soft warning buzz.\n"
     "- Send a top tier piece to the town: it flies toward the Town tab, which shows a number until you open it.\n"
     "- Collect a cottage's coins: they fly to the coin count, which rolls up. Watch a build finish on the Town tab: a dust puff.\n"
     "- Reach a new town level: a card with the level and what it brought, and confetti; Continue closes it, and the energy "
     "count on the board pulses the next time you open it.\n"
     "- Leave the board alone for 10 seconds: two pieces that can merge wiggle once.\n"
     "- The gear opens Settings: Sound effects, Haptics, notes, Start over. Turn each switch off and check it stays off after "
     "closing the app. The phone's silent switch mutes the game, and music from another app keeps playing.\n"
     "- Turn on Reduce Motion (Settings, Accessibility, Motion): pieces fade instead of flying, nothing shakes or wiggles, "
     "the level card has no confetti.\n"
     "\n## Run log\n\n"
     f"{day} (branch `phase-5a`, 0.5.0 (1), not archived):\n"
     f"- Core {core} tests and app {app} tests, 0 failures, on the spare iPhone 17e simulator (E4EC7AA6).\n"
     "- Walkthrough on the spare iPhone 17e from a fresh install and from a seeded save, at the large, xxxLarge and largest "
     "accessibility text sizes, with Reduce Motion off and on (phase 5A plan, Task 17). Sound by ear and haptics need a real "
     "phone and were not checked.\n\n"),
])
edit("README.md", [
    ("while the Shop, the Build menu or the Start over question is open waits until it closes.",
     "while the Shop, the Build menu or the Settings sheet is open waits until it closes."),
    ("To make room, New game is now a round arrow icon (VoiceOver still reads \"New game\", and it still asks first).",
     "To make room, New game became a round arrow icon; since 5A the Settings gear has that spot and Start over is in "
     "Settings (it still asks first)."),
])
print("docs updated: core", core, "app", app, "on", day)
```

Run it with the counts from Step 4:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && CORE=$(grep -Eo "Executed [0-9]+ tests?" build/5a-core-tests.log | tail -1 | grep -Eo "[0-9]+") APP=$(grep -Eo "Executed [0-9]+ tests?" build/5a-app-tests.log | tail -1 | grep -Eo "[0-9]+") DAY=$(date +%F) python3 build/5a-docs-edit.py
```

Expected: `docs updated: core N app M on <today's date>` with Step 4's numbers. The script was dry run on copies of today's docs while this plan was written; every quoted line matched once. If a walkthrough item in Steps 8 to 11 did not look as listed, add one line per problem to the new run log entry in `docs/RELEASING.md`, in plain words, before committing.

- [ ] **Step 13: No dashes slipped into the docs.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && grep -n "$(printf '\xe2\x80\x94')\|$(printf '\xe2\x80\x93')" docs/HANDOFF.md docs/RELEASING.md README.md project.yml; echo "exit $?"
```

Expected: no lines, then `exit 1`.

- [ ] **Step 14: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add project.yml docs/HANDOFF.md docs/RELEASING.md README.md
git commit -m "Docs: phase 5A checks; version 0.5.0 (1)" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
git status --short
```

Expected: the commit, then `git status --short` prints nothing (`build/` is ignored, so `build/seedpkg`, the logs and the screenshots never show and are never staged).

- [ ] **Step 15: The phase report, then stop.** List the files with:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git diff --stat phase-5...phase-5a | tail -60 && git log --oneline phase-5..phase-5a
```

Write the report in chat in plain language (no markdown tables), in this order:
  1. What changed: every moment in spec section 4.1 with its Reduce Motion version; haptics through `sensoryFeedback` behind the Haptics switch; 14 Kenney CC0 sounds (5 merge pitches) with their licenses and SOURCES.md; the Settings sheet behind the gear (Sound effects, Haptics, the notes row, Start over); the Town tab badge; the level card; the idle nudge; version 0.5.0 (1).
  2. Files: the list from the command above.
  3. How it was verified: core and app counts from Step 4 (against core 273 and app 279 before 5A), the owner's backup read, the compliance scan result, the whole branch review result (Step 6b), and what Steps 8 to 11 showed, with the screenshot folder `build/5a-shots/`.
  4. Changes from the spec, each with its decision number: the gear took New game's place and Start over moved into Settings (D7); a number badge instead of a dot and no tab bounce (D8); the dust puff only for finishes seen live (D9); no music loop and the Music switch hidden (D10); a clock-hold refusal shakes too (D6); the level card holds the level banner (D4); one sound per tap, so the gear, Shop, Build and Send to town make their cover or feel sound and no button sound (D12).
  5. Known limits and not verified: a banner an action shows while the level card is up can time out before the card closes (accepted for 5A; the level banner itself always waits); haptics on a real phone; every sound by ear, and the silent switch muting it; where the Town tab really sits on iOS 26 (the send to town flight aims at an estimated point); GitHub Actions (not pushed); VoiceOver start to finish; a phone narrower than the 17e; the music loop (none yet).
  6. What is next, each needing Flynn's yes: his review of 5A; the ElevenLabs music batch after a balance check; pushing `phase-5a` and opening the PR; archiving and uploading 0.5.0 (1) to TestFlight for internal testers.

Then stop and wait for Flynn. No push, no PR, no archive and no TestFlight upload without his yes.

