import MergevaleCore
import SwiftUI

/// The 7 by 9 board, with the notice banner just above it. Pieces move by drag, or by tapping one cell and then
/// another. A generator spawns on a tap, so it is picked up with a long press or the VoiceOver action "Pick up to move"
/// instead (so no move needs dragging).
struct BoardView: View {
    let model: GameModel

    private struct DragInfo: Equatable {
        let from: Coord
        var offset: CGSize
    }

    /// Resets by itself when the gesture ends or is cancelled (a call, the app leaving), so a piece never stays lifted.
    @GestureState private var drag: DragInfo?
    private let gap: CGFloat = 6
    private let bannerGap: CGFloat = 8
    /// Space between the grid and the edge of the tray.
    private let trayPadding: CGFloat = 8

    var body: some View {
        GeometryReader { geo in
            let trayInset = trayPadding * 2
            let side = cellSide(for: CGSize(
                width: geo.size.width - trayInset,
                height: geo.size.height - NoticeBanner.height - bannerGap - trayInset
            ))
            VStack(spacing: bannerGap) {
                NoticeBanner(notice: model.notice) { id in
                    model.dismissNotice(id: id)
                }
                .frame(height: NoticeBanner.height)
                grid(side: side)
                    .padding(trayPadding)
                    .background { FrostedPanel(cornerRadius: 22) }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }

    private func grid(side: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(Board.allCoords, id: \.self) { c in
                cell(c, side: side)
            }
            if model.canSendSelected, let c = model.selected {
                sendButton
                    // Above the piece; below it when the piece is on the top row, so it never covers the banner.
                    .position(x: center(c.x, side), y: center(c.y, side) + (c.y == 0 ? 1 : -1) * (side / 2 + 24))
                    .zIndex(2)
            }
        }
        .frame(width: length(Board.width, side), height: length(Board.height, side), alignment: .topLeading)
        .coordinateSpace(name: "board")
    }

    private func cell(_ c: Coord, side: CGFloat) -> some View {
        let dragged = drag?.from == c
        return CellView(occupant: model.state.board[c], isSelected: model.selected == c)
            .frame(width: side, height: side)
            .scaleEffect(dragged ? 1.1 : 1)
            .offset(dragged ? (drag?.offset ?? .zero) : .zero)
            .onTapGesture {
                model.tapCell(c)
            }
            .onLongPressGesture(minimumDuration: 0.4) {
                model.pick(c)
            }
            .gesture(
                DragGesture(minimumDistance: 6, coordinateSpace: .named("board"))
                    .updating($drag) { value, state, _ in
                        guard model.state.board[c] != nil else { return }
                        state = DragInfo(from: c, offset: value.translation)
                    }
                    .onEnded { value in
                        guard model.state.board[c] != nil, let target = coord(at: value.location, side: side) else { return }
                        model.drop(from: c, to: target)
                    }
            )
            .accessibilityAction(named: "Pick up to move") {
                model.pick(c)
            }
            .accessibilityActions {
                if case .item(let item)? = model.state.board[c], item.isTopTier {
                    Button("Send to town") { model.sendToTown(from: c) }
                }
            }
            .position(x: center(c.x, side), y: center(c.y, side))
            .zIndex(dragged ? 1 : 0)
    }

    private var sendButton: some View {
        Button {
            model.sendSelectedToTown()
        } label: {
            Text("Send to town")
                .font(Typeface.scaled(Typeface.bold, size: 15, relativeTo: .subheadline))
                .foregroundStyle(Palette.ink)
                .lineLimit(1)
                .padding(.horizontal, 12)
                .frame(minHeight: 44)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(LinearGradient(colors: [Palette.bannerTop, Palette.bannerBottom], startPoint: .top, endPoint: .bottom))
                        .shadow(color: .black.opacity(0.2), radius: 4, y: 3)
                )
        }
        .buttonStyle(.plain)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    /// The largest square cell that fits both the width and the height.
    private func cellSide(for size: CGSize) -> CGFloat {
        let byWidth = (size.width - gap * CGFloat(Board.width - 1)) / CGFloat(Board.width)
        let byHeight = (size.height - gap * CGFloat(Board.height - 1)) / CGFloat(Board.height)
        return max(1, floor(min(byWidth, byHeight)))
    }

    private func length(_ count: Int, _ side: CGFloat) -> CGFloat {
        CGFloat(count) * side + CGFloat(count - 1) * gap
    }

    private func center(_ index: Int, _ side: CGFloat) -> CGFloat {
        CGFloat(index) * (side + gap) + side / 2
    }

    /// The cell under a point in board space. Nil outside the board or in the gap between two cells.
    private func coord(at point: CGPoint, side: CGFloat) -> Coord? {
        guard let x = index(at: point.x, side: side), let y = index(at: point.y, side: side) else { return nil }
        let c = Coord(x, y)
        return Board.contains(c) ? c : nil
    }

    /// The column or row under one coordinate, nil when it falls in a gap or before the board.
    private func index(at value: CGFloat, side: CGFloat) -> Int? {
        guard value >= 0 else { return nil }
        let step = side + gap
        let i = Int(floor(value / step))
        return value - CGFloat(i) * step <= side ? i : nil
    }
}
