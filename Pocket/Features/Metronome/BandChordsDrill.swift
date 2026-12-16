import SwiftUI

/// **The drill's chords, on an exercise's Chords page** (ADR 0369 D1–D3). Under *Play chords*, on a drill
/// with chords of its own: **Follow the drill's chords**, and a line saying where the bars come from, or why
/// the band can't follow them (D2), when the switch is dimmed.
struct BandChordsDrillFollow: View {
    let engine: StandaloneMetronomeEngine
    let chords: MetronomeChords
    @Environment(\.bandTint) private var tint

    var body: some View {
        if chords.drillHarmony.hasChords {
            VStack(alignment: .leading, spacing: 4) {
                Toggle(isOn: Binding(get: { chords.followsDrillChords },
                                     set: { engine.setChordsFollowDrill($0) })) {
                    Text("Follow the drill's chords")
                        .font(.futura(.body))
                }
                .tint(tint)
                .disabled(chords.drillLoop == nil)
                .accessibilityIdentifier("chordsFollowDrill")
                Text(line)
                    .font(.futura(.footnote))
                    .foregroundStyle(PocketColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var line: String {
        if case .cannotFollow(let reason) = chords.drillHarmony { return reason.words }
        return chords.followsDrillChords
            ? "The band plays the drill's chords with it. Change them in Edit shape and the band changes with "
                + "them. Turn this off to give the drill chords of its own."
            : "These bars are the drill's own now. Turn this on to play the drill's chords again."
    }
}

/// **Key**, for a loop of the drill's own on a drill that marks one (ADR 0369 D1): the drill's key, said
/// rather than picked, since *Edit shape* moves the chords with the drill.
struct BandChordsDrillKey: View {
    let key: Int
    @Environment(\.bandCardWash) private var wash

    var body: some View {
        HStack {
            Text("Key")
            Spacer(minLength: 8)
            Text("\(DroneSettings.keyName(pitchClass: key)), the drill's")
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .font(.futura(.body))
        .foregroundStyle(PocketColor.textPrimary)
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, minHeight: 48)
        .background(RoundedRectangle(cornerRadius: 12).fill(wash))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("chordsDrillKey")
    }

    /// Said under the row.
    static func line(key: Int) -> String {
        "The drill is in \(DroneSettings.keyName(pitchClass: key)), so its chords are too. Move it in Edit shape "
            + "and the chords go with it, as the drone does."
    }
}

/// Under Sound, on a drill whose chords the player plays (ADR 0369 D3): why the keys suit.
struct BandChordsSoundLine: View {
    let chords: MetronomeChords

    var body: some View {
        if chords.drillHarmony.hasChords, chords.settings.loop.sound == .keys {
            Text("Keys to start with: you're playing these chords, and a guitar would play your part with you.")
                .font(.futura(.footnote))
                .foregroundStyle(PocketColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
