import MergevaleCore
import SwiftUI

/// The 8 by 10 town grid. Tile side = the smaller of width / 8 and height / 10, rounded down (spec section 4.4).
struct TownGridView: View {
    let model: GameModel
    @Binding var tileSide: CGFloat
    /// How many times each building (by id) has settled in after finishing while the town was on screen (phase 5 spec
    /// section 4.1). The town screen keeps the count; a change plays the settle once.
    let settles: [Int: Int]
    /// The buildings (by id) whose dust puff is showing.
    let puffing: Set<Int>
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @GestureState private var buildingDrag: (id: Int, offset: CGSize)? = nil

    var body: some View {
        GeometryReader { geo in
            let side = floor(min(geo.size.width / CGFloat(Town.width), geo.size.height / CGFloat(Town.height)))
            let width = side * CGFloat(Town.width)
            let height = side * CGFloat(Town.height)
            TimelineView(.periodic(from: .now, by: 30)) { _ in
                ZStack(alignment: .topLeading) {
                    ground(side: side)
                        .frame(width: width, height: height)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .contentShape(Rectangle())
                        .onTapGesture(coordinateSpace: .local) { point in
                            model.tapTownTile(Coord(Int(point.x / side), Int(point.y / side)))
                        }
                    ForEach(model.state.town.buildings) { b in
                        building(b, side: side)
                    }
                    accessibilityTiles(side: side)
                }
                .frame(width: width, height: height, alignment: .topLeading)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .onAppear { tileSide = side }
            .onChange(of: side) { _, new in tileSide = new }
        }
        // No story scene starts in the middle of a drag (phase 5 spec section 5.2).
        .onChange(of: buildingDrag != nil) { _, dragging in
            model.setDragging(dragging)
        }
    }

    // MARK: Ground and roads

    private func ground(side: CGFloat) -> some View {
        let roads = model.state.town.roads
        let roadMode = model.townMode == .road
        return Canvas { context, _ in
            for c in Town.allCoords {
                let rect = CGRect(x: CGFloat(c.x) * side, y: CGFloat(c.y) * side, width: side, height: side)
                let grass = (c.x + c.y).isMultiple(of: 2) ? Color(hex: 0xA2CE77) : Color(hex: 0xA9D47E)
                context.fill(Path(rect), with: .color(grass))
                if roadMode, !roads.contains(c) {
                    context.stroke(Path(rect.insetBy(dx: 0.5, dy: 0.5)), with: .color(.white.opacity(0.35)), lineWidth: 1)
                }
            }
            // A road is a sandy band in the middle of its tile that reaches out to each road neighbor, so roads join up.
            let band = side * 0.62
            let inset = (side - band) / 2
            for c in roads {
                let x = CGFloat(c.x) * side, y = CGFloat(c.y) * side
                var shape = Path(roundedRect: CGRect(x: x + inset, y: y + inset, width: band, height: band), cornerRadius: band * 0.3)
                if roads.contains(Coord(c.x - 1, c.y)) || c.x == 0 { shape.addRect(CGRect(x: x, y: y + inset, width: side / 2, height: band)) }
                if roads.contains(Coord(c.x + 1, c.y)) || c.x == Town.width - 1 { shape.addRect(CGRect(x: x + side / 2, y: y + inset, width: side / 2, height: band)) }
                if roads.contains(Coord(c.x, c.y - 1)) || c.y == 0 { shape.addRect(CGRect(x: x + inset, y: y, width: band, height: side / 2)) }
                if roads.contains(Coord(c.x, c.y + 1)) || c.y == Town.height - 1 { shape.addRect(CGRect(x: x + inset, y: y + side / 2, width: band, height: side / 2)) }
                context.fill(shape, with: .color(Color(hex: 0xD9C29A)))
                context.fill(Path(ellipseIn: CGRect(x: x + side * 0.3, y: y + side * 0.36, width: 3, height: 3)), with: .color(Color(hex: 0xC4AA7C)))
                context.fill(Path(ellipseIn: CGRect(x: x + side * 0.62, y: y + side * 0.6, width: 3.5, height: 3.5)), with: .color(Color(hex: 0xC4AA7C)))
            }
        }
    }

    // MARK: Buildings

    private func building(_ b: Building, side: CGFloat) -> some View {
        let w = side * CGFloat(b.spec.width)
        let h = side * CGFloat(b.spec.height)
        let picked = model.townMode == .building(id: b.id)
        let dragging = buildingDrag?.id == b.id
        let waiting = b.isFinished ? model.amountWaiting(in: b.id) : 0
        let compact = b.spec.width == 1
        let chip = buildChip(for: b)
        let gift = b.kind == .townhall && b.isFinished && model.giftIsReady
        return ZStack(alignment: .bottom) {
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
            if picked {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(Palette.selection, lineWidth: 3)
                    .frame(width: w, height: h)
            }
        }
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
            if model.needsRoad(b.id) {
                // The capsule sits on the front edge, clear of the bubble above. On a 1 tile building the small circle
                // goes in the tile's bottom right corner, so the oven's mouth stays in view. Taps go through to the
                // building.
                noRoadBadge(compact: compact)
                    .offset(y: compact ? 0 : -side * 0.08)
                    .padding(compact ? 2 : 0)
                    .allowsHitTesting(false)
            }
        }
        .overlay(alignment: .top) {
            if waiting > 0 {
                bubble(waiting, icon: bubbleIcon(b))
                    .offset(y: -side * 0.55)
                    .onTapGesture { model.collect(b.id) }
                    // Only a tap in the idle mode collects; otherwise the tap goes to the tile under the bubble.
                    .allowsHitTesting(model.townMode == .idle)
            }
            if gift {
                giftBubble
                    .offset(y: -side * 0.55)
                    .onTapGesture { model.collectGift() }
                    // Only a tap in the idle mode collects; otherwise the tap goes to the tile under the bubble.
                    .allowsHitTesting(model.townMode == .idle)
            }
            if let chip {
                // Where the bubble sits. It takes no taps, so a tap goes to the building under it.
                chip
                    .offset(y: -side * 0.55)
                    .allowsHitTesting(false)
            }
            if let flash = model.collectFlash, flash.buildingID == b.id {
                RisingCoins(flash: flash, reduceMotion: reduceMotion)
                    .id(flash.id)
                    .offset(y: -side * 0.6)
            }
        }
        .offset(dragging ? (buildingDrag?.offset ?? .zero) : .zero)
        .position(x: CGFloat(b.origin.x) * side + w / 2, y: CGFloat(b.origin.y) * side + h / 2)
        // Lower rows are in front, so a tall cottage is drawn over the row behind it; a dragged one is above all.
        .zIndex(dragging ? 100 : 1 + Double(b.origin.y))
        .onTapGesture { model.tapTownTile(b.origin) }
        .onLongPressGesture(minimumDuration: 0.4) { model.pickBuilding(b.id) }
        .gesture(
            DragGesture(minimumDistance: 8)
                .updating($buildingDrag) { value, state, _ in state = (b.id, value.translation) }
                .onEnded { value in
                    let dx = Int((value.translation.width / side).rounded())
                    let dy = Int((value.translation.height / side).rounded())
                    model.dragBuilding(b.id, to: Coord(b.origin.x + dx, b.origin.y + dy))
                }
        )
        .accessibilityHidden(true)
    }

