### Task 13: The delivery motion

**Files:**
- Create: `App/Feel/CoinFlight.swift`, `App/Feel/DeliveryMotion.swift`, `App/Views/Spot.swift`
- Create (tests): `AppTests/DeliveryMotionTests.swift`
- Modify: `App/Views/BoardView.swift`, `App/Views/ContentView.swift`, `App/Views/OrderRow.swift`, `App/Views/TownView.swift`

A handed over piece flies from its cell to the order's card, then coins fly from the card to the count, which rolls as they land (spec 4.1 and 5.1). The town's coin flight moves out of `TownView` into `CoinFlight.swift`, so both screens use it. Views mark where things are with `.spot(_:)`, and the screen reads all marks at once (`SpotKey`). With Reduce Motion the piece fades out in its cell and the count changes at once.

- [ ] **Step 1: The tests first.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-13-the-delivery-motion.md --tests`

**Create `AppTests/DeliveryMotionTests.swift`:**

```swift
import MergevaleCore
import SwiftUI
import XCTest
@testable import Mergevale

/// Where a handed over piece and its coins fly (phase 5 spec sections 4.1 and 5.1).
@MainActor
final class DeliveryMotionTests: XCTestCase {
    /// A board with 44 point cells, 16 points in from the left and 200 down.
    private let board = CGRect(x: 16, y: 200, width: 7 * 44 + 6 * 6, height: 9 * 44 + 8 * 6)
    private let row = CGRect(x: 16, y: 90, width: 358, height: 75)
    private let plank = Item(chain: .lumber, tier: 2)

    func testTheCellsCenterOnTheScreenFollowsTheBoardsFrame() {
        XCTAssertEqual(DeliveryMotion.side(in: board), 44, accuracy: 0.001)
        XCTAssertEqual(DeliveryMotion.center(of: Coord(0, 0), in: board), CGPoint(x: 38, y: 222))
        XCTAssertEqual(DeliveryMotion.center(of: Coord(6, 8), in: board), CGPoint(x: 16 + 6 * 50 + 22, y: 200 + 8 * 50 + 22))
    }

    func testTheCardsSitAtTheRowsRightEnd() {
        XCTAssertEqual(OrderRow.cardCenter(slot: 0, places: 1, in: row), CGPoint(x: 374 - 38, y: 127.5))
        XCTAssertEqual(OrderRow.cardCenter(slot: 1, places: 2, in: row), CGPoint(x: 374 - 38, y: 127.5))
        XCTAssertEqual(OrderRow.cardCenter(slot: 0, places: 2, in: row), CGPoint(x: 374 - 38 - 84, y: 127.5))
    }

    func testThePieceFliesToTheCardAndShrinksToItsSizeThere() {
        let card = CGPoint(x: 336, y: 127.5)
        let ghost = DeliveryMotion.piece(
            feel: 7, item: plank, from: Coord(0, 0), card: card, board: board, reduceMotion: false
        )
        guard case .piece(let item, let from, let to, let seconds, let endScale, let fades) = ghost.kind else {
            return XCTFail("not a piece")
        }
        XCTAssertEqual(item, plank)
        XCTAssertEqual(from, CGPoint(x: 38, y: 222))
        XCTAssertEqual(to, card)
        XCTAssertEqual(seconds, DeliveryMotion.pieceSeconds)
        XCTAssertEqual(endScale, 34 / (44 * CellView.artShare), accuracy: 0.001)
        XCTAssertFalse(fades)
    }

    func testWithReduceMotionThePieceFadesWhereItWas() {
        let ghost = DeliveryMotion.piece(
            feel: 7, item: plank, from: Coord(2, 3), card: .zero, board: board, reduceMotion: true
        )
        guard case .piece(_, let from, let to, _, let endScale, let fades) = ghost.kind else { return XCTFail("not a piece") }
        XCTAssertEqual(from, to)
        XCTAssertEqual(endScale, 1)
        XCTAssertTrue(fades)
    }

