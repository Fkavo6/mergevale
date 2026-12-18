### Task 2: Feel log and board events

This task adds the feel log to `GameModel` (D1) and the board events: spawned, refused, merged, sent to town, and generator landed. It also adds the Town tab's sent count. Every event emits at once because each one is an action's own result (D3). Holding catch-up events under a cover comes in Task 3. Line numbers are from phase-5 HEAD before this task's edits. Make the edits in the order given, and each before snippet will match exactly once.

**Files:**
- Create: `App/Feel/FeelEvent.swift`
- Modify: `App/Model/GameModel.swift`: lines 32 to 34 (`collectFlash`, `flashCount`), 121 to 149 (`tapCell`), 158 to 161 (`drop`), 163 to 171 (`newGame`), 226 to 228 (`sendSelectedToTown`, the `.sent` case), 242 to 247 (`landWaitingGenerators`), and 824 to 849 (the end of `show` and `report`)
- Test (create): `AppTests/GameModelFeelTests.swift`

- [ ] **Step 1: Write the failing tests**

Create `AppTests/GameModelFeelTests.swift`. Every starting state is already caught up, so the model's own catch-up at launch finds nothing, even after Task 3 starts emitting catch-up events. The spawned tier is random (the model seeds its RNG at random), so the spawn tests check the cells and read the piece from the board.

