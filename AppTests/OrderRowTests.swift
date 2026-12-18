import MergevaleCore
import SwiftUI
import UIKit
import XCTest
@testable import Mergevale

/// The row above the board (phase 5 spec section 5.1): it keeps one height whatever it shows, and never more than the hint
/// panel it replaced, because its height decides how much room the board keeps.
@MainActor
final class OrderRowTests: XCTestCase {
    private var folder: URL!
    private let twig = Item(chain: .lumber, tier: 1)
    private let plank = Item(chain: .lumber, tier: 2)
    private let foundation = Item(chain: .stone, tier: 6)

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: folder)
    }

    // MARK: Helpers

    /// A new game with a Stone foundation (the longest top piece name) at (1, 1), a Plank at (6, 6), every scene seen, and
    /// `open` as its orders.
    private func makeModel(open: [Order], storyOn: Bool = false) throws -> GameModel {
        var g = GameState.newGame()
        g.story.seen = Set(StoryScene.allCases)
        g.board[Coord(1, 1)] = .item(foundation)
        g.board[Coord(6, 6)] = .item(plank)
        g.orders = OrderBook(open: open, nextID: 3)
        let url = folder.appendingPathComponent("save.json")
        try JSONEncoder().encode(g).write(to: url)
        let model = GameModel(saveURL: url)
        if storyOn { model.beginStory() }
        return model
    }

    private var mavis: Order { Order(id: 1, villager: .mavis, item: plank, coins: 2, kind: .story) }
    private var otto: Order {
        Order(id: 2, villager: .otto, item: Item(chain: .roofing, tier: 5), coins: 16, kind: .filler)
    }

    /// The row's height in a column `width` points wide: 358 on the iPhone 17e, 343 on the narrowest phone.
    private func height(_ model: GameModel, _ size: DynamicTypeSize, width: CGFloat = 358) -> CGFloat {
        let host = UIHostingController(
            rootView: OrderRow(model: model, openPoster: {}).environment(\.dynamicTypeSize, size)
        )
        return host.sizeThatFits(in: CGSize(width: width, height: 2000)).height
    }

    // MARK: Height

    func testTheRowKeepsOneHeightWhateverItShows() throws {
        let models = try [[], [mavis], [mavis, otto]].map { try makeModel(open: $0) }
        let picked = try makeModel(open: [mavis, otto])
        picked.tapCell(Coord(1, 1))
        XCTAssertTrue(picked.canSendSelected)
        for size in [DynamicTypeSize.xSmall, .large, .xxxLarge, .accessibility5] {
            for width in [343.0, 358] {
                let alone = height(models[0], size, width: width)
                for model in models.dropFirst() + [picked] {
                    XCTAssertEqual(height(model, size, width: width), alone, accuracy: 0.5, "\(size) at \(width)")
                }
            }
        }
    }

    /// The hint panel was 74.7 points tall at the standard text size and 93.3 from xxxLarge on (358 points wide, measured
    /// 2026-12-18 before it went).
    func testTheRowTakesNoMoreRoomThanTheHintPanelDid() throws {
        let model = try makeModel(open: [mavis, otto])
        XCTAssertEqual(height(model, .large), 74.7, accuracy: 0.5)
        for size in [DynamicTypeSize.xxxLarge, .accessibility1, .accessibility3, .accessibility5] {
            XCTAssertLessThanOrEqual(height(model, size), 93.4, "\(size) takes the board's room")
            XCTAssertGreaterThanOrEqual(height(model, size), 74.7)
        }
    }

    // MARK: Places

    func testTheRowKeepsTheEmptyPlaceUntilTheNextOrderComes() {
        XCTAssertEqual(OrderRow.places([], isSending: false), [])
        XCTAssertEqual(OrderRow.places([mavis, otto], isSending: false).map(\.id), [1, 2])
        XCTAssertEqual(OrderRow.places([nil, otto], isSending: false).map(\.order), [nil, otto], "Otto's card stays put")
        XCTAssertEqual(OrderRow.places([nil, nil], isSending: false).map(\.id), [-1, -2], "each place has its own number")
        XCTAssertEqual(OrderRow.places([mavis, otto], isSending: true), [], "Send to town needs the whole row")
    }

    // MARK: Words

    func testVoiceOverReadsTheOrderWithItsLineAndCoins() {
        let line = StoryText.chapter1.line(for: mavis)
        XCTAssertEqual(
            OrderCard.spoken(mavis, line: line, isReady: false),
            "Mavis Trot: One Plank, please. The innkeeper's reply shelf has given way again. Pays 2 coins."
        )
        XCTAssertTrue(OrderCard.spoken(mavis, line: line, isReady: true).hasSuffix("Pays 2 coins. A Plank is on the board."))
        let pebble = Order(id: 4, villager: .otto, item: Item(chain: .stone, tier: 1), coins: 1, kind: .story)
        XCTAssertTrue(OrderCard.spoken(pebble, line: "One Pebble, please.", isReady: false).hasSuffix("Pays 1 coin."))
        XCTAssertEqual(OrderRow.handedOver(mavis), "Mavis has the Plank. 2 coins.")
    }

    // MARK: The tick

    func testALineThatJustBecameTrueTicksOnce() {
        XCTAssertNil(GoalCard.newlyTrue([.bakersCottage], movedPast: nil), "nothing ticks before the card is up")
        XCTAssertNil(GoalCard.newlyTrue([.bakersCottage], movedPast: [.bakersCottage]))
        XCTAssertEqual(GoalCard.newlyTrue([.bakersCottage, .shopCottage], movedPast: [.bakersCottage]), .shopCottage)
        XCTAssertEqual(GoalCard.newlyTrue([.townHall, .bell], movedPast: []), .townHall, "both tick, one after the other")
    }

    // MARK: The board

    func testOnlyThePieceAHandOverWouldTakeGlows() throws {
        let model = try makeModel(open: [mavis, otto])
        XCTAssertEqual(model.wantedCells, [Coord(6, 6): .mavis])
        model.drop(from: Coord(6, 6), to: Coord(0, 0))
        XCTAssertEqual(model.wantedCells, [Coord(0, 0): .mavis])
    }
}
