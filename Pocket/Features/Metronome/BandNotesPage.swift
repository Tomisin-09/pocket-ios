import SwiftUI

/// The drill's own notes under its run (ADR 0416): one switch, and what it plays. The notes are the drill's, so there is
/// nothing to pick: *Edit shape* changes them. Only on an exercise the recorded guitar can play.
struct BandNotesPage: View {
    let engine: StandaloneMetronomeEngine
    let notes: MetronomeNotes

    private var settings: NotesSettings { notes.settings }

    var body: some View {
        List {
            Section {
                Toggle("Play the drill's notes", isOn: Binding(get: { settings.isOn },
                                                               set: { isOn in notes.change { $0.isOn = isOn } }))
                    .tint(engine.bandHost.tint)
                if settings.isOn && !notes.isLoaded {
                    Text("Getting the guitar ready…")
                        .font(.futura(.footnote))
                        .foregroundStyle(PocketColor.textSecondary)
                }
            } footer: {
                Text("Plays each note with you as the board lights it, from the first beat after the count-in, and "
                     + "speeds up as the run does.")
            }
            Section {
            } footer: {
                Text("To hear the drill once before you start, tap Hear above the board.")
            }
        }
        .scrollContentBackground(.hidden)
    }
}