```swift
import MergevaleCore
import XCTest
@testable import Mergevale

/// The feel log (phase 5 spec section 4): which moments the model reports, with the cells and pieces the motion, sounds and
/// haptics need, and how the log is numbered and trimmed. Every starting state here is already caught up, so the model's
/// own catch-up when it opens finds nothing and the log starts empty.
@MainActor
final class GameModelFeelTests: XCTestCase {
    private var folder: URL!

    private final class Clock {
        var now = Date(timeIntervalSince1970: 3_000_000)
        var holds = false
    }

    private let clock = Clock()

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: folder)
    }

    // MARK: Helpers

    private let toolShed = GameState.toolShedStart
    private let quarryCart = GameState.quarryCartStart
    private let twig = Item(chain: .lumber, tier: 1)
    private let plank = Item(chain: .lumber, tier: 2)
    private let frame = Item(chain: .lumber, tier: 5)
    private let wall = Item(chain: .lumber, tier: 6)
    private let foundation = Item(chain: .stone, tier: 6)
    private let roof = Item(chain: .roofing, tier: 6)
    private let pebble = Item(chain: .stone, tier: 1)

    private var saveURL: URL { folder.appendingPathComponent("save.json") }

    /// A model that starts from `state`, on the test clock.
    private func makeModel(_ state: GameState) throws -> GameModel {
        try JSONEncoder().encode(state).write(to: saveURL)
        let clock = self.clock
        return GameModel(saveURL: saveURL, clock: { clock.now }, clockHolds: { clock.holds })
    }

    /// The Tool shed and the Quarry cart, plus the given items.
    private func state(_ items: [Coord: Item], discovered: Set<Item> = []) -> GameState {
        var board = Board()
        board[toolShed] = .generator(Generator(chain: .lumber))
        board[quarryCart] = .generator(Generator(chain: .stone))
        for (c, item) in items {
            board[c] = .item(item)
        }
        return GameState(board: board, discovered: discovered)
    }

    /// No empty cell: the two generators, the given items, and Pebbles everywhere else.
    private func fullBoard(_ items: [Coord: Item] = [:], discovered: Set<Item> = []) -> GameState {
        var filled = items
        for c in Board.allCoords where c != toolShed && c != quarryCart && filled[c] == nil {
            filled[c] = pebble
        }
        return state(filled, discovered: discovered)
    }

    /// A new game with its first cottage finished and caught up (energy on, the Flour sack landed), then energy set to 0.
    private func gameWithNoEnergy() -> GameState {
        var g = GameState.newGame()
        var cottage = Building(id: 1, kind: .cottage, origin: Coord(1, 6))
        cottage.parts = [wall, wall, foundation, roof]
        cottage.isFinished = true
        cottage.earningSince = clock.now
        g.town.buildings = [cottage]
        g.town.nextBuildingID = 2
        _ = g.catchUp(now: clock.now)
        g.energy = Energy(points: 0, countedSince: clock.now)
        return g
    }

    /// The events in the log, oldest first.
    private func events(_ model: GameModel) -> [FeelEvent] {
        model.feels.map(\.event)
    }

    /// Thrown when the log holds something other than the feel a test expects, which fails that test.
    private struct UnexpectedFeel: Error {
        let event: FeelEvent?
    }

    /// The one spawn in the log; anything else fails the test.
    private func onlySpawn(_ model: GameModel) throws -> (from: Coord, to: Coord, item: Item) {
        XCTAssertEqual(model.feels.count, 1, "one tap, one feel")
        guard case .spawned(let from, let to, let item)? = model.feels.last?.event else {
            throw UnexpectedFeel(event: model.feels.last?.event)
        }
        return (from, to, item)
    }

    // MARK: The log

    func testANewModelHasAnEmptyFeelLogAndNoSentCount() throws {
        let model = try makeModel(GameState.newGame())
        XCTAssertEqual(model.feels, [])
        XCTAssertEqual(model.unseenSentCount, 0)
    }

    // MARK: Generator taps

    func testAGeneratorTapEmitsSpawnedFromTheGeneratorToTheNearestEmptyCell() throws {
        let model = try makeModel(GameState.newGame())
        model.tapCell(toolShed)
        let spawn = try onlySpawn(model)
        XCTAssertEqual(spawn.from, toolShed)
        XCTAssertEqual(spawn.to, Coord(1, 7))
        XCTAssertEqual(spawn.item.chain, .lumber)
        XCTAssertEqual(model.state.board[spawn.to], .item(spawn.item), "the event names the piece that landed")
    }

    func testABasketTapEmitsSpawnedToTheNearestEmptyCell() throws {
        var g = state([:])
        g.board[Coord(0, 0)] = .basket(Basket(pieces: 3))
        let model = try makeModel(g)
        model.tapCell(Coord(0, 0))
        let spawn = try onlySpawn(model)
        XCTAssertEqual(spawn.from, Coord(0, 0))
        XCTAssertEqual(spawn.to, Coord(1, 0))
        XCTAssertEqual(spawn.item.tier, 2)
        XCTAssertEqual(model.state.board[spawn.to], .item(spawn.item))
    }

    func testTheLastPieceOfABasketSpawnsInTheBasketsOwnCell() throws {
        var g = state([:])
        g.board[Coord(0, 0)] = .basket(Basket(pieces: 1))
        let model = try makeModel(g)
        model.tapCell(Coord(0, 0))
        let spawn = try onlySpawn(model)
        XCTAssertEqual(spawn.from, Coord(0, 0))
        XCTAssertEqual(spawn.to, Coord(0, 0))
        XCTAssertEqual(model.state.board[Coord(0, 0)], .item(spawn.item))
    }

    // MARK: Refused taps

    func testAGeneratorTapOnAFullBoardEmitsRefusedBoardFull() throws {
        let model = try makeModel(fullBoard())
        model.tapCell(toolShed)
        XCTAssertEqual(events(model), [.refused(at: toolShed, reason: .boardFull)])
        XCTAssertEqual(model.notice?.kind, .boardFull, "the banner is as before")
    }

    func testABasketTapOnAFullBoardEmitsRefusedBoardFull() throws {
        var g = fullBoard()
        g.board[Coord(0, 0)] = .basket(Basket(pieces: 3))
        let model = try makeModel(g)
        model.tapCell(Coord(0, 0))
        XCTAssertEqual(events(model), [.refused(at: Coord(0, 0), reason: .boardFull)])
    }

    func testAGeneratorTapWithNoEnergyEmitsRefusedOutOfEnergy() throws {
        let model = try makeModel(gameWithNoEnergy())
        XCTAssertEqual(model.feels, [], "the starting state was already caught up")
        model.tapCell(toolShed)
        XCTAssertEqual(events(model), [.refused(at: toolShed, reason: .outOfEnergy)])
        XCTAssertEqual(model.notice?.kind, .notAllowed, "the banner is as before")
    }

    func testAGeneratorTapWhileTheClockHoldsEmitsRefusedClockHolds() throws {
        clock.holds = true
        let model = try makeModel(GameState.newGame())
        model.tapCell(toolShed)
        XCTAssertEqual(events(model), [.refused(at: toolShed, reason: .clockHolds)])
        XCTAssertEqual(model.notice?.text, GameModel.clockHoldsText)
    }

    func testATownActionWhileTheClockHoldsEmitsNoFeel() throws {
        clock.holds = true
        let model = try makeModel(GameState.newGame())
        model.collectGift()
        model.buyPiece(twig)
        XCTAssertEqual(model.feels, [], "only a board tap shakes; the town actions share the refusal")
        XCTAssertEqual(model.notice?.text, GameModel.clockHoldsText)
    }

    func testPicksMovesAndSwapsEmitNoFeel() throws {
        let model = try makeModel(state([Coord(0, 0): twig, Coord(1, 0): pebble]))
        model.tapCell(Coord(5, 5))
        model.tapCell(Coord(0, 0))
        model.tapCell(Coord(0, 0))
        model.tapCell(Coord(0, 0))
        model.tapCell(Coord(3, 3))
        model.drop(from: Coord(3, 3), to: Coord(1, 0))
        model.pick(toolShed)
        XCTAssertEqual(model.feels, [])
        XCTAssertEqual(model.state.board[Coord(1, 0)], .item(twig), "the moves really happened")
    }

    // MARK: Merges

    func testAMergeByTwoTapsEmitsMergedFromThePickedCellNotByDrag() throws {
        let model = try makeModel(state([Coord(2, 4): twig, Coord(4, 4): twig], discovered: [twig]))
        model.tapCell(Coord(2, 4))
        model.tapCell(Coord(4, 4))
        XCTAssertEqual(events(model), [
            .merged(from: Coord(2, 4), into: Coord(4, 4), item: plank, isNewDiscovery: true, byDrag: false),
        ])
    }

    func testAMergeByDragEmitsMergedByDrag() throws {
        let model = try makeModel(state([Coord(2, 4): twig, Coord(4, 4): twig], discovered: [twig]))
        model.drop(from: Coord(2, 4), to: Coord(4, 4))
        XCTAssertEqual(events(model), [
            .merged(from: Coord(2, 4), into: Coord(4, 4), item: plank, isNewDiscovery: true, byDrag: true),
        ])
    }

    func testAMergeIntoAKnownPieceStillEmitsMerged() throws {
        let model = try makeModel(state([Coord(2, 4): twig, Coord(4, 4): twig], discovered: [twig, plank]))
        model.drop(from: Coord(2, 4), to: Coord(4, 4))
        XCTAssertEqual(events(model), [
            .merged(from: Coord(2, 4), into: Coord(4, 4), item: plank, isNewDiscovery: false, byDrag: true),
        ])
        XCTAssertNil(model.notice, "still no banner for a known piece")
    }

    func testATopTierMergeEmitsMergedWithTheTopTierPiece() throws {
        let lower = Set((1...5).map { Item(chain: .lumber, tier: $0) })
        let model = try makeModel(state([Coord(2, 4): frame, Coord(4, 4): frame], discovered: lower))
        model.drop(from: Coord(2, 4), to: Coord(4, 4))
        XCTAssertEqual(events(model), [
            .merged(from: Coord(2, 4), into: Coord(4, 4), item: wall, isNewDiscovery: true, byDrag: true),
        ])
        XCTAssertEqual(model.notice?.kind, .readyForTown)
    }

    func testAMergeThatLandsAWaitingGeneratorEmitsTheLandingAfterTheMerge() throws {
        var g = fullBoard([Coord(0, 0): twig, Coord(1, 0): twig], discovered: [twig, plank])
        g.pendingGenerators = [.bakery]
        let model = try makeModel(g)
        model.drop(from: Coord(0, 0), to: Coord(1, 0))
        XCTAssertEqual(events(model), [
            .merged(from: Coord(0, 0), into: Coord(1, 0), item: plank, isNewDiscovery: false, byDrag: true),
            .generatorLanded(chain: .bakery, at: Coord(0, 0)),
        ])
        XCTAssertEqual(model.feels.map(\.id), [1, 2], "one action, two numbers in a row")
        XCTAssertEqual(model.notice?.text, "The Flour sack has arrived.")
    }

    // MARK: Send to town

    func testSendingAPickedTopTierPieceEmitsSentToTownAndCountsItForTheTab() throws {
        let model = try makeModel(state([Coord(0, 0): wall]))
        model.tapCell(Coord(0, 0))
        model.sendSelectedToTown()
        XCTAssertEqual(events(model), [.sentToTown(from: Coord(0, 0), item: wall)])
        XCTAssertEqual(model.unseenSentCount, 1)
        XCTAssertEqual(model.notice?.text, "Timber wall went to the town.")
    }

    func testTheVoiceOverSendEmitsSentToTownAndCountsToo() throws {
        let model = try makeModel(state([Coord(0, 0): wall, Coord(1, 0): wall]))
        model.sendToTown(from: Coord(0, 0))
        model.tapCell(Coord(1, 0))
        model.sendSelectedToTown()
        XCTAssertEqual(events(model), [
            .sentToTown(from: Coord(0, 0), item: wall),
            .sentToTown(from: Coord(1, 0), item: wall),
        ])
        XCTAssertEqual(model.unseenSentCount, 2)
    }

    func testSeeingTheTownClearsTheSentCount() throws {
        let model = try makeModel(state([Coord(0, 0): wall]))
        model.sendToTown(from: Coord(0, 0))
        model.townSeen()
        XCTAssertEqual(model.unseenSentCount, 0)
        XCTAssertEqual(events(model), [.sentToTown(from: Coord(0, 0), item: wall)], "the log is not touched")
    }

    func testASendWithStorageFullEmitsNothingAndCountsNothing() throws {
        var g = state([Coord(0, 0): wall])
        g.storage = Array(repeating: foundation, count: Economy.storageSize)
        let model = try makeModel(g)
        model.sendToTown(from: Coord(0, 0))
        XCTAssertEqual(model.feels, [])
        XCTAssertEqual(model.unseenSentCount, 0)
        XCTAssertEqual(model.notice?.text, "Storage is full. Use a piece from storage first.")
    }

    func testASendThatLandsAWaitingGeneratorEmitsTheLandingAfterTheSend() throws {
        var g = fullBoard([Coord(0, 0): wall])
        g.pendingGenerators = [.bakery]
        let model = try makeModel(g)
        model.sendToTown(from: Coord(0, 0))
        XCTAssertEqual(events(model), [
            .sentToTown(from: Coord(0, 0), item: wall),
            .generatorLanded(chain: .bakery, at: Coord(0, 0)),
        ])
        XCTAssertEqual(model.notice?.text, "Timber wall went to the town. The Flour sack has arrived.")
    }

    // MARK: Numbering and trimming

    func testFeelIdsCountUpAndTheLogKeepsTheLast32() throws {
        let model = try makeModel(fullBoard())
        for _ in 0..<40 {
            model.tapCell(toolShed)
        }
        XCTAssertEqual(GameModel.feelLogSize, 32)
        XCTAssertEqual(model.feels.count, 32)
        XCTAssertEqual(model.feels.map(\.id), Array(9...40))
        XCTAssertEqual(model.feels.last?.event, .refused(at: toolShed, reason: .boardFull))
    }

    func testNewGameClearsTheLogAndTheSentCountButNeverReusesAnId() throws {
        let model = try makeModel(state([Coord(0, 0): wall]))
        model.sendToTown(from: Coord(0, 0))
        XCTAssertEqual(model.feels.map(\.id), [1])
        model.newGame()
        XCTAssertEqual(model.feels, [])
        XCTAssertEqual(model.unseenSentCount, 0)
        model.tapCell(toolShed)
        XCTAssertEqual(model.feels.map(\.id), [2], "a reader whose cursor is at 1 still sees the next feel")
    }
}
```

