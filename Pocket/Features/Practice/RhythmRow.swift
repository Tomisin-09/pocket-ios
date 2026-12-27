import SwiftUI

/// The note-density control, **renamed from "Subdivision" to "Rhythm"** and demoted from a segmented
/// control to a dropdown (2026-07-28): "subdivision" is engine vocabulary, and four segments ate a
/// full row inside a disclosure that now holds several settings. A row under the scale and arpeggio
/// editors' Advanced, and a row of its own in the picking-run editor (ADR 0293); the
/// custom-drill editor keeps its own inline picker, because changing it there re-grids the drill.
///
/// Drawn as every other menu on the editor is (`EditorMenu`).
struct RhythmRow: View {
    @Binding var notesPerBeat: Int
    let accessibilityLabel: String
    var tint: Color = PocketColor.practice

    var body: some View {
        LabeledMenuRow(label: "Rhythm") {
            EditorMenu(value: FretboardSubdivisions.label(forPerBeat: notesPerBeat), tint: tint) {
                Picker("Rhythm", selection: $notesPerBeat) {
                    ForEach(FretboardSubdivisions.options, id: \.perBeat) { option in
                        Text(option.label).tag(option.perBeat)
                    }
                }
            }
            .accessibilityLabel(accessibilityLabel)
            .accessibilityValue(FretboardSubdivisions.label(forPerBeat: notesPerBeat))
        }
    }
}
