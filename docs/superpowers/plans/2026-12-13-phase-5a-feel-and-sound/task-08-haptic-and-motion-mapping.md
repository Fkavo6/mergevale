### Task 8: Haptic and motion mapping

**Files:**
- Create: `App/Feel/FeelHaptic.swift`
- Modify: `App/Feel/FeelMapping.swift` (Task 7's file: append `FeelMotion` at the end of the file)
- Test: `AppTests/FeelMappingTests.swift` (Task 7's file: add `import SwiftUI` at the top; append the classes `FeelHapticTests` and `FeelMotionTests` at the end of the file)

- [ ] **Step 1: Write the failing haptic tests**

At the top of `AppTests/FeelMappingTests.swift`, replace Task 7's three import lines (`import MergevaleCore`, `import XCTest`, `@testable import Mergevale`) so the imports read exactly as follows; the tests need `import SwiftUI` for `.warning` and `.success`.

```swift
import MergevaleCore
import SwiftUI
import XCTest
@testable import Mergevale
```

Then append this class at the end of the file, after the closing brace of Task 7's `FeelMappingTests`:

```swift

/// The haptics of phase 5 spec section 4.2: a light tap for a merge, a medium one for a merge to tier 5 or 6, success
/// for a finished building, a warning for a refused tap, the strongest of a batch, and nothing for the other moments.
@MainActor
final class FeelHapticTests: XCTestCase {
    private let a = Coord(0, 0)
    private let b = Coord(1, 0)

    /// A merge into a piece of `tier`, by pick then tap unless `byDrag`.
    private func merge(tier: Int, byDrag: Bool = false) -> FeelEvent {
        .merged(from: a, into: b, item: Item(chain: .lumber, tier: tier), isNewDiscovery: false, byDrag: byDrag)
    }

    // MARK: One feel

    func testAMergeToTierTwoThreeOrFourIsALightTap() {
        for tier in 2...4 {
            XCTAssertEqual(FeelHaptic.kind(of: merge(tier: tier)), .lightTap, "tier \(tier)")
        }
    }

    func testAMergeToTierFiveOrSixIsAMediumTap() {
        XCTAssertEqual(FeelHaptic.kind(of: merge(tier: 5)), .mediumTap)
        XCTAssertEqual(FeelHaptic.kind(of: merge(tier: 6)), .mediumTap)
    }

    func testAMergeByDragFeelsTheSameAsAMergeByTap() {
        XCTAssertEqual(FeelHaptic.kind(of: merge(tier: 3, byDrag: true)), .lightTap)
        XCTAssertEqual(FeelHaptic.kind(of: merge(tier: 5, byDrag: true)), .mediumTap)
    }

    func testEveryRefusedTapIsAWarning() {
        for reason in [RefusedTap.boardFull, .outOfEnergy, .clockHolds] {
            XCTAssertEqual(FeelHaptic.kind(of: .refused(at: a, reason: reason)), .warning, "\(reason)")
        }
    }

    func testAFinishedBuildingIsASuccess() {
        XCTAssertEqual(FeelHaptic.kind(of: .buildingFinished(id: 3)), .success)
    }

    func testSpawnsSendsLandingsCoinsAndEnergyStartingHaveNoHaptic() {
        let quiet: [FeelEvent] = [
            .spawned(from: a, to: b, item: Item(chain: .lumber, tier: 1)),
            .sentToTown(from: a, item: Item(chain: .lumber, tier: 6)),
            .generatorLanded(chain: .stone, at: b),
            .coinsCollected(amount: 10, source: .building(id: 2)),
            .coinsCollected(amount: 25, source: .gift(buildingID: nil)),
            .energyStarted,
        ]
        for event in quiet {
            XCTAssertNil(FeelHaptic.kind(of: event), "\(event)")
        }
        XCTAssertNil(FeelHaptic.feedback(for: quiet))
    }

    // MARK: A batch

    func testAnEmptyBatchHasNoHaptic() {
        XCTAssertNil(FeelHaptic.strongest(in: []))
        XCTAssertNil(FeelHaptic.feedback(for: []))
    }

    func testABatchPlaysItsStrongestHaptic() {
        XCTAssertEqual(FeelHaptic.strongest(in: [.energyStarted, merge(tier: 3)]), .lightTap)
        XCTAssertEqual(FeelHaptic.strongest(in: [merge(tier: 2), merge(tier: 5)]), .mediumTap)
        XCTAssertEqual(FeelHaptic.strongest(in: [merge(tier: 6), .refused(at: a, reason: .boardFull)]), .warning)
        XCTAssertEqual(
            FeelHaptic.strongest(in: [.refused(at: a, reason: .outOfEnergy), .buildingFinished(id: 3), merge(tier: 6)]),
            .success
        )
    }

    // MARK: System feedback

    func testFeedbackIsTheSystemFeedbackOfTheStrongestKind() {
        XCTAssertEqual(FeelHaptic.feedback(for: [merge(tier: 3)]), FeelHaptic.Kind.lightTap.feedback)
        XCTAssertEqual(FeelHaptic.feedback(for: [merge(tier: 6)]), FeelHaptic.Kind.mediumTap.feedback)
        XCTAssertEqual(FeelHaptic.feedback(for: [.refused(at: a, reason: .outOfEnergy)]), .warning)
        XCTAssertEqual(FeelHaptic.feedback(for: [merge(tier: 3), .buildingFinished(id: 1)]), .success)
    }

    func testEachKindHasItsOwnSystemFeedback() {
        let all = FeelHaptic.Kind.allCases.map(\.feedback)
        for i in all.indices {
            for j in all.indices where i < j {
                XCTAssertNotEqual(all[i], all[j], "\(FeelHaptic.Kind.allCases[i]) and \(FeelHaptic.Kind.allCases[j])")
            }
        }
    }
}
```

- [ ] **Step 2: Run the haptic tests and see them fail**

Run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/FeelHapticTests 2>&1 | tail -30
```

Expected: the test target does not build. The tail lists `Cannot find 'FeelHaptic' in scope` several times, mixed with follow-on errors such as `Type 'Equatable' has no member 'lightTap'`. Then come `Testing cancelled because the build failed.`, `** TEST FAILED **`, and `The following build commands failed:` naming `FeelMappingTests.swift`.

- [ ] **Step 3: Write `FeelHaptic`**

Create `App/Feel/FeelHaptic.swift`:

```swift
import MergevaleCore
import SwiftUI

/// Which haptic a batch of feels plays (phase 5 spec section 4.2). Pure, so it is tested without a view. Kept apart from
/// `FeelMapping.swift` because `SensoryFeedback` comes from SwiftUI.
enum FeelHaptic {
    /// The haptics the game plays, weakest first, so the strongest of a batch is the largest.
    enum Kind: Comparable, CaseIterable, Sendable {
        /// A merge to tier 2, 3 or 4.
        case lightTap
        /// A merge to tier 5 or 6.
        case mediumTap
        /// A refused generator or basket tap (the spec's soft warning).
        case warning
        /// A finished building. The new town level card plays it too (`FeelDirector.levelMomentShown()`), and a
        /// delivered order will in 5B.
        case success

        /// The system feedback for this kind. The two taps differ in intensity as well as weight: on the iOS 27.2
        /// simulator every `SensoryFeedback.Weight` compares equal (checked 2026-12-13), so the weight alone may not
        /// tell them apart.
        var feedback: SensoryFeedback {
            switch self {
            case .lightTap:
                return .impact(weight: .light, intensity: 0.7)
            case .mediumTap:
                return .impact(weight: .medium, intensity: 1.0)
            case .warning:
                return .warning
            case .success:
                return .success
            }
        }
    }

    /// The lowest merged tier that plays the medium tap instead of the light one.
    static let mediumTapTier = 5

    /// The haptic one feel asks for, nil when it has none: spawns, sends, landings, coins and energy starting are felt
    /// through sound and motion only.
    static func kind(of event: FeelEvent) -> Kind? {
        switch event {
        case .merged(_, _, let item, _, _):
            return item.tier >= mediumTapTier ? .mediumTap : .lightTap
        case .refused:
            return .warning
        case .buildingFinished:
            return .success
        case .spawned, .sentToTown, .generatorLanded, .coinsCollected, .energyStarted:
            return nil
        }
    }

    /// The strongest haptic among `events`, nil when none asks for one. One action can log several feels, and
    /// `sensoryFeedback` plays once per change, so a batch plays only its strongest.
    static func strongest(in events: [FeelEvent]) -> Kind? {
        events.compactMap { kind(of: $0) }.max()
    }

    /// The system feedback for the strongest haptic among `events`, nil when there is none (an empty batch, or only
    /// moments without a haptic).
    static func feedback(for events: [FeelEvent]) -> SensoryFeedback? {
        strongest(in: events)?.feedback
    }
}
```

- [ ] **Step 4: Regenerate the project and see the haptic tests pass**

The new source file needs the project regenerated first. Run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/FeelHapticTests 2>&1 | tail -30
```

Expected: near the end, `Test Suite 'FeelHapticTests' passed` and `Executed 10 tests, with 0 failures (0 unexpected)`, then `** TEST SUCCEEDED **`.

- [ ] **Step 5: Commit the haptics**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Feel/FeelHaptic.swift AppTests/FeelMappingTests.swift && git commit -m "App: a haptic for each feel, the strongest of a batch" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```

- [ ] **Step 6: Write the failing motion tests**

Append this class at the end of `AppTests/FeelMappingTests.swift`, after the closing brace of `FeelHapticTests`:

```swift

/// The motion table of phase 5 spec section 4.1, row by row (the full motion and the Reduce Motion one for each moment),
/// and the size of the merge pop.
@MainActor
final class FeelMotionTests: XCTestCase {
    /// The full and the Reduce Motion version of `moment`.
    private func row(_ moment: FeelMotion.Moment) -> (full: FeelMotion.Motion, reduced: FeelMotion.Motion) {
        (FeelMotion.motion(for: moment, reduceMotion: false), FeelMotion.motion(for: moment, reduceMotion: true))
    }

    // MARK: The table

    func testAGeneratorTapArcsAndSquashesOrFadesInWithReduceMotion() {
        XCTAssertEqual(row(.generatorTap).full, .arcAndSquash)
        XCTAssertEqual(row(.generatorTap).reduced, .fadeIn)
    }

    func testARefusedTapShakesOrStaysStillWithReduceMotion() {
        XCTAssertEqual(row(.refusedTap).full, .shake)
        XCTAssertEqual(row(.refusedTap).reduced, FeelMotion.Motion.none)
    }

    func testAMergePullsAndPopsOrFadesInWithReduceMotion() {
        XCTAssertEqual(row(.merge).full, .pullAndPop)
        XCTAssertEqual(row(.merge).reduced, .fadeIn)
    }

    func testSendToTownFliesToTheTabOrFadesOutWithTheBadgeWithReduceMotion() {
        XCTAssertEqual(row(.sendToTown).full, .flyToTab)
        XCTAssertEqual(row(.sendToTown).reduced, .fadeOutWithBadge)
    }

    func testCollectingCoinsFliesThemAndRollsTheCountOrChangesItAtOnceWithReduceMotion() {
        XCTAssertEqual(row(.collectCoins).full, .coinFlightAndRoll)
        XCTAssertEqual(row(.collectCoins).reduced, .instantCount)
    }

    func testEnergyRefilledPulsesOrStaysStillWithReduceMotion() {
        XCTAssertEqual(row(.energyRefilled).full, .pulse)
        XCTAssertEqual(row(.energyRefilled).reduced, FeelMotion.Motion.none)
    }

    func testABuildingFinishedPuffsAndSettlesOrFadesWithReduceMotion() {
        XCTAssertEqual(row(.buildingFinished).full, .puffAndSettle)
        XCTAssertEqual(row(.buildingFinished).reduced, .fade)
    }

    func testANewTownLevelShowsTheCardWithConfettiOrWithoutWithReduceMotion() {
        XCTAssertEqual(row(.newLevel).full, .cardWithConfetti)
        XCTAssertEqual(row(.newLevel).reduced, .card)
    }

    func testTheIdleNudgeWigglesOrStaysStillWithReduceMotion() {
        XCTAssertEqual(row(.idleNudge).full, .wiggle)
        XCTAssertEqual(row(.idleNudge).reduced, FeelMotion.Motion.none)
    }

    func testEveryMomentMovesInFullAndChangesWithReduceMotion() {
        XCTAssertEqual(FeelMotion.Moment.allCases.count, 9, "one row per moment of the spec 4.1 table")
        for moment in FeelMotion.Moment.allCases {
            XCTAssertNotEqual(row(moment).full, FeelMotion.Motion.none, "\(moment)")
            XCTAssertNotEqual(row(moment).full, row(moment).reduced, "\(moment)")
        }
    }

    // MARK: The merge pop

    func testTheMergePopPeaksAtOnePointTwoForTierFour() {
        XCTAssertEqual(FeelMotion.mergePop(tier: 2), 1.16, accuracy: 0.0001)
        XCTAssertEqual(FeelMotion.mergePop(tier: 4), 1.20, accuracy: 0.0001)
        XCTAssertEqual(FeelMotion.mergePop(tier: 6), 1.24, accuracy: 0.0001)
    }

    func testAHigherTierPopsBigger() {
        for tier in 2...5 {
            XCTAssertGreaterThan(FeelMotion.mergePop(tier: tier + 1), FeelMotion.mergePop(tier: tier), "tier \(tier)")
        }
    }
}
```

- [ ] **Step 7: Run the motion tests and see them fail**

Run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/FeelMotionTests 2>&1 | tail -30
```

Expected: the test target does not build. The tail lists `Cannot find 'FeelMotion' in scope` several times, mixed with follow-on errors such as `Type 'Equatable' has no member 'wiggle'`. Then come `Testing cancelled because the build failed.`, `** TEST FAILED **`, and `The following build commands failed:` naming `FeelMappingTests.swift`.

- [ ] **Step 8: Write `FeelMotion`**

Check the top of `App/Feel/FeelMapping.swift`. Task 7 starts it with `import Foundation` and then `import MergevaleCore`. `CGFloat` comes from Foundation, so if `import Foundation` is missing, add it as the first line. Then append at the end of the file, after the closing brace of `FeelSound`:

```swift

/// Which motion each moment plays, in full and with Reduce Motion on (phase 5 spec section 4.1). Pure, so the table is
/// tested row by row without a view. The Board, Town and level card views ask it instead of deciding on their own.
enum FeelMotion {
    /// The moments of the spec 4.1 table.
    enum Moment: CaseIterable {
        /// A generator or bread basket tap dropped a piece.
        case generatorTap
        /// A generator or bread basket tap was refused.
        case refusedTap
        /// Two pieces merged.
        case merge
        /// A top tier piece went to the town.
        case sendToTown
        /// Coins came in from a cottage bubble or the Town Hall gift (orders in 5B).
        case collectCoins
        /// A new town level refilled the energy.
        case energyRefilled
        /// A town building finished.
        case buildingFinished
        /// The town reached a new level.
        case newLevel
        /// Ten seconds passed without a touch.
        case idleNudge
    }

    /// The motions the views know how to play.
    enum Motion: Equatable {
        /// The piece arcs from the generator to its cell, and the generator squashes a little.
        case arcAndSquash
        /// The piece fades in where it lands.
        case fadeIn
        /// The generator shakes once.
        case shake
        /// No motion. The banner tells it, as before phase 5.
        case none
        /// Both pieces pull together and the new piece pops with a small sparkle, bigger for a higher tier
        /// (`mergePop(tier:)`).
        case pullAndPop
        /// The piece flies toward the Town tab, which gets a number badge (phase 5 decision D8: the system tab bar
        /// cannot bounce, so the bounce waits for the 5C tab bar).
        case flyToTab
        /// The piece fades out and the Town tab gets its number badge.
        case fadeOutWithBadge
        /// Coins fly to the coin count, which rolls up.
        case coinFlightAndRoll
        /// The coin count changes at once.
        case instantCount
        /// The energy count pulses.
        case pulse
        /// A dust puff, and the building settles in.
        case puffAndSettle
        /// A plain fade.
        case fade
        /// The full screen level card with a short burst of confetti.
        case cardWithConfetti
        /// The same card without confetti.
        case card
        /// Two pieces that can merge wiggle once.
        case wiggle
    }

    /// The motion for `moment`: the spec 4.1 table's Full column, or its Reduce Motion column when `reduceMotion` is on.
    static func motion(for moment: Moment, reduceMotion: Bool) -> Motion {
        switch moment {
        case .generatorTap:
            return reduceMotion ? .fadeIn : .arcAndSquash
        case .refusedTap:
            return reduceMotion ? .none : .shake
        case .merge:
            return reduceMotion ? .fadeIn : .pullAndPop
        case .sendToTown:
            return reduceMotion ? .fadeOutWithBadge : .flyToTab
        case .collectCoins:
            return reduceMotion ? .instantCount : .coinFlightAndRoll
        case .energyRefilled:
            return reduceMotion ? .none : .pulse
        case .buildingFinished:
            return reduceMotion ? .fade : .puffAndSettle
        case .newLevel:
            return reduceMotion ? .card : .cardWithConfetti
        case .idleNudge:
            return reduceMotion ? .none : .wiggle
        }
    }

    /// The new piece's peak scale in a merge pop: 1.12 plus 0.02 for each tier, so a tier 4 piece peaks at 1.2 (the
    /// spec's "1.0 to 1.2 to 1.0") and a higher tier pops bigger (1.16 for tier 2, 1.24 for tier 6).
    static func mergePop(tier: Int) -> CGFloat {
        1.12 + 0.02 * CGFloat(tier)
    }
}
```

- [ ] **Step 9: See the motion tests pass, with Task 7's tests still passing**

Run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/FeelMappingTests -only-testing:MergevaleTests/FeelHapticTests -only-testing:MergevaleTests/FeelMotionTests 2>&1 | tail -30
```

Expected: the tail ends with `Test Suite 'FeelMotionTests' passed` and `Executed 12 tests, with 0 failures (0 unexpected)`. After that comes `Test Suite 'Selected tests' passed` with `Executed N tests, with 0 failures (0 unexpected)`, where N is 37 (15 FeelMappingTests from Task 7, 10 FeelHapticTests, 12 FeelMotionTests). Then `** TEST SUCCEEDED **`. The haptic and Task 7 suite lines scroll above the last 30 lines; a failure in either would show as a failure count above 0 in the totals.

- [ ] **Step 10: Commit the motion table**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Feel/FeelMapping.swift AppTests/FeelMappingTests.swift && git commit -m "App: the motion table for each moment, full and Reduce Motion" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```

