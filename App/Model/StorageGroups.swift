import MergevaleCore

/// One storage slot on screen: every stored piece of one kind (spec 2B section 4.5).
struct StorageGroup: Equatable {
    let item: Item
    let count: Int
    /// The oldest piece of this kind in `GameState.storage`, the one a tap or drag takes.
    let firstIndex: Int
}

enum StorageGroups {
    /// Groups `storage` by kind, in the order each kind first arrived.
    static func make(_ storage: [Item]) -> [StorageGroup] {
        var order: [Item] = []
        var counts: [Item: Int] = [:]
        var first: [Item: Int] = [:]
        for (i, item) in storage.enumerated() {
            if counts[item] == nil {
                order.append(item)
                first[item] = i
            }
            counts[item, default: 0] += 1
        }
        return order.map { StorageGroup(item: $0, count: counts[$0]!, firstIndex: first[$0]!) }
    }
}
