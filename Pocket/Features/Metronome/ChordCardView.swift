import SwiftUI

/// The chord card on the playing metronome (ADR 0363 D2): the chord heard now, large; the next that differs
/// and the beats until it; and the line of four bars being played, the bar heard outlined and filling beat
/// by beat. What it says is `ChordCard`'s; it reads the bar as heard (D8), not as the chords plan it.
///
/// Its own view, as `BeatIndicator` is, so its redraws on every beat touch nothing else.
struct ChordCardView: View {
    let engine: StandaloneMetronomeEngine
    let chords: MetronomeChords

    /// White over the card behind a bar's name, and over the part of a bar played. Light enough that the
    /// names on them still pass 4.5 : 1 (`BrandColorContrastTests`): the frames' 0.22 and 0.16 together
    /// did not.
    static let barWash = 0.10
    static let playedWash = 0.12

    private var card: ChordCard {
        let stage = engine.stage
        if let heard = stage.chord, let bar = heard.bar {
            return ChordCard(playing: heard.loop, bar: bar, beatInBar: engine.beatInBar,
                             beatsPerBar: stage.beatsPerBar)
        }
        return ChordCard(waitingFor: chords.settings.loop,
                         beatsToEntry: ChordCard.beatsToEntry(countdown: engine.automatorCountdown,
                                                              beatInBar: engine.beatInBar,
                                                              beatsPerBar: stage.beatsPerBar))
    }

    var body: some View { ChordCardFace(card: card) }
}

/// The card, drawn from what it says.
struct ChordCardFace: View {
    let card: ChordCard

    var body: some View {
        VStack(spacing: 10) {
            HStack(alignment: .bottom, spacing: 12) {
                VStack(alignment: .leading, spacing: 0) {
                    label("Now")
                    now
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                VStack(alignment: .trailing, spacing: 0) {
                    label(card.nextLabel)
                    Text(card.next ?? "—")
                        .font(.futura(size: 28))
                        .lineLimit(1)
                }
                .fixedSize()
                .padding(.bottom, 12)
            }
            HStack(spacing: 6) {
                ForEach(Array(card.strip.enumerated()), id: \.offset) { _, bar in stripBar(bar) }
                // The last line of a loop that isn't a multiple of four keeps the strip's columns.
                ForEach(card.strip.count..<ChordCard.barsPerLine, id: \.self) { _ in
                    Color.clear.frame(maxWidth: .infinity, maxHeight: 34)
                }
            }
            .frame(height: 34)
            if card.namesLine { line }
        }
        .foregroundStyle(PocketColor.metronomeStageInk)
        // Already a display: past the third accessibility size Next and its label grew so wide on a small
        // phone that Now was cut to half a letter (D9). Up to here it fits; VoiceOver reads it all regardless.
        .dynamicTypeSize(...DynamicTypeSize.accessibility3)
        .padding(EdgeInsets(top: 14, leading: 16, bottom: 12, trailing: 16))
        .background(RoundedRectangle(cornerRadius: 22).fill(PocketColor.metronomeStage))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(card.spoken)
        .accessibilityAddTraits(.updatesFrequently)     // it changes every beat: read when reached, not announced
        .accessibilityIdentifier("Chord card")
    }

    /// A long name shrinks to fit the room beside Next rather than being cut short (D2, D9). It keeps a short one's
    /// line and height, so the card doesn't grow and shrink under the chords as they change.
    private var now: some View {
        ZStack(alignment: .leadingFirstTextBaseline) {
            Text("♯♭").hidden().fixedSize().frame(width: 0)
            Text(card.now ?? "—").minimumScaleFactor(0.25)
        }
        .font(.futura(size: 72, weight: .bold))
        .lineLimit(1)
    }

    private func label(_ text: String) -> some View {
        Text(text)
            .font(.futura(.caption, weight: .bold))
            .tracking(2)
            .textCase(.uppercase)
            .foregroundStyle(PocketColor.metronomeStageLabel)
            .lineLimit(1)
    }

    /// One bar: outlined while heard, a dashed edge when empty, filled as far as it has been played.
    private func stripBar(_ bar: ChordCard.Bar) -> some View {
        let shape = RoundedRectangle(cornerRadius: 8)
        return Text(bar.chord ?? "—")
            .font(.futura(size: 14))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(alignment: .leading) {
                GeometryReader { space in
                    Rectangle()
                        .fill(.white.opacity(ChordCardView.playedWash))
                        .frame(width: space.size.width * bar.filled)
                }
            }
            .background(bar.chord == nil ? .clear : .white.opacity(ChordCardView.barWash))
            .clipShape(shape)
            .overlay {
                if bar.isNow {
                    shape.strokeBorder(.white, lineWidth: 1.5)
                } else if bar.chord == nil {
                    shape.strokeBorder(.white.opacity(0.5), style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                }
            }
    }

    /// *Line 2 of 3*, with a dot a line up to eight (D2).
    private var line: some View {
        HStack(spacing: 6) {
            if card.showsLineDots {
                ForEach(0..<card.lines, id: \.self) { index in
                    Circle()
                        .fill(.white.opacity(index == card.line ? 1 : 0.35))
                        .frame(width: 7, height: 7)
                }
            }
            Text("Line \(card.line + 1) of \(card.lines)")
                .font(.futura(.caption))
                .foregroundStyle(PocketColor.metronomeStageLabel)
                .padding(.leading, card.showsLineDots ? 4 : 0)
        }
        .frame(minHeight: 16)
    }
}
