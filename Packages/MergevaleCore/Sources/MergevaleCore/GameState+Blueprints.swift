/// Where a blueprint stands for the Build menu (spec 2B section 4.4).
public enum BlueprintStatus: Equatable, Sendable {
    /// It can be placed now.
    case ready
    /// Not owned yet: free at `cottagesNeeded` finished cottages, or `price` coins now.
    case toGet(price: Int, cottagesNeeded: Int, cottagesFinished: Int)
    /// A one-per-town building that is already in the town, as a blueprint or finished.
    case alreadyInTown
}

public enum BlueprintBuyResult: Equatable, Sendable {
    case bought
    /// Owned already, or a blueprint that is never bought (the cottage). Nothing changed.
    case alreadyOwned
    case notEnoughCoins(price: Int)
}

extension GameState {
    /// True when the player may use the blueprint: the cottage always, others once earned or bought.
    public func owns(_ kind: BuildingKind) -> Bool {
        Catalog.unlock(kind) == nil || ownedBlueprints.contains(kind)
    }

    public func blueprintStatus(_ kind: BuildingKind) -> BlueprintStatus {
        if Catalog.isOnePerTown(kind), town.buildings.contains(where: { $0.kind == kind }) {
            return .alreadyInTown
        }
        if owns(kind) {
            return .ready
        }
        let unlock = Catalog.unlock(kind)!
        return .toGet(price: unlock.price, cottagesNeeded: unlock.cottagesNeeded, cottagesFinished: finishedCottages)
    }

    /// Buys blueprint `kind` for its price. It stays owned for good.
    public mutating func buyBlueprint(_ kind: BuildingKind) -> BlueprintBuyResult {
        guard !owns(kind), let unlock = Catalog.unlock(kind) else { return .alreadyOwned }
        guard coins >= unlock.price else { return .notEnoughCoins(price: unlock.price) }
        coins -= unlock.price
        ownedBlueprints.insert(kind)
        return .bought
    }
}
