import SwiftUI

/// **The app's `Section`** (ADR 0440 D6): SwiftUI's own, with its title and its note in the app's grey. iOS's is 3.1 : 1 on
/// the cream in light mode, where a word needs 4.5, and a style set on the list can't mend it: that reaches the rows too.
///
/// It has the name of SwiftUI's so that every list has it, now and later, with nothing to remember. A title or a note with a
/// colour of its own keeps it. `SwiftUI.Section` is still there by its full name.
struct Section<Header: View, Content: View, Footer: View>: View {
    private let header: Header
    private let content: Content
    private let footer: Footer

    /// A section without a title is made without one: an empty title would still take its room above the rows.
    var body: some View {
        if Header.self == EmptyView.self, Footer.self == EmptyView.self {
            SwiftUI.Section { content }
        } else if Footer.self == EmptyView.self {
            SwiftUI.Section { content } header: { Self.readable(header) }
        } else if Header.self == EmptyView.self {
            SwiftUI.Section { content } footer: { Self.readable(footer) }
        } else {
            SwiftUI.Section { content } header: { Self.readable(header) } footer: { Self.readable(footer) }
        }
    }

    private static func readable(_ words: some View) -> some View {
        words.foregroundStyle(PocketColor.textSecondary)
    }
}

extension Section {
    init(@ViewBuilder content: () -> Content, @ViewBuilder header: () -> Header, @ViewBuilder footer: () -> Footer) {
        self.init(header: header(), content: content(), footer: footer())
    }
}

extension Section where Footer == EmptyView {
    init(@ViewBuilder content: () -> Content, @ViewBuilder header: () -> Header) {
        self.init(header: header(), content: content(), footer: EmptyView())
    }
}

extension Section where Header == EmptyView {
    init(@ViewBuilder content: () -> Content, @ViewBuilder footer: () -> Footer) {
        self.init(header: EmptyView(), content: content(), footer: footer())
    }
}

extension Section where Header == EmptyView, Footer == EmptyView {
    init(@ViewBuilder content: () -> Content) {
        self.init(header: EmptyView(), content: content(), footer: EmptyView())
    }
}

extension Section where Header == Text, Footer == EmptyView {
    init(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) {
        self.init(header: Text(title), content: content(), footer: EmptyView())
    }

    @_disfavoredOverload
    init(_ title: some StringProtocol, @ViewBuilder content: () -> Content) {
        self.init(header: Text(title), content: content(), footer: EmptyView())
    }
}
