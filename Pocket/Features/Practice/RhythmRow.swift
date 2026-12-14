import SwiftUI

/// The note-density control, **renamed from "Subdivision" to "Rhythm"** and demoted from a segmented
/// control to a dropdown (2026-07-28): "subdivision" is engine vocabulary, and four segments ate a
/// full row inside a disclosure that now holds several settings. A row under the scale and arpeggio
/// editors' Advanced, and a row of its own in the picking-run editor (ADR 0293); the
/// custom-drill editor keeps its own inline picker, because changing it there re-grids the drill.
///
/// A `Menu` around the `Picker` rather than a `.menu` picker, so the value is drawn in Futura at the
/// label's size like every other value on the editor; a `.menu` picker draws its own label in the
/// system face. Same pattern as `FretboardDisplayOptionsBar`'s Display menu.
struct RhythmRow: View {
    @Binding var notesPerBeat: Int
    let accessibilityLabel: String
    var tint: Color = PocketColor.practice

    var body: some View {
        LabeledMenuRow(label: "Rhythm") {
            Menu {
                Picker("Rhythm", selection: $notesPerBeat) {
                    ForEach(FretboardSubdivisions.options, id: \.perBeat) { option in
                        Text(option.label).tag(option.perBeat)
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Text(FretboardSubdivisions.label(forPerBeat: notesPerBeat))
                    Image(systemName: "chevron.up.chevron.down")
                        .imageScale(.small)
                }
                .font(.futura(.subheadline))
                .foregroundStyle(tint)
            }
            .accessibilityLabel(accessibilityLabel)
            .accessibilityValue(FretboardSubdivisions.label(forPerBeat: notesPerBeat))
        }
    }
}
