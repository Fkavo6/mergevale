### Task 6: Two sounds and the delivery in the feel log

**Files:**
- Create: `App/Resources/Sounds/bell.caf`, `App/Resources/Sounds/order-delivered.caf`
- Modify: `App/Feel/BoardMotion.swift`, `App/Feel/FeelEvent.swift`, `App/Feel/FeelHaptic.swift`, `App/Feel/FeelMapping.swift`, `App/Feel/SoundName.swift`, `App/Resources/Sounds/SOURCES.md`
- Modify (tests): `AppTests/BundledSoundsTests.swift`, `AppTests/FeelMappingTests.swift`

The order delivered sound and the bell, from two of the Kenney packs the game already uses, and the new `FeelEvent.orderDelivered`. A delivery plays its own sound (so the Hand over button plays none) and the success haptic. Its motion, `handOver`, is in the motion table with both versions; Task 13 draws it. The bell has no event: the scene plays it at its caption (Task 10).

- [ ] **Step 1: Make the two sound files.** The originals are in `build/kenney-5a/` (git-ignored; if the folder is gone, download Interface Sounds and Impact Sounds again from the addresses in `App/Resources/Sounds/SOURCES.md`, into new folders named `interface-sounds` and `impact-sounds`).

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && S=App/Resources/Sounds && W=build/kenney-5a && T=$(mktemp -d)
one() { SRC=$(find "$W/$1" -name "$2" | head -1); ffmpeg -v error -y -i "$SRC" -ac 1 -ar 44100 -c:a pcm_s16le "$T/tmp.wav" && afconvert -f caff -d ima4 "$T/tmp.wav" "$S/$3"; }
one interface-sounds confirmation_002.ogg order-delivered.caf
one impact-sounds impactBell_heavy_001.ogg bell.caf
for f in order-delivered bell; do afinfo "$S/$f.caf" | grep -E "estimated duration|Data format"; done
```

Expected: about 0.54 seconds for order-delivered and 1.74 for bell, both `1 ch, 44100 Hz, 'ima4'`.

- [ ] **Step 2: The tests first.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-06-two-sounds-and-the-delivery-in.md --tests`

**Edit `AppTests/BundledSoundsTests.swift`:**

```diff
--- a/AppTests/BundledSoundsTests.swift
+++ b/AppTests/BundledSoundsTests.swift
@@ -62,7 +62,7 @@ final class BundledSoundsTests: XCTestCase {
     func testTheFileNamesMatchTheSoundList() {
         XCTAssertEqual(SoundName.allCases.map(\.rawValue), [
             "generator-tap", "merge-2", "merge-3", "merge-4", "merge-5", "merge-6", "refused", "send-to-town", "coins",
-            "building-finished", "new-level", "button", "sheet-open", "sheet-close",
+            "order-delivered", "building-finished", "new-level", "button", "sheet-open", "sheet-close", "bell",
         ])
     }
 
```

**Edit `AppTests/FeelMappingTests.swift`:**