    func testCoinsLandOnTheCoinPictureOfTheCount() {
        XCTAssertEqual(CoinFlight.landing(in: CGRect(x: 250, y: 60, width: 70, height: 32)), CGPoint(x: 267, y: 76))
    }
}
```

- [ ] **Step 2: See them fail.** `xcodegen generate -q`, then app tests `DeliveryMotionTests`.

Expected: the build fails; one of the errors is `cannot find 'DeliveryMotion' in scope`.

- [ ] **Step 3: The code.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-13-the-delivery-motion.md --code`

**Create `App/Feel/CoinFlight.swift`:**

```swift
import CoreGraphics
import SwiftUI

/// Coins on their way to a coin count (phase 5 spec section 4.1): from a collect bubble or the gift in the town, or from an
/// order's card above the board. Both points are in the space the flight's layer is drawn in.
struct CoinFlight: Identifiable, Equatable {
    let id: Int
    let from: CGPoint
    let to: CGPoint
    /// Seconds before the first coin leaves.
    var delay: Double = 0

    /// How long a coin takes to the count. The count's roll waits this long, so it turns as they land.
    static let seconds: Double = 0.5
    /// Coins in one flight. They leave one after another.
    static let coins = 3
    /// Seconds between two coins of one flight.
    static let gap: Double = 0.07

    /// Where a flight lands: the coin picture in the count's pill, 5 points of padding plus half its 24 point width from the
    /// left edge.
    static func landing(in count: CGRect) -> CGPoint {
        CGPoint(x: count.minX + 17, y: count.midY)
    }
}

/// The coins of one flight. `onLanded` runs when the last one lands. Decorative: hidden from VoiceOver, takes no taps.
struct CoinFlightView: View {
    let flight: CoinFlight
    let onLanded: () -> Void

    var body: some View {
        ForEach(0..<CoinFlight.coins, id: \.self) { i in
            FlyingCoin(
                from: flight.from,
                to: flight.to,
                delay: flight.delay + Double(i) * CoinFlight.gap,
                isLast: i == CoinFlight.coins - 1,
                onLanded: onLanded
            )
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// One coin flying to the count. Across and up move on different curves (slow then fast across, fast then slow up), so the
/// coin rises first and swings into the count. It shows only once it leaves.
private struct FlyingCoin: View {
    let from: CGPoint
    let to: CGPoint
    /// Seconds before this coin leaves, so the coins of one flight go one after another.
    let delay: Double
    /// True for the last coin of a flight: its landing ends the flight.
    let isLast: Bool
    /// Called when the last coin lands.
    let onLanded: () -> Void
    @State private var across: CGFloat = 0
    @State private var up: CGFloat = 0
    @State private var hasLeft = false

    var body: some View {
        Image(decorative: ArtNames.coin)
            .resizable()
            .scaledToFit()
            .frame(width: 22, height: 22)
            .opacity(hasLeft ? 1 : 0)
            .position(from)
            .offset(x: across)
            .offset(y: up)
            .onAppear {
                withAnimation(.linear(duration: 0.05).delay(delay)) {
                    hasLeft = true
                }
                withAnimation(.easeIn(duration: CoinFlight.seconds).delay(delay)) {
                    across = to.x - from.x
                }
                withAnimation(.easeOut(duration: CoinFlight.seconds).delay(delay)) {
                    up = to.y - from.y
                } completion: {
                    if isLast { onLanded() }
                }
            }
    }
}
```

**Create `App/Feel/DeliveryMotion.swift`:**

