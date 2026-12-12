/// What reaching a milestone just did (spec 2B sections 4.1 and 4.4), for the banner.
public struct MilestoneNews: Equatable, Sendable {
    /// Generators that arrived and found a cell, in landing order.
    public var landed: [GeneratorLanding] = []
    /// Generators that arrived but wait for a free cell.
    public var waiting: [ChainID] = []
    /// Blueprints that just became free to build.
    public var unlocked: [BuildingKind] = []

    public init() {}

    public var isEmpty: Bool { landed.isEmpty && waiting.isEmpty && unlocked.isEmpty }
}

extension GameState {
    /// Finished cottages in the town. Blueprints do not count.
    public var finishedCottages: Int {
        town.buildings.filter { $0.kind == .cottage && $0.isFinished }.count
    }

    /// True when the generator of `chain` is on the board or waiting for a cell. Generators never leave the board.
    public func hasGenerator(_ chain: ChainID) -> Bool {
        pendingGenerators.contains(chain) || board.cells.contains(.generator(Generator(chain: chain)))
    }

    /// Hands out what the town has earned so far: the Flour sack once a cottage is finished, and each blueprint whose
    /// cottage goal is reached. Safe to call any time; a milestone already reached does nothing. Called after a building
    /// is finished and after a save is read.
    @discardableResult
    public mutating func reachMilestones() -> MilestoneNews {
        var news = MilestoneNews()
        if finishedCottages >= 1, !hasGenerator(.bakery) {
            pendingGenerators.append(.bakery)
            news.landed = landPendingGenerators()
            if !news.landed.contains(where: { $0.chain == .bakery }) {
                news.waiting.append(.bakery)
            }
        }
        for kind in Catalog.blueprintKinds {
            guard let unlock = Catalog.unlock(kind), !ownedBlueprints.contains(kind),
                  finishedCottages >= unlock.cottagesNeeded else { continue }
            ownedBlueprints.insert(kind)
            news.unlocked.append(kind)
        }
        return news
    }
}
