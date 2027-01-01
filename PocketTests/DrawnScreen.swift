import SwiftUI
import XCTest
@testable import Pocket

/// Draws each text as it is, and keeps how it came out. A text that's cut is no shorter and no taller than one that isn't, so
/// a view's own size can't say.
@available(iOS 18.0, *)
struct ReadsEachText: TextRenderer {
    struct Drawn {
        let letters: Int, lines: Int
        let width: CGFloat
        /// It lost its end.
        let isCut: Bool
    }

    /// Everything drawn, a text once for each time it was: twice or more on a screen.
    final class Page: @unchecked Sendable {
        fileprivate(set) var drawn: [Drawn] = []
        var texts: Int { drawn.count }
        var cut: Int { drawn.filter(\.isCut).count }
    }
    let page: Page

    func draw(layout: Text.Layout, in context: inout GraphicsContext) {
        let letters = layout.reduce(0) { $0 + $1.reduce(0) { $0 + $1.count } }
        page.drawn.append(Drawn(letters: letters, lines: layout.count,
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
