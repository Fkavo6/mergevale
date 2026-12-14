import MergevaleCore
import SwiftUI
import XCTest
@testable import Mergevale

/// The feel director (phase 5 spec sections 4.2 and 4.3, decision D2): each new feel's sound and haptic plays once,
/// behind the Settings switches; feels logged before the first look (the launch catch-up) still play once; the level
/// card plays its jingle and the success haptic.
@MainActor
final class FeelDirectorTests: XCTestCase {
    private var folder: URL!
    private final class Clock {
        var now = Date(timeIntervalSince1970: 3_000_000)
    }
    /// Records what the director asked to play.
    @MainActor
    private final class FakeSoundPlayer: SoundPlayer {
        private(set) var played: [SoundName] = []
        private(set) var musicCalls: [Bool] = []
        var hasMusic = false
        func play(_ sound: SoundName) { played.append(sound) }
        func setMusic(playing: Bool) { musicCalls.append(playing) }
    }
    private let clock = Clock()
    private let a = Coord(0, 0)
    private let b = Coord(1, 0)

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: folder)
    }

    // MARK: Helpers

    /// A director on a fake player, with the Sound effects and Haptics switches set as given (kept in memory).
    private func makeDirector(sounds: Bool = true, haptics: Bool = true) -> (FeelDirector, FakeSoundPlayer, FeelSettings) {
        let settings = FeelSettings(store: MemoryStore())
        settings.soundEffects = sounds
        settings.haptics = haptics
        let player = FakeSoundPlayer()
        return (FeelDirector(sound: player, settings: settings), player, settings)
    }

    /// A merge into a piece of `tier`, as feel `id`.
    private func merge(_ id: Int, tier: Int) -> Feel {
        let item = Item(chain: .lumber, tier: tier)
        return Feel(id: id, event: .merged(from: a, into: b, item: item, isNewDiscovery: false, byDrag: false))
    }

    /// A refused generator tap, as feel `id`.
    private func refused(_ id: Int) -> Feel {
        Feel(id: id, event: .refused(at: a, reason: .boardFull))
    }

    /// A generator tap, as feel `id`.
    private func spawn(_ id: Int) -> Feel {
        Feel(id: id, event: .spawned(from: a, to: b, item: Item(chain: .lumber, tier: 1)))
    }

    private var saveURL: URL { folder.appendingPathComponent("save.json") }

    private func makeModel(_ state: GameState) throws -> GameModel {
        try JSONEncoder().encode(state).write(to: saveURL)
        let clock = self.clock
        return GameModel(saveURL: saveURL, clock: { clock.now })
    }

    private func parts(_ kind: BuildingKind) -> [Item] {
        Catalog.building(kind).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
    }

    /// Puts a blueprint of `kind` at `origin` and fills it with every part through the core, at the clock's time.
    /// Returns its id.
    @discardableResult
    private func addFullBlueprint(_ kind: BuildingKind, at origin: Coord, to g: inout GameState) -> Int {
        g.storage = parts(kind)
        guard case .placed(let id) = g.placeBlueprint(kind, at: origin) else {
            XCTFail("the blueprint did not fit")
            return 0
        }
        for _ in parts(kind) { _ = g.addPart(fromStorage: 0, now: clock.now) }
        return id
    }

    // MARK: New feels

    func testANewMergePlaysItsTierSoundAndReturnsALightTap() {
        let (director, player, _) = makeDirector()
        let haptic = director.handle([merge(1, tier: 4)])
        XCTAssertEqual(player.played, [.merge4])
        XCTAssertEqual(haptic, FeelHaptic.Kind.lightTap.feedback)
    }

    func testOneBatchPlaysEachSoundOnceAndReturnsItsStrongestHaptic() {
        let (director, player, _) = makeDirector()
        let log = [
            merge(1, tier: 2), Feel(id: 2, event: .buildingFinished(id: 3)), Feel(id: 3, event: .buildingFinished(id: 4)),
        ]
        let haptic = director.handle(log)
        XCTAssertEqual(player.played, [.merge2, .buildingFinished])
        XCTAssertEqual(haptic, .success)
    }

    func testAFeelWithNoSoundOrHapticPlaysNothing() {
        let (director, player, _) = makeDirector()
        let log = [Feel(id: 1, event: .energyStarted), Feel(id: 2, event: .generatorLanded(chain: .bakery, at: b))]
        XCTAssertNil(director.handle(log))
        XCTAssertEqual(player.played, [])
        XCTAssertEqual(director.cursor, 2)
    }

    // MARK: The cursor

    func testHandlingTheSameLogAgainPlaysNothing() {
        let (director, player, _) = makeDirector()
        let log = [spawn(1), merge(2, tier: 3)]
        _ = director.handle(log)
        XCTAssertNil(director.handle(log))
        XCTAssertEqual(player.played, [.generatorTap, .merge3])
    }

    func testOnlyFeelsNewerThanTheCursorPlay() {
        let (director, player, _) = makeDirector()
        _ = director.handle([merge(1, tier: 4)])
        let haptic = director.handle([merge(1, tier: 4), refused(2)])
        XCTAssertEqual(player.played, [.merge4, .refused])
        XCTAssertEqual(haptic, .warning)
        XCTAssertEqual(director.cursor, 2)
    }

    func testAnEmptyLogAfterANewGameDoesNotMoveTheCursorBack() {
        let (director, player, _) = makeDirector()
        _ = director.handle([spawn(1), spawn(2)])
        // Start over empties the log, but ids keep counting, so the new game's first feel is newer than the cursor.
        XCTAssertNil(director.handle([]))
        XCTAssertEqual(director.cursor, 2)
        _ = director.handle([refused(3)])
        XCTAssertEqual(player.played, [.generatorTap, .refused])
    }

    func testATrimmedLogPlaysOnlyItsNewFeels() {
        let (director, player, _) = makeDirector()
        _ = director.handle([spawn(1), spawn(2), spawn(3)])
        // The model keeps only the newest entries, so the oldest ones the director saw may be gone.
        _ = director.handle([spawn(3), merge(4, tier: 5), refused(5)])
        XCTAssertEqual(player.played, [.generatorTap, .merge5, .refused])
        XCTAssertEqual(director.cursor, 5)
    }

    func testStartCursorSkipsTheFeelsUpToIt() {
        let (director, player, _) = makeDirector()
        director.startCursor(at: 2)
        _ = director.handle([spawn(1), merge(2, tier: 2), refused(3)])
        XCTAssertEqual(player.played, [.refused])
    }

    // MARK: Feels logged before the first look

    func testAFreshDirectorPlaysTheFeelsAlreadyInTheLogOnce() {
        let (director, player, _) = makeDirector()
        XCTAssertNil(director.cursor)
        _ = director.handle([spawn(7), merge(8, tier: 2)])
        _ = director.handle([spawn(7), merge(8, tier: 2)])
        XCTAssertEqual(player.played, [.generatorTap, .merge2])
    }

    func testABuildThatEndedWhileTheAppWasClosedPlaysItsJingleOnceOnTheFirstLook() throws {
        var g = GameState.newGame()
        addFullBlueprint(.cottage, at: Coord(1, 6), to: &g)
        let id = addFullBlueprint(.cottage, at: Coord(4, 6), to: &g)
        clock.now = clock.now.addingTimeInterval(3600)
        // The model catches up while it is made, before any view exists (phase 5 decision D9).
        let model = try makeModel(g)
        XCTAssertTrue(model.feels.contains { $0.event == .buildingFinished(id: id) }, "\(model.feels)")
        let (director, player, _) = makeDirector()
        XCTAssertEqual(director.handle(model.feels), .success)
        XCTAssertNil(director.handle(model.feels))
        XCTAssertEqual(player.played, [.buildingFinished])
    }

    // MARK: The switches

    func testWithSoundEffectsOffNothingPlaysButTheHapticStillComes() {
        let (director, player, _) = makeDirector(sounds: false)
        XCTAssertEqual(director.handle([refused(1)]), .warning)
        XCTAssertEqual(player.played, [])
    }

    func testWithHapticsOffTheSoundPlaysAndNoHapticComes() {
        let (director, player, _) = makeDirector(haptics: false)
        XCTAssertNil(director.handle([Feel(id: 1, event: .buildingFinished(id: 2))]))
        XCTAssertEqual(player.played, [.buildingFinished])
    }

    func testFeelsHandledWhileBothSwitchesWereOffAreNotPlayedWhenTheyComeBackOn() {
        let (director, player, settings) = makeDirector(sounds: false, haptics: false)
        let log = [merge(1, tier: 6)]
        XCTAssertNil(director.handle(log))
        settings.soundEffects = true
        settings.haptics = true
        XCTAssertNil(director.handle(log))
        XCTAssertEqual(player.played, [])
        XCTAssertEqual(director.handle(log + [refused(2)]), .warning)
        XCTAssertEqual(player.played, [.refused])
    }

    // MARK: The level card

    func testTheLevelCardPlaysItsJingleAndReturnsSuccess() {
        let (director, player, _) = makeDirector()
        XCTAssertEqual(director.levelMomentShown(), .success)
        XCTAssertEqual(player.played, [.newLevel])
    }

    func testTheLevelCardFollowsBothSwitches() {
        let (director, player, settings) = makeDirector(sounds: false, haptics: false)
        XCTAssertNil(director.levelMomentShown())
        XCTAssertEqual(player.played, [])
        settings.haptics = true
        XCTAssertEqual(director.levelMomentShown(), .success)
        XCTAssertEqual(player.played, [])
    }

    func testTheDirectorNeverTouchesTheMusic() {
        let (director, player, _) = makeDirector()
        _ = director.handle([spawn(1)])
        _ = director.levelMomentShown()
        XCTAssertEqual(player.musicCalls, [])
    }
}
