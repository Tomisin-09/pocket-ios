import SwiftUI

/// A ‹ › stepper row shared by the run editors. `.expanding` centres a long value between the controls
/// (the scale/arpeggio root-anchor label, "Root on low E · Fret 5", ADR 0091); `.compact` keeps a
/// short value snug against them (the picking-run's base fret / shift counts). Both fire a light haptic
/// on each step.
///
/// Both widths set the value in **Futura** (ADR 0293), at the menus' size (ADR 0414 D4). `.compact` was
/// monospace, which the design brief keeps for times and BPM: on a fret count it made a word like "Off" read
/// as "0ff", in a third face beside the Futura labels and the menus.
///
/// The arrows are **chevrons**, not ∓: minus/plus read as "remove/add a thing" rather than "move
/// through a list of positions", which is what these actually do (device feedback 2026-07-28). Note the
/// stepper is shared by all four fretboard editors, so this lands on every one of them — deliberately,
/// since the same misreading applies to the base-fret and shift counts.
///
/// To VoiceOver it's one control, named for what it sets, which a swipe up or down changes, like iOS's own stepper (ADR 0440 D8).
/// The chevrons were two buttons, *Back* and *Forward*, and nothing said of what.
struct EditorStepper: View {
    enum Width { case expanding, compact }

    /// What it sets, as VoiceOver says it.
    let name: String
    let value: String
    var width: Width = .compact
    let canGoDown: Bool
    let canGoUp: Bool
    var tint: Color = PocketColor.practice
    let stepDown: () -> Void
    let stepUp: () -> Void

    /// The room each bare chevron has in the row. It's touched in 44 points.
    private static let arrowSize: CGFloat = 30

    var body: some View {
        HStack(spacing: 14) {
            arrow("chevron.left", enabled: canGoDown, action: stepDown)
            if width == .expanding { Spacer(minLength: 12) }
            valueText
            if width == .expanding { Spacer(minLength: 12) }
            arrow("chevron.right", enabled: canGoUp, action: stepUp)
        }
        .font(.title3)
        .tint(tint)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(name)
        .accessibilityValue(value)
        .accessibilityIdentifier("editor.step.\(name)")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: if canGoUp { stepUp() }
            case .decrement: if canGoDown { stepDown() }
            @unknown default: break
            }
        }
    }

    private func arrow(_ symbol: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button { action(); haptic(.light) } label: {
            Image(systemName: symbol)
                .fontWeight(.semibold)
                .frame(width: Self.arrowSize, height: Self.arrowSize)
                .roomToTouch()
        }
        .buttonStyle(.borderless)
        .disabled(!enabled)
    }

    @ViewBuilder private var valueText: some View {
        switch width {
        case .expanding:
            // Futura, not the monospace used for numeric readouts: this slot carries prose ("Root on
            // low E · Fret 10"), and mono made it read like code rather than a place on the neck.
            Text(value).font(.futura(.subheadline, weight: .semibold))
                .foregroundStyle(PocketColor.textPrimary)
                .multilineTextAlignment(.center)
        case .compact:
            Text(value).font(.futura(.subheadline)).frame(minWidth: 36)
                .foregroundStyle(PocketColor.textPrimary)
        }
    }
}
