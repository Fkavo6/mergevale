### Task 3: Town feel events and holding them under a cover

**Files:**
- Modify: `App/Feel/FeelEvent.swift` (the `generatorLanded` case and its doc comment, lines 37 to 38)
- Modify: `App/Model/GameModel.swift` (after Task 2: lines 32 to 33 `collectFlash`; 76 to 78 `noticeIDAtCover`; 192 to 195 end of `newGame`; 205 to 214 `updateCover`; 308 to 310 `newsText`; 540 to 549 `catchUp(at:)`; 730 to 733 `collect(_:now:)`; 777 to 779 `putProducer` `.decorPlaced`; 796 to 797 `putPart` first cottage; 841 to 844 `collectGift(now:)`; 871 to 881 `emit(_:)`)
- Test: `AppTests/GameModelFeelTests.swift` (append inside the class: replace the last three lines of the file, the end of testNewGameClearsTheLogAndTheSentCountButNeverReusesAnId and the class's closing brace)

What this task adds: the town's feel events (`coinsCollected`, `buildingFinished` and `energyStarted`, plus `generatorLanded` for a milestone's new generator), the hold for feel events that town news brings while a cover is up (decision D3: `heldFeels`, logged in `updateCover` together with `heldNews`), and the observed `isScreenCovered` mirror for the idle nudge (D11). An action's own result (coins collected) is logged at once even under a cover; what a catch-up finds waits. Every town state in these tests stays under the 6 points of level 2, so Task 4's level card does not change what they expect. No banner text changes.

- [ ] **Step 1: Write the failing tests**

