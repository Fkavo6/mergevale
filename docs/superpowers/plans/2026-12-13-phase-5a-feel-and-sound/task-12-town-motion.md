### Task 12: Town motion (coins fly to a rolling count, buildings settle with a dust puff, the energy count pulses)

Coin flights and dust puffs are driven from the model's feel log (`model.feels`, decision D2): TownView keeps its own cursor, set to the newest id whenever it starts playing, and plays `.coinsCollected` and `.buildingFinished` only while it is "live" (on screen and the app in front). So nothing replays after a tab switch, at launch, or after time away (D9). A finish held under the Shop (D3) plays its puff and settle when the Shop closes, on a building already drawn finished under the sheet; that is intended. The town's first cottage goes straight from blueprint to finished (0 seconds), so it changes from the blueprint view to the picture: with full motion it still settles with a puff, and with Reduce Motion it swaps with no fade, which spec 4.1 allows ("a crossfade or no movement"). The energy pulse lives on the Board tab, but the level card usually closes on the Town tab, so `EnergyCount` remembers the last `model.energyPulse` it played and plays a waiting one when it is next on screen. Every Reduce Motion choice goes through `FeelMotion.motion(for:reduceMotion:)` (Task 8). Sounds and haptics stay in RootView (Task 9); nothing here plays a sound. Line numbers are from branch phase-5; Tasks 1 to 11 do not touch these files.

**Files:**
- Create: `App/Views/DustPuff.swift`
- Modify: `App/Views/TownView.swift` (lines 11-12 state; 17 grid call; 28-37 body modifiers; 50-51 coin count; 133-135 new Feel section after `tile(at:gridFrame:tileSide:)`, plus two private types at the end of the file)
- Modify: `App/Views/TownGridView.swift` (lines 6-8 properties; 81-94 the build state switch; 101-102 settle and puff after the frame)
- Modify: `App/Views/CoinCount.swift` (whole file, 27 lines)
- Modify: `App/Views/EnergyCount.swift` (lines 4-5 doc comment; 6-25 state, pulse and helper)
- Test: `AppTests/ViewTextTests.swift` (append inside the class, after line 210)

- [ ] **Step 1: Write the failing tests.** In `AppTests/ViewTextTests.swift`, the class ends today with:

```swift
        XCTAssertNil(TownView.tile(at: CGPoint(x: 100, y: 200), gridFrame: frame, tileSide: 0))
    }
}
```

Replace those three lines with:

```swift
        XCTAssertNil(TownView.tile(at: CGPoint(x: 100, y: 200), gridFrame: frame, tileSide: 0))
    }

    // MARK: Coin flight (phase 5 spec section 4.1)

    func testTheBubblePointIsTheMiddleOfTheBubbleOverACottage() {
        // A 2 by 2 cottage at (2, 3) on the grid above (tiles from (40, 130)): its footprint's middle is
        // x 40 + 3 * 44 = 172. Its top edge is y 130 + 3 * 44 = 262; the bubble's 44 point frame is raised 0.55 of a
        // tile (24.2) above that, so the bubble's middle is 262 - 24.2 + 22 = 259.8.
        let cottage = Building(id: 1, kind: .cottage, origin: Coord(2, 3))
        let p = TownView.bubblePoint(for: cottage, gridFrame: frame, tileSide: 44)
        XCTAssertEqual(p.x, 172, accuracy: 0.001)
        XCTAssertEqual(p.y, 259.8, accuracy: 0.001)
    }

    func testTheBubblePointIsCenteredOverAOneTileOvenAndAThreeTileTownHall() {
        let oven = TownView.bubblePoint(
            for: Building(id: 1, kind: .oven, origin: Coord(5, 0)), gridFrame: frame, tileSide: 44
        )
        XCTAssertEqual(oven.x, 40 + 5.5 * 44, accuracy: 0.001)
        XCTAssertEqual(oven.y, 130 - 24.2 + 22, accuracy: 0.001)
        let hall = TownView.bubblePoint(
            for: Building(id: 2, kind: .townhall, origin: Coord(0, 6)), gridFrame: frame, tileSide: 44
        )
        XCTAssertEqual(hall.x, 40 + 1.5 * 44, accuracy: 0.001)
        XCTAssertEqual(hall.y, 130 + 6 * 44 - 24.2 + 22, accuracy: 0.001)
    }

    func testCoinsFlyFromTheCollectedCottageAndAGiftFromTheTownHall() {
        var town = GameState.newGame().town
        town.buildings.append(Building(id: 1, kind: .cottage, origin: Coord(0, 0)))
        town.buildings.append(Building(id: 2, kind: .townhall, origin: Coord(4, 0)))
        XCTAssertEqual(TownView.building(for: .building(id: 1), in: town)?.kind, .cottage)
        XCTAssertEqual(TownView.building(for: .gift(buildingID: 2), in: town)?.kind, .townhall)
        XCTAssertNil(
            TownView.building(for: .gift(buildingID: nil), in: town), "a gift with no Town Hall flies from nowhere"
        )
        XCTAssertNil(TownView.building(for: .building(id: 9), in: town), "a building that is gone")
    }

    func testTheTownCoinCountRollsUpOnlyForARiseWithMotionOn() {
        XCTAssertTrue(CoinCount.rollsUp(from: 100, to: 120, rollDelay: 0.5, reduceMotion: false))
        XCTAssertFalse(
            CoinCount.rollsUp(from: 120, to: 100, rollDelay: 0.5, reduceMotion: false), "a spend changes at once"
        )
        XCTAssertFalse(CoinCount.rollsUp(from: 100, to: 100, rollDelay: 0.5, reduceMotion: false))
        XCTAssertFalse(
            CoinCount.rollsUp(from: 100, to: 120, rollDelay: nil, reduceMotion: false), "the Board header and the Shop"
        )
        XCTAssertFalse(
            CoinCount.rollsUp(from: 100, to: 120, rollDelay: 0.5, reduceMotion: true),
            "Reduce Motion: the count changes at once"
        )
    }
}
```

