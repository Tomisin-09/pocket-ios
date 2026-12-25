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

    /// The Quizzes' filled buttons (*Start*, *Next*, *Another round*) wear the Toolkit's button, with the
    /// background colour for their words, as Practice's do (ADR 0378 D7).
    func testQuizButtonTextMeetsAA() {
        eachLook { scheme, theme in
            XCTAssertGreaterThanOrEqual(ratio(PocketColor.background, on: PocketColor.toolkitCTA, scheme, theme), 4.5,
                                        "toolkitCTA, \(theme.name), \(scheme)")
        }
    }

    /// The Quizzes' group headings and a round's *Fretboard* line are Toolkit-coloured words at caption size.
    func testToolkitTextMeetsAAOnTheBackground() {
        eachLook { scheme, theme in
            XCTAssertGreaterThanOrEqual(ratio(PocketColor.toolkit, on: PocketColor.background, scheme, theme), 4.5,
                                        "toolkit, \(theme.name), \(scheme)")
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
                       PocketColor.background, PocketColor.confirmText, PocketColor.wrongMark]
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

    /// A puzzle's answer card (ADR 0378 D4) is `surfaceStandard` over the background. Its mark says right or
    /// wrong before a word is read, so the red ✗ is held to 4.5 : 1 there: system red was 2.36 : 1 in light.
    /// The green headline, title-sized and bold, is large text, held to 3 : 1 (it's 4.04 in light).
    func testTheAnswerCardsMarkAndHeadlineReadOnTheCard() {
        eachLook { scheme, theme in
            let card = ColorContrast.relativeLuminance(answerCard(scheme, theme))
            let red = ColorContrast.relativeLuminance(components(PocketColor.wrongMark, scheme, theme))
            let green = ColorContrast.relativeLuminance(components(PocketColor.confirmText, scheme, theme))
            XCTAssertGreaterThanOrEqual(ColorContrast.ratio(red, card), 4.5, "the ✗, \(theme.name), \(scheme)")
            XCTAssertGreaterThanOrEqual(ColorContrast.ratio(green, card), 3, "the green, \(theme.name), \(scheme)")
        }
    }

    /// The puzzle's widget says right or wrong on the Toolkit's wash (ADR 0407), in the same two colours. Both stand beside
    /// a bold headline, large enough for 3 : 1. **Next** is the background's colour on the Toolkit's button.
    func testThePuzzleWidgetsAnswerReadsOnItsCard() {
        eachLook { scheme, theme in
            let look = WidgetLook(theme: theme), wash = look.color(.toolkitCardWash)
            for mark in [PocketColor.confirmText, PocketColor.wrongMark] {
                XCTAssertGreaterThanOrEqual(ratio(mark, on: wash, scheme, theme), 3, "\(theme.name), \(scheme)")
            }
            XCTAssertGreaterThanOrEqual(ratio(PocketColor.textPrimary, on: wash, scheme, theme), 4.5)
            let next = ratio(PocketColor.background, on: look.color(.toolkitButton), scheme, theme)
            XCTAssertGreaterThanOrEqual(next, 4.5, "Next, \(theme.name), \(scheme)")
        }
    }

    /// The answer card: `surfaceStandard`, ink at its opacity, over the background, composited in sRGB.
    private func answerCard(_ scheme: ColorScheme, _ theme: MoonTheme) -> RGBComponents {
        var environment = EnvironmentValues()
        environment.colorScheme = scheme
        environment.moonTheme = theme
        let wash = PocketColor.surfaceStandard.resolve(in: environment)
        let under = components(PocketColor.background, scheme, theme)
        let alpha = Double(wash.opacity)
        XCTAssertGreaterThan(alpha, 0.01, "the card has no wash to measure")
        return RGBComponents(red: Double(wash.red) * alpha + under.red * (1 - alpha),
                             green: Double(wash.green) * alpha + under.green * (1 - alpha),
                             blue: Double(wash.blue) * alpha + under.blue * (1 - alpha))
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