- [ ] **Step 2: Regenerate the project, run the tests and see them fail**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/GameModelFeelTests 2>&1 | tail -30
```

Expected: the test build fails with `cannot find type 'FeelEvent' in scope` and ends with `** TEST FAILED **`.

- [ ] **Step 3: Create the feel event types**

Create `App/Feel/FeelEvent.swift`. The names and cases match the contract exactly. It is pure data and imports only MergevaleCore.

```swift
import MergevaleCore

/// Why a generator or bread basket tap was refused. Each one shakes the piece that was tapped (phase 5 spec section 4.1).
enum RefusedTap: Equatable, Sendable {
    /// No empty cell to drop into.
    case boardFull
    /// A generator tap with no energy left (phase 4 spec section 4.1).
    case outOfEnergy
    /// The game clock holds after a restart, so the tap waits (phase 4 spec section 5.1). The spec lists only the first two;
    /// this is a refused tap all the same, so it shakes too.
    case clockHolds
}

/// Where collected coins came from, so they can fly from that spot to the coin count (phase 5 spec section 4.1).
enum CoinSource: Equatable, Sendable {
    /// A building's coin bubble.
    case building(id: Int)
    /// The Town Hall's daily gift. The id is the finished Town Hall's, nil when none is found.
    case gift(buildingID: Int?)
}

