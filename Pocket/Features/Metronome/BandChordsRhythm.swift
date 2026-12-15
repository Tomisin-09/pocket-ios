import SwiftUI

/// The Chords page's **Sound** and **Rhythm** (ADR 0358 D2, ADR 0362 D1, D2): what plays the chords, and
/// how. The keys comp; the guitar comps, each strike a down-strum, or strums. Each sound keeps its own
/// rhythm, so switching back finds it as it was left. Every change is heard from the next downbeat.
struct BandChordsRhythm: View {
    let engine: StandaloneMetronomeEngine
    let chords: MetronomeChords

    private var loop: ChordLoop { chords.settings.loop }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            header("SOUND")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible())], spacing: 8) {
                ForEach(ChordSound.allCases) { sound in
                    BandChordChip(label: sound.label, isOn: loop.sound == sound) {
                        chords.change { $0.loop.sound = sound }
                    }
                    .accessibilityLabel("Sound, \(sound.label)")
                }
            }
            BandChordsSoundLine(chords: chords)
            header("RHYTHM")
                .padding(.top, 6)
            switch loop.sound {
            case .keys:
                grid {
                    ForEach(ChordRhythm.allCases) { choice in
                        BandChordChip(label: choice.label, isOn: loop.rhythm == choice) {
                            chords.change { $0.loop.rhythm = choice }
                        }
                    }
                }
            case .guitar:
                subheader("Comp")
                guitarChips(GuitarRhythm.comps)
                subheader("Strum")
                guitarChips(GuitarRhythm.strums)
                if let strokes = loop.guitarRhythm.strokes, let legend = loop.guitarRhythm.legend {
                    Text("\(loop.guitarRhythm.label): \(strokes). \(legend).")
                        .font(.futura(.footnote))
                        .foregroundStyle(PocketColor.textSecondary)
                }
            }
            if engine.timeSignature.beats != 4 || engine.timeSignature.noteValue != 4 {
                Text("In \(engine.timeSignature.name) the chords play On 1: these rhythms are 4/4 figures.")
                    .font(.futura(.footnote))
                    .foregroundStyle(PocketColor.textSecondary)
            }
        }
        .padding(.top, 4)
    }

    private func grid(@ViewBuilder _ chips: () -> some View) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 8)], alignment: .leading, spacing: 8,
                  content: chips)
    }

    private func guitarChips(_ choices: [GuitarRhythm]) -> some View {
        grid {
            ForEach(choices) { choice in
                BandChordChip(label: choice.label, isOn: loop.guitarRhythm == choice) {
                    chords.change { $0.loop.guitarRhythm = choice }
                }
            }
        }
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
            .accessibilityAddTraits(.isHeader)
    }
}
