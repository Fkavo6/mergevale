import MergevaleCore
import SwiftUI

/// One board cell. Placeholder look for the prototype: a colored tile per chain with an SF Symbol, the tier name and number.
struct CellView: View {
    let occupant: Occupant?
    let isSelected: Bool

    private let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)

    var body: some View {
        ZStack {
            shape.fill(background)
            content
        }
        .overlay(shape.strokeBorder(borderColor, lineWidth: 3))
        .contentShape(shape)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityAddTraits(.isButton)
    }

    @ViewBuilder
    private var content: some View {
        switch occupant {
        case .some(.item(let item)):
            VStack(spacing: 1) {
                Image(systemName: Palette.symbol(for: item.chain))
                    .font(.system(size: 16, weight: .semibold))
                Text(item.name)
                    .font(.system(size: 9, weight: .semibold))
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                    .multilineTextAlignment(.center)
                Text("\(item.tier)")
                    .font(.system(size: 9, weight: .bold))
            }
            .foregroundStyle(.white)
            .padding(3)
        case .some(.generator(let generator)):
            VStack(spacing: 2) {
                Image(systemName: Palette.generatorSymbol(for: generator.chain))
                    .font(.system(size: 20, weight: .bold))
                Text(generator.name)
                    .font(.system(size: 9, weight: .bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .foregroundStyle(.white)
            .padding(3)
        case .none:
            EmptyView()
        }
    }

    private var background: Color {
        switch occupant {
        case .some(.item(let item)):
            return Palette.color(for: item.chain)
        case .some(.generator(let generator)):
            return Palette.generatorColor(for: generator.chain)
        case .none:
            return Palette.emptyCell
        }
    }

    private var borderColor: Color {
        if isSelected {
            return Palette.selection
        }
        if case .some(.item(let item)) = occupant, item.isTopTier {
            return Palette.topTier
        }
        return .clear
    }

    private var label: String {
        switch occupant {
        case .some(.item(let item)):
            let top = Catalog.chain(item.chain).topTier
            let ready = item.isTopTier ? ", ready for the town" : ""
            return "\(item.name), tier \(item.tier) of \(top)\(ready)"
        case .some(.generator(let generator)):
            return "\(generator.name). Tap for \(Catalog.chain(generator.chain).name) pieces."
        case .none:
            return "Empty"
        }
    }
}
