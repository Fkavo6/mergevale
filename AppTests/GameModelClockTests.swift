import MergevaleCore
import XCTest
@testable import Mergevale

/// The model on the game clock (phase 4 spec section 5.1): the wait for the next build end is counted in game time, and a
/// phone clock pushed past a build's end does not finish it.
@MainActor
final class GameModelClockTests: XCTestCase {
    private var folder: URL!
    private let real = Date(timeIntervalSince1970: 3_000_000)

    private final class Boot: BootClock {
        var up: TimeInterval = 1_000
        var id: String? = "boot-1"
        func uptime() -> TimeInterval { up }
        func restartID() -> String? { id }
    }

    private final class Web: WebTimeReader, @unchecked Sendable {
        var date: Date?
        func readTime(from url: URL) async -> Date? { date }
    }

    private final class Phone {
        var now = Date(timeIntervalSince1970: 3_000_000)
    }

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: folder)
    }

    private var saveURL: URL { folder.appendingPathComponent("save.json") }

    private func cottage(id: Int, at origin: Coord) -> Building {
        var b = Building(id: id, kind: .cottage, origin: origin)
        b.parts = Catalog.building(.cottage).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
        return b
    }

    /// A town with its first cottage finished, energy on and full, and a second cottage being built that ends 15 minutes
    /// after `real`. Written as the save.
    private func writeTownWithACottageBeingBuilt() throws {
        var g = GameState.newGame()
        var first = cottage(id: 1, at: Coord(1, 6))
        first.isFinished = true
        first.earningSince = real
        var second = cottage(id: 2, at: Coord(4, 6))
        second.buildEndsAt = real.addingTimeInterval(900)
        g.town.buildings = [first, second]
        g.town.nextBuildingID = 3
        g.energy = Energy.full(at: real)
        // A finished cottage has already brought the Flour sack, so loading the save shows no news.
        g.reachMilestones(now: real)
        try JSONEncoder().encode(g).write(to: saveURL)
    }

    func testTheWaitForTheNextBuildEndIsReadFromTheModelsClock() throws {
        try writeTownWithACottageBeingBuilt()
        let phone = Phone()
        let model = GameModel(saveURL: saveURL, clock: { phone.now })
        XCTAssertEqual(model.secondsToNextBuildEnd, 900)
        phone.now = real.addingTimeInterval(300)
        XCTAssertEqual(model.secondsToNextBuildEnd, 600)
        phone.now = real.addingTimeInterval(900)
        model.catchUp()
        XCTAssertNil(model.secondsToNextBuildEnd)
    }

    func testAPhoneClockPushedPastABuildsEndDoesNotFinishIt() async throws {
        try writeTownWithACottageBeingBuilt()
        let boot = Boot()
        let web = Web()
        web.date = real
        let phone = Phone()
        phone.now = real.addingTimeInterval(7_200)
        let gameClock = GameClock(boot: boot, web: web, store: MemoryStore(), phoneClock: { phone.now })
        _ = await gameClock.checkWebTime()
        let model = GameModel(saveURL: saveURL, clock: { gameClock.now() })
        XCTAssertEqual(model.state.town.building(id: 2)?.buildState, .beingBuilt(endsAt: real.addingTimeInterval(900)))
        XCTAssertEqual(model.secondsToNextBuildEnd, 900)
        XCTAssertNil(model.notice)
        boot.up += 900
        model.catchUp()
        XCTAssertEqual(model.state.town.building(id: 2)?.isFinished, true)
        XCTAssertEqual(model.notice?.text, "Cottage finished!")
    }

    func testAfterARestartTheCatchUpWhenTheAppOpensWaitsForTheWebCheck() async throws {
        try writeTownWithACottageBeingBuilt()
        let store = MemoryStore()
        let boot = Boot()
        let web = Web()
        let phone = Phone()
        // The app last ran at `real`.
        _ = GameClock(boot: boot, web: web, store: store, phoneClock: { phone.now }).now()
        // The phone restarts with its clock two hours ahead, a minute of real time passes, and the app opens online, in the
        // app's own order: the model (and its catch-up) first, then the web check.
        boot.id = "boot-2"
        boot.up = 30
        phone.now = real.addingTimeInterval(7_200)
        web.date = real.addingTimeInterval(60)
        let gameClock = GameClock(boot: boot, web: web, store: store, phoneClock: { phone.now })
        let model = GameModel(saveURL: saveURL, clock: { gameClock.now() })
        XCTAssertEqual(model.state.town.building(id: 2)?.isFinished, false)
        XCTAssertNil(model.notice)
        if await gameClock.checkWebTime() {
            model.catchUp()
        }
        XCTAssertEqual(model.state.town.building(id: 2)?.isFinished, false)
        XCTAssertEqual(model.secondsToNextBuildEnd, 840)
        XCTAssertNil(model.notice)
    }
}
