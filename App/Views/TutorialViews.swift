import MergevaleCore
import SwiftUI

/// Tansy's line beside her portrait in the banner's place above the board (phase 5 spec section 5.4). A notice takes the
/// place while it shows, and the line comes back after it. Takes no taps.
struct TutorialSlot: View {
    /// Nil while the tutorial has nothing to say, or while a notice shows.
    let line: String?

    var body: some View {
        ZStack {
            if let line {
                HStack(spacing: 10) {
                    VillagerHead(villager: .tansy, face: .happy, side: 40)
                    Text(line)
                        .font(Typeface.scaled(Typeface.bold, size: 15, relativeTo: .subheadline))
                        .foregroundStyle(Palette.ink)
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 10)
                .frame(maxHeight: .infinity)
                .background { FrostedPanel(cornerRadius: 14, shadowRadius: 6, shadowY: 3) }
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Self.spoken(line))
                .accessibilityAddTraits(.isStaticText)
                .id(line)
                .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: NoticeBanner.height)
        .animation(.easeOut(duration: 0.2), value: line)
        .allowsHitTesting(false)
    }

    /// What VoiceOver reads for her line.
    static func spoken(_ line: String) -> String {
        "\(Villager.tansy.firstName): \(line)"
    }
}

/// Tansy's pointing hand over a screen (phase 5 spec section 5.4). It taps the place it points at, or drags from one point to
/// the other; with Reduce Motion it holds still. Decorative: hidden from VoiceOver, takes no taps.
struct TutorialHand: View {
    /// Where the fingertip goes, and for a drag where it ends, in this view's space.
    let from: CGPoint
    var to: CGPoint?
    /// True while something covers the screen, so nothing moves unseen.
    let isPaused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var began = Date.now

    /// The hand's size, in points.
    private static let side: CGFloat = 34
    /// How far a lifted fingertip is from the place, in points.
    private static let lift: CGFloat = 9

    var body: some View {
        TimelineView(.animation(paused: reduceMotion || isPaused)) { timeline in
            let pose = pose(at: timeline.date.timeIntervalSince(began))
            let end = to ?? from
            let up = (1 - pose.press) * Self.lift
            Image(systemName: "hand.point.up.left.fill")
                .resizable()
                .scaledToFit()
                .foregroundStyle(.white)
                .shadow(color: Palette.ink, radius: 0.6)
                .shadow(color: Palette.ink, radius: 0.6)
                .shadow(color: .black.opacity(0.35), radius: 3, x: 1, y: 3)
                .frame(width: Self.side, height: Self.side)
                .opacity(pose.opacity)
                // The fingertip is the picture's top left corner.
                .position(
                    x: from.x + (end.x - from.x) * pose.along + Self.side / 2 - 3 + up,
                    y: from.y + (end.y - from.y) * pose.along + Self.side / 2 - 3 + up
                )
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func pose(at seconds: Double) -> HandMotion.Pose {
        if reduceMotion { return HandMotion.rest }
        return to == nil ? HandMotion.tap(at: seconds) : HandMotion.drag(at: seconds)
    }
}

/// The hand on the board screen: turns the tutorial's target into points from the marked places.
struct BoardTutorialHand: View {
    let model: GameModel
    let frames: [Spot: CGRect]

    var body: some View {
        if let target = model.tutorialBoardTarget,
           let points = Self.points(for: target, frames: frames, places: OrderRow.places(for: model).count) {
            TutorialHand(from: points.from, to: points.to, isPaused: model.isScreenCovered)
                .id(target)
        }
    }

    /// The fingertip's point for `target`, and the end of the drag for two pieces. `places` is how many order cards the row
    /// shows room for. Nil when the place is not on screen.
    static func points(
        for target: TutorialGuide.Target, frames: [Spot: CGRect], places: Int
    ) -> (from: CGPoint, to: CGPoint?)? {
        switch target {
        case .cell(let c):
            return frames[.board].map { (DeliveryMotion.center(of: c, in: $0), nil) }
        case .pair(let first, let second):
            return frames[.board].map { (DeliveryMotion.center(of: first, in: $0), DeliveryMotion.center(of: second, in: $0)) }
        case .order(let slot):
            guard slot < places, let row = frames[.orderRow] else { return nil }
            // The Hand over button is at the card's lower edge.
            return (CGPoint(x: OrderRow.cardCenter(slot: slot, places: places, in: row).x, y: row.maxY - 14), nil)
        case .sendToTown:
            return frames[.sendToTown].map { (CGPoint(x: $0.midX, y: $0.midY), nil) }
        case .build, .storage, .building:
            return nil
        }
    }
}

/// The hand on the Town tab.
struct TownTutorialHand: View {
    let model: GameModel
    let frames: [Spot: CGRect]
    let tileSide: CGFloat

    var body: some View {
        if let target = model.tutorialTownTarget,
           let point = Self.point(for: target, frames: frames, town: model.state.town, tileSide: tileSide) {
            TutorialHand(from: point, isPaused: model.isScreenCovered)
                .id(target)
        }
    }

    /// The fingertip's point for `target`, nil when the place is not on screen.
    static func point(
        for target: TutorialGuide.Target, frames: [Spot: CGRect], town: Town, tileSide: CGFloat
    ) -> CGPoint? {
        switch target {
        case .build:
            return frames[.build].map { CGPoint(x: $0.midX, y: $0.midY) }
        case .storage(let item):
            return frames[.storage(item)].map { CGPoint(x: $0.midX, y: $0.midY) }
        case .building(let id):
            guard let grid = frames[.townGrid], let b = town.building(id: id) else { return nil }
            return TownView.center(of: b, gridFrame: grid, tileSide: tileSide)
        case .cell, .pair, .order, .sendToTown:
            return nil
        }
    }
}
