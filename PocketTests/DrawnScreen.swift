import SwiftUI
import XCTest
@testable import Pocket

/// Draws each text as it is, and keeps how it came out. A text that's cut is no shorter and no taller than one that isn't, so
/// a view's own size can't say.
@available(iOS 18.0, *)
struct ReadsEachText: TextRenderer {
    struct Drawn {
        /// How many letters each of its lines has.
        let lengths: [Int]
        let width: CGFloat
        /// It lost its end.
        let isCut: Bool
        var letters: Int { lengths.reduce(0, +) }
        var lines: Int { lengths.count }

        /// Whether a line of it ends inside one of `words`' words.
        fileprivate func isBroken(as words: String) -> Bool {
            let letters = Array(words)
            var start = 0
            return lengths.dropLast().contains { length in
                start += length
                return letters.indices.contains(start) && !letters[start - 1].isWhitespace && letters[start - 1] != "-"
            }
        }
    }

    /// Everything drawn, a text once for each time it was: twice or more on a screen.
    final class Page: @unchecked Sendable {
        fileprivate(set) var drawn: [Drawn] = []
        var texts: Int { drawn.count }
        var cut: Int { drawn.filter(\.isCut).count }

        /// Which of these were drawn with a word broken in two, or weren't drawn at all. A text says how many letters it has and
        /// not which, so two as long as each other are told apart only if both are broken.
        func broken(saying words: [String]) -> [String] {
            words.filter { each in
                let same = drawn.filter { $0.letters == each.count }
                return same.isEmpty || same.contains { $0.isBroken(as: each) }
            }
        }
    }
    let page: Page

    func draw(layout: Text.Layout, in context: inout GraphicsContext) {
        page.drawn.append(Drawn(lengths: layout.map { $0.reduce(0) { $0 + $1.count } },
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

    private func draw() {
        _ = UIGraphicsImageRenderer(bounds: window.bounds).image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
    }
}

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
