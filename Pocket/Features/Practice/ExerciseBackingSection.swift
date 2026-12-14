import SwiftUI

/// **Backing** (ADR 0365 D2): what plays under an exercise, on its screen while it is set up and outside
/// a routine. One row for now, **Click**, which says the meter and whatever differs from it and opens
/// Time & feel for the exercise (D3). Drone, Groove and Chords join it in their own slices, and it
/// becomes a fold like Practice Settings when they do: a fold that hides one row costs a tap for
/// nothing.
///
/// Not drawn in a routine, where an exercise's only setting is its tempo (ADR 0077) and the click plays
/// as saved, which is what the line under the row says.
struct ExerciseBackingSection: View {
    /// The click being set up. The run screen's engine holds it until Start or Save (ADR 0057).
    let click: ClickFeel
    /// A strum drill whose click plays its pattern (D4): the pattern stands in for the rest.
    let playsStrumPattern: Bool
    let openClick: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Backing")
                .font(.futura(.subheadline, weight: .semibold))
                .foregroundStyle(PocketColor.textPrimary)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                Rectangle().fill(PocketColor.surfaceBorder).frame(height: 1)
                clickRow
                Rectangle().fill(PocketColor.surfaceBorder).frame(height: 1)
            }
            Text("In a routine this plays as saved. Change it here.")
                .font(.futura(.caption2))
                .foregroundStyle(PocketColor.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var clickRow: some View {
        Button(action: openClick) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Click")
                        .font(.futura(.subheadline, weight: .semibold))
                        .foregroundStyle(PocketColor.textPrimary)
                    Text(BackingWords.clickLine(click, playsStrumPattern: playsStrumPattern))
                        .font(.futura(.caption2))
                        .foregroundStyle(PocketColor.textSecondary)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.futura(.subheadline, weight: .semibold))
                    .foregroundStyle(PocketColor.textSecondary)
            }
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Click")
        .accessibilityValue(BackingWords.clickSpoken(click, playsStrumPattern: playsStrumPattern))
        .accessibilityHint("Sets this exercise's time and feel")
    }
}

/// What the Click row says (ADR 0365 D8). Pure, so the words are tested without a screen.
enum BackingWords {
    /// The row's line: the meter, then whatever differs from it in the words the metronome's Time & feel
    /// control uses (*4/4 · ♫ · Swing light*). On a strum drill whose click plays its pattern, the meter
    /// and that.
    static func clickLine(_ click: ClickFeel, playsStrumPattern: Bool) -> String {
        let parts = playsStrumPattern ? ["Plays the strum pattern"] : click.summaryParts
        return ([click.signature.name] + parts).joined(separator: " · ")
    }

    /// The row's value for VoiceOver: the metronome's spoken summary, or the meter and the pattern.
    static func clickSpoken(_ click: ClickFeel, playsStrumPattern: Bool) -> String {
        guard playsStrumPattern else { return click.spokenSummary }
        return "Time signature \(click.signature.name), plays the strum pattern"
    }
}

extension ExerciseRunView {
    /// The meter being set up: the engine's, which holds the click's edits until Start or Save
    /// (ADR 0365 D3), so the Click row, the run's length and the run read one value.
    var signature: TimeSignature { engine.timeSignature }

    /// The Backing section (ADR 0365 D2), its Click row opening Time & feel for the exercise.
    var backingSection: some View {
        ExerciseBackingSection(click: engine.feel, playsStrumPattern: runStrumPattern != nil) {
            showingClick = true
            haptic(.light)
        }
    }
}

#Preview("Backing") {
    var click = ClickFeel()
    click.setSubdivision(.eighths)
    click.setSwing(.light)
    return ExerciseBackingSection(click: click, playsStrumPattern: false) {}
        .padding(24)
        .background(PocketColor.background)
}
