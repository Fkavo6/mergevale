import Foundation
import MergevaleCore
import XCTest

/// Making, matching and handing over orders (phase 5 spec sections 3, 3.1 and 5.1).
final class OrderTests: XCTestCase {
    private let t0 = Date(timeIntervalSinceReferenceDate: 800_000_000)
    private let plank = Item(chain: .lumber, tier: 2)

    /// A game with this many finished cottages and its milestones handed out (energy, generators).
    private func game(cottages: Int, parkBeds: Int = 0, delivered: Set<Villager> = [], topPiece: Bool = true) -> GameState {
        var g = GameState.newGame()
        let kinds = Array(repeating: BuildingKind.cottage, count: cottages)
            + Array(repeating: BuildingKind.parkbed, count: parkBeds)
        for (i, kind) in kinds.enumerated() {
            var b = Building(id: i + 1, kind: kind, origin: Coord(0, 0))
            b.isFinished = true
            g.town.buildings.append(b)
        }
        g.town.nextBuildingID = kinds.count + 1
        if topPiece { g.discovered.insert(Item(chain: .lumber, tier: 6)) }
        g.orders = OrderBook(delivered: delivered)
        g.catchUp(now: t0)
        return g
    }

    private func refreshed(_ g: GameState, seed: UInt64 = 1) -> GameState {
        var copy = g
        var rng = SeededRNG(seed: seed)
        copy.refreshOrders(rng: &rng)
        return copy
    }

    private func cards(_ g: GameState) -> [String] {
        g.orders.open.map { "\($0.villager.firstName) \($0.item.name) \($0.coins) \($0.kind.rawValue)" }
    }

    // MARK: Story orders

    func testNoOrderBeforeTheFirstMergeThenMavisThenTansy() {
        var g = refreshed(GameState.newGame())
        XCTAssertEqual(cards(g), [])
        g.move(from: Coord(2, 4), to: Coord(4, 4))
        g = refreshed(g)
        XCTAssertEqual(cards(g), ["Mavis Plank 2 story"])
        XCTAssertEqual(g.deliver(g.orders.open[0].id), .delivered(
            Order(id: 1, villager: .mavis, item: plank, coins: 2, kind: .story), from: Coord(4, 4)
        ))
        XCTAssertEqual(g.coins, 2)
        XCTAssertNil(g.board[Coord(4, 4)])
        XCTAssertEqual(cards(g), [], "the next card comes with the next refresh")
        g = refreshed(g)
        XCTAssertEqual(cards(g), ["Tansy Twig 1 story"])
        XCTAssertEqual(g.orders.open[0].id, 2, "numbers are never used twice")
    }

    func testAnOldTownGetsItsStoryOrdersInTheVillagersOrder() {
        var g = refreshed(game(cottages: 3))
        XCTAssertEqual(cards(g), ["Mavis Plank 2 story", "Otto Pebble 1 story"])
        g.orders = OrderBook(delivered: [.mavis, .otto])
        XCTAssertEqual(cards(refreshed(g)), ["Tansy Twig 1 story", "Ada Wheat 1 story"])
        g.orders = OrderBook(delivered: [.mavis, .otto, .tansy, .ada])
        XCTAssertEqual(cards(refreshed(g)), ["Len Board stack 4 story", "Bryn Bud 1 story"])
    }

    func testAdaWaitsForTheFlourSackToLand() {
        var g = game(cottages: 1, delivered: [.mavis, .tansy, .otto])
        for c in Board.allCoords where g.board[c] == .generator(Generator(chain: .bakery)) { g.board[c] = nil }
        g.pendingGenerators = [.bakery]
        XCTAssertFalse(cards(refreshed(g)).contains("Ada Wheat 1 story"))
        g.landPendingGenerators()
        XCTAssertEqual(cards(refreshed(g)).first, "Ada Wheat 1 story")
    }

    func testBrynWaitsForTheFlowerBasketToLand() {
        var g = game(cottages: 3, delivered: [.mavis, .tansy, .otto, .ada, .len])
        for c in Board.allCoords where g.board[c] == .generator(Generator(chain: .garden)) { g.board[c] = nil }
        g.pendingGenerators = [.garden]
        XCTAssertTrue(g.isInTown(.bryn))
        XCTAssertFalse(cards(refreshed(g)).contains("Bryn Bud 1 story"))
        g.landPendingGenerators()
        XCTAssertEqual(cards(refreshed(g)).first, "Bryn Bud 1 story")
    }

    func testAStoryOrderTakesTheFirstCardAndKeepsItsNumber() {
        let everyoneElse = Set(Villager.allCases).subtracting([.len])
        var g = refreshed(game(cottages: 1, delivered: everyoneElse))
        let fillers = g.orders.open
        XCTAssertEqual(fillers.map(\.kind), [.filler, .filler])
        var second = Building(id: 2, kind: .cottage, origin: Coord(2, 0))
        second.isFinished = true
        g.town.buildings.append(second)
        g = refreshed(g)
        XCTAssertEqual(g.orders.open.first?.villager, .len)
        XCTAssertEqual(g.orders.open.first?.kind, .story)
        let len = g.orders.open[0].id
        XCTAssertEqual(refreshed(g).orders.open.first?.id, len)
    }

