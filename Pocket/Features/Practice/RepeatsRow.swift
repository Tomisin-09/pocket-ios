import SwiftUI

/// **Repeats** (ADR 0367 D1, D8): whether a run goes straight from its last note into its first, or rests
/// first so the next time through starts on beat 1. A menu like `RhythmRow`'s, under *Up and back* in each
/// of the four run editors, with a line under it saying what the rest comes to. Going straight on, there
/// is no line.
struct RepeatsRow: View {
    @Binding var repeats: RunRepeats
    /// The recipe's `repeatsLine`, worked out by the editor from its run and the exercise's bar.
    let line: String?
    var tint: Color = PocketColor.practice

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            LabeledMenuRow(label: "Repeats", info: RunRepeats.info) {
                Menu {
                    Picker("Repeats", selection: $repeats) {
                        ForEach(RunRepeats.allCases) { Text($0.label).tag($0) }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(repeats.label)
                        Image(systemName: "chevron.up.chevron.down")
                            .imageScale(.small)
                    }
                    .font(.futura(.subheadline))
                    .foregroundStyle(tint)
                }
                .accessibilityLabel("Repeats")
                .accessibilityValue(repeats.label)
            }
            if let line {
                Text(line)
                    .font(.futura(.caption))
                    .foregroundStyle(PocketColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

#Preview("Repeats") {
    struct Harness: View {
        @State private var run = ScaleRun(scale: .naturalMinor, rootPitchClass: 9, octaves: 1, notesPerBeat: 2,
                                          repeats: .onBeatOne)
        var body: some View {
            Form {
                Section {
                    RepeatsRow(repeats: $run.repeats,
                               line: run.repeatsLine(instrument: .guitar, beatsPerBar: 4))
                }
            }
        }
    }
    return Harness()
}
