import SwiftUI

/// The **Which octave** row (ADR 0338): under Octaves when it's 1, the box's **Lower** or **Upper** octave.
/// Lower is what every one-octave run played before, so a run opens on it. Shared by the scale and
/// arpeggio editors, as `RhythmRow` is, and set like the Octaves row above it.
struct OneOctaveRow: View {
    @Binding var octave: BoxOctave

    var body: some View {
        LabeledMenuRow(label: "Which octave") {
            Picker("Which octave", selection: $octave) {
                ForEach(BoxOctave.allCases) { choice in
                    Text(choice.displayName).tag(choice)
                }
            }
            .pickerStyle(.segmented)
            .fixedSize()
            .labelsHidden()
            .accessibilityIdentifier("editor.oneOctave")
        }
    }
}
