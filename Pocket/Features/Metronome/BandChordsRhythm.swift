import SwiftUI

/// The Chords page's **Sound** and **Rhythm** (ADR 0358 D2, ADR 0362 D1, D2, ADR 0431): what plays the chords, and how. The
/// rhythm picked is on a card (`BandRhythmCard`) over the ones its sound offers in this meter. Each sound keeps its own, so
/// switching back finds it as it was left. Every change is heard from the next downbeat, or stopped, at once, over two bars
/// of the chords (ADR 0430 D4).
struct BandChordsRhythm: View {
    let engine: StandaloneMetronomeEngine
    let chords: MetronomeChords
    let previews: BandPreviewPlayer
    let bpm: Int

    /// Three to a row on a phone, four in an iPad's sheet, and fewer as the text grows.
    @ScaledMetric(relativeTo: .subheadline) private var narrowest: CGFloat = 104

    private var loop: ChordLoop { chords.settings.loop }
    private var beats: Int { engine.timeSignature.beats }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            header("SOUND")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible())], spacing: 8) {
                ForEach(ChordSound.allCases) { sound in
                    BandChordChip(label: sound.label, isOn: loop.sound == sound) { pick { $0.sound = sound } }
                    .accessibilityLabel("Sound, \(sound.label)")
                }
            }
            BandChordsSoundLine(chords: chords)
            header("RHYTHM")
                .padding(.top, 6)
            BandRhythmCard(engine: engine, chords: chords, previews: previews, bpm: bpm)
            let heard = loop.picked.heard(beatsPerBar: beats)
            ForEach(ChordRhythm.shelves(for: loop.sound, beatsPerBar: beats)) { shelf in
                if let title = shelf.title { subheader(title) }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: narrowest), spacing: 8)], alignment: .leading,
                          spacing: 8) {
                    ForEach(shelf.rhythms) { choice in
                        BandChordChip(label: choice.label, isOn: heard == choice) {
                            pick(again: heard == choice) { $0.pick(choice, beatsPerBar: beats) }
                        }
                    }
                }
            }
        }
        .padding(.top, 4)
    }

    /// Change the sound or the rhythm, and hear it. The rhythm that's on, tapped `again` as it sounds, stops.
    private func pick(again: Bool = false, _ edit: (inout ChordLoop) -> Void) {
        let stops = again && previews.subject == .rhythm
        chords.change { edit(&$0.loop) }
        previews.hear(stops ? nil : .rhythm(of: chords.playedLoop, in: engine.feel, bpm: bpm), under: engine)
    }

    private func header(_ title: String) -> some View {
        Text(title)
            .font(.futura(.footnote, weight: .bold))
            .tracking(2)
            .foregroundStyle(PocketColor.textSecondary)
            .accessibilityAddTraits(.isHeader)
    }

    private func subheader(_ title: String) -> some View {
        Text(title)
            .font(.futura(.subheadline, weight: .bold))
            .foregroundStyle(PocketColor.textPrimary)
            .padding(.top, 4)
            .accessibilityAddTraits(.isHeader)
    }
}
