import XCTest
@testable import MergevaleCore

final class SeededRNGTests: XCTestCase {
    func testSameSeedGivesTheSameSequence() {
        var a = SeededRNG(seed: 42)
        var b = SeededRNG(seed: 42)
        for _ in 0..<100 {
            XCTAssertEqual(a.next(), b.next())
        }
    }

    func testDifferentSeedsDiffer() {
        var a = SeededRNG(seed: 1)
        var b = SeededRNG(seed: 2)
        XCTAssertNotEqual(a.next(), b.next())
    }

    func testPickWeightedSkipsZeroWeights() {
        var rng = SeededRNG(seed: 7)
        for _ in 0..<500 {
            XCTAssertEqual(rng.pickWeighted([0, 5, 0]), 1)
        }
    }

    func testGeneratorWeightsGiveRoughlyEightyFivePercentTierOne() {
        var rng = SeededRNG(seed: 20261210)
        let weights = Catalog.generator(.lumber).dropWeights
        var tierOne = 0
        let draws = 10_000
        for _ in 0..<draws {
            if rng.pickWeighted(weights) == 0 {
                tierOne += 1
            }
        }
        let share = Double(tierOne) / Double(draws)
        XCTAssertEqual(share, 0.85, accuracy: 0.02)
    }
}
