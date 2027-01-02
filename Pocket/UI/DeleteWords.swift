import SwiftUI

/// **The words and the symbol of a button that deletes**, where it stands on a page (ADR 0440 D2).
///
/// The `.destructive` role draws them in system red, 2.82 : 1 on the cream and 3.55 : 1 on a white row, too
/// faint to read, and a colour set on the button loses to the role. So it goes on the label, and it steps
/// back to the quiet grey itself when the button is off, which the role would have done. A menu, an alert and
/// a swipe draw their own, and keep the system's red.
private struct DeleteWords: ViewModifier {
    @Environment(\.isEnabled) private var isEnabled

    func body(content: Content) -> some View {
        content.foregroundStyle(isEnabled ? PocketColor.dangerText : PocketColor.textSecondary.opacity(0.5))
    }
}

extension View {
    /// Put on the **label** of a `Button(role: .destructive)` that stands on a page: see `DeleteWords`.
    func deleteWords() -> some View { modifier(DeleteWords()) }
}
