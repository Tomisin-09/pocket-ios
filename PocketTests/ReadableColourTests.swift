import SwiftUI
import XCTest
@testable import Pocket

/// **Every colour the app writes in can be read** (ADR 0440 D1): on the page, on a chip, on a tint of itself, on
/// its space's card and on a list's row; in light and dark, in every theme, and with Increase Contrast on.
///
/// Asked through UIKit's traits, not SwiftUI's environment, where Increase Contrast can only be read.
/// `testTheScreenFollowsIncreaseContrast` checks the other half, that SwiftUI passes it on when it draws.
@MainActor
final class ReadableColourTests: XCTestCase {

    /// One of the thirty-two ways the app can be drawn.
    private struct Look: CustomStringConvertible {
        let theme: MoonTheme
        let isDark: Bool
        let isIncreased: Bool
        var isRaised = false

        static let all: [Look] = MoonTheme.allCases.flatMap { theme in
            [false, true].flatMap { dark in
                [false, true].map { Look(theme: theme, isDark: dark, isIncreased: $0) }
            }
        }

        var traits: UITraitCollection {
            UITraitCollection { traits in
                traits.userInterfaceStyle = isDark ? .dark : .light
                traits.accessibilityContrast = isIncreased ? .high : .normal
                traits.userInterfaceLevel = isRaised ? .elevated : .base
                traits[MoonThemeTrait.self] = theme
            }
        }

        var raised: Look { Look(theme: theme, isDark: isDark, isIncreased: isIncreased, isRaised: true) }

        var description: String {
            "\(theme.name), \(isDark ? "dark" : "light")\(isIncreased ? ", Increase Contrast" : "")"
        }
    }

    /// The colours that aren't a space's, as the app writes words in them.
    private static let fixed: [(name: String, color: Color)] = [
        ("textPrimary", PocketColor.textPrimary), ("textSecondary", PocketColor.textSecondary),
        ("activeText", PocketColor.activeText), ("confirmText", PocketColor.confirmText),
        ("dangerText", PocketColor.dangerText), ("markerText", PocketColor.markerText), ("pin", PocketColor.pin),
        ("kindGoal", PocketColor.kindGoal), ("kindStruggle", PocketColor.kindStruggle),
        ("kindIdea", PocketColor.kindIdea), ("kindSession", PocketColor.kindSession)
    ]

    private struct Space {
        let name: String
        let color, card, circle: Color
    }

    /// Each space's colour, with the card and the circle it's drawn on.
    private static let spaces: [Space] = [
        Space(name: "practice", color: PocketColor.practice, card: PocketColor.practiceCardWash,
              circle: PocketColor.practiceCircleWash),
        Space(name: "library", color: PocketColor.library, card: PocketColor.libraryCardWash,
              circle: PocketColor.libraryCircleWash),
        Space(name: "metronome", color: PocketColor.metronome, card: PocketColor.metronomeCardWash,
              circle: PocketColor.metronomeCircleWash),
        Space(name: "journal", color: PocketColor.journal, card: PocketColor.journalCardWash,
              circle: PocketColor.journalCircleWash),
        Space(name: "toolkit", color: PocketColor.toolkit, card: PocketColor.toolkitCardWash,
              circle: PocketColor.toolkitCircleWash),
        Space(name: "oracle", color: PocketColor.oracle, card: PocketColor.oracleCardWash,
              circle: PocketColor.oracleCircleWash)
    ]

    func testEveryWordReads() {
        for look in Look.all {
            for word in Self.fixed + Self.spaces.map({ ($0.name, $0.color) }) {
                for ground in grounds(for: word.color, look) {
                    let found = ratio(solid(word.color, look), ground.color)
                    XCTAssertGreaterThanOrEqual(found, 4.5, "\(word.name) on \(ground.name): \(look)")
                }
            }
            for space in Self.spaces {
                let found = ratio(solid(space.color, look), solid(space.card, look))
                XCTAssertGreaterThanOrEqual(found, 4.5, "\(space.name) on its card: \(look)")
            }
        }
    }

    /// The quiet grey goes on every space's card, and on a chip or a badge in a sheet's row, which in dark mode is the
    /// lightest thing it's written on.
    func testTheQuietGreyReadsOnEveryCard() {
        for look in Look.all {
            let grey = solid(PocketColor.textSecondary, look)
            let chip = components(PocketColor.surfaceStandard, look.traits)
            let badge = over(chip.rgb, chip.alpha, system(.secondarySystemGroupedBackground, look.raised))
            let cards = Self.spaces.map { ($0.name, solid($0.card, look)) }
            for (name, ground) in cards + [("a chip on a sheet's row", badge)] {
                XCTAssertGreaterThanOrEqual(ratio(grey, ground), 4.5, "\(name): \(look)")
            }
        }
    }

