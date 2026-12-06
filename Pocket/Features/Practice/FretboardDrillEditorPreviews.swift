import SwiftUI

/// `FretboardDrillEditor`'s preview, split out so the editor stays under the 400-line ceiling (it is
/// already split across `+Row` and `+Guide` for the same reason).
#Preview("Fretboard editor") {
    struct Harness: View {
        @State private var drill = FretboardDrill.spiderWalk
        var body: some View {
            // A Form, as in the app: the editor is a run of rows (ADR 0336 D8), and outside a List its
            // `Group` would just stack them with each row's modifiers doing nothing.
            Form {
                Section { FretboardDrillEditor(beatsPerBar: 4, drill: $drill, referenceEnabled: true) }
            }
        }
    }
    return Harness().preferredColorScheme(.dark)
}
