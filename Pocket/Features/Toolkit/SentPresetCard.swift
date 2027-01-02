import SwiftUI

/// A metronome preset somebody sent, in words (ADR 0415 D3): its tempo and its bar, then what plays, each part as its
/// tile on the metronome says it. **Play it** is how it's heard. A preset is a whole band, so it plays on the metronome,
/// with everything the metronome has to change it by and stop it with.
struct SentPresetCard: View {
    let setting: MetronomePresetSetting
    let name: String
    let onPlay: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(name)
                    .font(.futura(.title2, weight: .semibold))
                    .foregroundStyle(PocketColor.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("\(setting.bpm) BPM · \(setting.bar)")
                    .font(.futura(.body))
                    .foregroundStyle(PocketColor.textPrimary)
                    .accessibilityLabel("\(setting.bpm) beats per minute. \(setting.feel.spokenSummary)")
            }
            .fixedSize(horizontal: false, vertical: true)
            if !setting.parts.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(setting.parts) { row($0) }
                }
            }
            Button(action: onPlay) {
                Label("Play it", systemImage: "play.fill")
                    .font(.futura(.subheadline, weight: .semibold))
            }
            .buttonStyle(.borderedInSheet)
            .tint(PocketColor.metronome)
            .accessibilityHint("Opens the metronome with this preset on it")
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(PocketColor.metronomeCardWash))
    }

    /// The part's name over what it plays, so a long loop of chords has the whole width.
    private func row(_ part: MetronomePresetSetting.Part) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(part.name)
                .font(.futura(.footnote, weight: .semibold))
                .foregroundStyle(PocketColor.metronome)
            Text(part.value)
                .font(.futura(.body))
                .foregroundStyle(PocketColor.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview("A sent preset") {
    var band = BandSetup()
    band.drone.isOn = true
    band.chords.isOn = true
    band.groove.isOn = true
    let setting = MetronomePresetSetting(bpm: 96, signature: .standard, beats: BeatState.defaults(for: .standard),
                                         grouping: TimeSignature.standard.defaultGrouping, subdivision: .eighths,
                                         swing: .light, band: band)
    return SentPresetCard(setting: setting, name: "Slow shuffle") {}
        .padding()
        .background(PocketColor.background)
}
