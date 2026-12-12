import MergevaleCore
import SwiftUI

/// The town screen (spec section 6): header with coins and Shop, the grid, the tool row and storage. Notices float
/// over the top of the grid for their 3 seconds, so they never take the grid's room.
struct TownView: View {
    let model: GameModel
    @State private var showingShop = false
    /// The grid's frame in the "town" space, so a part dragged from storage knows which tile it was dropped on.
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

    /// A part dragged out of storage and let go at `point` (in the "town" space).
    /// The grid is centered in its frame, so the tiles start inset by half the spare room.
    private func dropPart(_ index: Int, at point: CGPoint) {
        guard tileSide > 0 else { return }
        let left = gridFrame.minX + (gridFrame.width - tileSide * CGFloat(Town.width)) / 2
        let top = gridFrame.minY + (gridFrame.height - tileSide * CGFloat(Town.height)) / 2
        guard point.x >= left, point.y >= top else { return }
        let c = Coord(Int((point.x - left) / tileSide), Int((point.y - top) / tileSide))
        guard Town.contains(c) else { return }
        model.dropPart(index, on: c)
    }
}