/// One moment the player should see, hear or feel (phase 5 spec section 4). The game model adds these to its feel log; the
/// board and town views animate the ones they own, and the root view plays the sounds and haptics. Each event carries the
/// cells and pieces it needs, because the board has already changed by the time a view reads it.
enum FeelEvent: Equatable, Sendable {
    /// A generator or bread basket at `from` dropped `item` into `to`. The last piece of a basket lands in the basket's own
    /// cell, so `from` and `to` are then the same.
    case spawned(from: Coord, to: Coord, item: Item)
    /// The generator or bread basket at `at` was tapped and refused.
    case refused(at: Coord, reason: RefusedTap)
    /// The piece from `from` merged into `into`, making `item`. `isNewDiscovery` is true the first time `item` was ever
    /// made. `byDrag` is true when a drag brought the piece over (it is already there, so only the pop plays) and false
    /// for a pick and a tap (both pieces pull together first).
    case merged(from: Coord, into: Coord, item: Item, isNewDiscovery: Bool, byDrag: Bool)
    /// The top tier `item` in `from` went into storage.
    case sentToTown(from: Coord, item: Item)
    /// A generator that waited for a free cell landed in `at`.
    case generatorLanded(chain: ChainID, at: Coord)
    /// `amount` coins went into the total.
    case coinsCollected(amount: Int, source: CoinSource)
    /// Building `id` finished.
    case buildingFinished(id: Int)
    /// Energy turned on with the first cottage (phase 4 spec section 4.1).
    case energyStarted
}

