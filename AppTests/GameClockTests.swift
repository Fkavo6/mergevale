import XCTest
@testable import Mergevale

/// The game clock's rules (phase 4 spec section 5.1) with fake parts: online, offline, a restart, game time ahead of real
/// time, a clock set back, the once a minute web check and the time zone.
@MainActor
final class GameClockTests: XCTestCase {
    private final class Boot: BootClock {
        var up: TimeInterval = 5_000
        var id: String? = "boot-1"
        func uptime() -> TimeInterval { up }
        func restartID() -> String? { id }
    }

    private final class Web: WebTimeReader, @unchecked Sendable {
        var date: Date?
        var calls = 0
        var lastURL: URL?
        /// Runs while the answer is awaited, for a wait that takes time or something that happens meanwhile.
        var onRead: (@MainActor () async -> Void)?
        func readTime(from url: URL) async -> Date? {
            calls += 1
            lastURL = url
            await onRead?()
            return date
        }
    }

    /// Runs `onPause` during each wait between two tries.
    private final class Pauses: @unchecked Sendable {
        var onPause: (@MainActor () -> Void)?
        @MainActor func run() { onPause?() }
    }

    private final class Phone {
        var now = Date(timeIntervalSinceReferenceDate: 800_000_000)
    }

    private let t0 = Date(timeIntervalSinceReferenceDate: 800_000_000)
    private let boot = Boot()
    private let web = Web()
    private let phone = Phone()
    private let store = MemoryStore()
    private let pauses = Pauses()

    private func at(_ seconds: TimeInterval) -> Date { t0.addingTimeInterval(seconds) }

    /// A clock on the shared fakes and store. A second one made later is the app opened again.
    private func makeClock() -> GameClock {
        let phone = self.phone
        let pauses = self.pauses
        return GameClock(boot: boot, web: web, store: store, phoneClock: { phone.now }, pause: { _ in await pauses.run() })
    }

    /// The phone restarts with its clock pushed `ahead` seconds forward, 30 seconds before the app opens again.
    private func restart(clockAhead ahead: TimeInterval) {
        XCTAssertEqual(makeClock().now(), t0)
        boot.id = "boot-2"
        boot.up = 30
        phone.now = at(ahead)
    }

    func testWithNothingReadOrSavedItIsThePhonesClock() {
        XCTAssertEqual(makeClock().now(), t0)
    }

    func testAWebReadingBeatsAPhoneClockSetForwardAndRunsOnWithTheTimeSinceRestart() async {
        phone.now = at(3_600)
        web.date = t0
        let clock = makeClock()
        let read = await clock.checkWebTime()
        XCTAssertTrue(read)
        XCTAssertEqual(web.lastURL, GameClock.timeURL)
        XCTAssertEqual(clock.now(), t0)
        boot.up += 120
        phone.now = at(99_999)
        XCTAssertEqual(clock.now(), at(120), "the phone's clock is not read while a reading stands")
    }

    func testOpenedAgainWithoutAReadingItGoesOnFromTheSavedEstimate() async {
        web.date = t0
        let first = makeClock()
        _ = await first.checkWebTime()
        XCTAssertEqual(first.now(), t0)
        // The app is closed, the phone's clock is pushed a day forward, and the app opens 10 minutes later, offline.
        boot.up += 600
        phone.now = at(86_400)
        web.date = nil
        XCTAssertEqual(makeClock().now(), at(600))
    }

    func testAfterARestartItHoldsUntilTheWebCheckAndAFailedCheckFallsBackToThePhonesClock() async {
        XCTAssertEqual(makeClock().now(), t0)
        boot.id = "boot-2"
        boot.up = 30
        phone.now = at(5_000)
        let clock = makeClock()
        XCTAssertEqual(clock.now(), t0, "the phone's clock may have been changed, so game time holds until the check ends")
        let catchUp = await clock.checkWebTime()
        XCTAssertTrue(catchUp, "the hold ended, so the game catches up")
        XCTAssertEqual(clock.now(), at(5_000))
    }

    func testAfterARestartAClockPushedForwardIsNotUsedWhenTheWebAnswers() async {
        XCTAssertEqual(makeClock().now(), t0)
        // The phone restarts with its clock 7 hours ahead; a minute of real time passes; the phone is online.
        boot.id = "boot-2"
        boot.up = 30
        phone.now = at(25_200)
        web.date = at(60)
        let clock = makeClock()
        XCTAssertEqual(clock.now(), t0)
        let catchUp = await clock.checkWebTime()
        XCTAssertTrue(catchUp)
        XCTAssertEqual(clock.now(), at(60))
    }

    func testAfterARestartTheNetworkComingUpDuringTheRetriesIsUsed() async {
        // The app opens before the network is up: the first try fails at once, the second answers.
        restart(clockAhead: 25_200)
        let clock = makeClock()
        let answer = at(60)
        web.onRead = { [web] in if web.calls == 2 { web.date = answer } }
        XCTAssertEqual(clock.now(), t0)
        let catchUp = await clock.checkWebTime()
        XCTAssertTrue(catchUp)
        XCTAssertEqual(web.calls, 2)
        XCTAssertEqual(clock.now(), answer, "the pushed clock was never used")
    }

