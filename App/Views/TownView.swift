import MergevaleCore
import SwiftUI

/// The town screen (spec section 6): header with coins and Shop, the grid, the tool row and storage. Notices float
/// over the top of the grid for their few seconds (`GameModel.noticeSeconds(for:)`), so they never take the grid's room.
struct TownView: View {
    let model: GameModel
    @State private var showingShop = false
    /// The grid's frame in the "town" space, so a piece dragged from storage knows which tile it was dropped on.
    @State private var gridFrame: CGRect = .zero
    @State private var tileSide: CGFloat = 44
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            TownGridView(model: model, tileSide: $tileSide)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("town")) } action: { gridFrame = $0 }
                .overlay(alignment: .top) {
                    NoticeBanner(notice: model.notice) { id in model.dismissNotice(id: id) }
                        .frame(height: NoticeBanner.height)
                }
            TownToolRow(model: model)
            StorageRow(model: model) { index, point in
                dropPart(index, at: point)
            }
        }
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
            CoinCount(coins: model.state.coins)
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
            .buttonStyle(.plain)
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
}