```swift
import MergevaleCore
import SwiftUI

/// The motion of handing a piece over (phase 5 spec sections 4.1 and 5.1), as pure math the tests can check: the piece flies
/// from its cell to the order's card, then coins fly from the card to the count. With Reduce Motion the piece fades out where
/// it was and the count changes at once.
enum DeliveryMotion {
    /// The piece's flight to the card, in seconds. The coins leave as it lands.
    static let pieceSeconds: Double = 0.35

    /// The cell side of a board drawn in `frame`.
    static func side(in frame: CGRect) -> CGFloat {
        (frame.width - BoardGeometry.gap * CGFloat(Board.width - 1)) / CGFloat(Board.width)
    }

    /// The center of cell `c` of a board drawn in `frame`.
    static func center(of c: Coord, in frame: CGRect) -> CGPoint {
        let inBoard = BoardGeometry.center(c, side: side(in: frame))
        return CGPoint(x: frame.minX + inBoard.x, y: frame.minY + inBoard.y)
    }

    /// The flying piece for a delivery: from its cell to the card, shrinking to the size it has there, or fading out in its
    /// cell with Reduce Motion.
    static func piece(
        feel id: Int, item: Item, from c: Coord, card: CGPoint, board: CGRect, reduceMotion: Bool
    ) -> BoardGhost {
        let start = center(of: c, in: board)
        let key = BoardGhost.Key(feel: id, slot: 0)
        guard FeelMotion.motion(for: .handOver, reduceMotion: reduceMotion) == .flyToCard else {
            return BoardGhost(id: key, kind: .piece(
                item: item, from: start, to: start, seconds: BoardMotion.fadeSeconds, endScale: 1, fades: true
            ))
        }
        let size = side(in: board) * CellView.artShare
        return BoardGhost(id: key, kind: .piece(
            item: item, from: start, to: card, seconds: pieceSeconds, endScale: size > 0 ? 34 / size : 1, fades: false
        ))
    }
}

/// Draws the deliveries in flight over the whole board screen. It reads the feel log, so the game never waits for it, and
/// skips what was logged before it appeared. Decorative: hidden from VoiceOver, takes no taps.
struct DeliveryFlights: View {
    let model: GameModel
    /// Where the board, the order row and the coin count are, in this view's space.
    let frames: [Spot: CGRect]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The newest feel handled.
    @State private var cursor = 0
    @State private var pieces: [BoardGhost] = []
    @State private var coins: [CoinFlight] = []

    var body: some View {
        ZStack {
            ForEach(pieces) { piece in
                BoardGhostView(ghost: piece, side: frames[.board].map(DeliveryMotion.side(in:)) ?? 0)
            }
            ForEach(coins) { flight in
                CoinFlightView(flight: flight) {
                    coins.removeAll { $0.id == flight.id }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear { cursor = model.feels.last?.id ?? cursor }
        .onChange(of: model.feels.last?.id) { play() }
    }

    private func play() {
        let fresh = model.feels.filter { $0.id > cursor }
        cursor = model.feels.last?.id ?? cursor
        guard let board = frames[.board], let row = frames[.orderRow], let count = frames[.coins] else { return }
        for feel in fresh {
            guard case .orderDelivered(let from, let item, let slot, _) = feel.event else { continue }
            // The card has gone, but its place is still there.
            let card = OrderRow.cardCenter(slot: slot, places: max(model.orderPlaces.count, slot + 1), in: row)
            let piece = DeliveryMotion.piece(
                feel: feel.id, item: item, from: from, card: card, board: board, reduceMotion: reduceMotion
            )
            pieces.append(piece)
            Task {
                try? await Task.sleep(for: .seconds(piece.kind.seconds + 0.1))
                pieces.removeAll { $0.id == piece.id }
            }
            if FeelMotion.motion(for: .collectCoins, reduceMotion: reduceMotion) == .coinFlightAndRoll {
                coins.append(CoinFlight(
                    id: feel.id, from: card, to: CoinFlight.landing(in: count), delay: DeliveryMotion.pieceSeconds
                ))
            }
        }
    }
}
```

**Edit `App/Views/BoardView.swift`:**

```diff
--- a/App/Views/BoardView.swift
+++ b/App/Views/BoardView.swift
@@ -93,6 +93,7 @@ struct BoardView: View {
         }
         .frame(width: length(Board.width, side), height: length(Board.height, side), alignment: .topLeading)
         .coordinateSpace(name: "board")
+        .spot(.board)
         // Every feel past the cursor plays, so the feels of one action (a merge and a landing) or of two quick actions
         // in one update all count.
         .onChange(of: model.feels.last?.id) {
```

**Edit `App/Views/ContentView.swift`:**

