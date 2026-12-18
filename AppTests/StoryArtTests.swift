import MergevaleCore
import SwiftUI
import UIKit
import XCTest
@testable import Mergevale

/// The story pictures, their names, and what shows without them (phase 5 spec section 9.2).
@MainActor
final class StoryArtTests: XCTestCase {
    func testEveryStoryPictureHasItsOwnName() {
        XCTAssertEqual(ArtNames.portrait(.mavis), "villager-mavis")
        XCTAssertEqual(ArtNames.head(.bryn, .worried), "villager-bryn-worried")
        XCTAssertEqual(ArtNames.storyPlace(.meadow), "scene-crossroads")
        XCTAssertEqual(ArtNames.storyPlace(.townHall), "scene-townhall-steps")
        XCTAssertEqual(ArtNames.story.count, 28, "six villagers with a figure and three faces, two places and two papers")
        XCTAssertEqual(Set(ArtNames.story).count, 28)
        XCTAssertTrue(Set(ArtNames.story).isDisjoint(with: SceneKind.allCases.map(ArtNames.scene)))
    }

    /// The drafts are in the build only on a Mac that has them, so without any this is skipped, not failed. With some, all
    /// must be there: a missing one would show a letter beside finished pictures.
    func testAllOrNoneOfTheStoryPicturesAreBundled() throws {
        let missing = ArtNames.story.filter { UIImage(named: $0) == nil }
        try XCTSkipIf(missing.count == ArtNames.story.count, "This build has no story art (tools/art/draft_catalog.py)")
        XCTAssertEqual(missing, [])
    }

    func testEachVillagerHasTheirOwnTint() {
        let tints = Villager.allCases.map { UIColor(Palette.villagerTint($0)) }
        XCTAssertEqual(Set(tints).count, Villager.allCases.count)
    }

    func testAVillagersLineStaysLongerThanANoticeOfTheSameLength() {
        let text = "One Plank, please. The innkeeper's reply shelf has given way again."
        let line = Notice(id: 1, kind: .villager(.mavis), text: text)
        let news = Notice(id: 2, kind: .townNews, text: text)
        XCTAssertEqual(GameModel.noticeSeconds(for: news), GameModel.noticeSeconds(for: text))
        XCTAssertEqual(GameModel.noticeSeconds(for: line), GameModel.noticeSeconds(for: text) + 2)
    }

    func testLenKeepsTheShopFromTheSecondCottageOn() {
        var g = GameState.newGame()
        XCTAssertNil(ShopSheet.keeper(in: g))
        let now = Date(timeIntervalSince1970: 3_000_000)
        for (n, x) in [1, 4].enumerated() {
            g.storage = Catalog.building(.cottage).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
            _ = g.placeBlueprint(.cottage, at: Coord(x, 6))
            for _ in 0..<4 { _ = g.addPart(fromStorage: 0, now: now) }
            if n == 0 { XCTAssertNil(ShopSheet.keeper(in: g)) }
        }
        XCTAssertNil(ShopSheet.keeper(in: g), "the second cottage is still being built")
        g.catchUp(now: now.addingTimeInterval(901))
        XCTAssertEqual(ShopSheet.keeper(in: g), .len)
    }
}
