import SwiftUI

extension View {
    /// **A button that's only a symbol, by its name** (ADR 0440 D7, D8): said by VoiceOver, and in large text shown with the symbol in
    /// the middle of the screen while the button is held, as iOS's own bars do it. Its circle doesn't grow with the text, so there's no
    /// other way to see what it is.
    ///
    /// Not for a button that does something else when it's held: a skip, a loop's row.
    /// - Parameter symbol: `nil` where it's drawn rather than an SF Symbol, and its name is shown alone.
    func symbolButton(_ name: String, _ symbol: String?) -> some View {
        accessibilityLabel(name)
            .accessibilityShowsLargeContentViewer {
                if let symbol { Label(name, systemImage: symbol) } else { Text(name) }
            }
    }
}
