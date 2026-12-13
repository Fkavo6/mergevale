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
/// After a restart the phone's clock may have been changed, so game time holds at the last game time used instead of
/// taking the phone's clock, until a web reading comes in or the phone is found offline: `offlineTries` tries in a row
/// that each failed within `quickFailure`, with no trip to the background during them or between them. A slow answer, a failure across a
/// trip to the background, or a cancelled check says nothing about the network, so the hold goes on and the check tries
/// again. Otherwise the catch-up when the app opens would read a clock pushed forward and keep it, even online.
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
    /// While game time holds after a restart: how many quick failures in a row show the phone is offline, the wait between
    /// two tries, what counts as quick (the reader gives up after `HTTPDateReader.timeout`), and the most tries in one round
    /// of a check (a round that keeps being paused stops, unless the app came back to the front meanwhile, which runs
    /// another round; a check that stops leaves the next return to the front to start a new one).
    static let offlineTries = 3
    static let retryPause: TimeInterval = 2
    static let quickFailure: TimeInterval = HTTPDateReader.timeout + 1
    static let mostTries = 10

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
    private let pause: @Sendable (TimeInterval) async -> Void
    /// The last web reading in this run and the time since restart when it came. A restart ends the run, so both belong to
    /// the same start of the phone.
    private var reading: (date: Date, uptime: TimeInterval)?
    /// The time since restart when the last web check began, for the once a minute limit.
    private var lastCheck: TimeInterval?
    /// True once the phone was found offline after a restart: game time then goes on from the phone's clock (the gap the
    /// spec accepts) until the next web reading.
    private var offlineFound = false
    /// True while a check runs, so a second one (the scene turning active meanwhile) adds nothing.
    private var checking = false
    /// True when a check was dropped because one ran: the app came back to the front meanwhile, so a check that runs out
    /// of tries while holding goes on instead of stopping.
    private var checkAgain = false
    /// Counts trips to the background, so a try that spanned one is not taken as a sign of being offline.
    private var backgroundTrips = 0
    /// The restart id, read once: it cannot change while the app runs.
    private lazy var startID: String? = boot.restartID()

    init(boot: BootClock, web: WebTimeReader, store: KeyValueStore, phoneClock: @escaping () -> Date = { Date() },
         pause: @escaping @Sendable (TimeInterval) async -> Void = { try? await Task.sleep(for: .seconds($0)) }) {
        self.boot = boot
        self.web = web
        self.store = store
        self.phoneClock = phoneClock
        self.pause = pause
    }

    /// The app went to the background: a try waiting now may be paused or fail on coming back.
    func appWentToBackground() {
        backgroundTrips += 1
    }

    /// The clock the app runs on: the real phone, the studio's site and the phone's settings.
    static func live() -> GameClock {
        let boot = SystemBootClock()
        // Whether a real phone lets the app read its restart id is only known on a device: one line in the phone's log
        // (Console, subsystem com.dunewaterstudio.mergevale) says so. It holds no player data.
        Logger(subsystem: "com.dunewaterstudio.mergevale", category: "clock")
            .notice("Restart id readable: \(boot.restartID() != nil, privacy: .public)")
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
        } else if !offlineFound, let saved {
            // Nothing to go on but the phone's clock, which a restart may have changed: hold until a reading comes in or
            // the phone is found offline. Nothing is remembered, so the hold cannot become a saved estimate.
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

    /// Reads the time from the web, at most once a minute and one check at a time. True when the game should catch up: a
    /// reading came in, or the phone was found offline while game time held after a restart (it now goes on from the
    /// phone's clock). A reading is matched to the middle of its wait, and an answer that took longer than `longestWait` is
    /// not used. With nothing held, a failure is silent and not tried again: the clock goes on as before. While game time
    /// holds, the check tries again (see the type's comment).
    @discardableResult
    func checkWebTime() async -> Bool {
        if checking {
            checkAgain = true
            return false
        }
        if let lastCheck, boot.uptime() - lastCheck < Self.checkGap { return false }
        checking = true
        defer { checking = false }
        repeat {
            checkAgain = false
            var quickFailures = 0
            // The trips counted at the last quick failure: a trip since then (during a wait) starts the count again.
            var tripsAtLastQuick: Int?
            for _ in 0..<Self.mostTries {
                let started = boot.uptime()
                lastCheck = started
                let trips = backgroundTrips
                let date = await web.readTime(from: Self.timeURL)
                let ended = boot.uptime()
                let waited = ended - started
                if let date, waited >= 0, waited <= Self.longestWait {
                    reading = (date, (started + ended) / 2)
                    return true
                }
                guard isHolding else { return false }
                if Task.isCancelled { break }
                if date == nil, trips == backgroundTrips, waited >= 0, waited <= Self.quickFailure {
                    if tripsAtLastQuick != trips { quickFailures = 0 }
                    quickFailures += 1
                    tripsAtLastQuick = trips
                    if quickFailures >= Self.offlineTries {
                        offlineFound = true
                        return true
                    }
                } else {
                    quickFailures = 0
                }
                await pause(Self.retryPause)
                if Task.isCancelled { break }
            }
        } while checkAgain && isHolding && !Task.isCancelled
        // Still holding: let the next return to the front check again at once.
        lastCheck = nil
        return false
    }

    /// True when `now()` would hold: no reading or saved estimate to trust, game time saved before, not found offline. The
    /// model refuses actions that use the time meanwhile.
    var isHolding: Bool {
        !offlineFound && trustedEstimate(uptime: boot.uptime(), restartID: startID) == nil && savedDate(Key.gameTime) != nil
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
