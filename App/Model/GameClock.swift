import Foundation
import os

/// The game clock (phase 4 spec section 5.1). Every timer runs on it instead of the phone's clock, so setting the phone's
/// clock forward does not finish builds or fill energy. Game time is the later of the last game time used and the best
/// estimate of real time, so it never goes back; when it got ahead of real time it stands still until real time catches
/// up. The best estimate, first that applies:
/// 1. the last web reading in this run, plus the time since restart that passed since it came;
/// 2. the estimate saved last time, plus the time since restart that passed since then, when the phone has not restarted
///    (same restart id, and the time since restart has not gone backwards; with no restart id to read, the time since
///    restart going backwards is the only sign, and a restart it misses leaves the estimate behind real time, never ahead,
///    until the next web reading);
/// 3. the phone's clock.
/// After a restart the phone's clock may have been changed, so until the first web check of this run answers or fails,
/// game time holds at the last game time used instead of taking the phone's clock (the check gives up after 5 seconds).
/// Otherwise the catch-up when the app opens would read a clock pushed forward and keep it, even online.
/// What it remembers sits in the settings store, not in the game save, so Start over keeps it.
@MainActor
final class GameClock {
    /// The page whose Date line gives the time: the studio's site (spec section 2.4). Every path answers with the line,
    /// even one with no page yet.
    static let timeURL = URL(string: "https://www.dunewaterstudio.com/mergevale/")!
    /// The least time between two web checks (spec section 3).
    static let checkGap: TimeInterval = 60
    /// A web answer that took longer than this is not used: the app was most likely paused while it waited, so its time
    /// cannot be matched to a moment.
    static let longestWait: TimeInterval = 10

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
    /// True once the first web check of this run has answered or failed. Until then a clock with nothing better than the
    /// phone's clock holds still.
    private var firstCheckDone = false
    /// True when `now()` held still for want of a web check, so the check's end, even a failed one, lets the game catch up.
    private var held = false
    /// The restart id, read once: it cannot change while the app runs.
    private lazy var startID: String? = boot.restartID()

    init(boot: BootClock, web: WebTimeReader, store: KeyValueStore, phoneClock: @escaping () -> Date = { Date() }) {
        self.boot = boot
        self.web = web
        self.store = store
        self.phoneClock = phoneClock
    }

    /// The clock the app runs on: the real phone, the studio's site and the phone's settings.
    static func live() -> GameClock {
        let boot = SystemBootClock()
        // Whether a real phone lets the app read its restart id is only known on a device: one line in the phone's log
        // (Console, subsystem com.dunewaterstudio.mergevale) says so. It holds no player data.
        Logger(subsystem: "com.dunewaterstudio.mergevale", category: "clock")
            .info("Restart id readable: \(boot.restartID() != nil, privacy: .public)")
        return GameClock(boot: boot, web: HTTPDateReader(), store: UserDefaults.standard)
    }

    /// Game time now. It is remembered with the estimate it came from, so the next call and the next launch go on from
    /// here.
    func now() -> Date {
        let uptime = boot.uptime()
        let restartID = startID
        let saved = savedDate(Key.gameTime)
        let estimate: Date
        if let trusted = trustedEstimate(uptime: uptime, restartID: restartID) {
            estimate = trusted
        } else if !firstCheckDone, let saved {
            // Nothing to go on but the phone's clock, which a restart may have changed: hold until the web check ends.
            // Nothing is remembered, so the hold cannot become a saved estimate.
            held = true
            return saved
        } else {
            estimate = phoneClock()
        }
        let game = saved.map { max($0, estimate) } ?? estimate
        store.set(game.timeIntervalSinceReferenceDate, forKey: Key.gameTime)
        store.set(estimate.timeIntervalSinceReferenceDate, forKey: Key.estimate)
        store.set(uptime, forKey: Key.estimateUptime)
        store.set(restartID, forKey: Key.restartID)
        return game
    }

    /// Reads the time from the web, at most once a minute. True when the game should catch up: a reading came in, or the
    /// first check failed while game time was holding still (it now goes on from the phone's clock). A failure is
    /// otherwise silent: the clock goes on as before. The reading is matched to the middle of the wait, and an answer that
    /// took longer than `longestWait` is not used.
    @discardableResult
    func checkWebTime() async -> Bool {
        let started = boot.uptime()
        if let lastCheck, started - lastCheck < Self.checkGap {
            return false
        }
        lastCheck = started
        let date = await web.readTime(from: Self.timeURL)
        let ended = boot.uptime()
        firstCheckDone = true
        let wasHeld = held
        held = false
        guard let date, ended >= started, ended - started <= Self.longestWait else { return wasHeld }
        reading = (date, (started + ended) / 2)
        return true
    }

    /// Rules 1 and 2 of the best estimate (see the type's comment), nil when neither applies.
    private func trustedEstimate(uptime: TimeInterval, restartID: String?) -> Date? {
        if let reading, uptime >= reading.uptime {
            return reading.date.addingTimeInterval(uptime - reading.uptime)
        }
        guard let saved = savedDate(Key.estimate),
              let savedUptime = store.object(forKey: Key.estimateUptime) as? Double,
              uptime >= savedUptime,
              store.object(forKey: Key.restartID) as? String == restartID else { return nil }
        return saved.addingTimeInterval(uptime - savedUptime)
    }

    private func savedDate(_ key: String) -> Date? {
        (store.object(forKey: key) as? Double).map(Date.init(timeIntervalSinceReferenceDate:))
    }
}
