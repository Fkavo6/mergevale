### Task 14: Town tab badge

The Town tab shows how many pieces were sent from the board since the town was last open (`model.unseenSentCount`, Task 2), and opening the tab calls `model.townSeen()` (decision D8). It uses the iOS 17 tab API: `TabView(selection:)`, `.tabItem`, `.tag` and `View.badge(_: Int)`, which SwiftUI hides at 0. Line numbers are from branch phase-5. Tasks 9 and 13 add properties and modifiers to `RootView` before this task, but do not change the lines quoted here. If an earlier task added arguments to `ContentView(...)` or `TownView(...)`, keep them; only the lines shown change. Note for Task 16: the `ContentView(model: model)` and `TownView(model: model)` lines stay as they are, but the two `.tabItem` lines change (they read `RootTab.board.title` and `RootTab.town.title`) and gain `.tag` lines, plus `.badge` on the Town tab. An edit that quotes the old `.tabItem` lines must quote the new ones.

**Files:**
- Modify: `App/Views/RootView.swift` (line 8 state; lines 11-16 the TabView; after the last line of the file, the new `RootTab` enum)
- Test: `AppTests/ViewTextTests.swift` (append inside the class, after its last test; Tasks 12 and 13 added tests there)
- Test: `AppTests/GameModelFeelTests.swift` (append inside the class, after its last test; the file is Task 2's)

- [ ] **Step 1: Write the failing test for the tabs.** In `AppTests/ViewTextTests.swift`, add this inside `ViewTextTests`, after the last test (just before the class's closing brace, the file's last line):

```swift

    // MARK: Tabs (phase 5 decision D8)

    func testTheTabsAreTheBoardThenTheTownWithTheirNamesAndIcons() {
        XCTAssertEqual(RootTab.allCases, [.board, .town])
        XCTAssertEqual(RootTab.allCases.map(\.title), ["Board", "Town"])
        XCTAssertEqual(RootTab.allCases.map(\.systemImage), ["square.grid.3x3.fill", "house.fill"])
    }
```

- [ ] **Step 2: Run it and see it fail.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/ViewTextTests/testTheTabsAreTheBoardThenTheTownWithTheirNamesAndIcons 2>&1 | tail -30
```

Expected: `error: cannot find 'RootTab' in scope`, then `** TEST FAILED **`.

- [ ] **Step 3: Add `RootTab`.** At the end of `App/Views/RootView.swift`, after the closing brace of the `HapticBeat` struct that Task 9 added (the file's last line), add:

```swift

/// The two tabs of the bar at the bottom (spec section 6), so RootView knows which one is on screen: opening the Town
/// tab clears its badge (phase 5 decision D8).
enum RootTab: Hashable, CaseIterable {
    case board
    case town

    /// The tab's name under its icon.
    var title: String {
        switch self {
        case .board: "Board"
        case .town: "Town"
        }
    }

    /// The tab's SF Symbol.
    var systemImage: String {
        switch self {
        case .board: "square.grid.3x3.fill"
        case .town: "house.fill"
        }
    }
}
```

- [ ] **Step 4: Run it and see it pass.** Same command as Step 2. Expected: `Executed 1 test, with 0 failures (0 unexpected)` and `** TEST SUCCEEDED **`.

- [ ] **Step 5: Pin the badge count after a look.** Task 2 already built `townSeen()` and tested that a look clears two sends. This test adds what the badge also relies on: a second look with nothing sent changes nothing, and the next send counts from 1 again. It passes on its first run; that is expected, because nothing in this task changes the model. In `AppTests/GameModelFeelTests.swift`, add this inside `GameModelFeelTests`, after the last test (just before the class's closing brace, the file's last line). It uses Task 2's `makeModel(_:)` helper from that file:

```swift

    // MARK: Town tab badge (Task 14)

    func testAfterTheTownIsSeenALookWithNothingSentKeepsNoBadgeAndTheNextSendShowsOne() throws {
        let timberWall = Item(chain: .lumber, tier: 6)
        var g = GameState.newGame()
        g.board[Coord(0, 1)] = .item(timberWall)
        g.board[Coord(1, 1)] = .item(timberWall)
        let model = try makeModel(g)
        model.sendToTown(from: Coord(0, 1))
        model.townSeen()
        XCTAssertEqual(model.unseenSentCount, 0, "opening the town clears the badge")
        model.townSeen()
        XCTAssertEqual(model.unseenSentCount, 0, "a second look with nothing sent changes nothing")
        model.sendToTown(from: Coord(1, 1))
        XCTAssertEqual(model.unseenSentCount, 1, "the next piece sent shows a badge of 1, not 2")
    }
```

Run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/GameModelFeelTests/testAfterTheTownIsSeenALookWithNothingSentKeepsNoBadgeAndTheNextSendShowsOne 2>&1 | tail -30
```

Expected: `Executed 1 test, with 0 failures (0 unexpected)` and `** TEST SUCCEEDED **`. If it does not compile because `makeModel(_:)`, `unseenSentCount` or `townSeen()` is missing, Task 2 is not done as the contract says: stop and finish Task 2 first.

- [ ] **Step 6: Wire the tab selection, the badge and the look.** In `App/Views/RootView.swift`:

Line 8 at the start of 5A (line 14 after Tasks 9 and 13):

```swift
    @Environment(\.scenePhase) private var scenePhase
```

becomes:

```swift
    @Environment(\.scenePhase) private var scenePhase
    /// The tab on screen. The app always opens on the Board.
    @State private var tab: RootTab = .board
```

Lines 11-16 at the start of 5A (lines 17 to 22 after Tasks 9 and 13; the start of `body`):

```swift
        TabView {
            ContentView(model: model)
                .tabItem { Label("Board", systemImage: "square.grid.3x3.fill") }
            TownView(model: model)
                .tabItem { Label("Town", systemImage: "house.fill") }
        }
```

become (the modifiers that follow the closing brace, from phase 4 and Tasks 9 and 13, stay as they are):

```swift
        TabView(selection: $tab) {
            ContentView(model: model)
                .tabItem { Label(RootTab.board.title, systemImage: RootTab.board.systemImage) }
                .tag(RootTab.board)
            TownView(model: model)
                .tabItem { Label(RootTab.town.title, systemImage: RootTab.town.systemImage) }
                .tag(RootTab.town)
                // The pieces sent from the board since the town was last open (phase 5 decision D8). SwiftUI shows no
                // badge for 0.
                .badge(model.unseenSentCount)
        }
        // Opening the Town tab clears its badge.
        .onChange(of: tab) { _, shown in
            if shown == .town {
                model.townSeen()
            }
        }
```

The app always opens on the Board, so a change of `tab` covers every time the town comes on screen. A piece can only be sent from the Board (the hint panel's button or the VoiceOver action on a board cell), so the count never grows while the town is showing.

- [ ] **Step 7: Build and run every app test.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test 2>&1 | tail -30
```

Expected: `** TEST SUCCEEDED **` with 0 failures. Record the count.

- [ ] **Step 8: Manual check on the spare simulator (iPhone 17e, E4EC7AA6 only; never 60D753E3).** This step also checks Task 12's energy pulse, which needs Task 13's level card. Create the throwaway, never committed, `AppTests/SeedTask14Check.swift`:

```swift
import MergevaleCore
import XCTest
@testable import Mergevale

/// Throwaway, never committed: writes saves for the Task 14 check into the app's own folder on the spare simulator.
final class SeedTask14Check: XCTestCase {
    /// A new game with three Timber walls (top tier) in the second row, ready to send to the town.
    func testWriteTheBadgeSave() throws {
        var g = GameState.newGame()
        for x in 0..<3 {
            g.board[Coord(x, 1)] = .item(Item(chain: .lumber, tier: 6))
        }
        try write(g)
    }

    /// Two finished cottages (4 points, level 1), energy at 50, and a third cottage that finishes 90 seconds after this
    /// runs: 6 points, so the town reaches level 2, the energy refills and the level card opens (Task 13).
    func testWriteTheLevelPulseSave() throws {
        let now = Date()
        let parts = Catalog.building(.cottage).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
        func cottage(_ id: Int, at origin: Coord, finished: Bool) -> Building {
            var b = Building(id: id, kind: .cottage, origin: origin)
            b.parts = parts
            if finished {
                b.isFinished = true
                b.earningSince = now
            } else {
                b.buildEndsAt = now.addingTimeInterval(90)
            }
            return b
        }
        var g = GameState.newGame()
        g.town.roads.formUnion([Coord(3, 4), Coord(3, 5), Coord(3, 6)])
        g.town.buildings = [
            cottage(1, at: Coord(1, 7), finished: true),
            cottage(2, at: Coord(1, 4), finished: true),
            cottage(3, at: Coord(4, 7), finished: false),
        ]
        g.town.nextBuildingID = 4
        g.energy = Energy(points: 50, countedSince: now)
        try write(g)
    }

    /// Writes `g` where the app reads its save.
    private func write(_ g: GameState) throws {
        let url = GameModel.defaultSaveURL()
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(g).write(to: url)
    }
}
```

Open the spare simulator and write the badge save (each seed run rewrites the save, then the app opens):

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcrun simctl boot E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED 2>/dev/null; xcodegen generate && open -a Simulator --args -CurrentDeviceUDID E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/SeedTask14Check/testWriteTheBadgeSave 2>&1 | tail -5 && xcrun simctl launch E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale
```

Expected: `** TEST SUCCEEDED **`, then the app opens on the Board with three Timber walls in the second row. Check:

1. Tap the first wall (row 2, column 1): the hint panel offers "Send to town"; tap it. The Town tab shows a badge with 1.
2. Send the second wall the same way: the badge shows 2.
3. Tap the Town tab: the badge is gone. Tap Board: still no badge.
4. Send the third wall: the badge shows 1 again. Tap Town: gone.
5. Turn Reduce Motion on (simulator Settings > Accessibility > Motion > Reduce Motion), run the badge seed command again, send one wall: the badge still shows 1 (decision D8: both modes raise it). Leave Reduce Motion on for step 9.
6. Run `xcrun simctl ui E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED content_size extra-extra-extra-large` and look at the badge: it does not hide the tab's icon or name. Then run `xcrun simctl ui E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED content_size large`.

Then the energy pulse (Task 12) with the level save. Turn Reduce Motion off first, then run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/SeedTask14Check/testWriteTheLevelPulseSave 2>&1 | tail -5 && xcrun simctl launch E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale
```

7. Tap the Town tab and wait until the third cottage's chip runs out (about 90 seconds after the seed): the Town level 2 card opens. The cottage's settle and dust play once, either behind the card as it opens or right after Continue (both follow decision D3).
8. Tap Continue on the Town tab, then tap Board: a moment after the Board shows, the energy count (now 100) grows a little and springs back, once. Tap Town, then Board: no second pulse.
9. Turn Reduce Motion on, run the level seed command again and repeat 7 and 8: the cottage's finish is only the fade (no growth, no dust), and on the Board the energy count reads 100 with no pulse. Turn Reduce Motion off again.
10. Optional, with VoiceOver on: the Town tab reads its badge count (the wording is the system's).

Not checkable here: the iOS 17 tab bar's badge look (the spare simulator runs iOS 27.2).

Then remove the throwaway seed:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && rm AppTests/SeedTask14Check.swift && xcodegen generate && git status --short
```

Expected: only `App/Views/RootView.swift`, `AppTests/ViewTextTests.swift` and `AppTests/GameModelFeelTests.swift` are listed, and no seed file.

- [ ] **Step 9: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Views/RootView.swift AppTests/ViewTextTests.swift AppTests/GameModelFeelTests.swift && git commit -m "Town tab badge for pieces sent from the board, cleared when the town opens" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```

