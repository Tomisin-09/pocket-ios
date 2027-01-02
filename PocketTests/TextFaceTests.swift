import SwiftUI
import XCTest
@testable import Pocket

/// **Plain font and iOS's Bold Text reach every word** (ADR 0440 D5): the app's own, a navigation title's and a segmented
/// control's, on a screen that's already up as well as on the next.
@MainActor
final class TextFaceTests: XCTestCase {
    private typealias Choice = TextFace.Choice
    private var before = Choice()

    override func setUp() async throws { before = TextFace.shared.choice }
    override func tearDown() async throws { TextFaces.use(before) }

    private func width(_ font: Font, _ text: DynamicTypeSize = .large) -> CGFloat {
        width(of: Text("Start today’s session").font(font).fixedSize(), in: 10_000, text: text)
    }

    func testBoldTextAndPlainFontEachChangeTheWords() {
        for style in [Font.TextStyle.body, .caption, .headline, .title] {
            var widths: [CGFloat] = []
            for choice in Choice.every {
                TextFaces.use(choice)
                widths.append(width(.futura(style)))
            }
            // A heading is Futura-Bold already, and Futura has nothing heavier.
            XCTAssertEqual(Set(widths).count, style == .headline ? 3 : 4, "\(style): \(widths)")
            TextFaces.use(Choice())
            XCTAssertEqual(width(.futura(style)), widths[0], accuracy: 0.01, "and back again")
        }
    }

    /// Apple's font is asked for by a name iOS doesn't promise. Without it these would be drawn in Helvetica, and a font of
    /// `Font.system(size:)` wouldn't grow with the text size at all.
    func testThePlainFontIsApplesAndFollowsTheTextSize() {
        TextFaces.use(Choice(isPlain: true))
        XCTAssertEqual(width(.futura(.body)), width(.system(size: 17)), accuracy: 0.5)
        XCTAssertEqual(width(.futura(.body, weight: .semibold)), width(.system(size: 17, weight: .semibold)),
                       accuracy: 0.5)
        TextFaces.use(Choice(isPlain: true, isBold: true))
        XCTAssertEqual(width(.futura(.body)), width(.system(size: 17, weight: .semibold)), accuracy: 0.5)
        for choice in Choice.every {
            TextFaces.use(choice)
            for font in [Font.futura(.body), .futura(size: 17), .futura(.title2, scaledBy: 1.2)] {
                XCTAssertGreaterThan(width(font, .accessibility3), width(font) * 1.5, "\(choice)")
            }
        }
    }

    /// A page that's up when the setting changes, which is where the switch is: its words, its title and its segments.
    @available(iOS 18.0, *)
    func testAScreenThatIsUpFollowsAChange() throws {
        TextFaces.use(Choice())
        let page = Page()
        let screen = try DrawnScreen(page, size: CGSize(width: 393, height: 700), text: .large)
        defer { screen.close() }
        func words() -> CGFloat? { screen.read().drawn.first { $0.letters == Page.words.count }?.width }
        let futura = try XCTUnwrap(words())
        for choice in Choice.every.dropFirst() {
            TextFaces.use(choice)
            RunLoop.main.run(until: .now + 0.05)
            XCTAssertNotEqual(try XCTUnwrap(words()), futura, accuracy: 0.5, "\(choice)")
            let bar = try XCTUnwrap(screen.all(UINavigationBar.self).first)
            let title = bar.standardAppearance.titleTextAttributes[.font] as? UIFont
            XCTAssertEqual(title, Self.titleFont(choice), "\(choice)")
            let segments = try XCTUnwrap(screen.all(UISegmentedControl.self).first)
            let label = try XCTUnwrap(segments.titleTextAttributes(for: .normal)?[.font] as? UIFont)
            XCTAssertEqual(label.fontName, choice.uiFont(size: 13, isBold: false).fontName, "\(choice)")
        }
    }

    private struct Page: View {
        static let words = "A page’s own words"
        var body: some View {
            NavigationStack {
                Form {
                    Text(Self.words).font(.futura(.body))
                    Picker("Look", selection: .constant(0)) { Text("One").tag(0); Text("Two").tag(1) }
                        .pickerStyle(.segmented)
                }
                .navigationTitle("A title")
                .navigationBarTitleDisplayMode(.inline)
            }
        }
    }

    private static func titleFont(_ choice: Choice) -> UIFont {
        UIFontMetrics(forTextStyle: .headline).scaledFont(for: choice.uiFont(size: 17, isBold: true))
    }

    /// Bold Text makes a segment's label wider, and one too wide is cut. So it stops growing sooner, and no label is wider
    /// than Futura could make it already.
    func testASegmentIsNoWiderInBoldThanItCouldBeAlready() {
        func width(_ words: String, _ font: UIFont) -> CGFloat {
            (words as NSString).size(withAttributes: [.font: font]).width
        }
        let largest = Choice().uiFont(size: SegmentedControlStyle.maximumPointSize, isBold: false)
        for choice in Choice.every where choice.isBold {
            let bold = choice.uiFont(size: SegmentedControlStyle.maximumBoldPointSize, isBold: false)
            for words in ["System", "Light", "Dark", "Passage", "Exercise", "Triads", "Sharps ♯", "8ths", "Chromatic"] {
                XCTAssertLessThanOrEqual(width(words, bold), width(words, largest) * 1.02, "\(words), \(choice)")
            }
        }
    }

    /// What's stored is what the next launch opens with, before there's a screen to ask iOS through.
    func testTheSettingIsReadAtLaunch() {
        let store = UserDefaults.standard, key = AppSettings.Key.plainFont, kept = store.object(forKey: key)
        defer { kept.map { store.set($0, forKey: key) } ?? store.removeObject(forKey: key) }
        store.set(true, forKey: key)
        TextFaces.setAtLaunch()
        XCTAssertTrue(TextFace.shared.choice.isPlain)
        AppSettings.resetPlainFont()
        TextFaces.setAtLaunch()
        XCTAssertFalse(TextFace.shared.choice.isPlain)
    }
}
