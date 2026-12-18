import MergevaleCore
import SwiftUI

/// The town screen (spec section 6): header with coins and Shop, the grid, the tool row and storage. Notices float
/// over the top of the grid for their few seconds (`GameModel.noticeSeconds(for:)`), so they never take the grid's room.
struct TownView: View {
    let model: GameModel
    /// The button and sheet sounds (phase 5 spec section 4.3).
    let sounds: ViewSounds
    @State private var showingShop = false
    /// The grid's frame in the "town" space, so a piece dragged from storage knows which tile it was dropped on.
    @State private var gridFrame: CGRect = .zero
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

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            TownGridView(model: model, tileSide: $tileSide, settles: settles, puffing: puffing)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("town")) } action: { gridFrame = $0 }
                .overlay(alignment: .top) {
                    NoticeBanner(notice: model.notice) { id in model.dismissNotice(id: id) }
                        .frame(height: NoticeBanner.height)
                }
            TownToolRow(model: model, sounds: sounds)
            StorageRow(model: model) { index, point in
                dropPart(index, at: point)
            }
        }
        .padding()
        // Inside the "town" space, so the flights' points (bubble and coin count, both measured there) line up.
        .overlay { coinFlights }
        .coordinateSpace(name: "town")
        .background { SceneBackground(scene: model.scene) }
        .sheet(isPresented: $showingShop) {
            ShopSheet(model: model, sounds: sounds)
                .presentationDetents([.medium, .large])
        }
        // Catch-up news that comes while the Shop covers the town waits for it to close. Opening and closing each play
        // their sound; the Shop button itself plays none, so one tap is one sound (contract D12).
        .onChange(of: showingShop) { _, open in
            model.setCovered(open)
            sounds.playCover(open: open, closeWasLoud: model.closeWasLoud)
        }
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

    private var header: some View {
        HStack(spacing: 12) {
            Text("Town")
                .font(Typeface.scaled(Typeface.extraBold, size: 31, relativeTo: .title))
                .foregroundStyle(Palette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .layoutPriority(1)
            levelLine
            Spacer(minLength: 0)
            CoinCount(coins: model.state.coins, rollDelay: Self.coinFlightSeconds)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("town")) } action: { coinFrame = $0 }
                .layoutPriority(1)
            Button {
                showingShop = true
            } label: {
                Text("Shop")
                    .font(Typeface.scaled(Typeface.bold, size: 16, relativeTo: .callout))
                    .foregroundStyle(Palette.newGame)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressFeel())
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .layoutPriority(1)
        }
    }

    /// The town's level beside the title (phase 3 spec section 5.7): "Level 2 · 11 of 16" over a thin bar, "Level 3" at the
    /// top. It sits on the title's row, not under it, so the header is no taller than in 3A and the town tiles keep their
    /// 44 points at every text size. It takes the room the title, coins and Shop leave, wrapping to a second line when it
    /// must; above the standard text size the bar is left out so two lines still fit the row's height. It stops growing
    /// at the largest standard text size, like the title.
    private var levelLine: some View {
        let level = model.state.townLevel
        return VStack(alignment: .leading, spacing: 3) {
            Text(Self.levelText(level))
                .font(Typeface.scaled(Typeface.bold, size: 14, relativeTo: .footnote))
                .foregroundStyle(Palette.hint)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
            if typeSize <= .large {
                Capsule()
                    .fill(Palette.hint.opacity(0.18))
                    .frame(width: 72, height: 4)
                    .overlay(alignment: .leading) {
                        Capsule()
                            .fill(Palette.bannerBottom)
                            .frame(width: 72 * Self.levelProgress(level), height: 4)
                    }
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Self.levelSpoken(level))
    }

    /// "Level 2 · 11 of 16": the level, then the points and the points the next level needs. "Level 3" at the top level.
    static func levelText(_ level: TownLevel) -> String {
        guard let next = level.nextLevelPoints else { return "Level \(level.level)" }
        return "Level \(level.level) · \(level.points) of \(next)"
    }

    /// What VoiceOver reads for the level line: "Town level 2, 11 of 16 points to level 3. 6 residents, 5 Charm." At the
    /// top level: "Town level 3, the top level. 8 residents, 10 Charm."
    static func levelSpoken(_ level: TownLevel) -> String {
        let people = "\(level.residents) residents, \(level.charm) Charm."
        guard let next = level.nextLevelPoints else { return "Town level \(level.level), the top level. \(people)" }
        return "Town level \(level.level), \(level.points) of \(next) points to level \(level.level + 1). \(people)"
    }

    /// How full the bar is: the points as a share of the next level's points, full at the top level.
    static func levelProgress(_ level: TownLevel) -> CGFloat {
        guard let next = level.nextLevelPoints else { return 1 }
        return min(1, CGFloat(level.points) / CGFloat(next))
    }

    /// A stored piece (a building part, the Bakery oven or a Park bed) dragged out of storage and let go at `point` (in
    /// the "town" space). A point outside the grid view does nothing; one inside it but outside the tiles asks for a tile
    /// off the grid, which the core refuses.
    private func dropPart(_ index: Int, at point: CGPoint) {
        guard let c = Self.tile(at: point, gridFrame: gridFrame, tileSide: tileSide) else { return }
        model.dropPart(index, on: c)
    }

    /// The tile under `point` in the "town" space, nil when the point is not inside the grid view's frame. The grid is
    /// centered in its frame, so the tiles start inset by half the spare room; a point in that spare room gives a
    /// coordinate off the grid, such as -1.
    static func tile(at point: CGPoint, gridFrame: CGRect, tileSide: CGFloat) -> Coord? {
        guard tileSide > 0, gridFrame.contains(point) else { return nil }
        let left = gridFrame.minX + (gridFrame.width - tileSide * CGFloat(Town.width)) / 2
        let top = gridFrame.minY + (gridFrame.height - tileSide * CGFloat(Town.height)) / 2
        // `floor`, not a plain `Int(...)`, which rounds toward zero and would call the spare room just left of or above the
        // first tile column 0 or row 0.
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
