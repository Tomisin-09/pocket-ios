import SwiftUI

/// The speeds under the slider, and **Reset**. Left out on a phone on its side, where the slider still covers them all.
struct SpeedPresets: View {
    let speed: Double
    let choose: (Double) -> Void

    private let presets: [Double] = [0.25, 0.50, 0.75]

    var body: some View {
        HStack(spacing: 8) {
            ForEach(presets, id: \.self) { value in
                PresetPill(label: String(format: "%.2f×", value), spoken: spoken(value),
                           isSelected: abs(speed - value) < 0.001) { choose(value) }
            }
            Spacer(minLength: 0)
            PresetPill(label: "Reset", spoken: "Reset the speed", isSelected: abs(speed - 1.0) < 0.001) { choose(1) }
        }
    }

    private func spoken(_ preset: Double) -> String {
        switch preset {
        case 0.25: "Quarter speed"
        case 0.5: "Half speed"
        default: "Three-quarter speed"
        }
    }
}

private struct PresetPill: View {
    let label: String
    /// *Half speed*, where *0.50×* is read as *zero point five zero*, and can't be said to Voice Control.
    let spoken: String
    let isSelected: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 0) {
                end
                Text(label)
                    .font(.pocketMono(.caption))
                    .lineLimit(1)
                    .fixedSize()
                end
            }
            .foregroundStyle(isSelected ? PocketColor.background : PocketColor.textPrimary)
            .padding(.vertical, 4)
            .background(
                Capsule().fill(isSelected ? PocketColor.activeText : PocketColor.surfaceStandard)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(spoken)
        .accessibilityIdentifier(label)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    /// Ten points, and fewer before the four of them are wider than the bar (ADR 0438).
    private var end: some View { Spacer(minLength: 6).frame(maxWidth: 10) }
}