In `AppTests/GameModelFeelTests.swift`, replace the end of the file (the last three lines: the end of testNewGameClearsTheLogAndTheSentCountButNeverReusesAnId and the class's closing brace):

```swift
        XCTAssertEqual(model.feels.map(\.id), [2], "a reader whose cursor is at 1 still sees the next feel")
    }
}
```

with:

```swift
        XCTAssertEqual(model.feels.map(\.id), [2], "a reader whose cursor is at 1 still sees the next feel")
    }

    // MARK: Town helpers

    private func parts(_ kind: BuildingKind) -> [Item] {
        Catalog.building(kind).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
    }

    /// Puts a blueprint of `kind` at `origin` and fills it with `partsIn` parts through the core, at the clock's time. The
    /// parts not put in stay in storage, so the model can put them in. Returns the blueprint's id.
    @discardableResult
    private func addBlueprint(_ kind: BuildingKind, at origin: Coord, partsIn: Int, to g: inout GameState) -> Int {
        g.storage = parts(kind)
        guard case .placed(let id) = g.placeBlueprint(kind, at: origin) else {
            XCTFail("the blueprint did not fit")
            return 0
        }
        for _ in 0..<partsIn { _ = g.addPart(fromStorage: 0, now: clock.now) }
        return id
    }

    /// A new game with its first cottage (id 1) finished at (1, 6) with its starting coins waiting, so energy is on, the
    /// Flour sack is on the board and the next cottage takes 15 minutes. 2 points: level 1, and every town below stays
    /// under the 6 points of level 2, so no level card (Task 4) changes what these tests see.
    private func gameWithFirstCottage() -> GameState {
        var g = GameState.newGame()
        addBlueprint(.cottage, at: Coord(1, 6), partsIn: 4, to: &g)
        return g
    }

    /// Adds a finished Town Hall at (0, 0), so its gift is ready. Returns its id.
    @discardableResult
    private func addFinishedHall(to g: inout GameState) -> Int {
        let id = g.town.nextBuildingID
        var hall = Building(id: id, kind: .townhall, origin: Coord(0, 0))
        hall.parts = parts(.townhall)
        hall.isFinished = true
        hall.earningSince = clock.now
        g.town.buildings.append(hall)
        g.town.nextBuildingID += 1
        return id
    }

    /// Where the generator of `chain` stands on the model's board.
    private func cell(of chain: ChainID, in model: GameModel) throws -> Coord {
        try XCTUnwrap(Board.allCoords.first { model.state.board[$0] == .generator(Generator(chain: chain)) })
    }

    // MARK: Coins

    func testCollectingACottageLogsTheCoinsFromThatBuildingAndKeepsTheFlash() throws {
        let model = try makeModel(gameWithFirstCottage())
        let waiting = model.amountWaiting(in: 1)
        XCTAssertGreaterThan(waiting, 0)
        XCTAssertTrue(model.collect(1))
        XCTAssertEqual(model.feels.map(\.event), [.coinsCollected(amount: waiting, source: .building(id: 1))])
        XCTAssertEqual(model.collectFlash?.buildingID, 1)
        XCTAssertEqual(model.collectFlash?.amount, waiting)
    }

    func testTheTownHallGiftLogsItsCoinsAndRaisesThemOverTheHall() throws {
        var g = gameWithFirstCottage()
        let hall = addFinishedHall(to: &g)
        let model = try makeModel(g)
        model.collectGift()
        XCTAssertEqual(
            model.feels.map(\.event),
            [.coinsCollected(amount: Economy.giftCoins, source: .gift(buildingID: hall))]
        )
        XCTAssertEqual(model.collectFlash?.buildingID, hall)
        XCTAssertEqual(model.collectFlash?.amount, 25)
        XCTAssertEqual(model.notice?.text, "Gift: 25 coins and a bread basket.", "the banner is as before")
    }

    func testAGiftRefusedByAFullBoardLogsNothing() throws {
        var g = gameWithFirstCottage()
        addFinishedHall(to: &g)
        for c in Board.allCoords where g.board[c] == nil {
            g.board[c] = .item(twig)
        }
        let model = try makeModel(g)
        model.collectGift()
        XCTAssertEqual(model.notice?.kind, .boardFull)
        XCTAssertEqual(model.feels, [])
        XCTAssertNil(model.collectFlash)
    }

    // MARK: Buildings finished

    func testACatchUpLogsEachFinishedBuildingInTheOrderTheyFinished() throws {
        var g = gameWithFirstCottage()
        let cottage = addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        g.ownedBlueprints = [.warehouse]
        let warehouse = addBlueprint(.warehouse, at: Coord(0, 0), partsIn: 7, to: &g)
        let model = try makeModel(g)
        XCTAssertEqual(model.feels, [], "nothing was due when the game opened")
        clock.now = clock.now.addingTimeInterval(86_400)
        model.catchUp()
        XCTAssertEqual(model.feels.map(\.event), [.buildingFinished(id: cottage), .buildingFinished(id: warehouse)])
        XCTAssertEqual(model.notice?.text, "Cottage and Warehouse finished! Storage holds 16.", "the banner is as before")
    }

    func testACatchUpThatFindsNothingLogsNothing() throws {
        var g = gameWithFirstCottage()
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        let model = try makeModel(g)
        clock.now = clock.now.addingTimeInterval(600)
        model.catchUp()
        XCTAssertEqual(model.feels, [], "ten minutes in, the 15 minute build is not due")
    }

    func testTheFirstCottageLogsItsFinishThenTheFlourSackThenEnergyStarting() throws {
        var g = GameState.newGame()
        let id = addBlueprint(.cottage, at: Coord(1, 6), partsIn: 3, to: &g)
        let model = try makeModel(g)
        model.tapStorage(0)
        model.tapTownTile(Coord(1, 6))
        let sack = try cell(of: .bakery, in: model)
        XCTAssertEqual(
            model.feels.map(\.event),
            [.buildingFinished(id: id), .generatorLanded(chain: .bakery, at: sack), .energyStarted]
        )
    }

    func testOpeningASaveWhoseBuildEndedWhileClosedLogsTheFinish() throws {
        var g = gameWithFirstCottage()
        let id = addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        clock.now = clock.now.addingTimeInterval(3_600)
        let model = try makeModel(g)
        XCTAssertEqual(model.feels.map(\.event), [.buildingFinished(id: id)], "RootView reads it on its first frame")
    }

    // MARK: Under a cover (decision D3)

    func testCatchUpFeelsWaitUnderACoverAndAreLoggedOnceWhenItCloses() throws {
        var g = gameWithFirstCottage()
        let id = addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        let model = try makeModel(g)
        model.setCovered(true)
        clock.now = clock.now.addingTimeInterval(901)
        model.catchUp()
        XCTAssertEqual(model.feels, [], "nothing plays under the cover")
        XCTAssertEqual(model.state.town.building(id: id)?.isFinished, true, "the game moved on all the same")
        model.setCovered(false)
        XCTAssertEqual(model.feels.map(\.event), [.buildingFinished(id: id)])
        XCTAssertEqual(model.notice?.text, "Cottage finished!", "together with its banner")
        model.setCovered(true)
        model.setCovered(false)
        XCTAssertEqual(model.feels.map(\.event), [.buildingFinished(id: id)], "logged once")
    }

    func testAnActionUnderACoverLogsItsOwnFeelAtOnceAndHoldsWhatItsCatchUpFound() throws {
        var g = gameWithFirstCottage()
        let id = addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        let model = try makeModel(g)
        model.setCovered(true)
        clock.now = clock.now.addingTimeInterval(901)
        XCTAssertTrue(model.collect(1))
        let coins = try XCTUnwrap(model.collectFlash?.amount)
        XCTAssertEqual(model.feels.map(\.event), [.coinsCollected(amount: coins, source: .building(id: 1))])
        model.setCovered(false)
        XCTAssertEqual(
            model.feels.map(\.event),
            [.coinsCollected(amount: coins, source: .building(id: 1)), .buildingFinished(id: id)]
        )
        XCTAssertEqual(model.notice?.text, "Cottage finished!")
    }

    func testIsScreenCoveredFollowsTheCover() throws {
        let model = try makeModel(gameWithFirstCottage())
        XCTAssertFalse(model.isScreenCovered)
        model.setCovered(true)
        XCTAssertTrue(model.isScreenCovered)
        model.setCovered(false)
        XCTAssertFalse(model.isScreenCovered)
    }

    func testANewGameDropsFeelsHeldUnderACover() throws {
        var g = gameWithFirstCottage()
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        let model = try makeModel(g)
        model.setCovered(true)
        clock.now = clock.now.addingTimeInterval(901)
        model.catchUp()
        model.newGame()
        model.setCovered(false)
        XCTAssertEqual(model.feels, [], "the old town's finish does not play in the new game")
        XCTAssertNil(model.notice)
    }
}
```

The new tests use the class's own helpers from Task 2 (`makeModel`, `clock`, `twig`) and add town helpers modeled on GameModelBuildTests. `collect(1)` returns `true` here because the first cottage at (1, 6) touches the starting road and holds its starting coins.

- [ ] **Step 2: Run the tests and see them fail**

Run:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/GameModelFeelTests 2>&1 | tail -30
```
Expected: the test target does not build. The tail lists `Value of type 'GameModel' has no member 'isScreenCovered'` (three times), then `Testing cancelled because the build failed.` and `** TEST FAILED **`.

- [ ] **Step 3: Add the held feels and the observed cover**

In `App/Model/GameModel.swift`, replace (lines 76 to 78):

```swift
    /// The notice showing when the cover opened, so closing can tell a banner an action showed under the cover from an
    /// older one.
    @ObservationIgnored private var noticeIDAtCover: Int?
```

with:

```swift
    /// The notice showing when the cover opened, so closing can tell a banner an action showed under the cover from an
    /// older one.
    @ObservationIgnored private var noticeIDAtCover: Int?
    /// Feel events that town news brought while the screen was covered, logged when the cover closes together with
    /// `heldNews` (phase 5 decision D3), so a finish never plays its sound and haptic unseen under a sheet.
    @ObservationIgnored private var heldFeels: [FeelEvent] = []
    /// True while something covers the screen: an observed copy of `isCovered`, which the idle nudge reads (phase 5
    /// decision D11). Written only when it changes, so views are not woken for nothing.
    private(set) var isScreenCovered = false
```

In `App/Model/GameModel.swift`, replace (lines 192 to 195, the end of `newGame()` as Task 2 left it):

```swift
        feels = []
        unseenSentCount = 0
        save()
    }
