import Foundation

/// The time left on a build, for the chip, the banner and VoiceOver (phase 3 spec section 4.4).
enum BuildTime {
    /// "under 1 min", "14 min", "1 h", "1 h 5 min".
    static func short(_ seconds: TimeInterval) -> String {
        guard let (h, m) = hoursAndMinutes(seconds) else { return "under 1 min" }
        switch (h, m) {
        case (0, _): return "\(m) min"
        case (_, 0): return "\(h) h"
        default: return "\(h) h \(m) min"
        }
    }

    /// "under 1 minute", "1 minute", "14 minutes", "1 hour", "1 hour 5 minutes", "4 hours".
    static func spoken(_ seconds: TimeInterval) -> String {
        guard let (h, m) = hoursAndMinutes(seconds) else { return "under 1 minute" }
        let hours = h == 1 ? "1 hour" : "\(h) hours"
        let minutes = m == 1 ? "1 minute" : "\(m) minutes"
        switch (h, m) {
        case (0, _): return minutes
        case (_, 0): return hours
        default: return "\(hours) \(minutes)"
        }
    }

    /// Whole hours and minutes, rounded up to the minute; nil under a minute. The minutes are capped before any whole
    /// number is made, so a bad saved time cannot crash.
    private static func hoursAndMinutes(_ seconds: TimeInterval) -> (Int, Int)? {
        guard seconds >= 60 else { return nil }
        let minutes = Int(min((seconds / 60).rounded(.up), 99_999))
        return (minutes / 60, minutes % 60)
    }
}
