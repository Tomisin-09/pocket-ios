import SwiftUI

extension View {
    /// **VoiceOver's two-finger double tap starts and pauses what this screen plays** (ADR 0440 D8), wherever its cursor is. With a guitar in
    /// your hands there's no finding the button, and without this iOS starts whatever played last, which may be another app's music.
    func magicTapPlays(_ play: @escaping () -> Void) -> some View {
        accessibilityElement(children: .contain).accessibilityAction(.magicTap, play)
    }
}
