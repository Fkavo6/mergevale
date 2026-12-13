import Foundation

extension Building {
    /// Adds what the building made from `earningSince` up to `now` to the bubble: coins for a cottage, baskets for an
    /// oven (spec 2A section 4.7, 2B section 4.2).
    ///
    /// - Amounts are whole. Time already spent toward the next one is kept.
    /// - Time at the cap makes nothing: a full bubble restarts the earning time at `now`.
    /// - Off the road it makes nothing, and that time is never paid later.
    /// - A `now` before `earningSince` (the phone clock was set back) changes nothing, so nothing is paid twice.
    /// - A building that makes nothing (the Warehouse) never changes.
    public mutating func settle(now: Date, onRoad: Bool) {
        guard isFinished, let since = earningSince, now >= since, let perUnit = spec.secondsPerUnit else { return }
        guard onRoad, bubble < spec.bubbleCap else {
            earningSince = now
            return
        }
        let elapsed = now.timeIntervalSince(since)
        let room = spec.bubbleCap - bubble
        if elapsed >= Double(room) * perUnit {
            bubble = spec.bubbleCap
            earningSince = now
        } else {
            // Below the room left, so the whole number is small.
            let earned = Int((elapsed / perUnit).rounded(.down))
            bubble += earned
            earningSince = since.addingTimeInterval(Double(earned) * perUnit)
        }
    }

    /// What the bubble would hold at `now` (coins or baskets), without changing anything.
    public func amountWaiting(at now: Date, onRoad: Bool) -> Int {
        var copy = self
        copy.settle(now: now, onRoad: onRoad)
        return copy.bubble
    }
}
