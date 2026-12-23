import SwiftUI

/// The playing view's **band row** (ADR 0363 D5): each part's power button, in the Mix page's order, and
/// *Mix ›*, which opens the band sheet on its levels. A button is the same switch as the part's tile on A and
/// its button on Mix, so one setting shows in three places, and what is turned off here is still off when the
/// click stops. The click's mute is the one not kept (ADR 0353 D7).
///
/// Pinned with the buttons under it, so the chord card coming or going never moves one out from under a
/// finger.
struct StageBandRow: View {
    let engine: StandaloneMetronomeEngine
    let openMix: () -> Void

    var body: some View {
        VStack(spacing: 4) {
            ViewThatFits(in: .horizontal) {
                header(hint: true)
                header(hint: false)
            }
            HStack(spacing: 8) {
                BandSwitch(name: "Click", symbol: "metronome", isOn: !engine.clickMuted) {
                    engine.setClickMuted(!engine.clickMuted)
                }
                if let drone = engine.drone {
                    BandSwitch(name: "Drone", symbol: "waveform", isOn: drone.settings.isOn) {
                        drone.change { $0.isOn.toggle() }
                    }
                }
                if let chords = engine.chords {
                    // The keys or the guitar, as its tile shows (ADR 0362).
                    BandSwitch(name: "Chords", symbol: chords.settings.loop.sound == .guitar ? "guitars" : "pianokeys",
                               isOn: chords.settings.isOn) {
                        chords.change { $0.isOn.toggle() }
                    }
                }
                if let groove = engine.groove {
                    // A switch and no more: its lanes are not drawn (`docs/backlog.md`, *1.7*, rule 5).
                    BandSwitch(name: "Groove", symbol: "music.quarternote.3", isOn: groove.settings.isOn) {
                        groove.change { $0.isOn.toggle() }
                    }
                }
            }
        }
    }

    private func header(hint: Bool) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            BandHeading()
            if hint {
                Text("Tap to turn on or off")
                    .font(.futura(.footnote))
            }
            Spacer(minLength: 8)
            BandMixButton(openMix: openMix)
        }
        .foregroundStyle(PocketColor.textSecondary)
        .lineLimit(1)
        .minimumScaleFactor(0.5)    // past the hint's dropping, the header shrinks rather than being cut (D9)
    }
}

/// *THE BAND*, over its tiles and its switches.
struct BandHeading: View {
    var body: some View {
        Text("THE BAND")
            .font(.futura(.footnote, weight: .bold))
            .tracking(2)
            .foregroundStyle(PocketColor.textSecondary)
            .accessibilityAddTraits(.isHeader)
    }
}

/// *Mix ›*, which opens the band sheet on its levels.
struct BandMixButton: View {
    let openMix: () -> Void

    var body: some View {
        Button(action: openMix) {
            HStack(spacing: 4) {
                Text("Mix")
                Image(systemName: "chevron.forward")
                    .font(.futura(.caption, weight: .bold))
            }
            .font(.futura(.callout))
            .foregroundStyle(PocketColor.metronome)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Mix")
        .accessibilityHint("Every part's level")
    }
}

/// One part's power button in the band row. On, it is filled; off, dashed with its name struck through, so
/// the state reads without colour. A switch to VoiceOver and to UI tests, as the tiles' power buttons are.
struct BandSwitch: View {
    let name: String
    let symbol: String
    let isOn: Bool
    let toggle: () -> Void

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 14)
        Button {
            toggle()
            haptic(.light)
        } label: {
            VStack(spacing: 4) {
                Image(systemName: symbol)
                    .font(.futura(.body, weight: .bold))
                    .foregroundStyle(isOn ? PocketColor.metronome : PocketColor.textSecondary)
                // Shrinks rather than being cut short (ADR 0363 D9): at the largest text sizes on a small phone a
                // quarter of the row is narrower than *Chords*, and 0.7 still left *Cho…*.
                Text(name)
                    .font(.futura(.subheadline))
                    .strikethrough(!isOn)
                    .foregroundStyle(isOn ? PocketColor.textPrimary : PocketColor.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
            }
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity, minHeight: 64)
            .background(shape.fill(isOn ? PocketColor.metronomeCardWash : .clear))
            .overlay {
                if !isOn {
                    shape.strokeBorder(PocketColor.textPrimary.opacity(0.35),
                                       style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                }
            }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(name)
        .accessibilityValue(isOn ? "On" : "Off")
        .accessibilityAddTraits(.isToggle)
    }
}
