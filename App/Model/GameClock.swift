import Foundation

/// The game clock (phase 4 spec section 5.1). Every timer runs on it instead of the phone's clock, so setting the phone's
/// clock forward does not finish builds or fill energy. Game time is the later of the last game time used and the best
/// estimate of real time, so it never goes back; when it got ahead of real time it stands still until real time catches
/// up. The best estimate, first that applies:
/// 1. the last web reading in this run, plus the time since restart that passed since it came;
/// 2. the estimate saved last time, plus the time since restart that passed since then, when the phone has not restarted
///    (same restart id, and the time since restart has not gone backwards);
/// 3. the phone's clock.
/// What it remembers sits in the settings store, not in the game save, so Start over keeps it.
@MainActor
final class GameClock {
    /// The page whose Date line gives the time: the studio's site (spec section 2.4). Every path answers with the line,
    /// even one with no page yet.
    static let timeURL = URL(string: "https://www.dunewaterstudio.com/mergevale/")!
    /// The least time between two web checks (spec section 3).
    static let checkGap: TimeInterval = 60

    /// The settings store keys. Times are seconds since the reference date.
    enum Key {
        static let gameTime = "clock.gameTime"
        static let estimate = "clock.estimate"
        static let estimateUptime = "clock.estimateUptime"
        static let restartID = "clock.restartID"
    }

    private let boot: BootClock
    private let web: WebTimeReader
    private let store: KeyValueStore
    private let phoneClock: () -> Date
    /// The last web reading in this run and the time since restart when it came. A restart ends the run, so both belong to
    /// the same start of the phone.
    private var reading: (date: Date, uptime: TimeInterval)?
    /// The time since restart when the last web check began, for the once a minute limit.
    private var lastCheck: TimeInterval?

    init(boot: BootClock, web: WebTimeReader, store: KeyValueStore, phoneClock: @escaping () -> Date = { Date() }) {
        self.boot = boot
        self.web = web
        self.store = store
        self.phoneClock = phoneClock
    }

    /// The clock the app runs on: the real phone, the studio's site and the phone's settings.
    static func live() -> GameClock {
        GameClock(boot: SystemBootClock(), web: HTTPDateReader(), store: UserDefaults.standard)
    }

    /// Game time now. It is remembered with the estimate it came from, so the next call and the next launch go on from
    /// here.
    func now() -> Date {
        let uptime = boot.uptime()
        let restartID = boot.restartID()
        let estimate = bestEstimate(uptime: uptime, restartID: restartID)
        let game = savedDate(Key.gameTime).map { max($0, estimate) } ?? estimate
        store.set(game.timeIntervalSinceReferenceDate, forKey: Key.gameTime)
        store.set(estimate.timeIntervalSinceReferenceDate, forKey: Key.estimate)
        store.set(uptime, forKey: Key.estimateUptime)
        store.set(restartID, forKey: Key.restartID)
        return game
    }

    /// Reads the time from the web, at most once a minute. True when a reading came in, so the game can catch up to it. A
    /// failure is silent: the clock goes on as before.
    @discardableResult
    func checkWebTime() async -> Bool {
        let started = boot.uptime()
        if let lastCheck, started - lastCheck < Self.checkGap {
            return false
        }
        lastCheck = started
        guard let date = await web.readTime(from: Self.timeURL) else { return false }
        reading = (date, boot.uptime())
        return true
    }

    /// The best estimate of real time (see the type's comment). A saved estimate is trusted only with a restart id to
    /// compare: with none, the phone's clock is used until a web reading comes.
    private func bestEstimate(uptime: TimeInterval, restartID: String?) -> Date {
        if let reading, uptime >= reading.uptime {
            return reading.date.addingTimeInterval(uptime - reading.uptime)
        }
        if let saved = savedDate(Key.estimate),
           let savedUptime = store.object(forKey: Key.estimateUptime) as? Double,
           uptime >= savedUptime,
           let restartID,
           store.object(forKey: Key.restartID) as? String == restartID {
            return saved.addingTimeInterval(uptime - savedUptime)
        }
        return phoneClock()
    }

    private func savedDate(_ key: String) -> Date? {
        (store.object(forKey: key) as? Double).map(Date.init(timeIntervalSinceReferenceDate:))
    }
}
