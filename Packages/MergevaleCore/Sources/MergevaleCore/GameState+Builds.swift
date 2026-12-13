import Foundation

/// What a catch-up found (phase 3 spec section 4.3): the buildings a builder finished, in the order they finished, and
/// the milestones reached.
public struct TownNews: Equatable, Sendable {
    /// Building ids, earliest finish first.
    public var finished: [Int] = []
    public var milestones = MilestoneNews()

    public init() {}

    public var isEmpty: Bool { finished.isEmpty && milestones.isEmpty }
}

extension GameState {
    /// How many buildings can be built at the same time: one, and one more once the Town Hall is finished (phase 3 spec
    /// section 5.5). `catchUp(now:)` reads it again after each finish, so the second builder starts work at the moment the
    /// Town Hall finished, even when the app was closed then.
    public var builderCount: Int {
        let hasTownHall = town.buildings.contains { $0.kind == .townhall && $0.isFinished }
        return Economy.startingBuilders + (hasTownHall ? Economy.townHallBuilders : 0)
    }

    /// Buildings a builder is on now.
    public var buildersBusy: Int {
        town.buildings.filter { !$0.isFinished && $0.buildEndsAt != nil }.count
    }

    /// The earliest moment a build under way finishes, nil when none is under way. The app checks again then.
    public var nextBuildEnd: Date? {
        town.buildings.compactMap { $0.isFinished ? nil : $0.buildEndsAt }.min()
    }

    /// How long a builder takes for `building` if it starts now: its kind's build time, except the town's first cottage,
    /// which takes none so the first session still ends with a finished cottage (phase 3 spec section 4.2).
    public func buildSeconds(for building: Building) -> TimeInterval {
        building.kind == .cottage && finishedCottages == 0 ? 0 : building.spec.buildSeconds
    }

    /// Brings the town up to `now` (phase 3 spec section 4.2): every build that ended by `now` finishes at its own end
    /// moment, in time order; a builder that comes free starts the oldest waiting building at that same moment; then the
    /// milestones are checked. A finished building starts earning from its end moment, with its starting amount added.
    /// Nothing ever finishes before its end, so setting the clock back changes nothing.
    ///
    /// Safe to call any time; calling it twice with the same `now` finds nothing the second time. Every town action that
    /// takes `now` calls it first. A board tap does not, since its result cannot carry the news; the app catches up on its
    /// own when it opens, when it comes to the front and at each build end, and shows what it returns.
    @discardableResult
    public mutating func catchUp(now: Date) -> TownNews {
        var news = TownNews()
        // The moments at which a builder came free. Builders already free count from `now`: the only building that can
        // be waiting for one is a building whose last part just went in.
        var freeSince = Array(repeating: now, count: max(0, builderCount - buildersBusy))
        while true {
            let due = nextDueBuild(by: now)
            // Oldest id first. While the town holds one blueprint at a time, that is also the order the last parts went in.
            let waiting = town.buildings.indices
                .filter { town.buildings[$0].buildState == .waitingForBuilder }
                .min { town.buildings[$0].id < town.buildings[$1].id }
            // A start and a finish at the same moment: the finish goes first, so the build that starts sees it.
            if let w = waiting, let start = freeSince.min(), due.map({ start < $0.endsAt }) ?? true {
                freeSince.remove(at: freeSince.firstIndex(of: start)!)
                town.buildings[w].buildEndsAt = start.addingTimeInterval(buildSeconds(for: town.buildings[w]))
            } else if let (i, endsAt) = due {
                finishBuild(at: i, moment: endsAt)
                news.finished.append(town.buildings[i].id)
                let cameFree = builderCount - buildersBusy - freeSince.count
                freeSince += Array(repeating: endsAt, count: max(0, cameFree))
            } else {
                break
            }
        }
        news.milestones = reachMilestones(now: now)
        return news
    }

    /// The build under way that ends first, if it ends by `now`. Equal end moments go by id.
    private func nextDueBuild(by now: Date) -> (index: Int, endsAt: Date)? {
        town.buildings.indices
            .compactMap { i -> (index: Int, endsAt: Date)? in
                guard case .beingBuilt(let endsAt) = town.buildings[i].buildState, endsAt <= now else { return nil }
                return (i, endsAt)
            }
            .min { ($0.endsAt, town.buildings[$0.index].id) < ($1.endsAt, town.buildings[$1.index].id) }
    }

    private mutating func finishBuild(at i: Int, moment: Date) {
        town.buildings[i].isFinished = true
        town.buildings[i].buildEndsAt = nil
        town.buildings[i].bubble = town.buildings[i].spec.startingAmount
        town.buildings[i].earningSince = moment
    }
}