    /// The finished picture of `b`, as wide as the footprint (`w`) and as tall as its own shape, so a roof rises above the
    /// footprint. Its front edge is at y `frontEdge` of `height`, so the picture is dropped by the rest to put that edge on
    /// the bottom of the footprint.
    private func finishedPicture(_ b: Building, width w: CGFloat) -> some View {
        let picture = ArtNames.buildingPicture(b.kind)
        return Image(decorative: ArtNames.building(b.kind))
            .resizable()
            .scaledToFit()
            .frame(width: w, height: w * picture.height / picture.width)
            .offset(y: w * (picture.height - picture.frontEdge) / picture.width)
    }

    /// The chip for a building a builder is on (hammer and time left) or that waits for one (hourglass), nil for any other.
    /// The time comes from the clock, so it follows the clock between catch-ups.
    private func buildChip(for b: Building) -> BuildChip? {
        switch b.buildState {
        case .beingBuilt: BuildChip(timeLeft: model.timeLeft(on: b.id) ?? 0)
        case .waitingForBuilder: BuildChip(timeLeft: nil)
        case .blueprint, .finished: nil
        }
    }

    /// What the bubble shows beside its number: a bread basket for an oven, a coin for anything else.
    private func bubbleIcon(_ b: Building) -> String {
        if case .breadBaskets = b.spec.output { return ArtNames.basket }
        return ArtNames.coin
    }