```

with:

```swift
        feels = []
        heldFeels = []
        unseenSentCount = 0
        save()
    }
```

- [ ] **Step 4: Hold catch-up feels under a cover and log them when it closes**

In `App/Model/GameModel.swift`, replace (lines 205 to 214, the top of `updateCover`):

```swift
    /// Works out `isCovered` from the views, the notes card and the system prompt, and tells the news that waited when
    /// nothing covers the screen any more.
    private func updateCover() {
        let covered = viewCovered || isAskingAboutNotes || awaitingSystemAnswer
        if covered, !isCovered {
            noticeIDAtCover = notice?.id
        }
        isCovered = covered
        guard !covered, let text = heldNews else { return }
        heldNews = nil
```

with:

```swift
    /// Works out `isCovered` (and its observed copy `isScreenCovered`) from the views, the notes card and the system
    /// prompt. When nothing covers the screen any more, the feel events that waited are logged and the news that waited
    /// is told, so the sound, the haptic and the banner come together (phase 5 decision D3).
    private func updateCover() {
        let covered = viewCovered || isAskingAboutNotes || awaitingSystemAnswer
        if covered, !isCovered {
            noticeIDAtCover = notice?.id
        }
        isCovered = covered
        if isScreenCovered != covered {
            isScreenCovered = covered
        }
        guard !covered else { return }
        let feelsThatWaited = heldFeels
        heldFeels = []
        emit(feelsThatWaited)
        guard let text = heldNews else { return }
        heldNews = nil
```

The rest of `updateCover` (the `if let shown = notice ...` block that tells the held banner) stays as it is. The feel events go into the log before the banner is shown, so RootView's sound, haptic and announcement come in the same update.

In `App/Model/GameModel.swift`, replace (lines 871 to 882, `emit(_:)` from Task 2):

```swift
    /// Adds `events` to the feel log at once, in order, each with the next id, and drops the oldest past `feelLogSize`.
    /// The log is written once per call, so one action makes one change for the views to see. An action's own results
    /// come here directly.
    private func emit(_ events: [FeelEvent]) {
        guard !events.isEmpty else { return }
        var log = feels
        for event in events {
            feelCount += 1
            log.append(Feel(id: feelCount, event: event))
        }
        feels = Array(log.suffix(Self.feelLogSize))
    }
```

with:

```swift
    /// Adds `events` to the feel log at once, in order, each with the next id, and drops the oldest past `feelLogSize`.
    /// The log is written once per call, so one action makes one change for the views to see. An action's own results
    /// come here directly.
    private func emit(_ events: [FeelEvent]) {
        guard !events.isEmpty else { return }
        var log = feels
        for event in events {
            feelCount += 1
            log.append(Feel(id: feelCount, event: event))
        }
        feels = Array(log.suffix(Self.feelLogSize))
    }

    /// Logs the feel events that town news brought (a catch-up, the first cottage's instant finish, a Park bed's Charm):
    /// at once, or, while something covers the screen, held in `heldFeels` until `updateCover` logs them with the held
    /// banner (phase 5 decision D3). An action's own results (coins collected, a merge) go straight to `emit(_:)`.
    private func emit(caughtUp events: [FeelEvent]) {
        if isCovered {
            heldFeels += events
        } else {
            emit(events)
        }
    }
```

- [ ] **Step 5: Turn town news into feel events at all three news paths**

In `App/Feel/FeelEvent.swift`, replace (lines 37 to 38):

```swift
    /// A generator that waited for a free cell landed in `at`.
    case generatorLanded(chain: ChainID, at: Coord)
```

with:

```swift
    /// A generator of `chain` landed in cell `at`: one that waited for a free cell, or a milestone's new generator (the
    /// Flour sack, the Flower basket) that found one at once.
    case generatorLanded(chain: ChainID, at: Coord)
```

In `App/Model/GameModel.swift`, replace (lines 308 to 310, `newsText`):

```swift
    private func newsText(_ news: TownNews) -> String? {
        joinedOptional(finishedText(news.finished), milestoneText(news.milestones))
    }
```

with:

```swift
    private func newsText(_ news: TownNews) -> String? {
        joinedOptional(finishedText(news.finished), milestoneText(news.milestones))
    }

    /// The feel events for what town news found (phase 5 spec section 4.1): each finished building in the order it
    /// finished, then the milestones' events.
    private func feelEvents(_ news: TownNews) -> [FeelEvent] {
        news.finished.map { FeelEvent.buildingFinished(id: $0) } + feelEvents(news.milestones)
    }

    /// The feel events for milestones just reached, in banner order: each new generator that found a cell, then energy
    /// turning on. A level is not a feel event (phase 5 decisions D4 and D5).
    private func feelEvents(_ news: MilestoneNews) -> [FeelEvent] {
        Self.landedFeels(news.landed)
            + (news.energyStarted ? [FeelEvent.energyStarted] : [])
    }
```

In `App/Model/GameModel.swift`, replace (lines 540 to 549, `catchUp(at:)`):

```swift
    /// Brings the town up to `now` and saves when anything changed. Returns what to tell the player, nil when nothing
    /// happened; the caller shows it or holds it.
    private func catchUp(at now: Date) -> String? {
        let before = state
        let news = state.catchUp(now: now)
        if state != before {
            save()
        }
        return newsText(news)
    }
```

with:

```swift
    /// Brings the town up to `now` and saves when anything changed. What it found goes into the feel log, or waits while
    /// the screen is covered (`emit(caughtUp:)`). Returns what to tell the player, nil when nothing happened; the caller
    /// shows it or holds it.
    private func catchUp(at now: Date) -> String? {
        let before = state
        let news = state.catchUp(now: now)
        if state != before {
            save()
        }
        emit(caughtUp: feelEvents(news))
        return newsText(news)
    }
```

`catchUp(at:)` feeds both `catchUp()` and `caughtUpNow()`, and the launch catch-up in `init`, so every catch-up logs its finishes once. `plannedNotes()` catches up copies of `GameState` directly and never calls it, so planning notes logs nothing.

In `App/Model/GameModel.swift`, replace (lines 777 to 779, `putProducer`):

```swift
        case .decorPlaced(_, let news):
            save()
            if let text = milestoneText(news) { show(.townNews, text) }
```

with:

```swift
        case .decorPlaced(_, let news):
            save()
            emit(caughtUp: feelEvents(news))
            if let text = milestoneText(news) { show(.townNews, text) }
```

In `App/Model/GameModel.swift`, replace (lines 796 to 797, `putPart`):

```swift
                // The town's first cottage takes no time, so it is finished already.
                if let text = newsText(found) { show(.townNews, text) }
```

with:

```swift
                // The town's first cottage takes no time, so it is finished already.
                emit(caughtUp: feelEvents(found))
                if let text = newsText(found) { show(.townNews, text) }
```

- [ ] **Step 6: Log collected coins, and raise the gift's coins over the Town Hall**

In `App/Model/GameModel.swift`, replace (lines 32 to 33):

```swift
    /// The coins just collected, for the rising number over the cottage.
    private(set) var collectFlash: CollectFlash? = nil
```

with:

```swift
    /// The coins just collected, for the rising number over the cottage, or over the Town Hall for its daily gift.
    private(set) var collectFlash: CollectFlash? = nil
```

In `App/Model/GameModel.swift`, replace (lines 730 to 733, `collect(_:now:)`):

```swift
        case .collected(let amount):
            flashCount += 1
            collectFlash = CollectFlash(id: flashCount, buildingID: id, amount: amount)
            save()
```

with:

```swift
        case .collected(let amount):
            flashCount += 1
            collectFlash = CollectFlash(id: flashCount, buildingID: id, amount: amount)
            emit([.coinsCollected(amount: amount, source: .building(id: id))])
            save()
```

In `App/Model/GameModel.swift`, replace (lines 841 to 844, `collectGift(now:)`):

```swift
        case .collected:
            show(.townNews, "Gift: \(Economy.giftCoins) coins and a bread basket.")
            save()
            return true
```

with:

```swift
        case .collected:
            // The gift's coins rise over the Town Hall and go into the log like a cottage's (phase 5 spec section 4.1). A
            // gift is ready only with a finished Town Hall, so the id is always found.
            let hallID = state.town.buildings.first { $0.kind == .townhall && $0.isFinished }?.id
            if let hallID {
                flashCount += 1
                collectFlash = CollectFlash(id: flashCount, buildingID: hallID, amount: Economy.giftCoins)
            }
            emit([.coinsCollected(amount: Economy.giftCoins, source: .gift(buildingID: hallID))])
            show(.townNews, "Gift: \(Economy.giftCoins) coins and a bread basket.")
            save()
            return true
```

`CollectFlash.buildingID` is a plain `Int`, so the flash is set only when the hall is found (always, since the core gives a gift only with a finished Town Hall), while `CoinSource.gift(buildingID:)` keeps its optional as the contract has it. Bread baskets from an oven and a gift refused by a full board log nothing, as GameModelBakeryTests line 102 (`collectFlash` stays nil for baskets) expects. TownGridView already draws `RisingCoins` over any building whose id matches the flash, so the "+25" rises over the Town Hall with no view change.

- [ ] **Step 7: Run the new tests and see them pass**

Run:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/GameModelFeelTests 2>&1 | tail -30
```
Expected: `Executed 33 tests, with 0 failures (0 unexpected)` (22 from Task 2 and 11 new) and `** TEST SUCCEEDED **`.

- [ ] **Step 8: Run every app test**

Run:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test 2>&1 | tail -30
```
Expected: `Executed 312 tests, with 0 failures (0 unexpected)` (301 after Task 2, plus 11) and `** TEST SUCCEEDED **`. No existing test changes: every banner text is the same, `collectFlash` still has amount 20 after a cottage collect (GameModelTownTests line 117) and stays set after a collect (GameModelBuildTests lines 299 and 315), and the gift's banner is unchanged (GameModelGardenTests).

- [ ] **Step 9: Commit**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Feel/FeelEvent.swift App/Model/GameModel.swift AppTests/GameModelFeelTests.swift && git commit -m "App: town feel events (coins, finishes, arrivals, energy) held under a cover" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```
Expected: one commit with 3 files changed; `git status --short` shows nothing afterwards.

