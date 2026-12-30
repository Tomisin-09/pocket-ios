import SwiftUI

/// **Backing** (ADR 0365 D2, 0368 D2): what plays under an exercise, as one row under Practice Settings
/// and drawn as that row is: the name over what plays, and a chevron. It opens the exercise's band sheet
/// on its Click page (0368 D3), where the click's time and feel sit beside the mix, the drone and the
/// drums.
///
/// One row however many parts come. On the phone, two rows pushed the staircase under Start, as Practice
/// Settings' four rows once did (ADR 0366 D1).
///
/// Not drawn in a routine, where an exercise's only setting is its tempo (ADR 0077) and the backing plays
/// as saved, which the sheet says.
struct ExerciseBackingSection: View {
    /// The click being set up. The run screen's engine holds it, and the band, until Start or Save (ADR
    /// 0057).
    let click: ClickFeel
    /// Whether the click sounds: off only while another part plays (ADR 0368 D5, 0369 D7).
    var clickOn = true
    /// A strum drill whose click plays its pattern (ADR 0365 D4): the pattern stands in for the rest.
    let playsStrumPattern: Bool
    /// The band being set up, and the key its drone plays: the drill's while it follows it (ADR 0368 D4).
    var band = BandSetup()
    var droneKey = DroneSettings().pitchClass
    /// What the chords play: the drill's, or the loop playing (ADR 0369 D6). `nil` reads the band's loop.
    var chords: BackingWords.ChordsHeard?
    /// Whether the drill's own notes play (ADR 0416): turned on, and the recorded guitar can play them.
    var playsNotes = false
    /// In the card beside the drill, on an iPad on its side (`RunSettingRow`).
    var inCard = false
    let onOpen: () -> Void

    var body: some View {
        RunSettingRow(title: "Backing",
                      detail: BackingWords.line(click, clickOn: clickOn, playsStrumPattern: playsStrumPattern,
                                                band: band, droneKey: droneKey, chords: chords,
                                                playsNotes: playsNotes),
                      inCard: inCard, onOpen: onOpen)
            .accessibilityLabel("Backing")
            .accessibilityValue(BackingWords.spoken(click, clickOn: clickOn, playsStrumPattern: playsStrumPattern,
                                                    band: band, droneKey: droneKey, chords: chords,
                                                    playsNotes: playsNotes))
            .accessibilityHint("Sets this exercise's click, and what plays with it")
    }
}

/// What the Backing row says (ADR 0365 D8, 0368 D12). Pure, so the words are tested without a screen.
enum BackingWords {
    /// The chords as the row names them (ADR 0369 D6): a loop by its chords, or the drill's own.
    enum ChordsHeard: Equatable {
        case loop(ChordLoop)
        case drills
    }

    /// The row's line. First the click as Time & feel words it: the meter and whatever differs from it
    /// (*4/4 · ♫ · Swing light*), or on a strum drill whose click plays its pattern, the meter and that.
    /// Then what else plays, by what it plays: *4/4 · Drone A · Rock*. *Click off* comes first while another
    /// part plays without it (ADR 0368 D5). A part that's off isn't named.
    static func line(_ click: ClickFeel, clickOn: Bool = true, playsStrumPattern: Bool,
                     band: BandSetup = BandSetup(), droneKey: Int = DroneSettings().pitchClass,
                     chords: ChordsHeard? = nil, playsNotes: Bool = false) -> String {
        let feel = playsStrumPattern ? ["Plays the strum pattern"] : click.summaryParts
        let parts = (clickOn ? [] : ["Click off"]) + [click.signature.name] + feel
            + bandParts(band, droneKey: droneKey, chords: chords ?? .loop(band.chords.loop), meter: click.signature)
            + (playsNotes ? ["The drill's notes"] : [])
        return parts.joined(separator: " · ")
    }

    /// The row's value for VoiceOver: the same, in words.
    static func spoken(_ click: ClickFeel, clickOn: Bool = true, playsStrumPattern: Bool,
                       band: BandSetup = BandSetup(), droneKey: Int = DroneSettings().pitchClass,
                       chords: ChordsHeard? = nil, playsNotes: Bool = false) -> String {
        let feel = playsStrumPattern ? "Time signature \(click.signature.name), plays the strum pattern"
                                     : click.spokenSummary
        let parts = (clickOn ? [] : ["Click off"]) + [feel]
            + bandSpokenParts(band, droneKey: droneKey, chords: chords ?? .loop(band.chords.loop),
                              meter: click.signature)
            + (playsNotes ? ["the drill's notes"] : [])
        return parts.joined(separator: ", ")
    }