    func testAfterARestartOnlyQuickFailuresInARowLetThePhonesClockIn() async {
        restart(clockAhead: 5_000)
        let clock = makeClock()
        let catchUp = await clock.checkWebTime()
        XCTAssertTrue(catchUp)
        XCTAssertEqual(web.calls, GameClock.offlineTries)
        XCTAssertEqual(clock.now(), at(5_000), "offline after a restart: the designed gap")
    }

    func testAfterARestartASlowAnswerKeepsTheHold() async {
        // The app is left at once, so the first answer waits more than `longestWait`; the next try answers in time.
        restart(clockAhead: 25_200)
        let clock = makeClock()
        let answer = at(90)
        web.onRead = { [boot, web] in
            if web.calls == 1 {
                boot.up += GameClock.longestWait + 1
                web.date = .distantFuture
            } else {
                web.date = answer
            }
        }
        let catchUp = await clock.checkWebTime()
        XCTAssertTrue(catchUp)
        XCTAssertEqual(web.calls, 2)
        XCTAssertEqual(clock.now(), answer)
    }

    func testAfterARestartAFailureAcrossATripToTheBackgroundDoesNotCountAsOffline() async {
        // Try 1 fails after the app went to the background, tries 2 and 3 fail at once, try 4 answers. Had try 1 counted,
        // try 3 would have let the pushed clock in.
        restart(clockAhead: 25_200)
        let clock = makeClock()
        let answer = at(120)
        web.onRead = { [boot, web] in
            if web.calls == 1 {
                clock.appWentToBackground()
                boot.up += 90
            } else if web.calls == 4 {
                web.date = answer
            }
        }
        let catchUp = await clock.checkWebTime()
        XCTAssertTrue(catchUp)
        XCTAssertEqual(web.calls, 4)
        XCTAssertEqual(clock.now(), answer)
    }

    func testAfterARestartACheckStartedWhileOneWaitsAddsNothingAndTheFirstGoesOn() async {
        // The request is paused in the background for more than a minute; coming back starts another check meanwhile.
        restart(clockAhead: 25_200)
        let clock = makeClock()
        let answer = at(100)
        web.onRead = { [boot, web] in
            if web.calls == 1 {
                clock.appWentToBackground()
                boot.up += 70
                let second = await clock.checkWebTime()
                XCTAssertFalse(second, "one check at a time")
            } else {
                web.date = answer
            }
        }
        let catchUp = await clock.checkWebTime()
        XCTAssertTrue(catchUp)
        XCTAssertEqual(web.calls, 2)
        XCTAssertEqual(clock.now(), answer)
    }

    func testAfterARestartATripToTheBackgroundBetweenQuickFailuresStartsTheCountAgain() async {
        // Try 1 fails at once, the app is away during the wait, tries 2 and 3 fail at once, try 4 answers. Had try 1 still
        // counted, try 3 would have let the pushed clock in.
        restart(clockAhead: 25_200)
        let clock = makeClock()
        let answer = at(40)
        pauses.onPause = { [web] in if web.calls == 1 { clock.appWentToBackground() } }
        web.onRead = { [web] in if web.calls == 4 { web.date = answer } }
        let catchUp = await clock.checkWebTime()
        XCTAssertTrue(catchUp)
        XCTAssertEqual(web.calls, 4)
        XCTAssertEqual(clock.now(), answer)
    }

    func testAfterARestartACheckThatKeepsBeingInterruptedStopsAndTheNextReturnChecksAtOnce() async {
        restart(clockAhead: 25_200)
        let clock = makeClock()
        web.onRead = { [boot] in
            clock.appWentToBackground()
            boot.up += 1
        }
        let first = await clock.checkWebTime()
        XCTAssertFalse(first)
        XCTAssertEqual(web.calls, GameClock.mostTries)
        XCTAssertEqual(clock.now(), t0, "still holding")
        web.onRead = nil
        web.date = at(50)
        let second = await clock.checkWebTime()
        XCTAssertTrue(second, "the once a minute limit does not apply while holding")
        XCTAssertEqual(clock.now(), at(50))
    }

    func testAfterARestartAReturnToTheFrontDuringTheTriesMakesTheCheckGoOn() async {
        // Every try is interrupted; a return to the front during try 3 starts a check that is dropped (one runs). Once the
        // tries run out the check goes on instead of stopping, and the next try answers.
        restart(clockAhead: 25_200)
        let clock = makeClock()
        let answer = at(60)
        web.onRead = { [boot, web] in
            if web.calls > GameClock.mostTries {
                web.date = answer
                return
            }
            clock.appWentToBackground()
            boot.up += 1
            if web.calls == 3 {
                let dropped = await clock.checkWebTime()
                XCTAssertFalse(dropped)
            }
        }
        let catchUp = await clock.checkWebTime()
        XCTAssertTrue(catchUp)
        XCTAssertEqual(web.calls, GameClock.mostTries + 1)
        XCTAssertEqual(clock.now(), answer)
    }

