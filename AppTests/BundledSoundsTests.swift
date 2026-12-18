import AVFoundation
import XCTest
@testable import Mergevale

/// The sound effects really are inside the app (phase 5 spec section 4.3), with the Kenney license texts beside them.
/// These run in the app (hosted tests), so `Bundle.main` is the app. A name that fails here would be a silent tap.
@MainActor
final class BundledSoundsTests: XCTestCase {
    /// The bundled file for `sound`, failing the test when it is missing.
    private func bundledURL(_ sound: SoundName, file: StaticString = #filePath, line: UInt = #line) throws -> URL {
        try XCTUnwrap(
            Bundle.main.url(forResource: sound.rawValue, withExtension: SoundName.fileExtension),
            "Missing sound: \(sound.rawValue).\(SoundName.fileExtension)",
            file: file,
            line: line
        )
    }

    func testEverySoundIsBundled() {
        for sound in SoundName.allCases {
            XCTAssertNotNil(
                Bundle.main.url(forResource: sound.rawValue, withExtension: "caf"),
                "Missing sound: \(sound.rawValue).caf"
            )
        }
    }

    func testEverySoundOpensAndIsShort() throws {
        for sound in SoundName.allCases {
            let player = try AVAudioPlayer(contentsOf: bundledURL(sound))
            XCTAssertGreaterThan(player.duration, 0.05, "\(sound.rawValue) is too short to hear")
            XCTAssertLessThan(player.duration, 2, "\(sound.rawValue) is longer than a sound effect should be")
        }
    }

    /// Raising the pitch by n semitones with `asetrate` also shortens the file by 2^(n/12), so each merge file's length
    /// against merge-2 shows its pitch step (decision D14: +0, +2, +4, +5, +7 semitones).
    func testEachMergeSoundIsPitchedUpByItsStep() throws {
        let base = try AVAudioPlayer(contentsOf: bundledURL(.merge2)).duration
        let steps: [(sound: SoundName, semitones: Double)] = [(.merge3, 2), (.merge4, 4), (.merge5, 5), (.merge6, 7)]
        for step in steps {
            let duration = try AVAudioPlayer(contentsOf: bundledURL(step.sound)).duration
            XCTAssertEqual(duration / base, pow(2, -step.semitones / 12), accuracy: 0.02, step.sound.rawValue)
        }
    }

    func testEachMergeTierHasItsOwnSound() {
        XCTAssertEqual(SoundName.merge(tier: 2), .merge2)
        XCTAssertEqual(SoundName.merge(tier: 3), .merge3)
        XCTAssertEqual(SoundName.merge(tier: 4), .merge4)
        XCTAssertEqual(SoundName.merge(tier: 5), .merge5)
        XCTAssertEqual(SoundName.merge(tier: 6), .merge6)
    }

    func testMergeTiersOutsideTwoToSixUseTheNearestSound() {
        XCTAssertEqual(SoundName.merge(tier: 1), .merge2)
        XCTAssertEqual(SoundName.merge(tier: 0), .merge2)
        XCTAssertEqual(SoundName.merge(tier: 7), .merge6)
        XCTAssertEqual(SoundName.merge(tier: 40), .merge6)
    }

    func testTheFileNamesMatchTheSoundList() {
        XCTAssertEqual(SoundName.allCases.map(\.rawValue), [
            "generator-tap", "merge-2", "merge-3", "merge-4", "merge-5", "merge-6", "refused", "send-to-town", "coins",
            "order-delivered", "building-finished", "new-level", "button", "sheet-open", "sheet-close", "bell",
        ])
    }

    func testTheFourKenneyLicensesAreBundled() {
        let names = [
            "Kenney-InterfaceSounds-License",
            "Kenney-ImpactSounds-License",
            "Kenney-MusicJingles-License",
            "Kenney-UIAudio-License",
        ]
        for name in names {
            XCTAssertNotNil(Bundle.main.url(forResource: name, withExtension: "txt"), "Missing license: \(name).txt")
        }
    }
}
