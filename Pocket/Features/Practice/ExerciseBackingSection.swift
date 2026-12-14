import SwiftUI

/// **Backing** (ADR 0365 D2, 0368 D2): what plays under an exercise, on its screen while it is set up and
/// outside a routine. Two rows, each saying what it holds:
///
/// - **Click**, the meter and whatever differs from it, opening Time & feel for the exercise (0365 D3);
/// - **Band**, the drone and the drums, opening the band sheet on its Mix page (0368 D3).
///
/// Two rows however many parts come: the chords, in their slice, join the Band row's sheet.
///
/// Not drawn in a routine, where an exercise's only setting is its tempo (ADR 0077) and the backing plays
/// as saved, which is what the line under the rows says.
struct ExerciseBackingSection: View {
    /// The click being set up. The run screen's engine holds it, and the band, until Start or Save (ADR
    /// 0057).
    let click: ClickFeel
    /// Whether the click sounds: off only while the drone or the drums play (ADR 0368 D5).
    var clickOn = true
    /// A strum drill whose click plays its pattern (D4): the pattern stands in for the rest.
    let playsStrumPattern: Bool
    /// The band being set up, and the key its drone plays: the drill's while it follows it (ADR 0368 D4).
    var band = BandSetup()
    var droneKey = DroneSettings().pitchClass
    let openClick: () -> Void
    var openBand: () -> Void = {}

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Backing")
                .font(.futura(.subheadline, weight: .semibold))
                .foregroundStyle(PocketColor.textPrimary)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                Rectangle().fill(PocketColor.surfaceBorder).frame(height: 1)
                row("Click", line: BackingWords.clickLine(click, playsStrumPattern: playsStrumPattern, isOn: clickOn),
                    spoken: BackingWords.clickSpoken(click, playsStrumPattern: playsStrumPattern, isOn: clickOn),
                    hint: "Sets this exercise's time and feel", action: openClick)
                Rectangle().fill(PocketColor.surfaceBorder).frame(height: 1)
                row("Band", line: BackingWords.bandLine(band, droneKey: droneKey, meter: click.signature),
                    spoken: BackingWords.bandSpoken(band, droneKey: droneKey, meter: click.signature),
                    hint: "Sets this exercise's drone, drums and mix", action: openBand)
                Rectangle().fill(PocketColor.surfaceBorder).frame(height: 1)
            }
            Text("In a routine this plays as saved. Change it here.")
                .font(.futura(.caption2))
                .foregroundStyle(PocketColor.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func row(_ name: String, line: String, spoken: String, hint: String,
                     action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(name)
                        .font(.futura(.subheadline, weight: .semibold))
                        .foregroundStyle(PocketColor.textPrimary)
                    Text(line)
                        .font(.futura(.caption2))
                        .foregroundStyle(PocketColor.textSecondary)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.futura(.subheadline, weight: .semibold))
                    .foregroundStyle(PocketColor.textSecondary)
            }
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(name)
        .accessibilityValue(spoken)
        .accessibilityHint(hint)
    }
}

/// What the Backing rows say (ADR 0365 D8, 0368 D2, D12). Pure, so the words are tested without a screen.
enum BackingWords {
    /// The Click row's line: the meter, then whatever differs from it in the words the metronome's Time &
    /// feel control uses (*4/4 · ♫ · Swing light*). On a strum drill whose click plays its pattern, the
    /// meter and that. With the click turned off under the band, *Off* first (ADR 0368 D5).
    static func clickLine(_ click: ClickFeel, playsStrumPattern: Bool, isOn: Bool = true) -> String {
        let parts = playsStrumPattern ? ["Plays the strum pattern"] : click.summaryParts
        return ((isOn ? [] : ["Off"]) + [click.signature.name] + parts).joined(separator: " · ")
    }

    /// The Click row's value for VoiceOver: the metronome's spoken summary, or the meter and the pattern.
    static func clickSpoken(_ click: ClickFeel, playsStrumPattern: Bool, isOn: Bool = true) -> String {
        let summary = playsStrumPattern ? "Time signature \(click.signature.name), plays the strum pattern"
                                        : click.spokenSummary
        return isOn ? summary : "Off, \(summary)"
    }

    /// The Band row's line (ADR 0368 D2): what plays, by what it plays. *Drone A · Rock*, *Drone A*,
    /// *Rock*; drums on in a meter no groove is written in say they rest; nothing on, *Drone and drums: off*.
    static func bandLine(_ band: BandSetup, droneKey: Int, meter: TimeSignature) -> String {
        var parts: [String] = []
        if band.drone.isOn { parts.append("Drone \(DroneSettings.keyName(pitchClass: droneKey))") }
        if band.groove.isOn {
            let groove = DrumGroove.named(band.groove.groove)
            parts.append(groove.fits(beatsPerBar: meter.beats) ? groove.title : "Drums rest in \(meter.name)")
        }
        return parts.isEmpty ? "Drone and drums: off" : parts.joined(separator: " · ")
    }

    /// The Band row's value for VoiceOver: the same, in words.
    static func bandSpoken(_ band: BandSetup, droneKey: Int, meter: TimeSignature) -> String {
        var parts: [String] = []
        if band.drone.isOn { parts.append("drone in \(DroneSettings.keyName(pitchClass: droneKey))") }
        if band.groove.isOn {
            let groove = DrumGroove.named(band.groove.groove)
            parts.append(groove.fits(beatsPerBar: meter.beats) ? "\(groove.title) groove"
                                                               : "drums resting in \(meter.name)")
        }
        guard !parts.isEmpty else { return "Drone and drums off" }
        let spoken = parts.joined(separator: ", ")
        return spoken.prefix(1).uppercased() + spoken.dropFirst()
    }
}

extension ExerciseRunView {
    /// The meter being set up: the engine's, which holds the click's edits until Start or Save
    /// (ADR 0365 D3), so the Click row, the run's length and the run read one value.
    var signature: TimeSignature { engine.timeSignature }

    /// The Backing section (ADR 0365 D2, 0368 D2): its Click row opens Time & feel for the exercise, its Band
    /// row the band sheet on Mix.
    var backingSection: some View {
        ExerciseBackingSection(click: engine.feel, clickOn: !engine.clickMuted,
                               playsStrumPattern: runStrumPattern != nil, band: engine.exerciseBand,
                               droneKey: engine.drone?.playedKey ?? DroneSettings().pitchClass,
                               openClick: {
                                   showingClick = true
                                   haptic(.light)
                               },
                               openBand: {
                                   showingBand = true
                                   haptic(.light)
                               })
    }

    /// The Band row's sheet: the band sheet holding the exercise's parts, opening on Mix (ADR 0368 D3).
    @ViewBuilder var bandSheet: some View {
        if let drone = engine.drone, let groove = engine.groove {
            MetronomeBandSheet(engine: engine, drone: drone, chords: nil, groove: groove, page: .mix)
        }
    }

    /// What the drone is turned down by: a take recording through a speaker turns it down (ADR 0360 D2),
    /// the drums keeping their level (ADR 0361 D5).
    var bandDuck: Float { BandDuck.gain(recording: recorder.isRecording, route: recorder.route) }
}

#Preview("Backing") {
    var click = ClickFeel()
    click.setSubdivision(.eighths)
    click.setSwing(.light)
    var band = BandSetup()
    band.drone.isOn = true
    band.groove.isOn = true
    return ExerciseBackingSection(click: click, playsStrumPattern: false, band: band, openClick: {})
        .padding(24)
        .background(PocketColor.background)
}