    func testACancelledCheckAfterARestartKeepsTheHold() async {
        restart(clockAhead: 25_200)
        let clock = makeClock()
        XCTAssertEqual(clock.now(), t0)
        web.onRead = { withUnsafeCurrentTask { $0?.cancel() } }
        let check = Task { await clock.checkWebTime() }
        let catchUp = await check.value
        XCTAssertFalse(catchUp)
        XCTAssertEqual(web.calls, 1)
        XCTAssertEqual(clock.now(), t0, "still holding: a cancelled try says nothing about the network")
    }

    func testTheTimeSinceRestartGoingBackwardsCountsAsARestart() async {
        XCTAssertEqual(makeClock().now(), t0)
        boot.up = 10
        phone.now = at(700)
        let clock = makeClock()
        XCTAssertEqual(clock.now(), t0)
        _ = await clock.checkWebTime()
        XCTAssertEqual(clock.now(), at(700))
    }

    func testWithNoRestartIDTheSavedEstimateGoesOnUntilTheTimeSinceRestartGoesBackwards() async {
        boot.id = nil
        XCTAssertEqual(makeClock().now(), t0)
        boot.up += 60
        phone.now = at(9_000)
        XCTAssertEqual(makeClock().now(), at(60), "opened again with no sign of a restart: the pushed clock is not read")
        boot.up = 10
        let clock = makeClock()
        XCTAssertEqual(clock.now(), at(60), "a restart: held until the web check ends")
        _ = await clock.checkWebTime()
        XCTAssertEqual(clock.now(), at(9_000))
    }

    func testGameTimeAheadOfRealTimeStandsStillUntilRealTimeCatchesUp() async {
        // Offline after a restart with the phone's clock an hour ahead: the game runs on that clock.
        phone.now = at(3_600)
        let clock = makeClock()
        XCTAssertEqual(clock.now(), at(3_600))
        // Then a web reading gives the real time.
        web.date = t0
        _ = await clock.checkWebTime()
        XCTAssertEqual(clock.now(), at(3_600), "game time never goes back, so nothing finished is undone")
        boot.up += 1_800
        XCTAssertEqual(clock.now(), at(3_600))
        boot.up += 1_801
        XCTAssertEqual(clock.now(), at(3_601), "real time caught up, so game time moves again")
    }

    func testAPhoneClockSetBackAfterARestartStandsStill() async {
        XCTAssertEqual(makeClock().now(), t0)
        boot.id = "boot-2"
        boot.up = 30
        phone.now = at(-1_000)
        let clock = makeClock()
        XCTAssertEqual(clock.now(), t0)
        _ = await clock.checkWebTime()
        XCTAssertEqual(clock.now(), t0)
    }

    func testAReadingIsMatchedToTheMiddleOfTheWait() async {
        web.date = t0
        web.onRead = { [boot] in boot.up += 4 }
        let clock = makeClock()
        _ = await clock.checkWebTime()
        XCTAssertEqual(clock.now(), at(2))
    }

    func testAnAnswerThatTookTooLongIsNotUsed() async {
        web.date = at(-500)
        web.onRead = { [boot] in boot.up += GameClock.longestWait + 1 }
        let clock = makeClock()
        let catchUp = await clock.checkWebTime()
        XCTAssertFalse(catchUp)
        XCTAssertEqual(clock.now(), t0)
    }

    func testALaterReadingReplacesTheFirst() async {
        web.date = t0
        let clock = makeClock()
        _ = await clock.checkWebTime()
        boot.up += 60
        web.date = at(90)
        _ = await clock.checkWebTime()
        XCTAssertEqual(clock.now(), at(90))
    }

    func testAFailedWebCheckIsSilentAndChangesNothing() async {
        web.date = nil
        let clock = makeClock()
        let read = await clock.checkWebTime()
        XCTAssertFalse(read)
        XCTAssertEqual(web.calls, 1, "with nothing held there is nothing to try again for")
        XCTAssertEqual(clock.now(), t0)
    }

    func testTheWebIsCheckedAtMostOnceAMinute() async {
        web.date = t0
        let clock = makeClock()
        _ = await clock.checkWebTime()
        boot.up += 59
        let tooSoon = await clock.checkWebTime()
        XCTAssertFalse(tooSoon)
        XCTAssertEqual(web.calls, 1)
        boot.up += 1
        let read = await clock.checkWebTime()
        XCTAssertTrue(read)
        XCTAssertEqual(web.calls, 2)
    }

    func testTheTimeZoneDoesNotMoveTheClock() {
        let clock = makeClock()
        let before = clock.now()
        let saved = NSTimeZone.default
        defer { NSTimeZone.default = saved }
        NSTimeZone.default = TimeZone(identifier: "Pacific/Kiritimati")!
        XCTAssertEqual(clock.now(), before)
    }

    func testTheTimeComesFromTheStudioSite() {
        XCTAssertEqual(GameClock.timeURL.absoluteString, "https://www.dunewaterstudio.com/mergevale/")
        XCTAssertEqual(GameClock.checkGap, 60)
    }
}
