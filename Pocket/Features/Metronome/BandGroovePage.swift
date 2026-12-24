import SwiftUI

/// The drums (ADR 0361 D9): on or off, and the groove, picked rather than edited, each with a line
/// saying what it plays. A new groove is heard from the next downbeat. The list is the grooves that play in
/// the meter, and when the one picked doesn't, a line says why (ADR 0389 D2). The click under the drums is set where
/// it always is (D6), and the list's footer says where: on an exercise, its own doors (ADR 0368 D3).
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
            if let line = groove.standing(in: meter).line(in: meter.name, onExercise: onExercise) {
                Section { Text(line).foregroundStyle(PocketColor.textSecondary) }
            }
            Section {
                ForEach(DrumGroove.choices(beatsPerBar: meter.beats)) { choice in row(choice) }
            } header: {
                Text("Groove")
            } footer: {
                Text("Rock's eighths swing when the click's do; jazz always swings. For less click under the "
                     + (onExercise ? "drums, turn it down on the Mix page, or pick Downbeat on the Click page."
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
