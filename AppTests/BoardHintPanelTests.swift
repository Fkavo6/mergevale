import MergevaleCore
import SwiftUI
import UIKit
import XCTest
@testable import Mergevale

/// The hint panel above the board: its height decides how much room the board keeps.
@MainActor
final class BoardHintPanelTests: XCTestCase {
    private var folder: URL!

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: folder)
    }

    /// A new game plus a Stone foundation at (1,1), the longest top tier name.
    private func makeModel() throws -> GameModel {
        var g = GameState.newGame()
        g.board[Coord(1, 1)] = .item(Item(chain: .stone, tier: 6))
        let url = folder.appendingPathComponent("save.json")
        try JSONEncoder().encode(g).write(to: url)
        return GameModel(saveURL: url)
    }

    /// The panel's height on the iPhone 17e, where the board column is 358 points wide.
    private func height(_ model: GameModel, _ size: DynamicTypeSize) -> CGFloat {
        let host = UIHostingController(rootView: BoardHintPanel(model: model).environment(\.dynamicTypeSize, size))
        return host.sizeThatFits(in: CGSize(width: 358, height: 2000)).height
    }

    func testThePanelStopsGrowingAtTheFirstAccessibilitySize() throws {
        let model = try makeModel()
        let first = height(model, .accessibility1)
        for size in [DynamicTypeSize.accessibility3, .accessibility5] {
            XCTAssertEqual(height(model, size), first, accuracy: 0.5, "\(size) takes the board's room")
        }
    }

    func testThePanelKeepsOneHeightWhateverIsPicked() throws {
        let model = try makeModel()
        for size in [DynamicTypeSize.large, .xxxLarge, .accessibility5] {
            let rest = height(model, size)
            model.tapCell(Coord(2, 4))
            XCTAssertNotNil(model.selected)
            XCTAssertEqual(height(model, size), rest, accuracy: 0.5, "a Twig picked, \(size)")
            model.tapCell(Coord(2, 4))
            model.tapCell(Coord(1, 1))
            XCTAssertTrue(model.canSendSelected)
            XCTAssertEqual(height(model, size), rest, accuracy: 0.5, "a top tier piece picked, \(size)")
            model.tapCell(Coord(1, 1))
            XCTAssertNil(model.selected)
        }
    }
}
