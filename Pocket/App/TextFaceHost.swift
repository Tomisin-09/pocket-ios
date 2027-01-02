import SwiftUI
import UIKit

/// **Where the app's words are told how to look** (ADR 0440 D5), once, at the root, as `MoonThemeHost` does the theme: *Plain
/// font* from Settings, and iOS's Bold Text, as either changes.
private struct TextFaceHost: ViewModifier {
    @AppStorage(AppSettings.Key.plainFont) private var isPlain = false
    @Environment(\.legibilityWeight) private var weight

    func body(content: Content) -> some View {
        content.onChange(of: TextFace.Choice(isPlain: isPlain, isBold: weight == .bold)) { _, choice in
            TextFaces.use(choice)
        }
    }
}

/// The words everywhere: SwiftUI's through `Font.futura`, and the two kinds of thing UIKit draws, which have to be told.
@MainActor
enum TextFaces {
    /// Before the first screen is made, so it isn't drawn one way and then the other.
    static func setAtLaunch() {
        use(TextFace.Choice(isPlain: UserDefaults.standard.bool(forKey: AppSettings.Key.plainFont),
                            isBold: UIAccessibility.isBoldTextEnabled))
    }

    static func use(_ choice: TextFace.Choice) {
        TextFace.shared.use(choice)
        NavigationBarStyle.apply()
        SegmentedControlStyle.apply()
    }
}

extension AppSettings {
    /// Back to Futura for a UI-test launch: a test that turns *Plain font* on would leave every later one drawn in it.
    static func resetPlainFont(store: UserDefaults = .standard) { store.removeObject(forKey: Key.plainFont) }
}

extension View {
    /// Keep the app's words as the player has asked for them (once, at the root).
    func textFaceHost() -> some View {
        modifier(TextFaceHost())
    }
}
