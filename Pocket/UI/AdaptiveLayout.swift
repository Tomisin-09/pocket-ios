import SwiftUI

/// Width-adaptive layout helpers (ADR 0105 — iPad adaptivity groundwork).
///
/// The app runs on iPhone and iPad (ADR 0413 D1). A `frame(maxWidth:)` cap is a no-op at compact width, where the screen
/// is already narrower than the measure, so on an iPhone these caps take effect only in a
/// wide landscape. Which layout a window gets is `WindowLayout` (ADR 0382 D2), measured by
/// `onWindowLayoutChange` below. Because the cap self-disables on narrow screens,
/// `readableWidth()` is safe to apply unconditionally — no `horizontalSizeClass` branch
/// required.
enum PocketLayout {
    /// The comfortable reading measure for a single column of full-width cards/prose.
    /// Wide enough that iPad portrait keeps only modest side margins, narrow enough that
    /// a landscape iPad centres the column instead of stretching it edge-to-edge.
    static let readableContentWidth: CGFloat = 700

    /// The width content should occupy given the space available: capped at the readable
    /// measure, never upscaled past what's offered. Pure (no SwiftUI) so the cap rule is
    /// unit-testable — mirrors what `frame(maxWidth:)` resolves to, made explicit.
    static func contentWidth(available: CGFloat, cap: CGFloat = readableContentWidth) -> CGFloat {
        min(available, cap)
    }

    /// What a form or a grouped list, which is `List`'s own style, keeps at its sides on an iPad.
    static let groupedInset: CGFloat = 20

    /// The margin a list leaves on each side to hold its rows to that column, or nil where the window is no wider than
    /// it, so the system's own margins stand there. `inset` is what the list's style keeps inside the column.
    static func rowMargin(available: CGFloat, inset: CGFloat) -> CGFloat? {
        let beside = (available - contentWidth(available: available)) / 2
        return beside > 0 ? beside + inset : nil
    }
}

extension View {
    /// Reports ADR 0382's layout for the window this view fills, now and whenever it changes (D2).
    ///
    /// **It measures the space this view is offered, never the view.** A `GeometryReader` takes the
    /// offer and the view is framed to exactly it. Measuring the view itself measures its content, and
    /// content is as big as the layout it chose: the practice screen's portrait cockpit is taller than
    /// an iPhone in landscape, so measured on the screen it read itself as 515 pt tall and never turned
    /// (`SharedAudioUITests` caught it). A `Color` behind it in its `ZStack` is stretched to the same
    /// height, so that is no escape either.
    ///
    /// The window's size is the offer plus the safe areas around it, so the answer is the same with
    /// the keyboard up or down, and with a navigation bar shown or hidden.
    ///
    /// Measured where it is read, not once at the root: a full-screen cover takes the root out of the
    /// window, so a value measured there would go stale on the first rotation under the cover. For a
    /// screen that fills its window; a scroll view offers no height to read.
    func onWindowLayoutChange(_ action: @escaping (WindowLayout) -> Void) -> some View {
        modifier(WindowLayoutReader(action: action))
    }

    /// Caps this view to a readable measure and centres it in the available width, so at
    /// regular width the content sits as a centred column rather than stretching to the
    /// full screen. A no-op at compact width (content is already ≤ the cap). See
    /// `PocketLayout` and ADR 0105.
    func readableWidth(_ cap: CGFloat = PocketLayout.readableContentWidth) -> some View {
        frame(maxWidth: cap)
            .frame(maxWidth: .infinity)
    }

    /// `readableWidth()`, leaving a phone on its side the width it has. For what the song player or a round of puzzles can
    /// open: a phone turns there and nowhere else (ADRs 0042, 0404 D7), and what opens lines up with what's under it (ADR
    /// 0382 D4).
    func readableWidthExceptTurnedPhone() -> some View {
        modifier(ReadableWidthExceptTurnedPhone())
    }

    /// A sheet with a lot to show takes a page on an iPad, not the small form sheets are there (ADR 0382 D4). It goes
    /// inside the sheet, which sets no detents beside it, not even `[.large]`: over a small sheet that has some, that
    /// makes it small too (ADR 0413 D10). On a phone it changes nothing, and iOS 17 keeps the form.
    @ViewBuilder func pageSheet() -> some View {
        if #available(iOS 18, *) { presentationSizing(.page) } else { self }
    }

    /// Holds a list's or a form's rows to that same column (ADR 0382 D4). The list keeps the whole window, so its ground
    /// fills it, and a drag that starts beside the rows scrolls them, as it does in a scroll view whose content takes
    /// `readableWidth()`. A phone's lists keep the margins they had, upright and on its side.
    ///
    /// It goes straight on the list. What's pinned over it, a bar or a toast, takes `readableWidth()` of its own.
    ///
    /// - Parameter inset: 0 for a plain list or a scroll view, whose content reaches the column's edges.
    func readableRows(inset: CGFloat = PocketLayout.groupedInset) -> some View {
        modifier(ReadableRows(inset: inset))
    }
}

/// The vertical size class is compact on a phone on its side and nowhere else: never on an iPad, whatever its window. So
/// the two modifiers here read it to leave that phone alone, and nothing reads it to choose a layout (ADR 0382 D2).
private struct ReadableWidthExceptTurnedPhone: ViewModifier {
    @Environment(\.verticalSizeClass) private var heightClass

    func body(content: Content) -> some View {
        content.readableWidth(heightClass == .compact ? .infinity : PocketLayout.readableContentWidth)
    }
}

/// `readableRows`: margins, worked out from the width the list was given.
private struct ReadableRows: ViewModifier {
    let inset: CGFloat
    @Environment(\.verticalSizeClass) private var heightClass
    @State private var width: CGFloat = 0

    private var margin: CGFloat? {
        heightClass == .compact ? nil : PocketLayout.rowMargin(available: width, inset: inset)
    }

    func body(content: Content) -> some View {
        content
            .contentMargins(.horizontal, margin, for: .scrollContent)
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
    }
}

/// `onWindowLayoutChange`'s reader (ADR 0382 D2): the offer, not the content.
private struct WindowLayoutReader: ViewModifier {
    let action: (WindowLayout) -> Void

    func body(content: Content) -> some View {
        GeometryReader { proxy in
            let insets = proxy.safeAreaInsets
            let layout = WindowLayout(width: proxy.size.width + insets.leading + insets.trailing,
                                      height: proxy.size.height + insets.top + insets.bottom)
            content
                // Exactly the offer, centred, as the screen's parent placed it before the reader:
                // content that overflows still overflows evenly, and never resizes the reader.
                .frame(width: proxy.size.width, height: proxy.size.height)
                .onChange(of: layout, initial: true) { _, new in action(new) }
        }
    }
}