```diff
--- a/AppTests/FeelMappingTests.swift
+++ b/AppTests/FeelMappingTests.swift
@@ -72,6 +72,11 @@ final class FeelMappingTests: XCTestCase {
         XCTAssertEqual(FeelSound.cues(for: [.coinsCollected(amount: 25, source: .gift(buildingID: nil))]), [.coins])
     }
 
+    func testAHandedOverPiecePlaysTheOrderSoundAndNoCoinSound() {
+        let event = FeelEvent.orderDelivered(from: Coord(2, 2), item: Item(chain: .lumber, tier: 2), slot: 0, coins: 2)
+        XCTAssertEqual(FeelSound.cues(for: [event]), [.orderDelivered])
+    }
+
     func testABuildingFinishingPlaysTheJingle() {
         XCTAssertEqual(FeelSound.cues(for: [.buildingFinished(id: 4)]), [.buildingFinished])
     }
@@ -145,6 +150,11 @@ final class FeelHapticTests: XCTestCase {
         XCTAssertEqual(FeelHaptic.kind(of: .buildingFinished(id: 3)), .success)
     }
 
+    func testADeliveredOrderIsASuccess() {
+        let event = FeelEvent.orderDelivered(from: a, item: Item(chain: .lumber, tier: 2), slot: 1, coins: 2)
+        XCTAssertEqual(FeelHaptic.kind(of: event), .success)
+    }
+
     func testSpawnsSendsLandingsCoinsAndEnergyStartingHaveNoHaptic() {
         let quiet: [FeelEvent] = [
             .spawned(from: a, to: b, item: Item(chain: .lumber, tier: 1)),
@@ -232,6 +242,11 @@ final class FeelMotionTests: XCTestCase {
         XCTAssertEqual(row(.collectCoins).reduced, .instantCount)
     }
 
+    func testAHandedOverPieceFliesToTheCardOrFadesOutWithReduceMotion() {
+        XCTAssertEqual(row(.handOver).full, .flyToCard)
+        XCTAssertEqual(row(.handOver).reduced, .fadeOut)
+    }
+
     func testEnergyRefilledPulsesOrStaysStillWithReduceMotion() {
         XCTAssertEqual(row(.energyRefilled).full, .pulse)
         XCTAssertEqual(row(.energyRefilled).reduced, FeelMotion.Motion.none)
@@ -253,7 +268,7 @@ final class FeelMotionTests: XCTestCase {
     }
 
     func testEveryMomentMovesInFullAndChangesWithReduceMotion() {
-        XCTAssertEqual(FeelMotion.Moment.allCases.count, 9, "one row per moment of the spec 4.1 table")
+        XCTAssertEqual(FeelMotion.Moment.allCases.count, 10, "one per row of the spec 4.1 table, and the hand over")
         for moment in FeelMotion.Moment.allCases {
             XCTAssertNotEqual(row(moment).full, FeelMotion.Motion.none, "\(moment)")
             XCTAssertNotEqual(row(moment).full, row(moment).reduced, "\(moment)")
```

- [ ] **Step 3: See them fail.** `xcodegen generate -q`, then app tests `BundledSoundsTests`, `FeelMappingTests`.

Expected: the build fails; one of the errors is `type 'SoundName' has no member 'orderDelivered'`.

- [ ] **Step 4: The code.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-06-two-sounds-and-the-delivery-in.md --code`

**Edit `App/Feel/BoardMotion.swift`:**

```diff
--- a/App/Feel/BoardMotion.swift
+++ b/App/Feel/BoardMotion.swift
@@ -229,8 +229,9 @@ enum BoardMotion {
         min(max(hypot(offset.width, offset.height) * 0.3, 24), 90)
     }
 
-    /// Adds one feel's motion to `plan`. Town feels and generator landings move nothing on the board: spec 4.1 gives a
-    /// landing no motion, and the town's moments play on the Town tab.
+    /// Adds one feel's motion to `plan`. Town feels, generator landings and deliveries move nothing here: spec 4.1 gives a
+    /// landing no motion, the town's moments play on the Town tab, and a handed over piece flies off the board to its card,
+    /// which the board screen draws over both (`DeliveryFlights`).
     private static func add(_ feel: Feel, to plan: inout BoardMotionPlan, side: CGFloat, reduceMotion: Bool) {
         let id = feel.id
         switch feel.event {
@@ -276,7 +277,7 @@ enum BoardMotion {
             default:
                 break
             }
-        case .generatorLanded, .coinsCollected, .buildingFinished, .energyStarted:
+        case .generatorLanded, .coinsCollected, .orderDelivered, .buildingFinished, .energyStarted:
             break
         }
     }
