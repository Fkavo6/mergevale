import Foundation

/// Energy (phase 4 spec section 4.1): each generator tap uses 1, and 1 comes back every `secondsPerPoint` up to `cap`.
///
/// - Points are whole. Time already spent toward the next point is kept, as with cottage coins.
/// - Time at the cap is not banked: a full bar restarts its count at `now`.
/// - `countedSince` never moves back, so setting the phone clock back gains nothing.
public struct Energy: Hashable, Codable, Sendable {
    /// The most energy there can be.
    public static let cap = 100
    /// Seconds for 1 point to come back.
    public static let secondsPerPoint: TimeInterval = 120

    /// From 0 to `cap`.
    public private(set) var points: Int
    /// The moment refill was counted up to. Below the cap, the next point comes `secondsPerPoint` after it.
    public private(set) var countedSince: Date

    /// Points outside 0 to `cap` are held in range: the cap is a number to tune, so a strange amount is not an error.
    public init(points: Int, countedSince: Date) {
        self.points = min(max(points, 0), Energy.cap)
        self.countedSince = countedSince
    }

    /// A full bar, counted from `moment`.
    public static func full(at moment: Date) -> Energy {
        Energy(points: cap, countedSince: moment)
    }

    public var isFull: Bool { points >= Energy.cap }

    /// Adds the points that came back from `countedSince` up to `now`. A `now` before `countedSince` changes nothing.
    public mutating func settle(now: Date) {
        guard now >= countedSince else { return }
        guard points < Energy.cap else {
            countedSince = now
            return
        }
        let elapsed = now.timeIntervalSince(countedSince)
        let room = Energy.cap - points
        if elapsed >= Double(room) * Energy.secondsPerPoint {
            points = Energy.cap
            countedSince = now
        } else {
            // Below the room left, so the whole number is small.
            let earned = Int((elapsed / Energy.secondsPerPoint).rounded(.down))
            points += earned
            countedSince = countedSince.addingTimeInterval(Double(earned) * Energy.secondsPerPoint)
        }
    }

    /// This energy as it stands at `now`, without changing it.
    public func settled(at now: Date) -> Energy {
        var copy = self
        copy.settle(now: now)
        return copy
    }

    /// Seconds from `now` until the next point comes back; nil when full.
    public func secondsToNext(at now: Date) -> TimeInterval? {
        let current = settled(at: now)
        guard !current.isFull else { return nil }
        return current.countedSince.addingTimeInterval(Energy.secondsPerPoint).timeIntervalSince(now)
    }

    /// Seconds from `now` until the bar is full; nil when full.
    public func secondsToFull(at now: Date) -> TimeInterval? {
        let current = settled(at: now)
        guard let next = current.secondsToNext(at: now) else { return nil }
        return next + Double(Energy.cap - current.points - 1) * Energy.secondsPerPoint
    }

    /// Uses 1 point at `now`, after counting what came back. Returns false, with nothing used, when there is none.
    public mutating func spend(now: Date) -> Bool {
        settle(now: now)
        guard points > 0 else { return false }
        points -= 1
        return true
    }

    /// Fills the bar at `now` (a new town level).
    public mutating func fill(at now: Date) {
        points = Energy.cap
        countedSince = max(countedSince, now)
    }

    private enum CodingKeys: String, CodingKey {
        case points, countedSince
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            points: try container.decode(Int.self, forKey: .points),
            countedSince: try container.decode(Date.self, forKey: .countedSince)
        )
    }
}
