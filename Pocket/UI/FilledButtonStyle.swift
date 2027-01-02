import SwiftUI

/// **iOS's filled button, with the app's words on it** (ADR 0440 D2): the page's colour, which reads on every fill the
/// app has. iOS writes on its own in white, and on dark mode's lighter accents that's under 3 : 1.
///
/// Say `.filled` where you'd say `.borderedProminent`, and `.filledInSheet` in a sheet's scroll view. In a bar, where iOS
/// dresses its own styles, keep `.borderedProminent` and colour the label by hand.
struct FilledButtonStyle: PrimitiveButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button(role: configuration.role, action: configuration.trigger) {
            configuration.label.modifier(FilledButtonWords())
        }
        // The one it's made from.
        // swiftlint:disable:next white_words_on_a_fill
        .buttonStyle(.borderedProminent)
    }
}

/// Grey while the button's off, as iOS's own are.
private struct FilledButtonWords: ViewModifier {
    @Environment(\.isEnabled) private var isEnabled

    func body(content: Content) -> some View {
        content.foregroundStyle(isEnabled ? PocketColor.background : PocketColor.textSecondary)
    }
}

extension PrimitiveButtonStyle where Self == FilledButtonStyle {
    static var filled: Self { Self() }
}

extension PrimitiveButtonStyle where Self == InSheetButtonStyle<FilledButtonStyle> {
    static var filledInSheet: Self { Self(look: .filled) }
}
