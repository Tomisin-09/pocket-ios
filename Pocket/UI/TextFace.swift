import Observation
import os
import SwiftUI
import UIKit

/// **What the app's words are set in** (ADR 0440 D5): Futura, or Apple's own font for somebody who finds that easier to
/// read, and bolder while iOS's **Bold Text** is on. iOS does that to its own font and to no other.
///
/// `Font.futura` asks this each time, and being asked is what makes a change show: SwiftUI draws again every view whose body
/// asked, as it does for anything observed. So none of its 1,500 callers knows. Asking costs a screen of 600 words about a
/// tenth of its redraw.
///
/// Not on the main actor, because `Font.futura` isn't. A lock holds the one value.
final class TextFace: Observable, Sendable {
    static let shared = TextFace()

    /// Kept in the two small files the widgets and the share sheet draw from, so their words match the app's.
    struct Choice: Codable, Equatable, Sendable {
        /// **Plain font**, in Settings under Appearance.
        var isPlain = false
        /// iOS's Bold Text.
        var isBold = false
    }

    private let registrar = ObservationRegistrar()
    private let held = OSAllocatedUnfairLock(initialState: Choice())

    var choice: Choice {
        registrar.access(self, keyPath: \.choice)
        return held.withLock { $0 }
    }

    /// Set the words this way from now on. Nothing is drawn again when they're set this way already.
    func use(_ choice: Choice) {
        guard held.withLock({ $0 }) != choice else { return }
        registrar.withMutation(of: self, keyPath: \.choice) { held.withLock { $0 = choice } }
    }
}

extension TextFace.Choice {
    /// Apple's font by its family's name. `Font.system(size:)` stays one size whatever the player's text size is; a font asked
    /// for by name follows it, as Futura does, and at the same sizes.
    private static let applesFamily = UIFont.systemFont(ofSize: 17).familyName

    /// `size` is what it is at the standard text size, and it grows with the player's as `style` does.
    func font(size: CGFloat, relativeTo style: Font.TextStyle = .body, isBold: Bool) -> Font {
        guard isPlain else { return .custom(futura(isBold: isBold), size: size, relativeTo: style) }
        let weight: Font.Weight = switch (isBold, self.isBold) {
        case (false, false): .regular
        case (true, false), (false, true): .semibold
        case (true, true): .bold
        }
        return .custom(Self.applesFamily, size: size, relativeTo: style).weight(weight)
    }

    /// The same for UIKit's bars and segmented controls, at the size asked for.
    func uiFont(size: CGFloat, isBold: Bool) -> UIFont {
        let isHeavy = isBold || self.isBold
        let apples = UIFont.systemFont(ofSize: size, weight: isHeavy ? .semibold : .regular)
        return isPlain ? apples : UIFont(name: futura(isBold: isBold), size: size) ?? apples
    }

    /// Futura has two weights the app uses, so with Bold Text on a heading is no heavier than the words under it.
    private func futura(isBold: Bool) -> String { isBold || self.isBold ? "Futura-Bold" : "Futura-Medium" }
}
