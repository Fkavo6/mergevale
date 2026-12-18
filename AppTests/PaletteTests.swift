import MergevaleCore
import SwiftUI
import UIKit
import XCTest
@testable import Mergevale

/// Text on the scene and the banner stays readable, and Reduce Transparency really gives opaque fills.
final class PaletteTests: XCTestCase {
    // MARK: Helpers

    private func rgba(_ color: Color) -> (r: Double, g: Double, b: Double, a: Double) {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        XCTAssertTrue(UIColor(color).getRed(&r, green: &g, blue: &b, alpha: &a))
        return (Double(r), Double(g), Double(b), Double(a))
    }

    private func luminance(_ color: Color) -> Double {
        func linear(_ v: Double) -> Double {
            v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)
        }
        let c = rgba(color)
        return 0.2126 * linear(c.r) + 0.7152 * linear(c.g) + 0.0722 * linear(c.b)
    }

    /// WCAG contrast ratio, 1 to 21.
    private func contrast(_ a: Color, _ b: Color) -> Double {
        let la = luminance(a), lb = luminance(b)
        return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)
    }

    /// `top` laid over `bottom` by its alpha, as an opaque color.
    private func over(_ top: Color, _ bottom: Color) -> Color {
        let t = rgba(top), b = rgba(bottom)
        func mix(_ x: Double, _ y: Double) -> Double { x * t.a + y * (1 - t.a) }
        return Color(.sRGB, red: mix(t.r, b.r), green: mix(t.g, b.g), blue: mix(t.b, b.b))
    }

    /// The darkest green of the near pines in the scene (tools/art/scene.mjs). On a small phone the hint runs over them.
    private let darkestTree = Color(.sRGB, red: 0x45 / 255, green: 0x7E / 255, blue: 0x48 / 255)

    /// The lightest part of the scene sky: blue at the top, cream near the hills.
    private let skyBlue = Color(.sRGB, red: 0xCB / 255, green: 0xEB / 255, blue: 0xF0 / 255)
    private let skyCream = Color(.sRGB, red: 0xF4 / 255, green: 0xEE / 255, blue: 0xD8 / 255)

    // MARK: Contrast

    func testTitleIsReadableOnTheSky() {
        XCTAssertGreaterThanOrEqual(contrast(Palette.ink, skyBlue), 4.5)
        XCTAssertGreaterThanOrEqual(contrast(Palette.ink, skyCream), 4.5)
    }

    /// The letter that stands in for a villager's missing picture, on their tint (phase 5 spec section 9.2).
    func testInkIsReadableOnEveryVillagersTint() {
        for villager in Villager.allCases {
            XCTAssertGreaterThanOrEqual(contrast(Palette.ink, Palette.villagerTint(villager)), 4.5, "\(villager)")
        }
    }

    /// The tick is a picture, not text, so it needs 3 to 1 against the paper and the panels.
    func testTheTrueTickStandsOutOnThePaper() {
        XCTAssertGreaterThanOrEqual(contrast(Palette.trueTick, Palette.paper), 3)
        XCTAssertGreaterThanOrEqual(contrast(Palette.trueTick, Palette.topFillTop), 3)
    }

    func testHintIsReadableOnTheSky() {
        XCTAssertGreaterThanOrEqual(contrast(Palette.hint, skyBlue), 4.5)
        XCTAssertGreaterThanOrEqual(contrast(Palette.hint, skyCream), 4.5)
    }

    /// The hint sits on a frosted panel. Its tint alone, laid over the darkest tree, keeps the text readable; the frosted
    /// material under the tint only makes the panel lighter still.
    func testHintIsReadableOnItsPanelOverTheDarkestTree() {
        let panel = over(Palette.panelTint(reduceTransparency: false), darkestTree)
        XCTAssertGreaterThanOrEqual(contrast(Palette.hint, panel), 4.5)
        XCTAssertGreaterThanOrEqual(contrast(Palette.hint, Palette.panelTint(reduceTransparency: true)), 4.5)
    }

    func testNewGameIsReadableOnTheSky() {
        XCTAssertGreaterThanOrEqual(contrast(Palette.newGame, skyBlue), 4.5)
        XCTAssertGreaterThanOrEqual(contrast(Palette.newGame, skyCream), 4.5)
    }

    func testBannerTextIsReadableOnBothEndsOfTheGold() {
        XCTAssertGreaterThanOrEqual(contrast(Palette.ink, Palette.bannerTop), 4.5)
        XCTAssertGreaterThanOrEqual(contrast(Palette.ink, Palette.bannerBottom), 4.5)
    }

    func testProblemBannerTextIsReadable() {
        XCTAssertGreaterThanOrEqual(contrast(.white, Palette.problem), 4.5)
    }

    func testBadgeNumberIsReadableOnWhite() {
        XCTAssertGreaterThanOrEqual(contrast(Palette.ink, .white), 4.5)
    }

    // MARK: Reduce Transparency

    func testFillsAreSeeThroughNormallyAndOpaqueWithReduceTransparency() {
        XCTAssertLessThan(rgba(Palette.cellFill(reduceTransparency: false)).a, 1)
        XCTAssertEqual(rgba(Palette.cellFill(reduceTransparency: true)).a, 1)
        XCTAssertLessThan(rgba(Palette.generatorCellFill(reduceTransparency: false)).a, 1)
        XCTAssertEqual(rgba(Palette.generatorCellFill(reduceTransparency: true)).a, 1)
        XCTAssertLessThan(rgba(Palette.panelTint(reduceTransparency: false)).a, 1)
        XCTAssertEqual(rgba(Palette.panelTint(reduceTransparency: true)).a, 1)
    }

    func testOtherFillsAreAlwaysOpaque() {
        for color in [Palette.topFillTop, Palette.topFillBottom, Palette.bannerTop, Palette.bannerBottom, Palette.problem, Palette.paper] {
            XCTAssertEqual(rgba(color).a, 1)
        }
    }
}
