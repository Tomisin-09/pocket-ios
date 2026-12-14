import SwiftUI

/// The drums (ADR 0361 D9): on or off, and the groove, picked rather than edited, each with a line
/// saying what it plays. A new groove is heard from the next downbeat. In a meter no groove is written
/// in yet, the page says so (D2). The click under the drums is set where it always is (D6), and the
/// list's footer says where: on an exercise, its own doors (ADR 0368 D3).
struct BandGroovePage: View {
    let engine: StandaloneMetronomeEngine
    let groove: MetronomeGroove

    private var settings: GrooveSettings { groove.settings }
    private var meter: TimeSignature { engine.timeSignature }
    private var onExercise: Bool { engine.bandHost == .exercise }

    var body: some View {
        List {
            Section {
                Toggle("Play a groove", isOn: Binding(get: { settings.isOn },
                                                      set: { isOn in groove.change { $0.isOn = isOn } }))
                    .tint(engine.bandHost.tint)
            } footer: {
                Text(onExercise ? "Plays the count-in with the click, then under the drill."
                                : "Comes in at the next downbeat, and plays the count-in with the click.")
            }
            if !groove.fits(beatsPerBar: meter.beats) {
                Section {
                    Text(onExercise
                         ? "No grooves in \(meter.name) yet, so the drums rest under this exercise."
                         : "No grooves in \(meter.name) yet. The drums rest until the metronome is back in 4/4.")
                        .foregroundStyle(PocketColor.textSecondary)
                }
            }
            Section {
                ForEach(DrumGroove.all) { choice in row(choice) }
            } header: {
                Text("Groove")
            } footer: {
                Text("Rock's eighths swing when the click's do; jazz always swings. For less click under the "
                     + (onExercise ? "drums, turn it down on the Mix page, or pick Downbeat in the Click row's "
                                     + "Time & feel."
                                   : "drums, turn it down on the Mix page, or set the beat row to Downbeat."))
            }
        }
        .scrollContentBackground(.hidden)
    }

    private func row(_ choice: DrumGroove) -> some View {
        let chosen = choice.id == settings.groove
        return Button {
            groove.change { $0.groove = choice.id }
            haptic(.light)
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(choice.title)
                        .foregroundStyle(PocketColor.textPrimary)
                    Text(choice.detail)
                        .font(.futura(.footnote))
                        .foregroundStyle(PocketColor.textSecondary)
                }
                Spacer(minLength: 0)
                if chosen {
                    Image(systemName: "checkmark")
                        .font(.futura(.body, weight: .bold))
                        .foregroundStyle(engine.bandHost.tint)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(chosen ? [.isSelected] : [])
    }
}