/// A feel event with its number in the game model's log. Numbers count up from 1 and are never reused, even after Start
/// over, so a reader keeps the last number it handled and acts only on newer ones.
struct Feel: Equatable, Identifiable, Sendable {
    let id: Int
    let event: FeelEvent
}
```

- [ ] **Step 4: Add the log, the sent count and `emit` to GameModel**

In `App/Model/GameModel.swift`, add the stored properties after `flashCount` (lines 32 to 34).

Before:

```swift
    /// The coins just collected, for the rising number over the cottage.
    private(set) var collectFlash: CollectFlash? = nil
    @ObservationIgnored private var flashCount = 0
```

After:

```swift
    /// The coins just collected, for the rising number over the cottage.
    private(set) var collectFlash: CollectFlash? = nil
    @ObservationIgnored private var flashCount = 0
    /// The feel log (phase 5 spec section 4): the moments just played on the board and in the town, newest last, for the
    /// motion, sounds and haptics. One action can add several. Only the last `feelLogSize` are kept. Ids count up and are
    /// never reused, so each reader keeps the last id it handled and acts only on newer ones.
    private(set) var feels: [Feel] = []
    /// How many feels the log keeps. A reader that falls further behind only misses motion; the game state is the truth.
    static let feelLogSize = 32
    /// The id of the newest feel ever added. Start over does not reset it, so ids are never reused.
    @ObservationIgnored private var feelCount = 0
    /// Top tier pieces sent to the town since the Town tab was last on screen, for the number on the tab (phase 5 spec
    /// section 4.1).
    private(set) var unseenSentCount = 0
