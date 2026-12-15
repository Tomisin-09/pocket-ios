import SwiftUI

/// The chord card on an exercise's run screen (ADR 0369 D5), above the tempo: the chord the band plays now,
/// large, and the next with the beats until it, each with its numeral in its degree's colour (ADR 0308 D7).
/// What it says is `RunChordCard`'s; like the metronome's card it reads the bar as heard, not as planned.
///
/// Its own view, as `RunRampLine` is, so its redraw on every beat doesn't touch the drill's board.
struct RunChordCardView: View {
    let engine: StandaloneMetronomeEngine
    let chords: MetronomeChords

    private var card: RunChordCard {
        let stage = engine.stage
        if let heard = stage.chord, let bar = heard.bar {
            return RunChordCard(playing: heard.loop, bar: bar, beatInBar: engine.beatInBar,
                                beatsPerBar: stage.beatsPerBar)
        }
        return RunChordCard(waitingFor: chords.playedLoop,
                            beatsToEntry: ChordCard.beatsToEntry(countdown: engine.automatorCountdown,
                                                                 beatInBar: engine.beatInBar,
                                                                 beatsPerBar: stage.beatsPerBar))
    }

    var body: some View {
        let card = self.card
        HStack(alignment: .bottom, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                label(card.nowLabel)
                HStack(spacing: 10) {
                    // Shrinks to fit beside Next rather than being cut short, as the metronome's does.
                    Text(card.card.now ?? "—")
                        .font(.futura(size: 46, weight: .bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.4)
                    if let numeral = card.nowNumeral {
                        ChordNumeralBadge(numeral: numeral, font: .futura(.title3, weight: .bold))
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            VStack(alignment: .trailing, spacing: 6) {
                label(card.card.nextLabel)
                HStack(spacing: 6) {
                    Text(card.card.next ?? "—")
                        .font(.futura(size: 22, weight: .bold))
                        .lineLimit(1)
                    if let numeral = card.nextNumeral { ChordNumeralBadge(numeral: numeral) }
                }
            }
            .fixedSize()
            .padding(.bottom, 4)
        }
        .foregroundStyle(PocketColor.textPrimary)
        // Already a display, as the metronome's card is: past the third accessibility size Next would crowd
        // Now off a small phone. VoiceOver reads it all regardless.
        .dynamicTypeSize(...DynamicTypeSize.accessibility3)
        .padding(EdgeInsets(top: 14, leading: 16, bottom: 14, trailing: 16))
        .background(RoundedRectangle(cornerRadius: 16).fill(PocketColor.surfaceStandard))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(PocketColor.surfaceBorder, lineWidth: 1))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(card.spoken)
        .accessibilityAddTraits(.updatesFrequently)     // it changes every beat: read when reached, not announced
        .accessibilityIdentifier("Run chord card")
    }

    private func label(_ text: String) -> some View {
        Text(text)
            .font(.futura(.caption))
            .foregroundStyle(PocketColor.textSecondary)
            .lineLimit(1)
    }
}