    /// What plays beside the click, in the Mix page's order: the drone by its key, spelt as the key grid
    /// spells it, the chords by name (ADR 0369 D6), and the drums by their groove, or *Drums rest* in a meter
    /// no groove is written in.
    private static func bandParts(_ band: BandSetup, droneKey: Int, chords: ChordsHeard,
                                  meter: TimeSignature) -> [String] {
        var parts: [String] = []
        if band.drone.isOn { parts.append("Drone \(DroneSettings.keyName(pitchClass: droneKey))") }
        if band.chords.isOn {
            switch chords {
            case .loop(let loop): parts.append(loop.chordsSummary)
            case .drills: parts.append("The drill's chords")
            }
        }
        if band.groove.isOn {
            let groove = DrumGroove.named(band.groove.groove)
            parts.append(groove.fits(beatsPerBar: meter.beats) ? groove.title : "Drums rest")
        }
        return parts
    }

    private static func bandSpokenParts(_ band: BandSetup, droneKey: Int, chords: ChordsHeard,
                                        meter: TimeSignature) -> [String] {
        var parts: [String] = []
        if band.drone.isOn { parts.append("drone in \(DroneSettings.keyName(pitchClass: droneKey))") }
        if band.chords.isOn {
            switch chords {
            case .loop(let loop):
                let names = loop.chordsSummary.replacingOccurrences(of: "–", with: ", ")
                    .replacingOccurrences(of: "…", with: ", and more")
                parts.append(loop.hasChords ? "chords \(names)" : "no chords")
            case .drills: parts.append("the drill's chords")
            }
        }
        if band.groove.isOn {
            let groove = DrumGroove.named(band.groove.groove)
            parts.append(groove.fits(beatsPerBar: meter.beats) ? "\(groove.title) groove" : "drums resting")
        }
        return parts
    }
}

extension ExerciseRunView {
    /// The meter being set up: the engine's, which holds the click's edits until Start or Save
    /// (ADR 0365 D3), so the Backing row, the run's length and the run read one value.
    var signature: TimeSignature { engine.timeSignature }

    /// The Backing row (ADR 0365 D2, 0368 D2), opening its sheet.
    func backingSection(inCard: Bool = false) -> some View {
        ExerciseBackingSection(click: engine.feel, clickOn: !engine.clickMuted,
                               playsStrumPattern: runStrumPattern != nil, band: engine.exerciseBand,
                               droneKey: engine.drone?.playedKey ?? DroneSettings().pitchClass,
                               chords: engine.chords.map { $0.followsDrillChords ? .drills : .loop($0.playedLoop) },
                               playsNotes: engine.notes?.plays == true, inCard: inCard,
                               onOpen: {
                                   takePlayback.stop()   // its pages play what they set
                                   showingBacking = true
                                   haptic(.light)
                               })
    }

    /// The Backing row's sheet: the band sheet holding the exercise's click and parts, opening on Click
    /// (ADR 0368 D3).
    @ViewBuilder var backingSheet: some View {
        if let drone = engine.drone, let groove = engine.groove {
            MetronomeBandSheet(engine: engine, drone: drone, chords: engine.chords, groove: groove, page: .click,
                               playsStrumPattern: runStrumPattern != nil, exerciseBPM: command)
        }
    }

    /// What the drone is turned down by: a take recording through a speaker turns it down (ADR 0360 D2),
    /// the drums keeping their level (ADR 0361 D5).
    var bandDuck: Float { recorder.backingGain }
}

#Preview("Backing") {
    var click = ClickFeel()
    click.setSubdivision(.eighths)
    click.setSwing(.light)
    var band = BandSetup()
    band.drone.isOn = true
    band.groove.isOn = true
    return ExerciseBackingSection(click: click, playsStrumPattern: false, band: band, onOpen: {})
        .padding(24)
        .background(PocketColor.background)
}