```

Then add `emit` between `show` and `report` (lines 827 to 831). Do not change `report` yet.

Before:

```swift
        noticeCount += 1
        notice = Notice(id: noticeCount, kind: kind, text: full)
    }

    private func report(_ result: MoveResult) {
```

After:

```swift
        noticeCount += 1
        notice = Notice(id: noticeCount, kind: kind, text: full)
    }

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

    private func report(_ result: MoveResult) {
```

- [ ] **Step 5: Emit spawns and refused taps from `tapCell`**

Replace the generator and basket branch of `tapCell` (lines 130 to 143). The clock hold refusal is emitted here, never inside `refusedWhileClockHolds()`, which seven town and shop actions share (D6). The old combined `.spawned, .notAGenerator` case is split so the spawn can be emitted, and `.notAGenerator` still only saves, as before.

Before:

```swift
        case .some(.generator), .some(.basket):
            if refusedWhileClockHolds() { return }
            var generatorRNG = rng
            let result = state.tap(c, now: clock(), rng: &generatorRNG)
            rng = generatorRNG
            switch result {
            case .boardFull:
                show(.boardFull, "The board is full. Merge or move pieces to make room.")
            case .outOfEnergy(let nextIn):
                show(.notAllowed, EnergyText.outOfEnergy(nextIn: nextIn))
                askAboutNotesIfDue()
            case .spawned, .notAGenerator:
                save()
            }
```

After:

```swift
        case .some(.generator), .some(.basket):
            if refusedWhileClockHolds() {
                // A refused tap shakes, the clock hold included. Emitted here and not in `refusedWhileClockHolds`, which
                // the town actions share.
                emit([.refused(at: c, reason: .clockHolds)])
                return
            }
            var generatorRNG = rng
            let result = state.tap(c, now: clock(), rng: &generatorRNG)
            rng = generatorRNG
            switch result {
            case .boardFull:
                emit([.refused(at: c, reason: .boardFull)])
                show(.boardFull, "The board is full. Merge or move pieces to make room.")
            case .outOfEnergy(let nextIn):
                emit([.refused(at: c, reason: .outOfEnergy)])
                show(.notAllowed, EnergyText.outOfEnergy(nextIn: nextIn))
                askAboutNotesIfDue()
            case .spawned(let at, let item):
                emit([.spawned(from: c, to: at, item: item)])
                save()
            case .notAGenerator:
                save()
            }
```

- [ ] **Step 6: Pass the source cell and the drag flag into `report`**

`GameModel.swift` does not compile again until Step 7 changes `landWaitingGenerators`, so build only at Step 9.

Change the pick then tap merge in `tapCell` (lines 122 to 128) to pass `byDrag: false`.

Before:

```swift
        if let from = selected {
            selected = nil
            if from != c {
                report(state.move(from: from, to: c))
            }
            return
        }
```

After:

```swift
        if let from = selected {
            selected = nil
            if from != c {
                report(state.move(from: from, to: c), from: from, byDrag: false)
            }
            return
        }
```

Change `drop` (lines 158 to 161) to pass `byDrag: true`.

Before:

```swift
    func drop(from a: Coord, to b: Coord) {
        selected = nil
        report(state.move(from: a, to: b))
    }
```

After:

```swift
    func drop(from a: Coord, to b: Coord) {
        selected = nil
        report(state.move(from: a, to: b), from: a, byDrag: true)
    }
```

Replace the start of `report` (lines 831 to 842). The rest of the function (`case .nothing, .moved, .swapped:` to the end) stays as it is.

Before:

```swift
    private func report(_ result: MoveResult) {
        switch result {
        case .merged(_, let item, let isNew):
            // A merge frees a cell, so a waiting generator may land. One notice carries both texts.
            let arrived = landWaitingGenerators()
            if item.isTopTier {
                show(.readyForTown, joined("\(item.name) is ready for the town.", arrived))
            } else if isNew {
                show(.newPiece, joined("New piece: \(item.name)!", arrived))
            } else if let arrived {
                show(.townNews, arrived)
            }
```

After:

```swift
    /// Tells what a move did. A merge goes into the feel log with the cell the piece came from and whether a drag brought
    /// it (phase 5 spec section 4.1), followed by any generator it let land; a top tier piece or a first discovery also
    /// gets a banner. The game is saved when anything moved.
    private func report(_ result: MoveResult, from: Coord, byDrag: Bool) {
        switch result {
        case .merged(let into, let item, let isNew):
            // A merge frees a cell, so a waiting generator may land. One notice carries both texts.
            let landed = landWaitingGenerators()
            emit([.merged(from: from, into: into, item: item, isNewDiscovery: isNew, byDrag: byDrag)]
                + Self.landedFeels(landed.landings))
            if item.isTopTier {
                show(.readyForTown, joined("\(item.name) is ready for the town.", landed.text))
            } else if isNew {
                show(.newPiece, joined("New piece: \(item.name)!", landed.text))
            } else if let arrived = landed.text {
                show(.townNews, arrived)
            }
```

- [ ] **Step 7: Emit sends, count them for the tab, and return the landings**

Replace the `.sent` case in `sendSelectedToTown` (lines 226 to 228). `.storageFull` and `.notTopTier` stay as they are and emit nothing.

Before:

```swift
        case .sent(let item):
            show(.townNews, joined("\(item.name) went to the town.", landWaitingGenerators()))
            save()
```

After:

```swift
        case .sent(let item):
            let landed = landWaitingGenerators()
            emit([.sentToTown(from: c, item: item)] + Self.landedFeels(landed.landings))
            unseenSentCount += 1
            show(.townNews, joined("\(item.name) went to the town.", landed.text))
            save()
```

Replace `landWaitingGenerators` (lines 242 to 247) and add `townSeen()` and `landedFeels` next to it. `townSeen()` writes only when the count changes, so a Town tab appearing with no unseen pieces causes no observation change.

Before:

```swift
    /// Lands the generators that were waiting for a free cell. Returns what to tell the player, nil when none landed.
    private func landWaitingGenerators() -> String? {
        let landings = state.landPendingGenerators()
        guard !landings.isEmpty else { return nil }
        return landings.map { "The \(Catalog.generator($0.chain).name) has arrived." }.joined(separator: " ")
    }
```

After:

```swift
    /// The Town tab is on screen: the number on it goes away.
    func townSeen() {
        if unseenSentCount != 0 {
            unseenSentCount = 0
        }
    }

    /// Lands the generators that were waiting for a free cell. Returns where each landed, for the feel log, and what to
    /// tell the player, nil when none landed.
    private func landWaitingGenerators() -> (landings: [GeneratorLanding], text: String?) {
        let landings = state.landPendingGenerators()
        guard !landings.isEmpty else { return ([], nil) }
        return (landings, landings.map { "The \(Catalog.generator($0.chain).name) has arrived." }.joined(separator: " "))
    }

    /// The feel events for generators that just landed, in landing order.
    private static func landedFeels(_ landings: [GeneratorLanding]) -> [FeelEvent] {
        landings.map { .generatorLanded(chain: $0.chain, at: $0.at) }
    }
```

- [ ] **Step 8: Clear the log and the count on Start over**

Replace `newGame` (lines 163 to 171). `feelCount` is not reset, so ids are never reused, and a view or director cursor that stopped at an old id still sees the next feel.

Before:

```swift
    func newGame() {
        state = GameState.newGame()
        selected = nil
        notice = nil
        heldNews = nil
        townMode = .idle
        collectFlash = nil
        save()
    }
```

After:

```swift
    func newGame() {
        state = GameState.newGame()
        selected = nil
        notice = nil
        heldNews = nil
        townMode = .idle
        collectFlash = nil
        // The old game's moments must not play on the new board. `feelCount` keeps counting, so no id comes back.
        feels = []
        unseenSentCount = 0
        save()
    }
```

- [ ] **Step 9: Regenerate the project, run the new tests and see them pass**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/GameModelFeelTests 2>&1 | tail -30
```

Expected: `Executed 22 tests, with 0 failures` and `** TEST SUCCEEDED **`.

- [ ] **Step 10: Run every app test and see the old ones still pass unchanged**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test 2>&1 | tail -30
```

Expected: `Executed 301 tests, with 0 failures` (279 before this task, plus 22) and `** TEST SUCCEEDED **`. No existing test changes. Checked on 2026-12-13 in a scratch copy of phase-5 with this exact code: the app and test targets built for the iOS simulator (`** TEST BUILD SUCCEEDED **`), and these 22 tests plus 140 existing GameModel tests passed in a macOS build of the model. The simulator run itself is still to do here.

- [ ] **Step 11: Commit**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Feel/FeelEvent.swift App/Model/GameModel.swift AppTests/GameModelFeelTests.swift && git commit -m "App: feel log with board events (spawn, refused tap, merge, send to town, generator landed)" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```


