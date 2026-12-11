import SwiftUI

/// The bundled fonts (SIL Open Font License, files in `App/Resources/Fonts`, registered by `UIAppFonts`).
/// Grandstander is the display face and Mali the reading face. `Font.custom` falls back to the system font without a
/// word when a name is wrong, so `BundledArtTests` checks every name here.
enum Typeface {
    /// PostScript names. The Grandstander ones are named weights of the one variable font file.
    static let extraBold = "GrandstanderRoman-ExtraBold"
    static let bold = "GrandstanderRoman-Bold"
    static let text = "Mali-SemiBold"

    /// A font that grows and shrinks with the reader's text size, like the system text style `style`.
    static func scaled(_ name: String, size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
        .custom(name, size: size, relativeTo: style)
    }

    /// A font that stays one size. For text inside art that is already sized from its cell, like the tier badge.
    static func fixed(_ name: String, size: CGFloat) -> Font {
        .custom(name, fixedSize: size)
    }
}