- [ ] **Step 2: Run the tests and see them fail.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/ViewTextTests 2>&1 | tail -30
```

Expected: the test target does not compile, with `error: type 'TownView' has no member 'bubblePoint'`, `error: type 'TownView' has no member 'building'` and `error: type 'CoinCount' has no member 'rollsUp'`, then `** TEST FAILED **`.

- [ ] **Step 3: Add the three pure functions.** In `App/Views/TownView.swift`, the type ends today (lines 133-135) with:

```swift
        return Coord(Int(floor((point.x - left) / tileSide)), Int(floor((point.y - top) / tileSide)))
    }
}
```

Replace those three lines with:

```swift
        return Coord(Int(floor((point.x - left) / tileSide)), Int(floor((point.y - top) / tileSide)))
    }

    // MARK: Feel (phase 5 spec section 4.1)

    /// The middle of the collect bubble over building `b`, in the "town" space: centered over the footprint, with the
    /// bubble's 44 point frame raised 0.55 of a tile above the building's top edge, as TownGridView draws it. The grid
    /// is centered in its frame, with the same insets as `tile(at:gridFrame:tileSide:)`.
    static func bubblePoint(for b: Building, gridFrame: CGRect, tileSide: CGFloat) -> CGPoint {
        let left = gridFrame.minX + (gridFrame.width - tileSide * CGFloat(Town.width)) / 2
        let top = gridFrame.minY + (gridFrame.height - tileSide * CGFloat(Town.height)) / 2
        return CGPoint(
            x: left + (CGFloat(b.origin.x) + CGFloat(b.spec.width) / 2) * tileSide,
            y: top + CGFloat(b.origin.y) * tileSide - tileSide * 0.55 + 22
        )
    }

    /// The building coins came from: the cottage whose bubble was collected, or the Town Hall for the gift. Nil for a
    /// gift with no Town Hall or a building that is gone, and then no coins fly.
    static func building(for source: CoinSource, in town: Town) -> Building? {
        switch source {
        case .building(let id): town.building(id: id)
        case .gift(let id): id.flatMap { town.building(id: $0) }
        }
    }
}
```

In `App/Views/CoinCount.swift`, the type ends today (lines 24-27) with:

```swift
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(coins) coins")
    }
}
```

Replace those four lines with:

```swift
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(coins) coins")
    }

    /// True when a change from `old` to `new` coins rolls up after the flight (phase 5 spec section 4.1): only a rise,
    /// only where coins fly to this count (`rollDelay` set), and not with Reduce Motion, where the count changes at
    /// once. A spend always changes at once.
    static func rollsUp(from old: Int, to new: Int, rollDelay: Double?, reduceMotion: Bool) -> Bool {
        rollDelay != nil && new > old
            && FeelMotion.motion(for: .collectCoins, reduceMotion: reduceMotion) == .coinFlightAndRoll
    }
}
```

- [ ] **Step 4: Run the tests and see them pass.** Same command as Step 2. Expected: `Executed 24 tests, with 0 failures (0 unexpected)` and `** TEST SUCCEEDED **`.

- [ ] **Step 5: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Views/TownView.swift App/Views/CoinCount.swift AppTests/ViewTextTests.swift && git commit -m "Town motion: bubble point, coin source and roll rule, with tests" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```