    // MARK: Filler orders

    func testNoFillerOrderBeforeEnergy() {
        var g = GameState.newGame()
        g.orders = OrderBook(delivered: Set(Villager.allCases))
        XCTAssertEqual(refreshed(g).orders.open, [])
    }

    func testFillersKeepEveryRuleAtEachLevel() {
        for (cottages, beds, topTier) in [(1, 0, 3), (3, 0, 4), (3, 2, 5)] {
            let start = game(cottages: cottages, parkBeds: beds, delivered: Set(Villager.allCases))
            var tiers: Set<Int> = []
            var askers: Set<Villager> = []
            for seed in 1...200 {
                let g = refreshed(start, seed: UInt64(seed))
                let open = g.orders.open
                XCTAssertEqual(open.count, 2)
                XCTAssertNotEqual(open[0].villager, open[1].villager)
                XCTAssertNotEqual(open[0].item, open[1].item)
                for order in open {
                    XCTAssertEqual(order.kind, .filler)
                    XCTAssertTrue(g.isInTown(order.villager), "\(order.villager) is not in town")
                    XCTAssertTrue(order.villager.orderChains.contains(order.item.chain))
                    XCTAssertEqual(order.coins, 1 << (order.item.tier - 1))
                    tiers.insert(order.item.tier)
                    askers.insert(order.villager)
                }
            }
            XCTAssertEqual(tiers, Set(2...topTier), "\(cottages) cottages, \(beds) Park beds")
            XCTAssertEqual(askers, Set(Villager.allCases.filter(start.isInTown)), "everyone in town asks sometimes")
        }
    }

    func testARefreshWithNothingToChangeChangesNothing() {
        let g = refreshed(game(cottages: 3, delivered: Set(Villager.allCases)))
        var rng = SeededRNG(seed: 9)
        let before = rng.next()
        rng = SeededRNG(seed: 9)
        var again = g
        again.refreshOrders(rng: &rng)
        XCTAssertEqual(again, g)
        XCTAssertEqual(rng.next(), before, "no random number was drawn")
    }

    func testAFillerWithoutItsGeneratorIsSwapped() {
        var g = game(cottages: 1, delivered: Set(Villager.allCases))
        let loafless = Order(id: 1, villager: .ada, item: Item(chain: .bakery, tier: 2), coins: 2, kind: .filler)
        g.orders = OrderBook(open: [loafless], nextID: 2, delivered: Set(Villager.allCases))
        XCTAssertEqual(refreshed(g).orders.open.first, loafless)
        for c in Board.allCoords where g.board[c] == .generator(Generator(chain: .bakery)) { g.board[c] = nil }
        let swapped = refreshed(g).orders.open
        XCTAssertEqual(swapped.count, 2)
        XCTAssertFalse(swapped.contains { $0.item.chain == .bakery })
    }

    // MARK: Handing over

    func testHandingOverTakesTheFirstPieceInReadingOrderAndOnlyFromTheBoard() {
        var g = refreshed(game(cottages: 1))
        let mavis = g.orders.open[0]
        XCTAssertEqual(g.deliver(mavis.id), .pieceMissing)
        XCTAssertEqual(g.deliver(99), .noSuchOrder)
        g.board[Coord(5, 3)] = .item(plank)
        g.board[Coord(1, 5)] = .item(plank)
        XCTAssertEqual(g.deliver(mavis.id), .delivered(mavis, from: Coord(5, 3)), "the higher row goes first")
        XCTAssertEqual(g.board[Coord(1, 5)], .item(plank))
        XCTAssertTrue(g.orders.delivered.contains(.mavis))
        XCTAssertEqual(g.deliver(mavis.id), .noSuchOrder)
    }

    func testAFillerLeavesNoTickOnThePoster() {
        var g = refreshed(game(cottages: 1, delivered: [.mavis, .tansy, .otto, .ada]))
        let order = g.orders.open[0]
        XCTAssertEqual(order.kind, .filler)
        let before = g.orders.delivered
        g.board[Coord(0, 0)] = .item(order.item)
        XCTAssertEqual(g.deliver(order.id), .delivered(order, from: Coord(0, 0)))
        XCTAssertEqual(g.orders.delivered, before)
    }

    func testRewardsStayUnderTheShop() {
        XCTAssertEqual((1...5).map(Economy.orderReward), [1, 2, 4, 8, 16])
        for item in Shop.pieces {
            XCTAssertLessThan(Economy.orderReward(tier: item.tier), Shop.price(of: item, afterBuys: 0) ?? 0, item.name)
        }
    }
}
