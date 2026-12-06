import SwiftUI

/// **Rhythm** for a written tab (ADR 0341 D9, board 5): *None*, the tab as it was, with the bar lines the
/// player places; or a time signature, which gives every note a length and draws the bar lines from them,
/// with *The first note falls on* for a tab that opens on a pickup. Each pick changes the tab as it's made,
/// one step of ↶ ↷, and *Done* closes. The seven meters are the metronome's (`TimeSignature.presets`),
/// listed as its meter sheet lists them.
struct TabRhythmSheet: View {
    @Environment(\.dismiss) private var dismiss
    /// The tab's, read fresh on every redraw of the writer.
    let meter: TabMeter?
    let onChange: (TabMeter?) -> Void

    var body: some View {
        NavigationStack {
            Form {
                OptionListSection(header: "Time signature", footer: footer, options: options, selection: choice,
                                  tint: PocketColor.toolkit)
                if let meter {
                    Section {
                        Stepper(value: start(of: meter), in: 0...(meter.bar - NoteLength.eighth.twelfths),
                                step: NoteLength.eighth.twelfths) {
                            Text(meter.startLabel)
                                .font(.futura(.body))
                        }
                        .accessibilityIdentifier("tab.rhythm.start")
                    } header: {
                        Text("The first note falls on")
                    } footer: {
                        Text(meter.startCaption)
                            .font(.futura(.caption))
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(PocketColor.background.ignoresSafeArea())
            .navigationTitle("Rhythm")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .font(.futura(.body, weight: .bold))
                        .tint(PocketColor.toolkit)
                        .accessibilityIdentifier("tab.rhythm.done")
                }
            }
        }
        .presentationDetents([.large])
    }

    /// *None*, then the seven meters, each with its feel.
    private var options: [PickerItem<TabMeter?>] {
        [PickerItem(value: nil, title: "None", context: "You place the bar lines")]
            + TabMeter.presets.map { PickerItem(value: $0, title: $0.name, context: $0.signature.context) }
    }

    /// The meter picked, its pickup aside. Picking the one it is keeps the pickup; another starts on beat 1.
    private var choice: Binding<TabMeter?> {
        Binding(get: { meter?.withoutPickup },
                set: { picked in
                    guard picked != meter?.withoutPickup else { return }
                    onChange(picked)
                })
    }

    private func start(of meter: TabMeter) -> Binding<Int> {
        Binding(get: { meter.start },
                set: { onChange(TabMeter(beats: meter.beats, noteValue: meter.noteValue, start: $0)) })
    }

    private var footer: String {
        meter == nil
            ? "The notes in order, with the bar lines where you put them. A time signature gives every note a "
                + "length, and draws the bar lines from the lengths."
            : "Bar lines come from the lengths. Notes written before rhythm was on start as eighths. None goes "
                + "back to the bar lines you placed: they’re kept."
    }
}
