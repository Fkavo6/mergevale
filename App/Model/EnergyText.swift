import Foundation
import MergevaleCore

/// Energy as the player sees it at one moment: the points, the seconds to the next point and to a full bar (both nil when
/// full).
struct EnergyReading: Equatable {
    let points: Int
    let nextIn: TimeInterval?
    let fullIn: TimeInterval?
}

/// Every energy sentence: the banners, VoiceOver and the milestone sentences (phase 4 spec sections 4.1 and 4.2).
enum EnergyText {
    /// The end of the first cottage's banner.
    static let started = "Energy is on: each tap uses 1, and 1 comes back every 2 min."
    /// Said right after "Town level N!" when energy was already on.
    static let refilled = "Energy refilled."

    /// The banner for a generator tap with no energy: "Out of energy. 1 more in 1 min 32 s."
    static func outOfEnergy(nextIn: TimeInterval) -> String {
        "Out of energy. 1 more in \(next(nextIn))."
    }

    /// The banner for a tap on the energy count: "Energy 57 of 100. Full in 1 h 26 min." or "Energy is full."
    static func banner(_ reading: EnergyReading) -> String {
        guard let fullIn = reading.fullIn else { return "Energy is full." }
        return "Energy \(reading.points) of \(Energy.cap). Full in \(BuildTime.short(fullIn))."
    }

    /// VoiceOver for the energy count: "Energy, 57 of 100, 1 more in 1 minute 32 seconds" or "Energy, full".
    static func spoken(_ reading: EnergyReading) -> String {
        guard let nextIn = reading.nextIn else { return "Energy, full" }
        return "Energy, \(reading.points) of \(Energy.cap), 1 more in \(nextSpoken(nextIn))"
    }

    /// The wait for the next point, usually at most 2 minutes: "1 min 32 s", "45 s", "2 min". Only after the clock was set
    /// back can it be an hour or more; then it reads like a build time, "24 h 2 min".
    static func next(_ seconds: TimeInterval) -> String {
        if seconds >= 3600 { return BuildTime.short(seconds) }
        let (m, s) = minutesAndSeconds(seconds)
        switch (m, s) {
        case (0, _): return "\(s) s"
        case (_, 0): return "\(m) min"
        default: return "\(m) min \(s) s"
        }
    }

    /// The same wait spoken: "1 minute 32 seconds", "1 second", "2 minutes", "24 hours 2 minutes".
    static func nextSpoken(_ seconds: TimeInterval) -> String {
        if seconds >= 3600 { return BuildTime.spoken(seconds) }
        let (m, s) = minutesAndSeconds(seconds)
        let minutes = m == 1 ? "1 minute" : "\(m) minutes"
        let secs = s == 1 ? "1 second" : "\(s) seconds"
        switch (m, s) {
        case (0, _): return secs
        case (_, 0): return minutes
        default: return "\(minutes) \(secs)"
        }
    }

    /// Whole minutes and seconds, rounded up to the second, at least 1 second. Not a number counts as 1 second, and the
    /// rest is capped before any whole number is made, so a strange time cannot crash.
    private static func minutesAndSeconds(_ seconds: TimeInterval) -> (Int, Int) {
        let safe = seconds.isNaN ? 1 : seconds
        let whole = Int(min(max(safe.rounded(.up), 1), 99_999))
        return (whole / 60, whole % 60)
    }
}
