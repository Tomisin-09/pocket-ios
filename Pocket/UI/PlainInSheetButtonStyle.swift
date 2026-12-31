import SwiftUI

/// `.plain`, for a button in a sheet's scroll view, which a scroll never presses (ADR 0430 D5).
///
/// iOS presses such a button as the finger that scrolled the page lifts: on iOS 18 whenever the scroll began on it, and on iOS
/// 26 and 27 when the finger rested there first. So this one asks the page, whose `ScrollView` has `scrollsPastItsButtons()`.
struct PlainInSheetButtonStyle: PrimitiveButtonStyle {
    func makeBody(configuration: Configuration) -> some View { Asking(configuration: configuration) }

    private struct Asking: View {
        let configuration: Configuration
        @Environment(\.pageScroll) private var scroll

        var body: some View {
            Button(role: configuration.role) {
                if scroll?.isUnderAFinger() != true { configuration.trigger() }
            } label: {
                configuration.label
            }
            .buttonStyle(.plain)
        }
    }
}

extension PrimitiveButtonStyle where Self == PlainInSheetButtonStyle {
    static var plainInSheet: Self { Self() }
}

extension View {
    /// On a `ScrollView`: its `.plainInSheet` buttons know when a finger is scrolling it. One inside another counts for both.
    func scrollsPastItsButtons() -> some View { modifier(ScrollsPastItsButtons()) }
}

/// Whether a finger is scrolling a page, or let go of it a moment ago. The press that iOS adds comes as the finger lifts,
/// just before the page hears of it or just after.
@MainActor final class PageScroll {
    static let aMoment: TimeInterval = 0.1

    /// The page this one is inside, if it is.
    var outer: PageScroll?
    private var isHeld = false
    private var letGo = Date.distantPast

    func changes(isHeld held: Bool, at time: Date = .now) {
        if isHeld, !held { letGo = time }
        isHeld = held
    }

    func isUnderAFinger(at time: Date = .now) -> Bool {
        isHeld || time.timeIntervalSince(letGo) < Self.aMoment || outer?.isUnderAFinger(at: time) == true
    }
}

private struct ScrollsPastItsButtons: ViewModifier {
    @State private var scroll = PageScroll()
    @Environment(\.pageScroll) private var outer

    func body(content: Content) -> some View {
        if #available(iOS 18, *) {
            content
                .onAppear { scroll.outer = outer }
                .onScrollPhaseChange { _, phase in scroll.changes(isHeld: phase == .interacting) }
                .environment(\.pageScroll, scroll)
        } else {
            content                 // iOS 17 can't say, and is said not to need it: the fault came with iOS 18.
        }
    }
}

private struct PageScrollKey: EnvironmentKey {
    static let defaultValue: PageScroll? = nil
}

private extension EnvironmentValues {
    var pageScroll: PageScroll? {
        get { self[PageScrollKey.self] }
        set { self[PageScrollKey.self] = newValue }
    }
}
