import SwiftUI
import XCTest
@testable import Pocket

/// Draws each text as it is, and keeps how it came out. A text that's cut is no shorter and no taller than one that isn't, so
/// a view's own size can't say.
@available(iOS 18.0, *)
struct ReadsEachText: TextRenderer {
    struct Drawn {
        /// Which of its letters each of its lines begins with. Letters and not the signs drawn for them: *fi* is one sign.
        let starts: [Int]
        /// How many letters it has, counted as `utf16` does.
        let letters: Int
        let width: CGFloat
        /// It lost its end.
        let isCut: Bool
        var lines: Int { starts.count }

        /// Whether a line of it ends inside one of `words`' words, and not at a hyphen.
        fileprivate func isBroken(as words: String) -> Bool {
            let letters = Array(words.utf16), mayEnd = Set(" \n-\u{200B}\(WordBreaks.softHyphen)".utf16)
            return starts.contains { $0 > 0 && letters.indices.contains($0) && !mayEnd.contains(letters[$0 - 1]) }
        }
    }

    /// Everything drawn, a text once for each time it was: twice or more on a screen.
    final class Page: @unchecked Sendable {
        fileprivate(set) var drawn: [Drawn] = []
        var texts: Int { drawn.count }
        var cut: Int { drawn.filter(\.isCut).count }
        /// How many letters each text that lost its end has, which says which it was. A `Label` in a list isn't one of them: at the
        /// accessibility sizes its words go round its symbol, and it says one letter or two of them are all there is.
        var lettersOfWhatIsCut: [Int] { Set(drawn.filter { $0.isCut && $0.letters > 2 }.map(\.letters)).sorted() }

        /// Which of these were drawn with a word broken in two, or weren't drawn at all. A text says how many letters it has and
        /// not which, so two as long as each other are told apart only if both are broken. With `hyphens`, a word may be broken
        /// where iOS would break it (`WordBreaks`).
        func broken(saying words: [String], hyphens: Bool = false) -> [String] {
            words.filter { each in
                let hyphenated = WordBreaks.written(into: each)
                let asItIs = drawn.filter { $0.letters == each.utf16.count }
                let isHyphenated = asItIs.isEmpty && hyphens && hyphenated != each
                let same = isHyphenated ? drawn.filter { $0.letters == hyphenated.utf16.count } : asItIs
                return same.isEmpty || same.contains { $0.isBroken(as: isHyphenated ? hyphenated : each) }
            }
        }
    }
    let page: Page

    func draw(layout: Text.Layout, in context: inout GraphicsContext) {
        var starts: [Int] = [], letters = 0
        // Each paragraph counts from its own first letter, after the return that ends the one before.
        var paragraph = 0, first: Text.Layout.CharacterIndex?
        for line in layout {
            let signs = line.flatMap(\.characterIndices)
            guard let least = signs.min(), let most = signs.max() else { continue }
            if let first, least <= first { paragraph = letters + 1 }
            if first.map({ least <= $0 }) ?? true { first = least }
            starts.append(paragraph + (first?.distance(to: least) ?? 0))
            letters = paragraph + (first?.distance(to: most) ?? 0) + 1
        }
        page.drawn.append(Drawn(starts: starts, letters: letters,
                                width: layout.map(\.typographicBounds.width).max() ?? 0, isCut: layout.isTruncated))
        for line in layout { context.draw(line) }
    }
}

/// A view on a screen of its own, drawn as the app draws one: with what's in a scroll view, which `ImageRenderer` leaves out.
@available(iOS 18.0, *)
@MainActor
final class DrawnScreen {
    private let window: UIWindow
    private let host: UIHostingController<AnyView>
    private let view: (ReadsEachText.Page) -> AnyView

    init(_ view: some View, size: CGSize, text: DynamicTypeSize) throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        self.view = { AnyView(view.environment(\.dynamicTypeSize, text).textRenderer(ReadsEachText(page: $0))) }
        host = UIHostingController(rootView: self.view(.init()))
        host.safeAreaRegions = []
        window = UIWindow(windowScene: scene)
        window.frame = CGRect(origin: .zero, size: size)
        window.rootViewController = host
        window.isHidden = false
        draw()
    }

    /// Everything it says now, whether or not it has to be scrolled to. Drawn over again, so what it said on its way here, before
    /// it had appeared, isn't in it.
    func read() -> ReadsEachText.Page {
        let page = ReadsEachText.Page()
        host.rootView = view(page)
        draw()
        if !all(UICollectionView.self).isEmpty {
            // A list hands its rows what's new a turn of the run loop later, and some of them weren't on the page yet.
            RunLoop.main.run(until: .now + 0.02)
            draw()
        }
        return page
    }

    /// Whether what's on it is taller than it is.
    var scrolls: Bool { scrolls(window) }

    /// UIKit's own views of a kind, for what SwiftUI hands over to it.
    func all<Kind: UIView>(_ kind: Kind.Type) -> [Kind] {
        func found(in view: UIView) -> [Kind] { (view as? Kind).map { [$0] } ?? view.subviews.flatMap(found) }
        return found(in: window)
    }

    /// Emptied as well as hidden. iOS holds on to the window, and with a player still in it each of its settings goes on
    /// being watched: after a hundred of them, laying out the next one took fifteen times as long.
    func close() {
        host.rootView = AnyView(EmptyView())
        host.view.layoutIfNeeded()
        window.isHidden = true
        window.rootViewController = nil
    }

    private func scrolls(_ view: UIView) -> Bool {
        if let here = view as? UIScrollView, here.contentSize.height > here.bounds.height + 1 { return true }
        return view.subviews.contains(where: scrolls)
    }

    /// Laid out and drawn as at the end of a turn of the run loop, which is when each text says how it came out. A picture of the
    /// window (`drawHierarchy`) was made here, which nobody looked at and took as long again.
    private func draw() {
        window.layoutIfNeeded()
        CATransaction.flush()
    }
}

