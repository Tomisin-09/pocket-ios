import SwiftUI

extension View {
    /// **Room for a finger** (ADR 0440 D8): at least 44 points by 44 to touch, Apple's own least, round something drawn smaller.
    /// What's drawn stays as it is, and nothing beside it moves. It goes on what a button draws, inside its label. Give it a
    /// smaller `width` or `height` where the next button is nearer than that, or a finger meant for that one lands on this.
    func roomToTouch(width: CGFloat = 44, height: CGFloat = 44) -> some View {
        contentShape([.interaction, .accessibility], RoomToTouch(least: CGSize(width: width, height: height)))
    }

    /// **The words of a button that's only words**: room for a finger round them, and a line under them while iOS's Button Shapes is on.
    /// iOS draws a shape then for a button in a style of its own, and nothing for a plain one.
    func wordsToTap(width: CGFloat = 44, height: CGFloat = 44) -> some View {
        modifier(UnderlinedWithButtonShapes()).roomToTouch(width: width, height: height)
    }
}

private struct UnderlinedWithButtonShapes: ViewModifier {
    @Environment(\.accessibilityShowButtonShapes) private var showsShapes
    @Environment(\.isEnabled) private var isEnabled

    func body(content: Content) -> some View { content.underline(showsShapes && isEnabled) }
}

/// Where a view is touched: its own rectangle, or `least` across its middle either way it's smaller.
struct RoomToTouch: Shape {
    var least = CGSize(width: 44, height: 44)

    func path(in rect: CGRect) -> Path {
        Path(rect.insetBy(dx: min(0, (rect.width - least.width) / 2), dy: min(0, (rect.height - least.height) / 2)))
    }
}
