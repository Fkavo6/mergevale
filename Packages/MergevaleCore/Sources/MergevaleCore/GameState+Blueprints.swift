/// Where a blueprint stands for the Build menu (spec 2B section 4.4).
public enum BlueprintStatus: Equatable, Sendable {
    /// Owned and not in the town yet; it can be placed once no other blueprint is waiting.
    case ready
    /// Not owned yet: free at town level `levelNeeded`, or `price` coins from level `buyableFromLevel`. `level` is the
    /// town's level now, so the menu offers the buy only when `level >= buyableFromLevel`.
    case toGet(price: Int, levelNeeded: Int, buyableFromLevel: Int, level: Int)
    /// A one-per-town building that is already in the town, as a blueprint or finished.
    case alreadyInTown
    /// The kind is not a blueprint at all (the oven, the Park bed): it has no place in the Build menu.
    case notABlueprint
}

public enum BlueprintBuyResult: Equatable, Sendable {
    case bought
    /// Owned already, or a kind that is never bought: the cottage, and the oven and the Park bed, which are not
    /// blueprints. Nothing changed.
    case alreadyOwned
    case notEnoughCoins(price: Int)
    /// The town is below the level from which it can be bought (the Town Hall before level 2). Nothing changed.
    case notYet(fromLevel: Int)
}

extension GameState {
    /// True when the player may use the blueprint: the cottage always, others once earned or bought. False for a kind
    /// that is not a blueprint (the oven and the Park bed).
    public func owns(_ kind: BuildingKind) -> Bool {
        Catalog.blueprintKinds.contains(kind) && (Catalog.unlock(kind) == nil || ownedBlueprints.contains(kind))
    }

    public func blueprintStatus(_ kind: BuildingKind) -> BlueprintStatus {
        guard Catalog.blueprintKinds.contains(kind) else { return .notABlueprint }
        if Catalog.isOnePerTown(kind), town.buildings.contains(where: { $0.kind == kind }) {
            return .alreadyInTown
        }
        guard let unlock = Catalog.unlock(kind), !ownedBlueprints.contains(kind) else { return .ready }
        return .toGet(
            price: unlock.price, levelNeeded: unlock.levelNeeded, buyableFromLevel: unlock.buyableFromLevel, level: townLevel.level
        )
    }

    /// Buys blueprint `kind` for its price, once the town has reached the level it can be bought from. It stays owned for
    /// good.
    public mutating func buyBlueprint(_ kind: BuildingKind) -> BlueprintBuyResult {
        guard !owns(kind), let unlock = Catalog.unlock(kind) else { return .alreadyOwned }
        guard townLevel.level >= unlock.buyableFromLevel else { return .notYet(fromLevel: unlock.buyableFromLevel) }
        guard coins >= unlock.price else { return .notEnoughCoins(price: unlock.price) }
        coins -= unlock.price
        ownedBlueprints.insert(kind)
        return .bought
    }
}
