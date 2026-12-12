import Foundation

extension Building {
    /// Adds the coins earned from `earningSince` up to `now` to the bubble (spec section 4.7).
    ///
    /// - Coins are whole. Time already spent toward the next coin is kept.
    /// - Time at the cap earns nothing: a full bubble restarts the earning time at `now`.
    /// - Off the road it earns nothing, and that time is never paid later.
    /// - A `now` before `earningSince` (the phone clock was set back) changes nothing, so nothing is paid twice.
    public mutating func settle(now: Date, onRoad: Bool) {
        guard isFinished, let since = earningSince, now >= since else { return }
        guard onRoad, bubble < spec.bubbleCap else {
            earningSince = now
            return
        }
        let perCoin = spec.secondsPerCoin
        let earned = Int((now.timeIntervalSince(since) / perCoin).rounded(.down))
        let room = spec.bubbleCap - bubble
        if earned >= room {
            bubble = spec.bubbleCap
            earningSince = now
        } else {
            bubble += earned
            earningSince = since.addingTimeInterval(Double(earned) * perCoin)
        }
    }

    /// What the bubble would hold at `now`, without changing anything.
    public func coinsWaiting(at now: Date, onRoad: Bool) -> Int {
        var copy = self
        copy.settle(now: now, onRoad: onRoad)
        return copy.bubble
    }
}
