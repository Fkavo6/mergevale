import MergevaleCore
import SwiftUI

/// Every color the board and header use, in one place. Fixed colors, since the app is always Light (the board sits on a
/// daytime scene). Contrast of the text pairs is checked in `PaletteTests`.
enum Palette {
    // MARK: Text

    /// Title, banner text and tier badge numbers.
    static let ink = Color(hex: 0x3A2414)
    /// The hint under the title.
    static let hint = Color(hex: 0x3F2C1D)
    /// The Settings gear, the text buttons (Shop, Close, the Settings rows) and the tab bar's tint.
    static let newGame = Color(hex: 0x7A3D1C)

    /// The tick on a true poster line and on a piece an order can have, on paper and on the panels.
    static let trueTick = Color(hex: 0x3F7D3A)

    // MARK: Scene and tray

    /// Shows under the scene picture, and as the whole background if the picture is missing.
    static let paper = Color(hex: 0xF5F0E3)
    /// Warm white that tints the frosted panels (the tray and the panel behind the hint).
    private static let panelWarm = Color(hex: 0xFFFAEC)
    /// The same look with nothing see-through, for Reduce Transparency.
    private static let panelWarmOpaque = Color(hex: 0xFBF4DE)

    /// The tint of a frosted panel. The frosted material goes under it, except with Reduce Transparency.
    static func panelTint(reduceTransparency: Bool) -> Color {
        reduceTransparency ? panelWarmOpaque : panelWarm.opacity(0.5)
    }

    // MARK: Cells

    /// An empty cell, and a cell with a piece that is not yet the top tier.
    static func cellFill(reduceTransparency: Bool) -> Color {
        reduceTransparency ? Color(hex: 0xFEFBF2) : Color.white.opacity(0.62)
    }

    static func generatorCellFill(reduceTransparency: Bool) -> Color {
        reduceTransparency ? Color(hex: 0xFFEBC2) : Color(hex: 0xFFEEC8).opacity(0.85)
    }

    /// The top tier cell: a gold gradient, top to bottom, and a gold border.
    static let topFillTop = Color(hex: 0xFFF6D6)
    static let topFillBottom = Color(hex: 0xFFE7A3)
    static let topBorder = Color(hex: 0xF0B62A)
    /// The border of the picked cell.
    static let selection = Color(red: 0.90, green: 0.45, blue: 0.10)

    // MARK: Villagers

    /// The soft color behind a villager's head, its own for each, light enough for the ink letter that stands in for a
    /// missing picture.
    static func villagerTint(_ villager: Villager) -> Color {
        switch villager {
        case .mavis: return Color(hex: 0xCFE0F2)
        case .tansy: return Color(hex: 0xF6DC9A)
        case .otto: return Color(hex: 0xD9DDD6)
        case .ada: return Color(hex: 0xF3CDB6)
        case .len: return Color(hex: 0xCBE3CF)
        case .bryn: return Color(hex: 0xE3D3EE)
        }
    }

    // MARK: Banner

    /// Good news: gold, top to bottom, with ink text.
    static let bannerTop = Color(hex: 0xF9CF55)
    static let bannerBottom = Color(hex: 0xE7A91D)
    /// A problem: dark, with white text.
    static let problem = Color(red: 0.22, green: 0.18, blue: 0.15)
}

extension Color {
    /// A color from 0xRRGGBB, in sRGB.
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}
