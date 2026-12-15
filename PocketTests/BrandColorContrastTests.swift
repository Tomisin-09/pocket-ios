import SwiftUI
import XCTest
@testable import Pocket

/// The colours ADR 0292 moved (Practice, the Library, the song player), read from the asset catalog in
/// both appearances, **in every moon theme** (ADR 0311 D10), and held to WCAG AA for text (4.5 : 1). The swap nearly shipped the blood-moon `#C24A2C` as light-mode Practice
/// text on cream at 3.87 : 1, against the teal's 4.84; the light value was darkened to `#B0391B` to
/// match the teal, and this is what keeps it there.
@MainActor
final class BrandColorContrastTests: XCTestCase {

    private func components(_ color: Color, _ scheme: ColorScheme, _ theme: MoonTheme = .standard) -> RGBComponents {
        var environment = EnvironmentValues()
        environment.colorScheme = scheme
        environment.moonTheme = theme
        let resolved = color.resolve(in: environment)
        return RGBComponents(red: Double(resolved.red), green: Double(resolved.green), blue: Double(resolved.blue))
    }

    private func ratio(_ foreground: Color, on background: Color, _ scheme: ColorScheme,
                       _ theme: MoonTheme = .standard) -> Double {
        ColorContrast.ratio(ColorContrast.relativeLuminance(components(foreground, scheme, theme)),
                            ColorContrast.relativeLuminance(components(background, scheme, theme)))
    }

    /// Every theme in both appearances: the sixteen looks of ADR 0311's Consequences.
    private func eachLook(_ check: (ColorScheme, MoonTheme) -> Void) {
        for theme in MoonTheme.allCases {
            for scheme in [ColorScheme.light, .dark] { check(scheme, theme) }
        }
    }

    /// The words on a filled Practice button (Start today's session, Pause) are drawn in the
    /// background colour, so the fill is measured against it (ADR 0062).
    func testPracticeButtonTextMeetsAA() {
        eachLook { scheme, theme in
            XCTAssertGreaterThanOrEqual(ratio(PocketColor.background, on: PocketColor.practiceCTA, scheme, theme), 4.5,
                                        "practiceCTA, \(theme.name), \(scheme)")
        }
    }

    /// Practice colours small text across the app: "All 4 ›", a routine's block count, Edit goals.
    func testPracticeTextMeetsAAOnTheBackground() {
        eachLook { scheme, theme in
            XCTAssertGreaterThanOrEqual(ratio(PocketColor.practice, on: PocketColor.background, scheme, theme), 4.5,
                                        "practice, \(theme.name), \(scheme)")
        }
    }

    /// The song player's accent reads the same terracotta (ADR 0292) and colours words too: *Set BPM*,
    /// the tempo sheet's actions. Its filled *Use* button carries background ink.
    func testSongAccentMeetsAA() {
        eachLook { scheme, theme in
            XCTAssertGreaterThanOrEqual(ratio(PocketColor.waveformAccent, on: PocketColor.background, scheme, theme),
                                        4.5, "waveformAccent, \(theme.name), \(scheme)")
            XCTAssertGreaterThanOrEqual(ratio(PocketColor.background, on: PocketColor.waveformAccent, scheme, theme),
                                        4.5, "ink on waveformAccent, \(theme.name), \(scheme)")
        }
    }

    func testLibraryTextMeetsAAOnTheBackground() {
        eachLook { scheme, theme in
            XCTAssertGreaterThanOrEqual(ratio(PocketColor.library, on: PocketColor.background, scheme, theme), 4.5,
                                        "library, \(theme.name), \(scheme)")
        }
    }

    /// Guards the checks above: a colour the catalog failed to supply resolves the same in both
    /// appearances, and the ratios could then pass on a fallback rather than on the real values.
    func testEachColourResolvesPerAppearance() {
        let colours = [PocketColor.practice, PocketColor.practiceCTA, PocketColor.library, PocketColor.waveformAccent,
                       PocketColor.background, PocketColor.confirmText]
        for colour in colours {
            XCTAssertNotEqual(components(colour, .light), components(colour, .dark))
        }
    }

    /// The chord card on the playing metronome (ADR 0363 D9): its names and labels on the card, and the names
    /// on the strip's bars, whose played part is the lightest the card gets.
    func testTheChordCardsWordsMeetAA() {
        let played = 1 - (1 - ChordCardView.barWash) * (1 - ChordCardView.playedWash)
        eachLook { scheme, theme in
            let card = components(PocketColor.metronomeStage, scheme, theme)
            let ink = ColorContrast.relativeLuminance(components(PocketColor.metronomeStageInk, scheme, theme))
            for (surface, wash) in [("card", 0), ("a bar", ChordCardView.barWash), ("a bar played", played)] {
                let behind = ColorContrast.relativeLuminance(washed(card, white: wash))
                XCTAssertGreaterThanOrEqual(ColorContrast.ratio(ink, behind), 4.5,
                                            "names on \(surface), \(theme.name), \(scheme)")
            }
            XCTAssertGreaterThanOrEqual(ratio(PocketColor.metronomeStageLabel, on: PocketColor.metronomeStage,
                                              scheme, theme), 4.5, "labels, \(theme.name), \(scheme)")
        }
    }

    /// *✓ All N named* in Name the notes (ADR 0373 D5) is green text at caption size, on the sheet: the
    /// system's background, white in light and the raised grey in dark. System green there was 2.22 : 1.
    /// Held on the app's cream too, should the sheet ever take it.
    func testTheAllNamedGreenMeetsAA() {
        for scheme in [ColorScheme.light, .dark] {
            let green = ColorContrast.relativeLuminance(components(PocketColor.confirmText, scheme))
            let sheet = ColorContrast.relativeLuminance(sheetSurface(scheme))
            XCTAssertGreaterThanOrEqual(ColorContrast.ratio(green, sheet), 4.5, "on the sheet, \(scheme)")
        }
        eachLook { scheme, theme in
            XCTAssertGreaterThanOrEqual(ratio(PocketColor.confirmText, on: PocketColor.background, scheme, theme), 4.5,
                                        "on the background, \(theme.name), \(scheme)")
        }
    }

    /// A presented sheet's surface: the system background at the raised level.
    private func sheetSurface(_ scheme: ColorScheme) -> RGBComponents {
        let traits = UITraitCollection { traits in
            traits.userInterfaceStyle = scheme == .dark ? .dark : .light
            traits.userInterfaceLevel = .elevated
        }
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        UIColor.systemBackground.resolvedColor(with: traits).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return RGBComponents(red: Double(red), green: Double(green), blue: Double(blue))
    }

    /// `color` under white at `alpha`, composited as the screen does, in sRGB.
    private func washed(_ color: RGBComponents, white alpha: Double) -> RGBComponents {
        RGBComponents(red: color.red * (1 - alpha) + alpha, green: color.green * (1 - alpha) + alpha,
                      blue: color.blue * (1 - alpha) + alpha)
    }
}
