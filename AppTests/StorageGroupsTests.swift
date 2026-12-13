import MergevaleCore
import XCTest
@testable import Mergevale

final class StorageGroupsTests: XCTestCase {
    let wall = Item(chain: .lumber, tier: 6)
    let roof = Item(chain: .roofing, tier: 6)
    let oven = Item(chain: .bakery, tier: 6)

    func testPiecesGroupByKindInFirstArrivalOrderWithTheOldestIndex() {
        let groups = StorageGroups.make([wall, roof, wall, oven, roof, wall])
        XCTAssertEqual(groups, [
            StorageGroup(item: wall, count: 3, firstIndex: 0),
            StorageGroup(item: roof, count: 2, firstIndex: 1),
            StorageGroup(item: oven, count: 1, firstIndex: 3),
        ])
    }

    func testEmptyStorageHasNoGroups() {
        XCTAssertEqual(StorageGroups.make([]), [])
    }
}