    /// A word and a signpost, not color alone, so it reads in any color vision. Dark like the problem banner. On a
    /// 1 tile building (`compact`) the word would not fit inside the tile, so the signpost stands alone in a small
    /// circle (18 points) that goes in the tile's corner; VoiceOver still reads "no road".
    @ViewBuilder private func noRoadBadge(compact: Bool) -> some View {
        if compact {
            Image(systemName: "signpost.right.fill")
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 18, height: 18)
                .background(Circle().fill(Palette.problem).shadow(color: .black.opacity(0.22), radius: 2, y: 1))
        } else {
            HStack(spacing: 3) {
                Image(systemName: "signpost.right.fill")
                    .font(.system(size: 10, weight: .bold))
                Text("No road")
                    .font(Typeface.fixed(Typeface.bold, size: 12))
            }
            .foregroundStyle(.white)
            .padding(.vertical, 3)
            .padding(.horizontal, 7)
            .background(Capsule().fill(Palette.problem).shadow(color: .black.opacity(0.22), radius: 2, y: 1))
        }
    }

    /// The collect bubble: `amount` next to a coin (a cottage) or a bread basket (an oven).
    private func bubble(_ amount: Int, icon: String) -> some View {
        HStack(spacing: 3) {
            Image(decorative: icon).resizable().scaledToFit().frame(width: 18, height: 18)
            Text("\(amount)")
                .font(Typeface.fixed(Typeface.bold, size: 14))
                .foregroundStyle(Palette.ink)
                .monospacedDigit()
        }
        .padding(.vertical, 3)
        .padding(.leading, 3)
        .padding(.trailing, 8)
        .background(Capsule().fill(.white).shadow(color: .black.opacity(0.22), radius: 3, y: 2))
        .frame(minWidth: 44, minHeight: 44)
        .contentShape(Rectangle())
    }

    /// The gift bubble on a finished Town Hall with today's gift: a gift symbol and "Gift", in the coin bubble's style.
    private var giftBubble: some View {
        HStack(spacing: 3) {
            Image(systemName: "gift.fill")
                .resizable()
                .scaledToFit()
                .foregroundStyle(Palette.newGame)
                .frame(width: 18, height: 18)
            Text("Gift")
                .font(Typeface.fixed(Typeface.bold, size: 14))
                .foregroundStyle(Palette.ink)
        }
        .fixedSize()
        .padding(.vertical, 3)
        .padding(.leading, 5)
        .padding(.trailing, 8)
        .background(Capsule().fill(.white).shadow(color: .black.opacity(0.22), radius: 3, y: 2))
        .frame(minWidth: 44, minHeight: 44)
        .contentShape(Rectangle())
    }

    // MARK: VoiceOver

    /// One invisible element per tile, row by row, doing what a tap does. A building speaks from its top left tile and
    /// its other tiles stay quiet.
    private func accessibilityTiles(side: CGFloat) -> some View {
        ForEach(Town.allCoords, id: \.self) { c in
            let b = model.state.town.building(at: c)
            if b == nil || b?.origin == c {
                Color.clear
                    .frame(width: side, height: side)
                    .contentShape(Rectangle())
                    .allowsHitTesting(false)
                    .accessibilityElement()
                    .accessibilityLabel(Self.tileLabel(c, building: b, model: model))
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction { model.tapTownTile(c) }
                    .accessibilityActions {
                        if let b {
                            Button("Pick up to move") { model.pickBuilding(b.id) }
                        }
                    }
                    .position(x: (CGFloat(c.x) + 0.5) * side, y: (CGFloat(c.y) + 0.5) * side)
            }
        }
    }

    /// What VoiceOver reads for tile `c`, which building `b` (if any) covers. Static and given the model, so a test can
    /// check that the label follows the model, such as the Town Hall's gift going once it is collected.
    static func tileLabel(_ c: Coord, building b: Building?, model: GameModel) -> String {
        let place = "column \(c.x + 1), row \(c.y + 1)"
        guard let b else {
            return model.state.town.roads.contains(c) ? "Road, \(place)" : "Grass, \(place)"
        }
        switch b.buildState {
        case .blueprint:
            return "\(b.spec.name) blueprint, \(b.parts.count) of \(b.spec.partCount) parts, \(place)"
        case .waitingForBuilder:
            return Self.buildLabel(b, timeLeft: nil, place: place)
        case .beingBuilt:
            return Self.buildLabel(b, timeLeft: model.timeLeft(on: b.id) ?? 0, place: place)
        case .finished:
            return Self.finishedLabel(
                b,
                waiting: model.amountWaiting(in: b.id),
                needsRoad: model.needsRoad(b.id),
                place: place,
                giftReady: b.kind == .townhall && model.giftIsReady
            )
        }
    }

    /// What VoiceOver reads for a building with all its parts that is not finished: the time left in words while a builder
    /// is on it, or that it waits for one (`timeLeft` nil).
    static func buildLabel(_ b: Building, timeLeft: TimeInterval?, place: String) -> String {
        guard let timeLeft else {
            return "\(b.spec.name), all parts in, waiting for a builder, \(place)"
        }
        return "\(b.spec.name), being built, ready in \(BuildTime.spoken(timeLeft)), \(place)"
    }

    /// What VoiceOver reads for a finished building: the cottage's coins, the oven's bread baskets, the Warehouse's
    /// storage, a Park bed's Charm, or the Town Hall's gift when one is ready (`giftReady`).
    static func finishedLabel(_ b: Building, waiting: Int, needsRoad: Bool, place: String, giftReady: Bool = false) -> String {
        switch b.kind {
        case .cottage:
            let road = needsRoad ? ", no road, not earning" : ""
            return "\(b.spec.name), \(waiting) coins to collect\(road), \(place)"
        case .oven:
            let baskets = waiting == 1 ? "1 bread basket" : "\(waiting) bread baskets"
            let road = needsRoad ? ", no road, not baking" : ""
            return "\(b.spec.name), \(baskets) to collect\(road), \(place)"
        case .warehouse:
            return "\(b.spec.name), storage for \(Economy.warehouseStorage) more, \(place)"
        case .parkbed:
            return "\(b.spec.name), \(Economy.charmPerParkBed) Charm, \(place)"
        case .townhall:
            return giftReady ? "\(b.spec.name), gift ready to collect, \(place)" : "\(b.spec.name), \(place)"
        }
    }
}

