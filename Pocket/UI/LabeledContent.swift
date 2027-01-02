import SwiftUI

/// **The app's `LabeledContent`** (ADR 0440 D6): SwiftUI's own, with its value in the app's grey, for the reason the app's
/// `Section` gives. A value with a colour of its own keeps it.
///
/// **Where the two don't fit side by side in large text, the value goes under its label** (D7): at 235% a row on a small
/// iPhone had six letters' room for it, and cut it. Up to iOS's largest ordinary size it's the row it always was.
///
/// **VoiceOver says the two as one**, *Size, 1.4 MB*, as it does for SwiftUI's own, which stops doing it once its value is given a
/// colour (D6). A label with its own ⓘ keeps to itself, so the button can still be found.
struct LabeledContent<Label: View, Content: View>: View {
    private let label: Label
    private let content: Content
    @Environment(\.dynamicTypeSize) private var textSize

    init(@ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) {
        self.label = label()
        self.content = content()
    }

    var body: some View {
        if Label.self == Text.self { rows.accessibilityElement(children: .combine) } else { rows }
    }

    @ViewBuilder private var rows: some View {
        if textSize.isAccessibilitySize {
            ViewThatFits(in: .horizontal) {
                // Each at its own width, or the first of them is offered half the line and breaks in it.
                SwiftUI.LabeledContent { value.fixedSize() } label: { label.fixedSize() }
                VStack(alignment: .leading, spacing: 4) {
                    label
                    value
                }
                .fixedSize(horizontal: false, vertical: true)      // all their lines, however a list's row is measured
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        } else {
            row
        }
    }

    private var row: some View {
        SwiftUI.LabeledContent { value } label: { label }
    }

    private var value: some View {
        content.foregroundStyle(PocketColor.textSecondary)
    }
}

extension LabeledContent where Label == Text {
    init(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) {
        self.init(content: content, label: { Text(title) })
    }

    @_disfavoredOverload
    init(_ title: some StringProtocol, @ViewBuilder content: () -> Content) {
        self.init(content: content, label: { Text(title) })
    }
}

extension LabeledContent where Label == Text, Content == Text {
    init(_ title: LocalizedStringKey, value: some StringProtocol) {
        self.init(content: { Text(value) }, label: { Text(title) })
    }

    @_disfavoredOverload
    init(_ title: some StringProtocol, value: some StringProtocol) {
        self.init(content: { Text(value) }, label: { Text(title) })
    }
}