    /// The Practice log's month: the date on each of the four shades, and on a day stepped back while another is chosen.
    func testEveryDateReadsOnItsShade() {
        for look in Look.all {
            let page = solid(PocketColor.background, look), practice = solid(PocketColor.practice, look)
            for shade in MonthHeatmap.rampOpacities {
                let found = ratio(solid(MonthHeatmap.dateColour(onShade: shade), look), over(practice, shade, page))
                XCTAssertGreaterThanOrEqual(found, 4.5, "a date at \(shade): \(look)")
            }
            let back = over(practice, WeekMinutesChart.unchosenOpacity, page)
            XCTAssertGreaterThanOrEqual(ratio(solid(PocketColor.textPrimary, look), back), 4.5, "stepped back: \(look)")
        }
    }

    /// The symbol in a space's circle, on Home and the space's own hub: 3 : 1, what a symbol needs. Words go on the card's
    /// colour instead (`testEveryWordReads`): in dark mode a circle's is too light for most of them.
    func testEverySpacesSymbolShowsInItsCircle() {
        for look in Look.all {
            for space in Self.spaces {
                let found = ratio(solid(space.color, look), solid(space.circle, look))
                XCTAssertGreaterThanOrEqual(found, 3, "\(space.name) in its circle: \(look)")
            }
        }
    }

    /// Words in the page's colour on a filled button or a selected pill. System green was 1.76 : 1 there in light.
    func testWordsInThePagesColourReadOnEveryFill() {
        let fills: [(String, Color)] = [
            ("practiceCTA", PocketColor.practiceCTA), ("metronomeCTA", PocketColor.metronomeCTA),
            ("toolkitCTA", PocketColor.toolkitCTA), ("activeText", PocketColor.activeText), ("pin", PocketColor.pin),
            ("markerText", PocketColor.markerText), ("dangerText", PocketColor.dangerText),
            ("practice", PocketColor.practice),
            ("metronome", PocketColor.metronome), ("toolkit", PocketColor.toolkit), ("fine", PocketColor.fine)
        ]
        for look in Look.all {
            for fill in fills {
                let found = ratio(solid(PocketColor.background, look), solid(fill.1, look))
                XCTAssertGreaterThanOrEqual(found, 4.5, "the page's colour on \(fill.0): \(look)")
            }
        }
    }

    /// The tuner's letter is black on a bright disc in both looks. Increase Contrast darkens the system's green and
    /// orange in light mode, which took the letter to 4 : 1, so the disc doesn't follow it.
    func testTheTunersDiscStaysBrightUnderItsBlackLetter() {
        let black = RGBComponents(red: 0, green: 0, blue: 0)
        for look in Look.all where look.theme == .standard {
            for (name, disc) in [("in tune", PocketColor.active), ("off", PocketColor.marker)] {
                XCTAssertGreaterThanOrEqual(ratio(black, solid(disc.staysBright, look)), 7, "\(name): \(look)")
            }
        }
    }

    /// A chord's name is large and bold, so 3 : 1 on the wash of itself it's written on. Its badge's words are small: on
    /// the colour they're `chordInk`, and where the badge is only outlined they're ink.
    func testEveryChordsColourReads() {
        for look in Look.all where look.theme == .standard {
            for degree in [1, 2, 3, 4, 5, 6, 7, nil] {
                let colour = PocketColor.chord(degree: degree), name = degree.map(String.init) ?? "outside the key"
                let wash = over(solid(colour, look), 0.14, solid(PocketColor.background, look))
                XCTAssertGreaterThanOrEqual(ratio(solid(colour, look), wash), 3, "chord \(name): \(look)")
                XCTAssertGreaterThanOrEqual(ratio(solid(PocketColor.chordInk, look), solid(colour, look)), 4.5,
                                            "on chord \(name): \(look)")
            }
        }
    }

    // MARK: - Increase Contrast

    /// Turned on, every word is further from the page than it was, and 7 : 1 from it at least. Without a
    /// colour's high-contrast values in the catalog, the first of these is what fails.
    func testIncreaseContrastMakesEveryWordStronger() {
        for look in Look.all where look.isIncreased {
            let plain = Look(theme: look.theme, isDark: look.isDark, isIncreased: false)
            for word in Self.fixed + Self.spaces.map({ ($0.name, $0.color) }) where word.name != "textPrimary" {
                let before = ratio(solid(word.color, plain), solid(PocketColor.background, plain))
                let after = ratio(solid(word.color, look), solid(PocketColor.background, look))
                XCTAssertGreaterThan(after, before, "\(word.name): \(look)")
                XCTAssertGreaterThanOrEqual(after, 7, "\(word.name): \(look)")
            }
        }
    }

    /// What's drawn faint on purpose (an outline, a fret, the bars already played) is easy to see with it on.
    func testIncreaseContrastMakesFaintLinesShow() {
        let drawn: [(String, Color)] = [
            ("surfaceBorder", PocketColor.surfaceBorder), ("a fret's wire", QuizNeckColor.wire),
            ("a string", QuizNeckColor.string), ("a muted string", QuizNeckColor.mutedString),
            ("a neck's marker", QuizNeckColor.marker),
            ("gridLine", PocketColor.gridLine), ("waveformBar", PocketColor.waveformBar),
            ("waveformBarPlayed", PocketColor.waveformBarPlayed)
        ]
        for look in Look.all where look.isIncreased {
            let plain = Look(theme: look.theme, isDark: look.isDark, isIncreased: false)
            for line in drawn {
                let before = contrastOnThePage(line.1, plain), after = contrastOnThePage(line.1, look)
                XCTAssertGreaterThan(after, before, "\(line.0): \(look)")
                XCTAssertGreaterThanOrEqual(after, 3, "\(line.0): \(look)")
            }
        }
    }

