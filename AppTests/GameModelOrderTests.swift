import MergevaleCore
import XCTest
@testable import Mergevale

/// Orders through the model (phase 5 spec sections 3 and 5.1): when they come, handing over, and the villagers' lines.
@MainActor
final class GameModelOrderTests: XCTestCase {
    private var folder: URL!
    private final class Clock {
        var now = Date(timeIntervalSince1970: 3_000_000)
        var holds = false
    }
    private let clock = Clock()
    private let twig = Item(chain: .lumber, tier: 1)
    private let plank = Item(chain: .lumber, tier: 2)
    private let mavisLine = "One Plank, please. The innkeeper's reply shelf has given way again."
    private let tansyLine = "One Twig, please. My proof keeps rolling shut."

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: folder)
    }

    // MARK: Helpers

    private var saveURL: URL { folder.appendingPathComponent("save.json") }

    /// A model on `state` with the story on, as RootView turns it on, and every scene already seen.
    private func makeModel(_ state: GameState) throws -> GameModel {
        var g = state
        g.story.seen = Set(StoryScene.allCases)
        try JSONEncoder().encode(g).write(to: saveURL)
        let clock = self.clock
        let model = GameModel(saveURL: saveURL, clock: { clock.now }, clockHolds: { clock.holds })
        model.beginStory()
        return model
    }

    private func saved() throws -> GameState {
        try JSONDecoder().decode(GameState.self, from: Data(contentsOf: saveURL))
    }

    /// A new game whose first merge is behind it, with Planks at (2, 4) and (4, 2).
    private func gameAfterFirstMerge() -> GameState {
        var g = GameState.newGame()
        g.story.hasMerged = true
        g.board[Coord(2, 4)] = .item(plank)
        g.board[Coord(4, 2)] = .item(plank)
        return g
    }

    /// Where the wanted piece of `order` went from, as the newest feel tells it.
    private func lastDelivery(_ model: GameModel) -> FeelEvent? {
        model.feels.last { if case .orderDelivered = $0.event { return true } else { return false } }?.event
    }

    // MARK: When orders come

    func testNoOrderComesBeforeTheStoryIsOn() throws {
        try JSONEncoder().encode(gameAfterFirstMerge()).write(to: saveURL)
        let model = GameModel(saveURL: saveURL)
        model.catchUp()
        XCTAssertTrue(model.state.orders.open.isEmpty)
        XCTAssertNil(model.notice)
        model.beginStory()
        XCTAssertEqual(model.state.orders.open.map(\.villager), [.mavis])
    }

    func testTheFirstMergeOpensMavissOrderAndSavesIt() throws {
        let model = try makeModel(.newGame())
        XCTAssertTrue(model.state.orders.open.isEmpty)
        let twigs = Board.allCoords.filter { model.state.board[$0] == .item(twig) }
        model.drop(from: twigs[0], to: twigs[1])
        XCTAssertEqual(model.state.orders.open.map(\.item), [plank])
        XCTAssertEqual(try saved().orders.open.map(\.villager), [.mavis])
    }

    func testAStoryOrdersLineWaitsForTheBannerThatIsUp() throws {
        let model = try makeModel(.newGame())
        let twigs = Board.allCoords.filter { model.state.board[$0] == .item(twig) }
        model.drop(from: twigs[0], to: twigs[1])
        XCTAssertEqual(model.notice?.text, "New piece: Plank!")
        model.dismissNotice(id: try XCTUnwrap(model.notice?.id))
        XCTAssertEqual(model.notice?.kind, .villager(.mavis))
        XCTAssertEqual(model.notice?.text, mavisLine)
        XCTAssertEqual(model.notice?.spokenText, "Mavis says: \(mavisLine)")
        model.dismissNotice(id: try XCTUnwrap(model.notice?.id))
        XCTAssertNil(model.notice, "a line shows once")
    }

    func testALineWaitsWhileASheetIsOpen() throws {
        var g = gameAfterFirstMerge()
        g.story.hasMerged = false
        let model = try makeModel(g)
        model.setCovered(true)
        model.drop(from: Coord(2, 4), to: Coord(4, 2))
        model.dismissNotice(id: try XCTUnwrap(model.notice?.id))
        XCTAssertNil(model.notice)
        model.setCovered(false)
        XCTAssertEqual(model.notice?.kind, .villager(.mavis))
    }

    // MARK: Handing over

    func testHandingOverPaysTakesTheFirstPieceAndSaves() throws {
        let model = try makeModel(gameAfterFirstMerge())
        let order = try XCTUnwrap(model.state.orders.open.first)
        model.handOver(order.id)
        XCTAssertNil(model.state.board[Coord(4, 2)], "the first in reading order: the smallest y")
        XCTAssertEqual(model.state.board[Coord(2, 4)], .item(plank))
        XCTAssertEqual(model.state.coins, 2)
        XCTAssertEqual(lastDelivery(model), .orderDelivered(from: Coord(4, 2), item: plank, slot: 0, coins: 2))
        XCTAssertEqual(try saved().orders.delivered, [.mavis])
        XCTAssertEqual(try saved().coins, 2)
    }

    func testTheNextOrderWaitsForItsSecond() throws {
        let model = try makeModel(gameAfterFirstMerge())
        model.handOver(try XCTUnwrap(model.state.orders.open.first).id)
        XCTAssertTrue(model.ordersWait)
        XCTAssertEqual(model.deliveryCount, 1)
        XCTAssertTrue(model.state.orders.open.isEmpty)
        model.catchUp()
        XCTAssertTrue(model.state.orders.open.isEmpty, "nothing else brings it sooner")
        model.nextOrder()
        XCTAssertFalse(model.ordersWait)
        XCTAssertEqual(model.state.orders.open.map(\.villager), [.tansy])
        XCTAssertEqual(model.notice?.text, tansyLine)
    }

    /// The card beside a delivery stays where it is until the next one comes.
    func testTheDeliveredCardsPlaceStaysEmpty() throws {
        var g = gameAfterFirstMerge()
        g.discovered.insert(Item(chain: .stone, tier: 6))
        g.board[Coord(0, 0)] = .item(Item(chain: .stone, tier: 1))
        let model = try makeModel(g)
        XCTAssertEqual(model.orderPlaces.map { $0?.villager }, [.mavis, .otto])
        model.handOver(try XCTUnwrap(model.state.orders.open.first).id)
        XCTAssertEqual(model.orderPlaces.map { $0?.villager }, [nil, .otto])
        model.handOver(try XCTUnwrap(model.state.orders.open.first).id)
        XCTAssertEqual(model.orderPlaces.map { $0?.villager }, [nil, nil])
        XCTAssertEqual(
            lastDelivery(model),
            .orderDelivered(from: Coord(0, 0), item: Item(chain: .stone, tier: 1), slot: 1, coins: 1)
        )
        model.nextOrder()
        XCTAssertEqual(model.orderPlaces.map { $0?.villager }, [.tansy])
    }

    func testAnOrderThatWaitedWhenTheAppClosedIsThereAtTheNextLaunch() throws {
        let model = try makeModel(gameAfterFirstMerge())
        model.handOver(try XCTUnwrap(model.state.orders.open.first).id)
        let next = GameModel(saveURL: saveURL)
        next.beginStory()
        XCTAssertEqual(next.state.orders.open.map(\.villager), [.tansy])
    }

    func testHandingOverEndsTheLineThatAskedForIt() throws {
        let model = try makeModel(gameAfterFirstMerge())
        XCTAssertEqual(model.notice?.kind, .villager(.mavis))
        model.handOver(try XCTUnwrap(model.state.orders.open.first).id)
        XCTAssertNil(model.notice)
    }

    func testHandingOverWithThePieceGoneDoesNothing() throws {
        var g = gameAfterFirstMerge()
        g.board[Coord(2, 4)] = nil
        g.board[Coord(4, 2)] = nil
        let model = try makeModel(g)
        model.handOver(try XCTUnwrap(model.state.orders.open.first).id)
        XCTAssertEqual(model.state.coins, 0)
        XCTAssertFalse(model.ordersWait)
        XCTAssertEqual(model.state.orders.open.count, 1)
        XCTAssertNil(lastDelivery(model))
    }

    func testHandingOverWorksWhileTheClockHolds() throws {
        let model = try makeModel(gameAfterFirstMerge())
        clock.holds = true
        model.handOver(try XCTUnwrap(model.state.orders.open.first).id)
        XCTAssertEqual(model.state.coins, 2)
    }

    func testHandingOverCountsAsATouchAndDropsThePick() throws {
        let model = try makeModel(gameAfterFirstMerge())
        model.tapCell(Coord(4, 2))
        let touches = model.touchCount
        model.handOver(try XCTUnwrap(model.state.orders.open.first).id)
        XCTAssertNil(model.selected)
        XCTAssertEqual(model.touchCount, touches + 1)
    }

    func testAGeneratorThatWaitedLandsInTheFreedCell() throws {
        var g = gameAfterFirstMerge()
        for c in Board.allCoords where g.board[c] == nil { g.board[c] = .item(Item(chain: .stone, tier: 2)) }
        g.pendingGenerators = [.bakery]
        let model = try makeModel(g)
        model.handOver(try XCTUnwrap(model.state.orders.open.first).id)
        XCTAssertTrue(model.state.board.hasGenerator(.bakery))
        XCTAssertEqual(model.notice?.text, "The Flour sack has arrived.")
    }

    // MARK: The cards

    func testTappingACardSaysItsLineAtOnce() throws {
        let model = try makeModel(gameAfterFirstMerge())
        model.dismissNotice(id: try XCTUnwrap(model.notice?.id))
        model.tapOrder(try XCTUnwrap(model.state.orders.open.first).id)
        XCTAssertEqual(model.notice?.kind, .villager(.mavis))
        XCTAssertEqual(model.notice?.text, mavisLine)
    }

    func testAFillerOrderComesWithoutABanner() throws {
        var g = gameAfterFirstMerge()
        // The first cottage turns energy on.
        g.storage = Catalog.building(.cottage).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
        _ = g.placeBlueprint(.cottage, at: Coord(1, 6))
        for _ in 0..<4 { _ = g.addPart(fromStorage: 0, now: clock.now) }
        XCTAssertNotNil(g.energy)
        g.orders = OrderBook(nextID: 7, delivered: Set(Villager.allCases))
        let model = try makeModel(g)
        XCTAssertEqual(model.state.orders.open.map(\.kind), [.filler, .filler])
        XCTAssertNil(model.notice)
    }

    func testStartOverBringsFreshOrders() throws {
        let model = try makeModel(gameAfterFirstMerge())
        model.handOver(try XCTUnwrap(model.state.orders.open.first).id)
        model.newGame()
        XCTAssertFalse(model.ordersWait)
        XCTAssertTrue(model.state.orders.open.isEmpty, "a new game opens with no order before the first merge")
        XCTAssertTrue(model.state.orders.delivered.isEmpty)
    }
}
