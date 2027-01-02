import SwiftData
import SwiftUI

/// A chord, a progression, a tab or a metronome preset, drawn to be looked at before it's kept (ADR 0394 D4, 0415 D3).
/// The screens that keep each one draw it their own way; this is the one way for something that isn't in a library.
struct ToolkitContentView: View {
    let content: ToolkitContent
    let name: String
    /// *Play it*, on a preset's (ADR 0415 D5).
    var onPlay: (MetronomePresetSetting) -> Void = { _ in }

    @AppStorage(AppSettings.Key.accidentalPreference) private var accidentalRaw = NoteSpelling.default.rawValue
    private var spelling: NoteSpelling { NoteSpelling(rawValue: accidentalRaw) ?? .default }

    var body: some View {
        switch content {
        case let .chord(voicing): SentChordCard(voicing: voicing, name: name)
        case let .progression(payload): SentProgressionCard(payload: payload, name: name, spelling: spelling)
        case let .tab(payload): SentTabCard(payload: payload, name: name, spelling: spelling)
        case let .preset(setting): SentPresetCard(setting: setting, name: name) { onPlay(setting) }
        }
    }
}

extension ToolkitContent {
    /// A preset is the Metronome's, and the rest are the Toolkit's.
    var tint: Color { kind == .preset ? PocketColor.metronome : PocketColor.toolkit }
}

/// This can come up with anything playing. A click with no screen is ended here, not paused: a pause ends it a moment later,
/// and its audio session would go with it, under a chord that has begun (ADR 0405 D4).
@MainActor func quietenWhatsPlaying() {
    LoneClick.shared.end(givingWay: true)
    NowPlayingHub.shared.pauseAll()
}

private struct SentChordCard: View {
    let voicing: ChordVoicing
    let name: String

    var body: some View {
        VStack(spacing: 16) {
            Text(name)
                .font(.futura(.title2, weight: .semibold))
                .foregroundStyle(PocketColor.textPrimary)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            ChordDiagramView(voicing: voicing, tint: PocketColor.toolkit, showsName: false)
                .frame(width: 200)
            ChordHearButton(voicing: voicing, style: .bordered, tint: PocketColor.toolkit, onHear: quietenWhatsPlaying)
                .fixedSize()
        }
        .toolkitCard()
    }
}

private struct SentProgressionCard: View {
    let payload: SavedProgressionPayload
    let name: String
    let spelling: NoteSpelling

    @Query private var profiles: [Profile]
    /// The guitar Hear strums on, opened on the first tap and closed as the button goes.
    @State private var player = HearPlayer()
    @ScaledMetric(relativeTo: .caption) private var chordWidth: CGFloat = 86

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(name)
                    .font(.futura(.title2, weight: .semibold))
                    .foregroundStyle(PocketColor.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text(ToolkitCopy.progression(payload, preference: spelling))
                    .font(.futura(.footnote))
                    .foregroundStyle(PocketColor.textSecondary)
            }
            // Along the top: a chord held for more than a bar has a line more under it.
            LazyVGrid(columns: [GridItem(.adaptive(minimum: chordWidth), spacing: 12, alignment: .top)],
                      alignment: .leading, spacing: 16) {
                ForEach(Array(payload.steps.enumerated()), id: \.offset) { _, step in
                    chord(step)
                }
            }
            hear
        }
        .toolkitCard()
        .closesWhenUnseen(player)
    }

    /// One chord as this player would play it: the numeral, the shape on their own instrument, its name in the key it
    /// was written in, and how long it's held when that's more than a bar.
    private func chord(_ step: ProgressionStep) -> some View {
        let instrument = profiles.first?.preferredInstrument ?? .guitar
        let voicing = ProgressionResolver.resolve(step, in: payload.key, instrument: instrument,
                                                  preference: spelling).voicing
        return VStack(spacing: 6) {
            Text(step.numeral)
                .font(.futura(.caption, weight: .semibold))
                .foregroundStyle(PocketColor.toolkit)
            ChordDiagramView(voicing: voicing, tint: PocketColor.toolkit, showsName: false)
                .frame(width: 64)
            Text(voicing.name)
                .font(.futura(.subheadline, weight: .semibold))
                .foregroundStyle(PocketColor.textPrimary)
            if step.bars > 1 {
                Text("\(step.bars) bars")
                    .font(.futura(.caption2))
                    .foregroundStyle(PocketColor.textSecondary)
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(step.numeral), \(voicing.name)" + (step.bars > 1 ? ", \(step.bars) bars" : ""))
    }

    /// Tap to play, tap to stop. Every chord gets the same time, whatever its bars, on the guitar for everyone, as the
    /// puzzles play one: the bass has no recordings.
    private var hear: some View {
        Button {
            haptic(.light)
            if player.isPlaying {
                player.stop()
            } else {
                quietenWhatsPlaying()
                let steps = Array(payload.steps.prefix(DrillContentLimits.mostChords))
                let phrase = QuizSound.progression(steps, in: payload.key)
                player.play(phrase, lasting: ChordHearButton.rings(phrase))
            }
        } label: {
            Label(player.isPlaying ? "Stop" : "Hear",
                  systemImage: player.isPlaying ? "stop.fill" : "speaker.wave.2.fill")
                .font(.futura(.subheadline, weight: .semibold))
        }
        .buttonStyle(.borderedInSheet)
        .tint(PocketColor.toolkit)
        .accessibilityLabel(player.isPlaying ? "Stop" : "Hear the progression")
        .accessibilityIdentifier("toolkit.sent.hear")
    }
}

/// Nothing plays: there's no recording behind it, here or in My tabs.
private struct SentTabCard: View {
    let payload: WrittenTabPayload
    let name: String
    let spelling: NoteSpelling

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(name)
                .font(.futura(.title2, weight: .semibold))
                .foregroundStyle(PocketColor.textPrimary)
                .accessibilityAddTraits(.isHeader)
            PieceDrawing(notes: payload.notes, spelling: spelling)
                .environment(\.tabRowsWaitToBeSeen, true)
        }
        .toolkitCard()
    }
}

private extension View {
    /// The Toolkit's card, as My chords draws one.
    func toolkitCard() -> some View {
        padding(16)
            .frame(maxWidth: .infinity)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(PocketColor.toolkitCardWash))
    }
}