```diff
--- a/App/Views/ContentView.swift
+++ b/App/Views/ContentView.swift
@@ -27,8 +27,10 @@ struct ContentView: View {
                 Spacer(minLength: 0)
                 EnergyCount(model: model)
                     .fixedSize(horizontal: true, vertical: false)
-                CoinCount(coins: model.state.coins)
+                // On this screen coins come in only from orders, so a rise waits for the piece and the coins to fly.
+                CoinCount(coins: model.state.coins, rollDelay: DeliveryMotion.pieceSeconds + CoinFlight.seconds)
                     .fixedSize(horizontal: true, vertical: false)
+                    .spot(.coins)
                 Button {
                     showingSettings = true
                 } label: {
@@ -47,9 +49,16 @@ struct ContentView: View {
                 }
             }
             OrderRow(model: model) { showingPoster = true }
+                .spot(.orderRow)
             BoardView(model: model)
         }
         .padding()
+        // A handed over piece flies from its cell to the order's card, and the coins from there to the count.
+        .overlayPreferenceValue(SpotKey.self) { anchors in
+            GeometryReader { geo in
+                DeliveryFlights(model: model, frames: anchors.mapValues { geo[$0] })
+            }
+        }
         .background { SceneBackground(scene: model.scene) }
         .sheet(isPresented: $showingSettings) {
             SettingsSheet(model: model, sounds: sounds)
```

**Edit `App/Views/OrderRow.swift`:**

```diff
--- a/App/Views/OrderRow.swift
+++ b/App/Views/OrderRow.swift
@@ -32,6 +32,13 @@ struct OrderRow: View {
         places(model.orderPlaces, isSending: model.selectedTopTierItem != nil)
     }
 
+    /// The center of the card in place `slot` of `places`, counted from the left, in a row with `frame`. The cards sit at the
+    /// row's right end.
+    static func cardCenter(slot: Int, places: Int, in frame: CGRect) -> CGPoint {
+        let fromRight = CGFloat(places - 1 - slot) * (OrderCard.width + gap) + OrderCard.width / 2
+        return CGPoint(x: frame.maxX - fromRight, y: frame.midY)
+    }
+
     var body: some View {
         let places = Self.places(for: model)
         ruler
```

**Create `App/Views/Spot.swift`:**

```swift
import SwiftUI

/// A place on a screen that something flies to or the tutorial's hand points at. The view that owns the place marks itself
/// with `spot(_:)`, and the screen reads where each one is (`SpotKey`), so no view passes its frame around by hand.
enum Spot: Hashable {
    /// The board's grid of cells.
    case board
    /// The row with the Goal card and the order cards.
    case orderRow
    /// The coin count.
    case coins
}

/// The marked places, as anchors the screen turns into frames in its own space.
struct SpotKey: PreferenceKey {
    static let defaultValue: [Spot: Anchor<CGRect>] = [:]

    static func reduce(value: inout [Spot: Anchor<CGRect>], nextValue: () -> [Spot: Anchor<CGRect>]) {
        value.merge(nextValue()) { _, new in new }
    }
}

extension View {
    /// Marks this view as `spot`. Places marked inside it keep their own marks.
    func spot(_ spot: Spot) -> some View {
        transformAnchorPreference(key: SpotKey.self, value: .bounds) { spots, anchor in
            spots[spot] = anchor
        }
    }
}
```

**Edit `App/Views/TownView.swift`:**

