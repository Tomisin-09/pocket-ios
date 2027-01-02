import SwiftUI

// MARK: - The band's colour

extension EnvironmentValues {
    /// The colour of the band's controls: the metronome's, or Practice's on an exercise's Backing sheet
    /// (ADR 0368 D3), set by the band sheet for the pages it holds.
    var bandTint: Color {
        get { self[BandTintKey.self] }
        set { self[BandTintKey.self] = newValue }
    }

    /// The wash behind the band's rows and chips, in step with `bandTint`.
    var bandCardWash: Color {
        get { self[BandCardWashKey.self] }
        set { self[BandCardWashKey.self] = newValue }
    }
}

private struct BandTintKey: EnvironmentKey {
    static var defaultValue: Color { PocketColor.metronome }
}

private struct BandCardWashKey: EnvironmentKey {
    static var defaultValue: Color { PocketColor.metronomeCardWash }
}

// MARK: - Controls the chords' pages share

/// − and + for Bars, with the count between them.
struct BandChordStepper: View {
    let value: String
    let less: String
    let more: String
    let range: ClosedRange<Int>
    let current: Int
    let step: (Int) -> Void
    @Environment(\.bandTint) private var tint

    var body: some View {
        HStack(spacing: 0) {
            // A plain button answers only where its label draws: the minus alone is a hairline.
            Button { step(-1); haptic(.light) } label: {
                Image(systemName: "minus").frame(width: 44, height: 44).contentShape(Rectangle())
            }
            .disabled(current <= range.lowerBound)
            .symbolButton(less, "minus")
            // The value never breaks: *beat 3* on two lines reads as two things (ADR 0372).
            Text(value)
                .font(.pocketMono(.body))
                .lineLimit(1)
                .fixedSize()
                .frame(minWidth: 28)
                .accessibilityHidden(true)
            Button { step(1); haptic(.light) } label: {
                Image(systemName: "plus").frame(width: 44, height: 44).contentShape(Rectangle())
            }
            .disabled(current >= range.upperBound)
            .symbolButton(more, "plus")
            .accessibilityValue(value)
        }
        .buttonStyle(.plainInSheet)
        .foregroundStyle(tint)
    }
}

/// A choice drawn as a chip: the rhythms, the keys and the chord types.
struct BandChordChip: View {
    let label: String
    let isOn: Bool
    var fills = false
    let pick: () -> Void
    @Environment(\.bandTint) private var tint
    @Environment(\.bandCardWash) private var wash
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Button {
            pick()
            haptic(.light)
        } label: {
            Text(label)
                .font(.futura(.subheadline))
                .lineLimit(1)
                .minimumScaleFactor(typeSize.isAccessibilitySize ? 0.4 : 0.8)     // *m7♭5*, four to a row
                .foregroundStyle(isOn ? PocketColor.background : PocketColor.textPrimary)
                .padding(.horizontal, fills ? 0 : typeSize.isAccessibilitySize ? 6 : 12)
                .frame(maxWidth: .infinity, minHeight: 44, maxHeight: .infinity)
                .background(RoundedRectangle(cornerRadius: 12)
                    .fill(isOn ? tint : wash))
        }
        .buttonStyle(.plainInSheet)
        .accessibilityAddTraits(isOn ? [.isSelected] : [])
    }
}
