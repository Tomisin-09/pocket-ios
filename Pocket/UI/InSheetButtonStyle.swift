import SwiftUI

/// A button in a sheet's scroll view, which a scroll never presses (ADR 0430 D5, ADR 0432). It looks and answers as its
/// `look` does: say `.plainInSheet` for `.plain`, and so on down the list below.
///
/// In a sheet, and on a page pushed inside one, iOS presses a button as the finger that scrolled the page lifts: on iOS 18
/// whenever the scroll began on it, and on iOS 26 and 27 when the finger rested there first. So this one asks the page, whose
/// `ScrollView` has `scrollsPastItsButtons()`. Anywhere else there's nobody to ask, and it's the button it looks like.
struct InSheetButtonStyle<Look: PrimitiveButtonStyle>: PrimitiveButtonStyle {
    let look: Look

    func makeBody(configuration: Configuration) -> some View {
        AsksTheScroll(configuration: configuration) { $0.buttonStyle(look) }
    }
}

/// The same, for a look the app draws itself: `.inSheet(NeckSpotButtonStyle())`.
struct DrawnInSheetButtonStyle<Look: ButtonStyle>: PrimitiveButtonStyle {
    let look: Look

    func makeBody(configuration: Configuration) -> some View {
        AsksTheScroll(configuration: configuration) { $0.buttonStyle(look) }
    }
}

private struct AsksTheScroll<Dressed: View>: View {
    let configuration: PrimitiveButtonStyleConfiguration
    @ViewBuilder let dressed: (Button<PrimitiveButtonStyleConfiguration.Label>) -> Dressed
    @Environment(\.pageScroll) private var scroll

    var body: some View {
        dressed(Button(role: configuration.role) {
            if scroll?.isUnderAFinger() != true { configuration.trigger() }
        } label: {
            configuration.label
        })
    }
}

extension PrimitiveButtonStyle where Self == InSheetButtonStyle<PlainButtonStyle> {
    static var plainInSheet: Self { Self(look: .plain) }
}

extension PrimitiveButtonStyle where Self == InSheetButtonStyle<BorderlessButtonStyle> {
    /// Also what a button with no style of its own looks like in a scroll view.
    static var borderlessInSheet: Self { Self(look: .borderless) }
}

extension PrimitiveButtonStyle where Self == InSheetButtonStyle<BorderedButtonStyle> {
    static var borderedInSheet: Self { Self(look: .bordered) }
}

extension PrimitiveButtonStyle where Self == InSheetButtonStyle<BorderedProminentButtonStyle> {
    static var borderedProminentInSheet: Self { Self(look: .borderedProminent) }
}

extension PrimitiveButtonStyle {
    static func inSheet<Look: ButtonStyle>(_ look: Look) -> Self where Self == DrawnInSheetButtonStyle<Look> {
        Self(look: look)
    }
}

extension View {
    /// On a `ScrollView` that can be in a sheet: its `…InSheet` buttons know when a finger is scrolling it. One inside another
    /// counts for both. A row that only scrolls sideways doesn't need it.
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