- [ ] **Step 6: Make the town's coin count roll up.** Replace the whole of `App/Views/CoinCount.swift` with the file below. `rollDelay` defaults to nil, so `ContentView` (line 24) and `ShopSheet` (line 46) keep calling `CoinCount(coins:)` and keep today's behavior exactly: no content transition, every change at once. The accessibility label stays on the real total.

```swift
import SwiftUI

/// The coin total in a header: the coin picture and the number, on a small light pill so it reads over the sky. Where
/// coins fly to it (the town header, phase 5 spec section 4.1) a rise rolls up as they land; everywhere else, and with
/// Reduce Motion, the number changes at once, as before phase 5.
struct CoinCount: View {
    let coins: Int
    /// Seconds a rise waits before it rolls up, so the digits turn as the flying coins land. Nil (the Board header and
    /// the Shop) shows every change at once, with no roll.
    var rollDelay: Double? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The number still on show while a rise waits for its coins to land; nil while the count shows `coins`.
    @State private var lagging: Int? = nil
    /// The wait before the roll, cancelled when the total changes again.
    @State private var roll: Task<Void, Never>? = nil

    var body: some View {
        HStack(spacing: 5) {
            Image(decorative: ArtNames.coin)
                .resizable()
                .scaledToFit()
                .frame(width: 24, height: 24)
            number(lagging ?? coins)
        }
        .padding(.vertical, 4)
        .padding(.leading, 5)
        .padding(.trailing, 10)
        .background(Capsule().fill(Palette.panelTint(reduceTransparency: true)))
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .accessibilityElement(children: .ignore)
        // VoiceOver always reads the real total, never the number still waiting to roll.
        .accessibilityLabel("\(coins) coins")
        .onChange(of: coins) { old, new in
            roll?.cancel()
            let from = lagging ?? old
            guard Self.rollsUp(from: from, to: new, rollDelay: rollDelay, reduceMotion: reduceMotion),
                  let rollDelay else {
                lagging = nil
                return
            }
            // Two quick collects: the number from before the first stays up, so one roll covers both.
            lagging = from
            roll = Task {
                try? await Task.sleep(for: .seconds(rollDelay))
                guard !Task.isCancelled else { return }
                withAnimation(.snappy(duration: 0.45)) { lagging = nil }
            }
        }
    }

    /// The number on the pill. Its digits roll only where a rise rolls up (`rollDelay` set, Reduce Motion off);
    /// anywhere else it is the plain text it was before phase 5, with no content transition of its own.
    @ViewBuilder private func number(_ shown: Int) -> some View {
        let text = Text("\(shown)")
            .font(Typeface.scaled(Typeface.bold, size: 17, relativeTo: .headline))
            .foregroundStyle(Palette.ink)
            .monospacedDigit()
            .lineLimit(1)
        if rollDelay != nil && !reduceMotion {
            text.contentTransition(.numericText(value: Double(shown)))
        } else {
            text
        }
    }

    /// True when a change from `old` to `new` coins rolls up after the flight (phase 5 spec section 4.1): only a rise,
    /// only where coins fly to this count (`rollDelay` set), and not with Reduce Motion, where the count changes at
    /// once. A spend always changes at once.
    static func rollsUp(from old: Int, to new: Int, rollDelay: Double?, reduceMotion: Bool) -> Bool {
        rollDelay != nil && new > old
            && FeelMotion.motion(for: .collectCoins, reduceMotion: reduceMotion) == .coinFlightAndRoll
    }
}
```

- [ ] **Step 7: Create the dust puff and regenerate the project.** Create `App/Views/DustPuff.swift`:

```swift
import SwiftUI

/// A puff of dust at the foot of a building that just finished (phase 5 spec section 4.1): five soft clouds that grow
/// outward and fade in under a second. Decorative: hidden from VoiceOver, takes no taps. The town screen shows it only
/// with Reduce Motion off, and takes it away when it is done.
struct DustPuff: View {
    /// The building's footprint width, so the puff spans its front edge.
    let width: CGFloat
    /// How long the puff lasts.
    static let seconds: Double = 0.7
    /// Where each cloud sits along the front edge (0 is the left end, 1 the right) and how wide it grows, as a share of
    /// `width`. The middle ones are the biggest.
    private static let clouds: [(place: CGFloat, size: CGFloat)] = [
        (0.1, 0.3), (0.3, 0.4), (0.5, 0.46), (0.7, 0.4), (0.9, 0.3),
    ]
    @State private var spread = false

    var body: some View {
        ZStack {
            ForEach(Self.clouds.indices, id: \.self) { i in
                let cloud = Self.clouds[i]
                Circle()
                    .fill(Palette.paper)
                    .frame(width: width * cloud.size, height: width * cloud.size)
                    .scaleEffect(spread ? 1 : 0.35)
                    .offset(x: (cloud.place - 0.5) * width * (spread ? 1.3 : 0.8), y: spread ? -width * 0.1 : 0)
                    .opacity(spread ? 0 : 0.9)
            }
        }
        .frame(width: width, height: width * 0.4)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear {
            withAnimation(.easeOut(duration: Self.seconds)) { spread = true }
        }
    }
}
```

Then run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate
```

Expected: `Created project at /Users/flynnkavanaugh/Documents/GitHub/mergevale/Mergevale.xcodeproj`.

- [ ] **Step 8: TownView state, the coin count's frame, the flight layer and the live switch.** In `App/Views/TownView.swift`:

Lines 11-12 today:

```swift
    @State private var tileSide: CGFloat = 44
    @Environment(\.dynamicTypeSize) private var typeSize
```

become:

```swift
    @State private var tileSide: CGFloat = 44
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    /// The coin count's frame in the "town" space, where flying coins land.
    @State private var coinFrame: CGRect = .zero
    /// Coins in the air, one entry per collect, so two quick collects both fly (phase 5 spec section 4.1).
    @State private var flights: [CoinFlight] = []
    /// Numbers the flights, so each has its own id.
    @State private var flightCount = 0
    /// How many times each building (by id) has settled in; it only grows, so a change always plays once.
    @State private var settles: [Int: Int] = [:]
    /// The buildings (by id) whose dust puff is showing.
    @State private var puffing: Set<Int> = []
    /// The newest entry of the model's feel log this screen has handled (phase 5 decision D2).
    @State private var feelCursor = 0
    /// True while the Town tab is on screen.
    @State private var onScreen = false
    /// True while the town is on screen and the app is in front. Only then do coins fly and buildings settle; what
    /// happened before (while the Board tab showed, while the app was away, at launch) is skipped, not replayed
    /// (phase 5 decisions D2 and D9).
    @State private var live = false
```

Line 17 today:

```swift
            TownGridView(model: model, tileSide: $tileSide)
```

becomes:

```swift
            TownGridView(model: model, tileSide: $tileSide, settles: settles, puffing: puffing)
```

Lines 28-37 today:

```swift
        .padding()
        .coordinateSpace(name: "town")
        .background { SceneBackground(scene: model.scene) }
        .sheet(isPresented: $showingShop) {
            ShopSheet(model: model)
                .presentationDetents([.medium, .large])
        }
        // Catch-up news that comes while the Shop covers the town waits for it to close.
        .onChange(of: showingShop) { _, open in model.setCovered(open) }
    }
```

become:

```swift
        .padding()
        // Inside the "town" space, so the flights' points (bubble and coin count, both measured there) line up.
        .overlay { coinFlights }
        .coordinateSpace(name: "town")
        .background { SceneBackground(scene: model.scene) }
        .sheet(isPresented: $showingShop) {
            ShopSheet(model: model)
                .presentationDetents([.medium, .large])
        }
        // Catch-up news that comes while the Shop covers the town waits for it to close.
        .onChange(of: showingShop) { _, open in model.setCovered(open) }
        // Coins fly and buildings settle only for what happens while the town is on screen (phase 5 decision D9).
        .onAppear {
            onScreen = true
            startLive()
        }
        .onDisappear {
            onScreen = false
            live = false
            // Nothing half played waits for the next visit.
            flights.removeAll()
            puffing.removeAll()
        }
        .onChange(of: model.feels.last?.id) { playNewFeels() }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else {
                live = false
                return
            }
            // Started on the next turn of the main actor, after RootView's catch-up for the same change has run, so
            // builds that ended while the app was away just appear finished (decision D9).
            Task { if onScreen { startLive() } }
        }
    }
```

Lines 50-51 today (in `header`):

```swift
            CoinCount(coins: model.state.coins)
                .layoutPriority(1)
```

become:

```swift
            CoinCount(coins: model.state.coins, rollDelay: Self.coinFlightSeconds)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("town")) } action: { coinFrame = $0 }
                .layoutPriority(1)
