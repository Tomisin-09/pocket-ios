import SwiftUI

/// The metronome's **playing view** (ADR 0363 D1), layout C of ADR 0353: shown while the click plays; stopped
/// and paused are A. With Chords on, the chord card leads (D2); with it off there is no card, and the beat row
/// and the tempo grow into its place (D3). The beat row is still the editor, and − / +, typing the tempo and
/// TAP all stay (D4). The band row and the buttons are pinned under it (`StageBandRow`, the transport).
extension MetronomeView {

    /// On a small phone or at a large text size it scrolls above the pinned band row and buttons, as A's
    /// controls do (D9). Not a `ViewThatFits`: switching child under a focused tempo field would drop the
    /// keyboard as it came up.
    var stage: some View {
        let showsCard = engine.chords?.settings.isOn == true
        return GeometryReader { space in
            ScrollView {
                VStack(spacing: 0) {
                    if showsCard, let chords = engine.chords {
                        ChordCardView(engine: engine, chords: chords)
                            .padding(.top, 12)
                    }
                    Spacer(minLength: 20)
                    BeatIndicator(engine: engine, editable: true, size: showsCard ? .stage : .stageLarge)
                    stageTempo(large: !showsCard)
                        .padding(.top, 10)
                    Spacer(minLength: 20)
                }
                .padding(.horizontal, 20)
                .frame(maxWidth: .infinity, minHeight: space.size.height)
            }
            .scrollDismissesKeyboard(.interactively)
        }
    }

    /// The tempo, at 72 pt under the card and 88 with none, and the line under it (D7).
    private func stageTempo(large: Bool) -> some View {
        VStack(spacing: 4) {
            HStack(spacing: 10) {
                tempoStepper(symbol: "minus", label: "Decrease tempo", delta: -1, diameter: large ? 56 : 52)
                TypableTempo(engine: engine, font: .system(size: large ? 88 : 72, design: .monospaced),
                             width: large ? 160 : 136)
                tempoStepper(symbol: "plus", label: "Increase tempo", delta: 1, diameter: large ? 56 : 52)
            }
            StageTempoCaption(engine: engine, fallback: "BPM · \(engine.tempoMarking.name)")
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(engine.bpm) beats per minute, \(engine.tempoMarking.name)")
    }
}

/// The line under the tempo while the click plays (ADR 0363 D7). A tempo warning or click withdrawal's word
/// comes first, as on A; then what a running ramp does next, with its staircase, in the metronome's colour;
/// then the marking. Its own view: a ramp's counter moves every tick.
struct StageTempoCaption: View {
    let engine: StandaloneMetronomeEngine
    let fallback: String

    var body: some View {
        let warning = engine.tempoWarning?.caption
        let withdrawal = engine.heardWithdrawalLevel.caption
        let ramp = warning == nil && withdrawal == nil ? engine.stageRampLine : nil
        HStack(spacing: 6) {
            if ramp != nil {
                Image(systemName: "stairs")
                    .accessibilityHidden(true)
            }
            Text(warning ?? withdrawal ?? ramp ?? fallback)
        }
        .font(.futura(.subheadline))
        .foregroundStyle(warning != nil || ramp != nil ? PocketColor.metronome : PocketColor.textSecondary)
        .frame(minHeight: 20)
    }
}

/// The metronome's title (ADR 0363 D2, D3, D7): *Metronome*, and while the click plays or is paused, the line
/// under it: *Bar 5 of 12 · 4/4*, *Bar 7 · 4/4*, *Counting in · 4/4* or *Paused*. Its own view: the line
/// changes once a bar.
struct MetronomeTitle: View {
    let engine: StandaloneMetronomeEngine

    var body: some View {
        VStack(spacing: 0) {
            Text("Metronome")
                .font(.futura(.headline))
                .foregroundStyle(PocketColor.textPrimary)
                .accessibilityAddTraits(.isHeader)
            if let line = engine.stageTitle {
                Text(line)
                    .font(.futura(.caption))
                    .foregroundStyle(PocketColor.textSecondary)
                    .accessibilityIdentifier("Metronome status")
            }
        }
        .lineLimit(1)
        // It sits in the navigation bar, which doesn't grow with the text.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }
}
