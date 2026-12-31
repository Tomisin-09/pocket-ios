import SwiftUI

/// Two chords in a bar, on the chord picker (ADR 0372 D3). A bar of one chord shows **Split this bar**. A
/// split bar shows two chips, *Beats 1–2 · G* and *Beats 3–4 · C*, choosing which chord the roots and types
/// change; under them the beat the second starts on, and **Join**, which makes the bar one chord again.
struct BandChordSplitRow: View {
    let bar: LoopBar
    /// Which of the bar's chords the picker changes: 0 the first, 1 the second.
    let part: Int
    let beatsPerBar: Int
    let pick: (Int) -> Void
    let split: () -> Void
    let join: () -> Void
    /// Moves the second chord by a beat, −1 or +1.
    let moveSecond: (Int) -> Void
    @Environment(\.bandTint) private var tint

    var body: some View {
        if let second = bar.split {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    BandChordChip(label: "\(Self.beats(from: 0, to: second.beat)) · \(name(bar.chord))",
                                  isOn: part == 0, fills: true) { pick(0) }
                        .accessibilityLabel("First chord, \(Self.beats(from: 0, to: second.beat)), "
                                            + spoken(bar.chord))
                    BandChordChip(label: "\(Self.beats(from: second.beat, to: beatsPerBar)) · \(name(second.chord))",
                                  isOn: part == 1, fills: true) { pick(1) }
                        .accessibilityLabel("Second chord, \(Self.beats(from: second.beat, to: beatsPerBar)), "
                                            + spoken(second.chord))
                }
                // One line where it fits; at large text sizes the stepper, then Join, take lines of their own.
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) {
                        secondLabel
                        stepper(second)
                        Spacer(minLength: 8)
                        joinButton
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 8) { secondLabel; stepper(second) }
                        joinButton
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        secondLabel
                        stepper(second)
                        joinButton
                    }
                }
            }
        } else {
            Button {
                split()
                haptic(.light)
            } label: {
                Label("Split this bar", systemImage: "rectangle.split.2x1")
                    .font(.futura(.subheadline, weight: .semibold))
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plainInSheet)
            .foregroundStyle(tint)
            .accessibilityHint("A second chord from halfway through the bar")
            .accessibilityIdentifier("chordsSplitBar")
        }
    }

    private var secondLabel: some View {
        Text("Second chord on")
            .font(.futura(.subheadline))
            .foregroundStyle(PocketColor.textSecondary)
            .accessibilityHidden(true)
    }

    private func stepper(_ second: LoopSplit) -> some View {
        BandChordStepper(value: "beat \(second.beat + 1)", less: "Second chord a beat sooner",
                         more: "Second chord a beat later", range: 1...max(1, beatsPerBar - 1),
                         current: second.beat, step: moveSecond)
    }

    private var joinButton: some View {
        Button("Join") {
            join()
            haptic(.light)
        }
        .buttonStyle(.borderlessInSheet)
        .font(.futura(.body, weight: .bold))
        .tint(tint)
        .frame(minWidth: 44, minHeight: 44)
        .contentShape(Rectangle())
        .accessibilityHint("Makes the bar one chord again, the first")
        .accessibilityIdentifier("chordsJoinBar")
    }

    /// *Beats 1–2*, *Beat 4*: the beats from `start` up to `end`, counted from 0, said from 1. A bar too
    /// short to reach the second chord gives it the beat it starts on.
    static func beats(from start: Int, to end: Int) -> String {
        let first = start + 1
        let last = max(first, end)
        return first == last ? "Beat \(first)" : "Beats \(first)–\(last)"
    }

    private func name(_ chord: LoopChord?) -> String { chord?.name ?? "–" }
    private func spoken(_ chord: LoopChord?) -> String { chord?.name ?? "no chord" }
}