```diff
--- a/App/Views/TownView.swift
+++ b/App/Views/TownView.swift
@@ -97,7 +97,7 @@ struct TownView: View {
                 .layoutPriority(1)
             levelLine
             Spacer(minLength: 0)
-            CoinCount(coins: model.state.coins, rollDelay: Self.coinFlightSeconds)
+            CoinCount(coins: model.state.coins, rollDelay: CoinFlight.seconds)
                 .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("town")) } action: { coinFrame = $0 }
                 .layoutPriority(1)
             Button {
@@ -207,11 +207,6 @@ struct TownView: View {
         }
     }
 
-    /// How long a coin takes from the bubble to the count. The count's roll waits this long, so it turns as they land.
-    static let coinFlightSeconds: Double = 0.5
-    /// Coins in one flight. They leave one after another.
-    static let coinsPerFlight = 3
-
     /// Plays feels from now on: everything already in the log is skipped, never replayed (phase 5 decision D2).
     private func startLive() {
         feelCursor = model.feels.last?.id ?? feelCursor
@@ -246,8 +241,7 @@ struct TownView: View {
         flights.append(CoinFlight(
             id: flightCount,
             from: Self.bubblePoint(for: b, gridFrame: gridFrame, tileSide: tileSide),
-            // The coin picture in the pill: 5 points of padding plus half its 24 point width from the left edge.
-            to: CGPoint(x: coinFrame.minX + 17, y: coinFrame.midY)
+            to: CoinFlight.landing(in: coinFrame)
         ))
     }
 
@@ -269,62 +263,13 @@ struct TownView: View {
         GeometryReader { proxy in
             let origin = proxy.frame(in: .named("town")).origin
             ForEach(flights) { flight in
-                ForEach(0..<Self.coinsPerFlight, id: \.self) { i in
-                    FlyingCoin(
-                        from: CGPoint(x: flight.from.x - origin.x, y: flight.from.y - origin.y),
-                        to: CGPoint(x: flight.to.x - origin.x, y: flight.to.y - origin.y),
-                        delay: Double(i) * 0.07,
-                        isLast: i == Self.coinsPerFlight - 1
-                    ) {
-                        flights.removeAll { $0.id == flight.id }
-                    }
+                CoinFlightView(flight: flight) {
+                    flights.removeAll { $0.id == flight.id }
                 }
             }
+            .offset(x: -origin.x, y: -origin.y)
         }
         .allowsHitTesting(false)
         .accessibilityHidden(true)
     }
 }
-
-/// Coins on their way from a collect bubble to the coin count, both points in the "town" space.
-private struct CoinFlight: Identifiable, Equatable {
-    let id: Int
-    let from: CGPoint
-    let to: CGPoint
-}
-
-/// One coin flying from a collect bubble to the coin count (phase 5 spec section 4.1). Across and up move on different
-/// curves (slow then fast across, fast then slow up), so the coin rises first and swings into the count. Decorative:
-/// hidden from VoiceOver, takes no taps.
-private struct FlyingCoin: View {
-    let from: CGPoint
-    let to: CGPoint
-    /// Seconds before this coin leaves, so the coins of one collect go one after another.
-    let delay: Double
-    /// True for the last coin of a collect: its landing ends the flight.
-    let isLast: Bool
-    /// Called when the last coin lands.
-    let onLanded: () -> Void
-    @State private var across: CGFloat = 0
-    @State private var up: CGFloat = 0
-
-    var body: some View {
-        Image(decorative: ArtNames.coin)
-            .resizable()
-            .scaledToFit()
-            .frame(width: 22, height: 22)
-            .position(from)
-            .offset(x: across)
-            .offset(y: up)
-            .onAppear {
-                withAnimation(.easeIn(duration: TownView.coinFlightSeconds).delay(delay)) {
-                    across = to.x - from.x
-                }
-                withAnimation(.easeOut(duration: TownView.coinFlightSeconds).delay(delay)) {
-                    up = to.y - from.y
-                } completion: {
-                    if isLast { onLanded() }
-                }
-            }
-    }
-}
```

- [ ] **Step 4: The same tests pass.** Run Step 2's commands again.

Expected tests in each class, 0 failures: DeliveryMotionTests 5.

- [ ] **Step 5: Everything passes.** All core tests and all app tests (they can run at the same time).

Expected: core 328, app 542, 0 failures.

- [ ] **Step 6: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git status --short
git add App/Feel/CoinFlight.swift \
  App/Feel/DeliveryMotion.swift \
  App/Views/BoardView.swift \
  App/Views/ContentView.swift \
  App/Views/OrderRow.swift \
  App/Views/Spot.swift \
  App/Views/TownView.swift \
  AppTests/DeliveryMotionTests.swift
git commit -m "A handed over piece flies to its card, and the coins to the count"
git status --short
```

Expected: only the files of this task, then nothing. Add your harness's attribution lines to the commit.

