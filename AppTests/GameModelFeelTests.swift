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