/// The blueprint's dashed outline on a pale wash. A blueprint draws it around its slots; a building waiting or being built
/// draws it around its faded picture.
private struct BlueprintOutline: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(.white.opacity(0.25))
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(.white, style: StrokeStyle(lineWidth: 2.5, dash: [7, 5]))
        }
    }
}

/// The chip where the coin bubble sits on a building a builder is on or that waits for one: a hammer and the time left, or
/// an hourglass and "Waiting". It looks like the bubble (white capsule, shadow, fixed size text, an 18 point symbol, at least
/// 44 by 44 points) but takes no taps.
private struct BuildChip: View {
    /// Seconds left while a builder is on it; nil while it waits for one.
    let timeLeft: TimeInterval?

    var body: some View {
        HStack(spacing: 3) {
            // Fitted into an 18 point square, like the coin in the bubble, so the symbol never crowds the text.
            Image(systemName: timeLeft == nil ? "hourglass" : "hammer.fill")
                .resizable()
                .scaledToFit()
                .foregroundStyle(Palette.ink)
                .frame(width: 18, height: 18)
            Text(timeLeft.map(BuildTime.short) ?? "Waiting")
                .font(Typeface.fixed(Typeface.bold, size: 14))
                .foregroundStyle(Palette.ink)
                .monospacedDigit()
        }
        // The chip keeps the size its text needs. "under 1 min" is wider than a 2 tile cottage; it may reach past the
        // building's sides rather than cut the words short, and since it takes no taps that blocks nothing.
        .fixedSize()
        .padding(.vertical, 3)
        .padding(.leading, 3)
        .padding(.trailing, 8)
        .background(Capsule().fill(.white).shadow(color: .black.opacity(0.22), radius: 3, y: 2))
        .frame(minWidth: 44, minHeight: 44)
        .allowsHitTesting(false)
    }
}

/// A blueprint: a dashed outline with a slot for each part, filled slots showing the part and empty ones faded. The
/// slots are 2 to a row, or 4 to a row in a footprint 3 tiles wide, and shrink to fit inside `footprintWidth`.
private struct BlueprintView: View {
    let building: Building
    let side: CGFloat
    let footprintWidth: CGFloat

    var body: some View {
        let slots = building.spec.parts.flatMap { need in Array(repeating: need.item, count: need.count) }
        var placed = building.parts
        let filled: [Bool] = slots.map { item in
            if let i = placed.firstIndex(of: item) {
                placed.remove(at: i)
                return true
            }
            return false
        }
        let columns = building.spec.width == 3 ? 4 : 2
        let gap: CGFloat = 4
        // 6 points of padding on each side of the grid.
        let slotSide = min(side * 0.8, (footprintWidth - 12 - gap * CGFloat(columns - 1)) / CGFloat(columns))
        return ZStack {
            BlueprintOutline()
            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: gap), count: columns),
                spacing: gap
            ) {
                ForEach(Array(slots.enumerated()), id: \.offset) { i, item in
                    Image(decorative: ArtNames.item(item))
                        .resizable()
                        .scaledToFit()
                        .padding(3)
                        .frame(width: slotSide, height: slotSide)
                        .background(RoundedRectangle(cornerRadius: 8).fill(.white.opacity(0.62)))
                        .opacity(filled[i] ? 1 : 0.4)
                        .saturation(filled[i] ? 1 : 0)
                }
            }
            .padding(6)
        }
    }
}

/// "+20" rising from the bubble and fading. Under Reduce Motion it fades in place.
private struct RisingCoins: View {
    let flash: CollectFlash
    let reduceMotion: Bool
    @State private var gone = false

    var body: some View {
        Text("+\(flash.amount)")
            .font(Typeface.fixed(Typeface.extraBold, size: 20))
            .foregroundStyle(Palette.ink)
            .shadow(color: .white, radius: 2)
            .offset(y: gone && !reduceMotion ? -30 : 0)
            .opacity(gone ? 0 : 1)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .onAppear {
                withAnimation(.easeOut(duration: 1.2)) { gone = true }
            }
    }
}