```

- [ ] **Step 9: TownView's feel functions and the flying coin.** In `App/Views/TownView.swift`, the Feel section from Step 3 ends with:

```swift
        case .gift(let id): id.flatMap { town.building(id: $0) }
        }
    }
}
```

Replace those four lines with:

```swift
        case .gift(let id): id.flatMap { town.building(id: $0) }
        }
    }

    /// How long a coin takes from the bubble to the count. The count's roll waits this long, so it turns as they land.
    static let coinFlightSeconds: Double = 0.5
    /// Coins in one flight. They leave one after another.
    static let coinsPerFlight = 3

    /// Plays feels from now on: everything already in the log is skipped, never replayed (phase 5 decision D2).
    private func startLive() {
        feelCursor = model.feels.last?.id ?? feelCursor
        live = true
    }

    /// Plays the feels newer than the cursor: coins fly for a collect, and a finished building settles in with a dust
    /// puff. Sounds and haptics are not here; RootView plays them once for both screens (decision D2).
    private func playNewFeels() {
        guard live else { return }
        let fresh = model.feels.filter { $0.id > feelCursor }
        feelCursor = model.feels.last?.id ?? feelCursor
        for feel in fresh {
            switch feel.event {
            case .coinsCollected(_, let source):
                flyCoins(from: source)
            case .buildingFinished(let id):
                settle(id)
            default:
                break
            }
        }
    }

    /// Sends coins from the bubble they came from to the coin count. Nothing with Reduce Motion (the count then changes
    /// at once), with no building to start from, or before the count has been measured.
    private func flyCoins(from source: CoinSource) {
        guard FeelMotion.motion(for: .collectCoins, reduceMotion: reduceMotion) == .coinFlightAndRoll,
              let b = Self.building(for: source, in: model.state.town),
              coinFrame != .zero else { return }
        flightCount += 1
        flights.append(CoinFlight(
            id: flightCount,
            from: Self.bubblePoint(for: b, gridFrame: gridFrame, tileSide: tileSide),
            // The coin picture in the pill: 5 points of padding plus half its 24 point width from the left edge.
            to: CGPoint(x: coinFrame.minX + 17, y: coinFrame.midY)
        ))
    }

    /// Lets building `id` settle in with a dust puff. With Reduce Motion there is neither: the grid's fade from the
    /// faded picture to the finished one is the whole moment.
    private func settle(_ id: Int) {
        guard FeelMotion.motion(for: .buildingFinished, reduceMotion: reduceMotion) == .puffAndSettle else { return }
        settles[id, default: 0] += 1
        puffing.insert(id)
        Task {
            try? await Task.sleep(for: .seconds(DustPuff.seconds + 0.1))
            puffing.remove(id)
        }
    }

    /// The coins in the air, over the whole town screen. Their points are in the "town" space; the layer's own place in
    /// that space is taken off, so they land where they should wherever the layer sits.
    private var coinFlights: some View {
        GeometryReader { proxy in
            let origin = proxy.frame(in: .named("town")).origin
            ForEach(flights) { flight in
                ForEach(0..<Self.coinsPerFlight, id: \.self) { i in
                    FlyingCoin(
                        from: CGPoint(x: flight.from.x - origin.x, y: flight.from.y - origin.y),
                        to: CGPoint(x: flight.to.x - origin.x, y: flight.to.y - origin.y),
                        delay: Double(i) * 0.07,
                        isLast: i == Self.coinsPerFlight - 1
                    ) {
                        flights.removeAll { $0.id == flight.id }
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Coins on their way from a collect bubble to the coin count, both points in the "town" space.
private struct CoinFlight: Identifiable, Equatable {
    let id: Int
    let from: CGPoint
    let to: CGPoint
}

/// One coin flying from a collect bubble to the coin count (phase 5 spec section 4.1). Across and up move on different
/// curves (slow then fast across, fast then slow up), so the coin rises first and swings into the count. Decorative:
/// hidden from VoiceOver, takes no taps.
private struct FlyingCoin: View {
    let from: CGPoint
    let to: CGPoint
    /// Seconds before this coin leaves, so the coins of one collect go one after another.
    let delay: Double
    /// True for the last coin of a collect: its landing ends the flight.
    let isLast: Bool
    /// Called when the last coin lands.
    let onLanded: () -> Void
    @State private var across: CGFloat = 0
    @State private var up: CGFloat = 0

    var body: some View {
        Image(decorative: ArtNames.coin)
            .resizable()
            .scaledToFit()
            .frame(width: 22, height: 22)
            .position(from)
            .offset(x: across)
            .offset(y: up)
            .onAppear {
                withAnimation(.easeIn(duration: TownView.coinFlightSeconds).delay(delay)) {
                    across = to.x - from.x
                }
                withAnimation(.easeOut(duration: TownView.coinFlightSeconds).delay(delay)) {
                    up = to.y - from.y
                } completion: {
                    if isLast { onLanded() }
                }
            }
    }
}
```

- [ ] **Step 10: TownGridView: one picture for all built states, the settle and the dust puff.** In `App/Views/TownGridView.swift`:

Lines 6-8 today:

```swift
    let model: GameModel
    @Binding var tileSide: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
```

become:

```swift
    let model: GameModel
    @Binding var tileSide: CGFloat
    /// How many times each building (by id) has settled in after finishing while the town was on screen (phase 5 spec
    /// section 4.1). The town screen keeps the count; a change plays the settle once.
    let settles: [Int: Int]
    /// The buildings (by id) whose dust puff is showing.
    let puffing: Set<Int>
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
```

Lines 81-94 today:

```swift
            switch b.buildState {
            case .finished:
                finishedPicture(b, width: w)
            case .blueprint:
                BlueprintView(building: b, side: side, footprintWidth: w)
                    .frame(width: w, height: h)
            case .waitingForBuilder, .beingBuilt:
                // What is coming, faded, inside the blueprint's dashed outline. The picture sits exactly where the finished
                // one will.
                BlueprintOutline()
                    .frame(width: w, height: h)
                finishedPicture(b, width: w)
                    .opacity(0.5)
            }
```

become:

```swift
            switch b.buildState {
            case .blueprint:
                BlueprintView(building: b, side: side, footprintWidth: w)
                    .frame(width: w, height: h)
            case .waitingForBuilder, .beingBuilt, .finished:
                // What is coming, faded, inside the blueprint's dashed outline; once finished, no outline and the
                // picture at full strength. One picture for all three, so a finish fades from one look to the other
                // instead of swapping views (the Reduce Motion version of the moment, phase 5 spec section 4.1).
                BlueprintOutline()
                    .frame(width: w, height: h)
                    .opacity(b.isFinished ? 0 : 1)
                    .animation(.easeInOut(duration: 0.3), value: b.isFinished)
                finishedPicture(b, width: w)
                    .opacity(b.isFinished ? 1 : 0.5)
                    .animation(.easeInOut(duration: 0.3), value: b.isFinished)
            }
```

Lines 101-102 today:

```swift
        .frame(width: w, height: h, alignment: .bottom)
        .overlay(alignment: compact ? .bottomTrailing : .bottom) {
```

become (the settle sits before the bubble overlays and before `.offset` and `.position`, so bubbles do not scale and the front edge stays planted):

```swift
        .frame(width: w, height: h, alignment: .bottom)
        // A building that just finished while the town was on screen grows a little and springs back onto its tile
        // (phase 5 spec section 4.1). The trigger only grows, so each finish plays once and nothing plays on a redraw.
        .keyframeAnimator(initialValue: 1.0, trigger: settles[b.id] ?? 0) { content, scale in
            content.scaleEffect(scale, anchor: .bottom)
        } keyframes: { _ in
            SpringKeyframe(1.08, duration: 0.15)
            SpringKeyframe(1.0, duration: 0.4)
        }
        .overlay(alignment: .bottom) {
            if puffing.contains(b.id) {
                // Dust at the building's feet as it settles. The town screen never starts one with Reduce Motion on.
                DustPuff(width: w)
                    .id(settles[b.id] ?? 0)
                    .offset(y: side * 0.15)
            }
        }
        .overlay(alignment: compact ? .bottomTrailing : .bottom) {
```

- [ ] **Step 11: EnergyCount pulse after a refill.** In `App/Views/EnergyCount.swift`:

Lines 4-5 today:

```swift
/// until energy is on. A tap says how long until it is full. It redraws every few seconds, since energy comes back with
/// time, and reads the clock without changing the game.
```

become:

```swift
/// until energy is on. A tap says how long until it is full. It redraws every few seconds, since energy comes back with
/// time, and reads the clock without changing the game. After a refill it pulses once (phase 5 spec section 4.1).
```

Lines 6-25 today:

```swift
struct EnergyCount: View {
    let model: GameModel

    var body: some View {
        // Checked outside the timeline, so before energy is on there is no view at all and the header keeps its spacing.
        if model.state.energy != nil {
            TimelineView(.periodic(from: .now, by: 5)) { _ in
                if let reading = model.energyNow() {
                    Button {
                        model.tapEnergy()
                    } label: {
                        pill(reading)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(EnergyText.spoken(reading))
                    .accessibilityHint("Says when energy is full")
                }
            }
        }
    }
```

become (the pulse follows `model.energyPulse`, but through a local trigger, so a pulse from a card closed on the Town tab plays when the Board is next on screen instead of unseen):

```swift
struct EnergyCount: View {
    let model: GameModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The last `GameModel.energyPulse` this count has taken care of. The model's counter grows when the New town
    /// level card closes after a refill (phase 5 decision D5), which is usually on the Town tab: the pulse then waits
    /// and plays when this count is next on screen.
    @State private var playedPulse = 0
    /// The pulse's trigger: each change plays it once.
    @State private var pulse = 0
    /// True while the Board tab, and so this count, is on screen.
    @State private var onScreen = false

    var body: some View {
        // Checked outside the timeline, so before energy is on there is no view at all and the header keeps its spacing.
        if model.state.energy != nil {
            TimelineView(.periodic(from: .now, by: 5)) { _ in
                if let reading = model.energyNow() {
                    Button {
                        model.tapEnergy()
                    } label: {
                        pill(reading)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(EnergyText.spoken(reading))
                    .accessibilityHint("Says when energy is full")
                }
            }
            // Outside the timeline's closure, so its redraw every 5 seconds never restarts the pulse. A scale takes no
            // layout room, so the header keeps its spacing.
            .keyframeAnimator(initialValue: 1.0, trigger: pulse) { content, scale in
                content.scaleEffect(scale)
            } keyframes: { _ in
                SpringKeyframe(1.18, duration: 0.18)
                SpringKeyframe(1.0, duration: 0.3)
            }
            .onAppear {
                onScreen = true
                playWaitingPulse()
            }
            .onDisappear { onScreen = false }
            .onChange(of: model.energyPulse) {
                if onScreen { playWaitingPulse() }
            }
        }
    }

    /// Plays the energy pulse once for refills not shown yet (phase 5 spec section 4.1), a moment after the level card
    /// has faded. With Reduce Motion there is no pulse: the number changing to 100 says it.
    private func playWaitingPulse() {
        guard model.energyPulse > playedPulse else { return }
        playedPulse = model.energyPulse
        guard FeelMotion.motion(for: .energyRefilled, reduceMotion: reduceMotion) == .pulse else { return }
        Task {
            try? await Task.sleep(for: .seconds(0.3))
            pulse += 1
        }
    }
```

(`pill(_:)` below stays as it is.)

- [ ] **Step 12: Build and run every app test.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test 2>&1 | tail -30
```

Expected: `** TEST SUCCEEDED **` with 0 failures. Record the test count for the phase report. No existing test changes: `TownGridView` is built only by `TownView`, and `CoinCount(coins:)` still compiles through the defaulted `rollDelay`.

- [ ] **Step 13: Manual check on the spare simulator (iPhone 17e, E4EC7AA6 only; never 60D753E3).** Seed a save with a throwaway hosted test that is never committed. Create `AppTests/SeedTownMotionCheck.swift`:

```swift
import MergevaleCore
import XCTest
@testable import Mergevale

/// Throwaway, never committed: writes a save for the Task 12 check into the app's own folder on the spare simulator.
/// Two finished cottages with full coin bubbles, a finished Town Hall with today's gift, energy at 50, and a Warehouse
/// that finishes 3 minutes after this runs. Two cottages are 4 points, so the town stays at level 1 and no level card
/// opens (the card's Continue button comes in Task 13).
final class SeedTownMotionCheck: XCTestCase {
    func testWriteTheTownMotionCheckSave() throws {
        let now = Date()
        func allParts(_ kind: BuildingKind) -> [Item] {
            Catalog.building(kind).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
        }
        func finished(_ id: Int, _ kind: BuildingKind, at origin: Coord) -> Building {
            var b = Building(id: id, kind: kind, origin: origin)
            b.parts = allParts(kind)
            b.isFinished = true
            b.earningSince = now
            b.bubble = b.spec.bubbleCap
            return b
        }
        var warehouse = Building(id: 4, kind: .warehouse, origin: Coord(4, 7))
        warehouse.parts = allParts(.warehouse)
        warehouse.buildEndsAt = now.addingTimeInterval(180)
        var g = GameState.newGame()
        g.town.roads.formUnion([Coord(3, 4), Coord(3, 5), Coord(3, 6)])
        g.town.buildings = [
            finished(1, .cottage, at: Coord(1, 7)),
            finished(2, .cottage, at: Coord(1, 4)),
            finished(3, .townhall, at: Coord(5, 0)),
            warehouse,
        ]
        g.town.nextBuildingID = 5
        g.coins = 40
        g.energy = Energy(points: 50, countedSince: now)
        let url = GameModel.defaultSaveURL()
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(g).write(to: url)
    }
}
```

Seed and open (the uninstall gives a fresh game clock; an error that the app is not installed is fine):

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcrun simctl boot E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED 2>/dev/null; xcrun simctl uninstall E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale; xcodegen generate && open -a Simulator --args -CurrentDeviceUDID E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED
```

Then the reseed command, used now and every time a step below says "reseed" (it rewrites the save with full bubbles, today's gift and a fresh 3 minute Warehouse timer, then opens the app):

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/SeedTownMotionCheck 2>&1 | tail -5 && xcrun simctl launch E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale
```

Expected: `** TEST SUCCEEDED **`, then the app opens on the Board. If the Town tab does not show the seeded town (two cottages with coin bubbles, a Town Hall with its gift, a Warehouse with a time chip), run `xcrun simctl terminate E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale` and the reseed command again. To look at the motion frame by frame afterwards, record in a background shell with `xcrun simctl io E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED recordVideo --codec h264 <scratchpad>/task12.mov` and stop it with `kill -INT <its pid>`. With Reduce Motion off, check:

1. Tap the Town tab, then Board, then Town, then Board, then Town: nothing moves. Now tap the lower cottage's coin bubble (the cottage at column 2, row 8). Three coins leave the bubble one after another, rise, and swing into the coin picture in the header in about half a second; the header number rolls up as they land; "+N" still rises over the cottage. If no coins fly after the tab switches, the town's `onAppear` did not start it playing again (`startLive`): report it.
2. Tap Board, then Town: nothing replays (no coins fly, the number does not roll again). On the Board, the header count shows the new total with no roll.
3. Tap the Town Hall's Gift bubble: coins fly from the Town Hall and the count rolls up by 25.
4. Stay on the Town tab until the Warehouse's chip runs out: the dashed outline fades, the picture comes to full strength, the Warehouse grows a little and springs back onto its tiles, and dust spreads from its front edge. Tap Board, then Town: nothing replays.
5. Reseed. Tap the Town tab, then both cottages' bubbles quickly, one after the other: two flights, and the number ends on 40 plus both bubbles.
6. In the same game, open the Shop (it opens at half height) before the Warehouse's timer runs out, and close it after: the settle and the puff play as the Shop closes, on a Warehouse already drawn finished under the sheet (held, decision D3). If nothing plays, the sheet fired the town's `onDisappear`: report it, do not paper over it.
7. Reseed. Tap the Town tab, press Home (Device > Home), wait until the Warehouse's timer has run out, and reopen Mergevale from the home screen: the Warehouse just shows finished with its banner, with no puff (decision D9).
8. Open the Shop and buy a piece: the Shop's coin count and the town header drop at once, with no roll.
9. Turn Reduce Motion on (simulator Settings > Accessibility > Motion > Reduce Motion) and reseed. Collecting moves no coins and the count changes at once; "+N" fades in place; the Warehouse finish is only the fade, with no growth and no dust. Turn Reduce Motion off again.
10. Run `xcrun simctl ui E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED content_size extra-extra-extra-large`, reseed, collect: the coins still land on the coin picture. Then run `xcrun simctl ui E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED content_size large`.

Not checked in this step: the energy pulse needs the level card's Continue button (Task 13), so Task 14's manual check covers it. How smooth it feels on a real phone is for Task 17 on Flynn's device.

Then remove the throwaway seed and confirm it is gone:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && rm AppTests/SeedTownMotionCheck.swift && xcodegen generate && git status --short
```

Expected: `git status --short` lists only this task's modified files (`App/Views/TownView.swift`, `App/Views/TownGridView.swift`, `App/Views/CoinCount.swift`, `App/Views/EnergyCount.swift`) and `?? App/Views/DustPuff.swift`, and no seed file.

- [ ] **Step 14: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Views/TownView.swift App/Views/TownGridView.swift App/Views/CoinCount.swift App/Views/EnergyCount.swift App/Views/DustPuff.swift && git commit -m "Town motion: coins fly to a rolling count, finished buildings settle with a dust puff, energy pulses after a refill" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```

