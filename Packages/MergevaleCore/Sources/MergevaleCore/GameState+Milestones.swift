import Foundation

/// What reaching a milestone just did (spec 2B sections 4.1 and 4.4, phase 3 spec section 5.3), for the banner.
public struct MilestoneNews: Equatable, Sendable {
    /// Town levels just reached, lowest first. Two when one catch-up crosses both.
    public var levels: [Int] = []
    /// Generators that arrived and found a cell, in landing order.
    public var landed: [GeneratorLanding] = []
    /// Generators that arrived but wait for a free cell.
    public var waiting: [ChainID] = []
    /// Blueprints that just became free to build.
    public var unlocked: [BuildingKind] = []
    /// Energy just turned on, with the first finished cottage (phase 4 spec section 4.1).
    public var energyStarted = false
    /// A new level just filled energy that was already on.
    public var energyRefilled = false

    public init() {}

    public var isEmpty: Bool {
        levels.isEmpty && landed.isEmpty && waiting.isEmpty && unlocked.isEmpty && !energyStarted && !energyRefilled
    }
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

    /// Hands out what the town has earned so far: each town level reached since the last call (phase 3 spec section 5.3),
    /// energy, full, once a cottage is finished, and a full bar on each new level when energy was already on (phase 4 spec
    /// section 4.1), the Flour sack once a cottage is finished, the Flower basket at level 2, and each blueprint whose
    /// level is reached (the Warehouse at 2, the Town Hall at 3). Safe to call any time; a milestone already reached does
    /// nothing. Called at the end of every `catchUp(now:)`.
    @discardableResult
    public mutating func reachMilestones(now: Date) -> MilestoneNews {
        var news = MilestoneNews()
        let level = townLevel.level
        if level > levelReached {
            news.levels = Array((levelReached + 1)...level)
            levelReached = level
        }
        if energy != nil {
            if !news.levels.isEmpty {
                energy?.fill(at: now)
                news.energyRefilled = true
            }
        } else if finishedCottages >= 1 {
            energy = Energy.full(at: now)
            news.energyStarted = true
        }
        if finishedCottages >= 1 {
            arrive(.bakery, news: &news)
        }
        if level >= Economy.flowerBasketLevel {
            arrive(.garden, news: &news)
        }
        for kind in Catalog.blueprintKinds {
            guard let unlock = Catalog.unlock(kind), !ownedBlueprints.contains(kind), level >= unlock.levelNeeded else {
                continue
            }
            ownedBlueprints.insert(kind)
            news.unlocked.append(kind)
        }
        return news
    }

    /// Sends the generator of `chain` to the board the first time: it lands in the empty cell nearest the Clay pit's start,
    /// or waits for a free cell, as the Flour sack always has.
    private mutating func arrive(_ chain: ChainID, news: inout MilestoneNews) {
        guard !hasGenerator(chain) else { return }
        pendingGenerators.append(chain)
        news.landed += landPendingGenerators()
        if !news.landed.contains(where: { $0.chain == chain }) {
            news.waiting.append(chain)
        }
    }
}