```

**Edit `App/Feel/FeelEvent.swift`:**

```diff
--- a/App/Feel/FeelEvent.swift
+++ b/App/Feel/FeelEvent.swift
@@ -39,6 +39,9 @@ enum FeelEvent: Equatable, Sendable {
     case generatorLanded(chain: ChainID, at: Coord)
     /// `amount` coins went into the total.
     case coinsCollected(amount: Int, source: CoinSource)
+    /// The piece in `from` went to a villager for their order, which paid `coins` (phase 5 spec section 5.1). `slot` is the
+    /// place the order's card had in the row, 0 or 1, because the card has already gone when a view reads this.
+    case orderDelivered(from: Coord, item: Item, slot: Int, coins: Int)
     /// Building `id` finished.
     case buildingFinished(id: Int)
     /// Energy turned on with the first cottage (phase 4 spec section 4.1).
```

**Edit `App/Feel/FeelHaptic.swift`:**

```diff
--- a/App/Feel/FeelHaptic.swift
+++ b/App/Feel/FeelHaptic.swift
@@ -12,8 +12,8 @@ enum FeelHaptic {
         case mediumTap
         /// A refused generator or basket tap (the spec's soft warning).
         case warning
-        /// A finished building. The new town level card plays it too (`FeelDirector.levelMomentShown()`), and a
-        /// delivered order will in 5B.
+        /// A finished building or a delivered order. The new town level card plays it too
+        /// (`FeelDirector.levelMomentShown()`).
         case success
 
         /// The system feedback for this kind. The two taps differ in intensity as well as weight: on the iOS 27.2
@@ -44,7 +44,7 @@ enum FeelHaptic {
             return item.tier >= mediumTapTier ? .mediumTap : .lightTap
         case .refused:
             return .warning
-        case .buildingFinished:
+        case .buildingFinished, .orderDelivered:
             return .success
         case .spawned, .sentToTown, .generatorLanded, .coinsCollected, .energyStarted:
             return nil
```

**Edit `App/Feel/FeelMapping.swift`:**

```diff
--- a/App/Feel/FeelMapping.swift
+++ b/App/Feel/FeelMapping.swift
@@ -34,6 +34,8 @@ enum FeelSound {
             return .sendToTown
         case .coinsCollected:
             return .coins
+        case .orderDelivered:
+            return .orderDelivered
         case .buildingFinished:
             return .buildingFinished
         case .generatorLanded, .energyStarted:
@@ -50,7 +52,7 @@ enum FeelSound {
 /// Which motion each moment plays, in full and with Reduce Motion on (phase 5 spec section 4.1). Pure, so the table is
 /// tested row by row without a view. The Board, Town and level card views ask it instead of deciding on their own.
 enum FeelMotion {
-    /// The moments of the spec 4.1 table.
+    /// The moments of the spec 4.1 table, and handing a piece to a villager (phase 5 spec section 5.1).
     enum Moment: CaseIterable {
         /// A generator or bread basket tap dropped a piece.
         case generatorTap
@@ -60,8 +62,10 @@ enum FeelMotion {
         case merge
         /// A top tier piece went to the town.
         case sendToTown
-        /// Coins came in from a cottage bubble or the Town Hall gift (orders in 5B).
+        /// Coins came in from a cottage bubble, the Town Hall gift or an order.
         case collectCoins
+        /// A piece went to a villager for their order.
+        case handOver
         /// A new town level refilled the energy.
         case energyRefilled
         /// A town building finished.
@@ -90,6 +94,10 @@ enum FeelMotion {
         case flyToTab
         /// The piece fades out and the Town tab gets its number badge.
         case fadeOutWithBadge
+        /// The piece flies to the order's card and is gone when it gets there.
+        case flyToCard
+        /// The piece fades out where it was.
+        case fadeOut
         /// Coins fly to the coin count, which rolls up.
         case coinFlightAndRoll
         /// The coin count changes at once.
@@ -121,6 +129,8 @@ enum FeelMotion {
             return reduceMotion ? .fadeOutWithBadge : .flyToTab
         case .collectCoins:
             return reduceMotion ? .instantCount : .coinFlightAndRoll
+        case .handOver:
+            return reduceMotion ? .fadeOut : .flyToCard
         case .energyRefilled:
             return reduceMotion ? .none : .pulse
         case .buildingFinished:
```

**Edit `App/Feel/SoundName.swift`:**

```diff
--- a/App/Feel/SoundName.swift
+++ b/App/Feel/SoundName.swift
@@ -19,6 +19,8 @@ enum SoundName: String, CaseIterable, Sendable {
     case sendToTown = "send-to-town"
     /// Coins collected from a cottage or the Town Hall's gift.
     case coins
+    /// A piece is handed to a villager for an order.
+    case orderDelivered = "order-delivered"
     /// A building is finished.
     case buildingFinished = "building-finished"
     /// The new town level card opens.
@@ -29,6 +31,8 @@ enum SoundName: String, CaseIterable, Sendable {
     case sheetOpen = "sheet-open"
     /// A sheet closes.
     case sheetClose = "sheet-close"
+    /// The Town Hall bell, in the scene where it first rings (phase 5 spec section 5.3).
+    case bell
 
     /// The file type of every sound: Core Audio files (IMA4, mono, 44.1 kHz), which iOS plays without decoding Ogg.
     static let fileExtension = "caf"
```

**Edit `App/Resources/Sounds/SOURCES.md`:**

```diff
--- a/App/Resources/Sounds/SOURCES.md
+++ b/App/Resources/Sounds/SOURCES.md
@@ -14,7 +14,7 @@ The game does not use the Kenney logo and does not suggest that Kenney endorses
 ## The files
 
 Downloaded from kenney.nl on 2026-12-13. Every original is an Ogg Vorbis file at 44.1 kHz, which iOS does not play, so
-each one was changed the same way: mixed down to mono (all but the three marked "already mono" were stereo), kept at
+each one was changed the same way: mixed down to mono (all but the four marked "already mono" were stereo), kept at
 44.1 kHz, and saved as an IMA4 Core Audio file (.caf). The merge files were also raised in pitch with ffmpeg's asetrate
 filter, which plays the sound faster and so also makes it shorter by the same factor.
 
@@ -27,11 +27,13 @@ filter, which plays the sound faster and so also makes it shorter by the same fa
 - refused.caf: Interface Sounds, Audio/error_004.ogg
 - send-to-town.caf: Interface Sounds, Audio/maximize_006.ogg (already mono)
 - coins.caf: Impact Sounds, Audio/impactMetal_light_001.ogg
+- order-delivered.caf: Interface Sounds, Audio/confirmation_002.ogg (already mono)
 - building-finished.caf: Music Jingles, Audio/Pizzicato jingles/jingles_PIZZI04.ogg
 - new-level.caf: Music Jingles, Audio/Pizzicato jingles/jingles_PIZZI07.ogg
 - button.caf: UI Audio, Audio/click3.ogg
 - sheet-open.caf: Interface Sounds, Audio/open_002.ogg (already mono)
 - sheet-close.caf: Interface Sounds, Audio/close_002.ogg (already mono)
+- bell.caf: Impact Sounds, Audio/impactBell_heavy_001.ogg (the longest ring of the pack's five heavy bells, 1.7 seconds)
 
 The sounds were picked by file name and length, not by ear. A listening pass on the phone may swap some; any swap
 updates this list.
```

- [ ] **Step 5: The same tests pass.** Run Step 3's commands again.

Expected tests in each class, 0 failures: BundledSoundsTests 7, FeelMappingTests 40.

- [ ] **Step 6: Everything passes.** All core tests and all app tests (they can run at the same time).

Expected: core 328, app 478, 0 failures.

- [ ] **Step 7: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git status --short
git add App/Feel/BoardMotion.swift \
  App/Feel/FeelEvent.swift \
  App/Feel/FeelHaptic.swift \
  App/Feel/FeelMapping.swift \
  App/Feel/SoundName.swift \
  App/Resources/Sounds/SOURCES.md \
  App/Resources/Sounds/bell.caf \
  App/Resources/Sounds/order-delivered.caf \
  AppTests/BundledSoundsTests.swift \
  AppTests/FeelMappingTests.swift
git commit -m "Order delivered and bell sounds; a delivery in the feel log"
git status --short
```

Expected: only the files of this task, then nothing. Add your harness's attribution lines to the commit.

