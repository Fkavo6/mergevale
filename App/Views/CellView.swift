import MergevaleCore
import SwiftUI

/// One board cell: a soft white tile with the piece's picture. Items also wear a tier number badge on the bottom right
/// corner, and a bread basket the number of pieces left in it. The top tier gets a gold tile and border, a piece an open
/// order wants a soft gold glow, and the picked cell an orange border.
struct CellView: View {
    let occupant: Occupant?
    let isSelected: Bool
    /// What a basket tap would give; only a basket's label reads it. It is the next part's chain at tier 2, and nil
    /// when no blueprint is waiting.
    let basketGives: Item?
    /// The villager whose order would take this piece, nil when none would. It gives the cell a soft glow (phase 5 spec
    /// section 5.1).
    var wantedBy: Villager? = nil
    /// Where the picture and its badge are during a board moment (phase 5 spec section 4.1). The tile, its border, its
    /// tap area and its VoiceOver element never move. At rest unless the board is playing a moment.
    var pose: PiecePose = .still

    /// How big the picture is, as a share of the cell side.
    static let artShare: CGFloat = 0.96
    /// How big the tier badge is, as a share of the cell side.
    static let badgeShare: CGFloat = 0.37
    /// How far the badge sticks out past the tile edge, in points.
    static let badgeOverhang: CGFloat = 3

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    private let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)

    var body: some View {
        shape.fill(fill)
            // A neutral shadow lifts the top tier tile. It sits on the tile shape only, never on the picture.
            .shadow(color: .black.opacity(isTopTier ? 0.18 : 0), radius: 3, y: 3)
            .shadow(color: Palette.topBorder.opacity(wantedBy == nil ? 0 : 0.9), radius: 5)
            .overlay { GeometryReader { geo in layers(side: min(geo.size.width, geo.size.height)) } }
            .contentShape(shape)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(label)
            .accessibilityAddTraits(.isButton)
    }

    /// The picture, then the border, then the badge on top, so the badge is never cut by the border.
    private func layers(side: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            switch occupant {
            case .some(.item(let item)):
                picture(ArtNames.item(item), side: side)
            case .some(.generator(let generator)):
                picture(ArtNames.generator(generator), side: side)
            case .some(.basket):
                picture(ArtNames.basket, side: side)
            case .none:
                EmptyView()
            }
            shape.strokeBorder(borderColor, lineWidth: borderWidth)
            if case .some(.item(let item)) = occupant {
                badge(number: item.tier, side: side)
            } else if case .some(.basket(let basket)) = occupant {
                badge(number: basket.pieces, side: side)
            }
        }
    }

    /// The picture is drawn for the cell, so it has no text of its own. VoiceOver reads the cell's label instead.
    private func picture(_ name: String, side: CGFloat) -> some View {
        Image(decorative: name)
            .resizable()
            .scaledToFit()
            .frame(width: side * Self.artShare, height: side * Self.artShare)
            .frame(width: side, height: side)
            .piecePose(pose)
            // A picture flying in over other cells must never catch their taps; the tile under it takes the cell's own.
            .allowsHitTesting(false)
    }

    private func badge(number: Int, side: CGFloat) -> some View {
        let diameter = side * Self.badgeShare
        return Text("\(number)")
            .font(Typeface.fixed(Typeface.bold, size: diameter * 0.66))
            .foregroundStyle(Palette.ink)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .frame(width: diameter, height: diameter)
            .background(Circle().fill(.white).shadow(color: .black.opacity(0.25), radius: 1.5, y: 1))
            .offset(x: Self.badgeOverhang, y: Self.badgeOverhang)
            .frame(width: side, height: side, alignment: .bottomTrailing)
            .piecePose(pose)
            .accessibilityHidden(true)
            .allowsHitTesting(false)
    }

    private var isTopTier: Bool {
        if case .some(.item(let item)) = occupant {
            return item.isTopTier
        }
        return false
    }

    private var fill: AnyShapeStyle {
        if isTopTier {
            return AnyShapeStyle(LinearGradient(
                colors: [Palette.topFillTop, Palette.topFillBottom],
                startPoint: .top,
                endPoint: .bottom
            ))
        }
        switch occupant {
        case .some(.generator), .some(.basket):
            return AnyShapeStyle(Palette.generatorCellFill(reduceTransparency: reduceTransparency))
        case .some(.item), .none:
            break
        }
        return AnyShapeStyle(Palette.cellFill(reduceTransparency: reduceTransparency))
    }

    private var borderColor: Color {
        if isSelected {
            return Palette.selection
        }
        return isTopTier || wantedBy != nil ? Palette.topBorder : .clear
    }

    private var borderWidth: CGFloat {
        isSelected ? 3 : 2.5
    }

    private var label: String {
        switch occupant {
        case .some(.item(let item)):
            let top = Catalog.chain(item.chain).topTier
            let ready = item.isTopTier ? ", ready for the town" : ""
            let wanted = wantedBy.map { ", \($0.firstName) wants one" } ?? ""
            return "\(item.name), tier \(item.tier) of \(top)\(ready)\(wanted)"
        case .some(.generator(let generator)):
            return "\(generator.name). Tap for \(Catalog.chain(generator.chain).name) pieces."
        case .some(.basket(let basket)):
            let left = basket.pieces == 1 ? "1 piece left" : "\(basket.pieces) pieces left"
            return "Bread basket, \(left). Double tap for a \(basketGives?.name ?? "building piece")."
        case .none:
            return "Empty"
        }
    }
}
