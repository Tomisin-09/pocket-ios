import SwiftUI

/// The **Sequence** menu (ADR 0108) in a scale's and an arpeggio's **Advanced**: the order the run plays its notes in. It
/// offers what that run can play as it stands (ADR 0428 D3), each by the name that's true of its notes (ADR 0427 D2). The
/// line under it says the notes it starts with, and Straight has none.
struct SequenceRow<Run: SequencedRun>: View {
    let run: Run
    let instrument: Instrument
    /// How its line names the notes of a key that has no way of its own (ADR 0123).
    let preference: NoteSpelling
    /// The sequence played, and what a choice sets.
    @Binding var sequence: SequencePattern
    var tint: Color = PocketColor.practice

    var body: some View {
        let name = sequence.name(over: run.intervals)
        VStack(alignment: .leading, spacing: 2) {
            LabeledMenuRow(label: "Sequence") {
                EditorMenu(value: name, tint: tint) {
                    Picker("Sequence", selection: $sequence) {
                        ForEach(run.sequenceChoices(on: instrument)) { choice in
                            Text(choice.name(over: run.intervals)).tag(choice)
                        }
                    }
                }
                .accessibilityLabel("Sequence")
                .accessibilityValue(name)
            }
            if let line = run.sequenceLine(on: instrument, preference: preference) {
                Text(line)
                    .font(.futura(.caption))
                    .foregroundStyle(PocketColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("editor.sequenceLine")
            }
        }
    }
}

#Preview("Sequence") {
    struct Harness: View {
        @State private var pentatonic = SequencePattern.thirds
        @State private var major = SequencePattern.triads
        var body: some View {
            Form {
                Section("A minor pentatonic") { row(.minorPentatonic, root: 9, sequence: $pentatonic) }
                Section("G major") { row(.major, root: 7, sequence: $major) }
            }
        }

        private func row(_ scale: GuitarScale, root: Int, sequence: Binding<SequencePattern>) -> some View {
            SequenceRow(run: ScaleRun(scale: scale, rootPitchClass: root, sequence: sequence.wrappedValue),
                        instrument: .guitar, preference: .default, sequence: sequence)
        }
    }
    return Harness()
}