    /// SwiftUI asks these colours again when Increase Contrast goes on, with the screen already up: a hairline darkens, and
    /// is as it was when it goes off.
    func testTheScreenFollowsIncreaseContrast() throws {
        let page = components(PocketColor.background, UITraitCollection(userInterfaceStyle: .light)).rgb
        let window = try show(.clear)
        defer { window.isHidden = true; window.rootViewController = nil }
        XCTAssertEqual(ratio(try centre(of: window, increased: false), page), 1, accuracy: 0.02, "the page was drawn")
        window.rootViewController = host(PocketColor.surfaceBorder)
        let plain = try centre(of: window, increased: false)
        let strong = try centre(of: window, increased: true)
        let after = try centre(of: window, increased: false)
        XCTAssertLessThan(ratio(plain, page), 1.6, "the hairline as it's always drawn")
        XCTAssertGreaterThan(ratio(strong, page), 3, "the hairline with Increase Contrast on")
        XCTAssertEqual(ratio(after, page), ratio(plain, page), accuracy: 0.02, "and off again")
    }

    // MARK: - What a word is written on

    private func grounds(for color: Color, _ look: Look) -> [(name: String, color: RGBComponents)] {
        let page = solid(PocketColor.background, look), word = solid(color, look)
        let chip = components(PocketColor.surfaceStandard, look.traits)
        return [
            ("the page", page),
            ("a chip", over(chip.rgb, chip.alpha, page)),
            ("its own tint", over(word, 0.18, page)),
            ("a list's row", system(.secondarySystemGroupedBackground, look)),
            ("a list's ground", system(.systemGroupedBackground, look)),
            ("a sheet's row", system(.secondarySystemGroupedBackground, look.raised)),
            ("a sheet's ground", system(.systemGroupedBackground, look.raised))
        ]
    }

    private func contrastOnThePage(_ color: Color, _ look: Look) -> Double {
        let page = solid(PocketColor.background, look), drawn = components(color, look.traits)
        return ratio(over(drawn.rgb, drawn.alpha, page), page)
    }

    private func solid(_ color: Color, _ look: Look) -> RGBComponents { components(color, look.traits).rgb }

    private func system(_ color: UIColor, _ look: Look) -> RGBComponents {
        components(Color(uiColor: color), look.traits).rgb
    }

    private func components(_ color: Color, _ traits: UITraitCollection) -> (rgb: RGBComponents, alpha: Double) {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        UIColor(color).resolvedColor(with: traits).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return (RGBComponents(red: Double(red), green: Double(green), blue: Double(blue)), Double(alpha))
    }

    private func ratio(_ one: RGBComponents, _ other: RGBComponents) -> Double {
        ColorContrast.ratio(ColorContrast.relativeLuminance(one), ColorContrast.relativeLuminance(other))
    }

    /// `color` at `alpha` over `under`, composited as the screen does, in sRGB.
    private func over(_ color: RGBComponents, _ alpha: Double, _ under: RGBComponents) -> RGBComponents {
        RGBComponents(red: color.red * alpha + under.red * (1 - alpha),
                      green: color.green * alpha + under.green * (1 - alpha),
                      blue: color.blue * alpha + under.blue * (1 - alpha))
    }

    /// `color` over the page, in a window in light mode. It's 200 points across because SwiftUI draws nothing in one of 40,
    /// and the white it leaves passes for a hairline.
    private func show(_ color: Color) throws -> UIWindow {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(x: 0, y: 0, width: 200, height: 200)
        window.overrideUserInterfaceStyle = .light
        window.rootViewController = host(color)
        window.isHidden = false
        return window
    }

    private func host(_ color: Color) -> UIViewController {
        UIHostingController(rootView: ZStack { PocketColor.background; color }.ignoresSafeArea())
    }

    /// The pixel in the middle of `window`, once it has heard whether Increase Contrast is on.
    private func centre(of window: UIWindow, increased: Bool) throws -> RGBComponents {
        window.traitOverrides.accessibilityContrast = increased ? .high : .normal
        window.layoutIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.2))     // SwiftUI hears of a trait on the next turn
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.preferredRange = .standard
        let image = UIGraphicsImageRenderer(bounds: window.bounds, format: format).image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
        var pixel: [UInt8] = [0, 0, 0, 0]
        let space = try XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB))
        let context = try XCTUnwrap(CGContext(data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                              space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.draw(try XCTUnwrap(image.cgImage), in: CGRect(x: -100, y: -100, width: 200, height: 200))
        return RGBComponents(red: Double(pixel[0]) / 255, green: Double(pixel[1]) / 255, blue: Double(pixel[2]) / 255)
    }
}