@available(iOS 18.0, *)
extension XCTestCase {
    func skipBeforeTextsSayHowTheyCameOut() throws {
        let ios18 = OperatingSystemVersion(majorVersion: 18, minorVersion: 0, patchVersion: 0)
        try XCTSkipUnless(ProcessInfo.processInfo.isOperatingSystemAtLeast(ios18),
                          "only from iOS 18 does a text say how it came out")
    }

    /// On an iPhone SE, at every accessibility text size or those asked for: nothing cut, nothing wider than its room, and each
    /// of `words` there and whole. `margin` is what's left at each side: 36 for a row of a form, where it was 20, a page's, and
    /// *Strummin / g* passed. At the two largest sizes, 276% and 312%, a word can be wider than the screen, and there it may be
    /// broken with a hyphen.
    @MainActor func assertWholeInLargeText(_ view: some View, says words: [String], _ name: String,
                                           margin: CGFloat = 36, sizes: [DynamicTypeSize]? = nil,
                                           file: StaticString = #filePath, line: UInt = #line) throws {
        for text in sizes ?? DynamicTypeSize.allCases.filter(\.isAccessibilitySize) {
            // In a stack, since a link out of one draws as if it were off.
            let page = NavigationStack { ScrollView { view.padding(.horizontal, margin) } }
            let screen = try DrawnScreen(page, size: CGSize(width: 375, height: 667), text: text)
            defer { screen.close() }
            let read = screen.read(), state = "\(name) at \(text)"
            XCTAssertEqual(read.cut, 0, state, file: file, line: line)
            XCTAssertEqual(read.broken(saying: words, hyphens: text > .accessibility3), [], state,
                           file: file, line: line)
            let room = 375 - 2 * margin + 0.5       // what's measured is rounded to a pixel
            XCTAssertLessThanOrEqual(read.drawn.map(\.width).max() ?? .infinity, room, state, file: file, line: line)
        }
    }
}

/// Whether to draw every size on every screen, set with `TEST_RUNNER_EVERY_TEXT_SIZE=1 xcodebuild …`. Without it the largest tests
/// draw where a layout is tightest. GitHub stops the unit tests at a set time, and drawing everything took them past it.
let drawsEverySize = ProcessInfo.processInfo.environment["EVERY_TEXT_SIZE"] != nil

extension TextFace.Choice {
    /// The four ways the app's words can be set (ADR 0440 D5), Futura-Medium first. Bold Text's are the widest.
    static let every: [Self] = [.init(), .init(isBold: true), .init(isPlain: true), .init(isPlain: true, isBold: true)]

    /// Run `body` with the app's words set each of those ways in turn, and then put them back.
    @MainActor static func inEach(_ body: (Self) throws -> Void) rethrows {
        let before = TextFace.shared.choice
        defer { TextFace.shared.use(before) }
        for choice in every {
            TextFace.shared.use(choice)
            try body(choice)
        }
    }
}

extension XCTestCase {
    /// How tall `view` has to be at `width`, with its spacers at their least.
    @MainActor func height(of view: some View, width: CGFloat, text: DynamicTypeSize) -> CGFloat {
        let sized = view.environment(\.dynamicTypeSize, text)
            .frame(width: width).fixedSize(horizontal: false, vertical: true)
        return UIHostingController(rootView: sized).sizeThatFits(in: CGSize(width: width, height: 10_000)).height
    }

    /// How wide `view` comes out in a room of that width: more, if it can't be that narrow.
    @MainActor func width(of view: some View, in room: CGFloat, text: DynamicTypeSize) -> CGFloat {
        let sized = view.environment(\.dynamicTypeSize, text)
        return UIHostingController(rootView: sized).sizeThatFits(in: CGSize(width: room, height: 10_000)).width
    }
}
