import SwiftUI
import UIKit

/// **How a theme reaches every colour** (ADR 0311 D8). `PocketColor`'s themed tokens are dynamic
/// colours: each asks the theme for its colour set at the moment it is drawn, the way a catalog colour
/// asks for light or dark. So none of their ~600 call sites changes, and nothing has to remember to
/// read the theme.
///
/// The theme travels as an environment value that is also a UIKit trait (`UITraitBridgedEnvironmentKey`,
/// iOS 17). Setting `\.moonTheme` once at the `PocketApp` root writes the trait, and a change of trait
/// redraws every dynamic colour beneath it, including views whose bodies never read the theme, and
/// UIKit's own (bars, alerts, segmented controls). **A sheet does not inherit it**: a presented
/// hosting controller reads the value back from its own traits, which come from the window scene, so
/// the host sets the trait there too (`MoonThemeScenes`).
///
/// Anywhere the root hasn't set it (a preview, the share extension before its snapshot arrives) it
/// reads Blood Moon, the default (D1).
struct MoonThemeTrait: UITraitDefinition {
    static let defaultValue = MoonTheme.standard
    /// A change of theme redraws colours, exactly as a change of appearance does.
    static let affectsColorAppearance = true
    static let name = "MoonTheme"
}

private struct MoonThemeKey: UITraitBridgedEnvironmentKey {
    static let defaultValue = MoonTheme.standard

    static func read(from traitCollection: UITraitCollection) -> MoonTheme {
        traitCollection[MoonThemeTrait.self]
    }

    static func write(to mutableTraits: inout UIMutableTraits, value: MoonTheme) {
        mutableTraits[MoonThemeTrait.self] = value
    }
}

extension EnvironmentValues {
    /// The theme everything beneath draws in. Set once, at the root (`PocketApp`), and by the Theme
    /// screen's previews, which draw themes that aren't the current one.
    var moonTheme: MoonTheme {
        get { self[MoonThemeKey.self] }
        set { self[MoonThemeKey.self] = newValue }
    }
}

extension Color {
    /// The colour `role` takes in whatever theme it is drawn in. See `MoonThemeTrait`.
    init(themed role: ThemeRole) {
        self.init(themed: role, dark: role)
    }

    /// `light`'s colour in light mode and `dark`'s in dark, each as the theme draws it: for a surface that
    /// must stay dark under light words in both, where its family's own shade is too light in dark mode
    /// (the chord card, ADR 0363 D9).
    init(themed light: ThemeRole, dark: ThemeRole) {
        self.init(uiColor: UIColor { traits in
            let role = traits.userInterfaceStyle == .dark ? dark : light
            let name = traits[MoonThemeTrait.self].colorSet(role)
            // A colour set this mapping names but the catalog lacks would draw nothing; magenta makes
            // it impossible to miss, and `MoonThemeTests` fails on it first.
            return UIColor(named: name)?.resolvedColor(with: traits) ?? .magenta
        })
    }

    /// `role`'s colour at `opacity`, and at `increased` with Increase Contrast on (ADR 0440 D4).
    init(themed role: ThemeRole, opacity: Double, increased: Double) {
        self = Color(themed: role).drawn(at: opacity, increased: increased)
    }

    /// This colour at `opacity`, and at `increased` with Increase Contrast on: for what is drawn faint on
    /// purpose, and mustn't be for somebody who has asked for more.
    func drawn(at opacity: Double, increased: Double) -> Color {
        Color(uiColor: UIColor(self).drawn(at: opacity, increased: increased))
    }

    /// This colour as it is without Increase Contrast, for a bright fill with black words on it. In light mode the
    /// system darkens its own green and orange when that's on: right for a word, and wrong behind one.
    var staysBright: Color {
        let color = UIColor(self)
        return Color(uiColor: UIColor { traits in
            color.resolvedColor(with: traits.modifyingTraits { $0.accessibilityContrast = .normal })
        })
    }
}

extension UIColor {
    /// This colour at `opacity`, or at `increased` when the player has **Increase Contrast** on (ADR 0440 D4).
    /// Asked each time it's drawn, as light and dark are, so turning it on redraws what's on screen.
    func drawn(at opacity: Double, increased: Double) -> UIColor {
        UIColor { traits in
            self.resolvedColor(with: traits)
                .withAlphaComponent(traits.accessibilityContrast == .high ? increased : opacity)
        }
    }
}
