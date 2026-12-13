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
            Spacer(minLength: 0)
            CoinCount(coins: model.state.coins)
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
        }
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
