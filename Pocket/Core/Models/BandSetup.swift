import Foundation

/// **The band as a preset keeps it** (ADR 0364 D1, D2): every part's switch, its settings and its level,
/// the click's switch and level included. Kept in a preset's setup payload (`MetronomeSetup.band`, ADR
/// 0325 D7) and put back on the metronome when the preset loads. The click's sound and click withdrawal
/// are not part of it, and nor is the ramp (D1). An exercise keeps its band the same way (`forExercise`, ADR
/// 0368, 0369), with its drill's own notes beside the rest (ADR 0416), which a preset has none of.
///
/// Pure, so what it keeps, how it reads back and how it compares are tested without audio.
struct BandSetup: Equatable, Sendable {

    /// Whether the click sounds (D2). A visit still opens clicking whatever was loaded (ADR 0353 D7): this
    /// is only what loading the preset sets.
    var clickOn: Bool
    /// The click's level in the mix, 0 to 1.
    var clickLevel: Float
    var drone: DroneSettings
    var chords: ChordsSettings
    var groove: GrooveSettings
    var notes: NotesSettings

    init(clickOn: Bool = true, clickLevel: Float = 1, drone: DroneSettings = DroneSettings(),
         chords: ChordsSettings? = nil, groove: GrooveSettings = GrooveSettings(),
         notes: NotesSettings = NotesSettings()) {
        self.clickOn = clickOn
        self.clickLevel = clickLevel
        self.drone = drone
        self.chords = chords ?? ChordsSettings(droneKey: drone.pitchClass)
        self.groove = groove
        self.notes = notes
    }

    /// What a preset with no band in it loads as (D4): the click alone. The click on and every other part
    /// off, with their settings, levels and bars left as they are in `band`.
    static func clickAlone(over band: BandSetup) -> BandSetup {
        var alone = band
        alone.clickOn = true
        alone.drone.isOn = false
        alone.chords.isOn = false
        alone.groove.isOn = false
        alone.notes.isOn = false
        return alone
    }

    /// As it's received from somebody else (ADR 0415 D4). A metronome keeps its click's level between visits and never the
    /// switch (0353 D7), so a click sent turned right down would leave the player's own silent from then on, and saying it's
    /// on. It comes as a click that's off.
    var asReceived: BandSetup {
        guard clickLevel <= 0 else { return self }
        var band = self
        (band.clickOn, band.clickLevel) = (false, 1)
        return band
    }

    /// The band as an exercise keeps and plays it (ADR 0368, 0369): the click on unless another part plays
    /// in its meter (0368 D5, 0369 D7, 0389 D3), so an exercise never keeps silence. Its drone follows the drill,
    /// never the chords (0368 D4, 0369 D1), so it is kept saying so: read back, it keeps its own key, which the
    /// metronome's rule for a drone that follows the chords would otherwise move to theirs.
    ///
    /// `hasNotes`: whether the guitar can play the drill's notes. Working that out lays the drill out, so it's asked
    /// only where nothing else would be playing.
    func forExercise(beatsPerBar: Int, hasNotes: @autoclosure () -> Bool = true) -> BandSetup {
        var kept = self
        if !clickOn, !clickCanGoOff(beatsPerBar: beatsPerBar, hasNotes: hasNotes()) { kept.clickOn = true }
        kept.drone.followsChords = false
        return kept
    }

    /// The band every exercise starts with (ADR 0368 D6): the click alone at full.
    static let exerciseStart = BandSetup().forExercise(beatsPerBar: TimeSignature.standard.beats)

    /// Whether the click may be off on an exercise of `beatsPerBar` (ADR 0368 D5, 0369 D7, 0416 D5): only while the
    /// drone, the chords, the drums or the drill's notes play. Drums whose groove isn't in this meter rest, so they
    /// don't count (ADR 0389 D3), and nor do notes the drill hasn't got: one moved to the bass.
    func clickCanGoOff(beatsPerBar: Int, hasNotes: @autoclosure () -> Bool = true) -> Bool {
        drone.isOn || chords.isOn
            || (groove.isOn && DrumGroove.named(groove.groove).fits(beatsPerBar: beatsPerBar))
            || (notes.isOn && hasNotes())
    }

    /// The parts by name, in the Mix page's order, for the words a preset is described in (D7, D8).
    enum Part: CaseIterable {
        case click, drone, chords, groove, notes

        var name: String {
            switch self {
            case .click: "click"
            case .drone: "drone"
            case .chords: "chords"
            case .groove: "groove"
            case .notes: "notes"
            }
        }
    }

    /// The parts whose switch or settings differ between the two, in the Mix page's order. A level is not
    /// a part's setting here: `levelsDiffer` says that.
    func partsChanged(from other: BandSetup) -> [Part] {
        Part.allCases.filter { part in
            switch part {
            case .click: clickOn != other.clickOn
            case .drone: drone.withLevel(0) != other.drone.withLevel(0)
            case .chords: chords.withLevel(0) != other.chords.withLevel(0)
            case .groove: groove.asPlayed != other.groove.asPlayed
            case .notes: notes.isOn != other.notes.isOn
            }
        }
    }

    /// Whether any part's level differs: the Mix page's faders.
    func levelsDiffer(from other: BandSetup) -> Bool {
        clickLevel != other.clickLevel || drone.level != other.drone.level || chords.level != other.chords.level
            || groove.level != other.groove.level || notes.level != other.notes.level
    }
}

private extension DroneSettings {
    func withLevel(_ level: Float) -> DroneSettings {
        var copy = self
        copy.level = level
        return copy
    }
}

private extension ChordsSettings {
    func withLevel(_ level: Float) -> ChordsSettings {
        var copy = self
        copy.level = level
        return copy
    }
}

private extension GrooveSettings {
    /// Without its level, and without Fills on a groove that has none: nobody can hear that, or see it on the page.
    var asPlayed: GrooveSettings {
        var copy = self
        copy.level = 0
        copy.fills = fills && DrumGroove.named(groove).hasFill
        return copy
    }
}

// MARK: - Kept in a payload

extension BandSetup: Codable {
    fileprivate enum PartKeys: String, CodingKey { case click, drone, chords, groove, notes }
    fileprivate enum FieldKeys: String, CodingKey {
        /// Stored as `on`: the switch.
        case isOn = "on"
        case level, key, sound, voicing, register, followsChords, followsDrill, keepsInStep, loop, name, fills
    }

    /// Read part by part and field by field. One that's missing, unreadable or out of range falls back to
    /// its default and takes nothing else with it, as the band's app settings do (`DroneSettings.load`),
    /// so a later build's change of shape costs only what changed. This is the one door a stored band
    /// comes through, so it is held here (ADR 0356 D7, ADR 0364 D9): levels to 0–1, keys to the twelve,
    /// the loop to its 64 bars (by `ChordLoop`'s own decoding), and a drone that follows the chords to
    /// their key, as the engine keeps it.
    init(from decoder: Decoder) throws {
        let parts = try decoder.container(keyedBy: PartKeys.self)
        let click = try? parts.nestedContainer(keyedBy: FieldKeys.self, forKey: .click)
        let droneFields = try? parts.nestedContainer(keyedBy: FieldKeys.self, forKey: .drone)
        let chordFields = try? parts.nestedContainer(keyedBy: FieldKeys.self, forKey: .chords)
        let grooveFields = try? parts.nestedContainer(keyedBy: FieldKeys.self, forKey: .groove)
        let noteFields = try? parts.nestedContainer(keyedBy: FieldKeys.self, forKey: .notes)

        var drone = DroneSettings()
        drone.isOn = droneFields?.flag(.isOn) ?? drone.isOn
        if let key = droneFields?.number(.key), (0..<12).contains(key) { drone.pitchClass = key }
        drone.sound = droneFields?.choice(DroneSound.self, .sound) ?? drone.sound
        drone.voicing = droneFields?.choice(DroneVoicing.self, .voicing) ?? drone.voicing
        drone.register = droneFields?.choice(DroneRegister.self, .register) ?? drone.register
        drone.level = droneFields?.level(.level) ?? drone.level
        drone.followsChords = droneFields?.flag(.followsChords) ?? drone.followsChords
        drone.followsDrill = droneFields?.flag(.followsDrill) ?? drone.followsDrill

        var chords = ChordsSettings(droneKey: drone.pitchClass)
        chords.isOn = chordFields?.flag(.isOn) ?? chords.isOn
        chords.level = chordFields?.level(.level) ?? chords.level
        if let loop = (try? chordFields?.decodeIfPresent(ChordLoop.self, forKey: .loop)) ?? nil {
            chords.loop = loop
        }
        chords.followsDrill = chordFields?.flag(.followsDrill) ?? chords.followsDrill
        chords.keepsInStep = chordFields?.flag(.keepsInStep) ?? chords.keepsInStep
        if drone.followsChords { drone.pitchClass = chords.loop.key }

        var groove = GrooveSettings()
        groove.isOn = grooveFields?.flag(.isOn) ?? groove.isOn
        groove.level = grooveFields?.level(.level) ?? groove.level
        groove.groove = grooveFields?.choice(DrumGroove.Name.self, .name) ?? groove.groove
        groove.fills = grooveFields?.flag(.fills) ?? groove.fills

        var notes = NotesSettings()
        notes.isOn = noteFields?.flag(.isOn) ?? notes.isOn
        notes.level = noteFields?.level(.level) ?? notes.level

        self.init(clickOn: click?.flag(.isOn) ?? true, clickLevel: click?.level(.level) ?? 1, drone: drone,
                  chords: chords, groove: groove, notes: notes)
    }

    func encode(to encoder: Encoder) throws {
        var parts = encoder.container(keyedBy: PartKeys.self)
        var click = parts.nestedContainer(keyedBy: FieldKeys.self, forKey: .click)
        try click.encode(clickOn, forKey: .isOn)
        try click.encode(clickLevel, forKey: .level)

        var droneFields = parts.nestedContainer(keyedBy: FieldKeys.self, forKey: .drone)
        try droneFields.encode(drone.isOn, forKey: .isOn)
        try droneFields.encode(drone.pitchClass, forKey: .key)
        try droneFields.encode(drone.sound.rawValue, forKey: .sound)
        try droneFields.encode(drone.voicing.rawValue, forKey: .voicing)
        try droneFields.encode(drone.register.rawValue, forKey: .register)
        try droneFields.encode(drone.level, forKey: .level)
        try droneFields.encode(drone.followsChords, forKey: .followsChords)
        // Only when it's off (ADR 0368 D10): on is what every drone reads back without it.
        if !drone.followsDrill { try droneFields.encode(false, forKey: .followsDrill) }

        // Left out while they're the chords a band starts with in the drone's key, which is what reading a
        // band without them gives back: so an exercise nobody gave chords keeps none.
        if chords != ChordsSettings(droneKey: drone.pitchClass) {
            var chordFields = parts.nestedContainer(keyedBy: FieldKeys.self, forKey: .chords)
            try chordFields.encode(chords.isOn, forKey: .isOn)
            try chordFields.encode(chords.level, forKey: .level)
            try chordFields.encode(chords.loop, forKey: .loop)
            // Each only when it's off (ADR 0369 D4, D10): on is what every band reads back without it.
            if !chords.followsDrill { try chordFields.encode(false, forKey: .followsDrill) }
            if !chords.keepsInStep { try chordFields.encode(false, forKey: .keepsInStep) }
        }

        var grooveFields = parts.nestedContainer(keyedBy: FieldKeys.self, forKey: .groove)
        try grooveFields.encode(groove.isOn, forKey: .isOn)
        try grooveFields.encode(groove.level, forKey: .level)
        try grooveFields.encode(groove.groove.rawValue, forKey: .name)
        // Only when it's on (ADR 0426 D4): off is what every band reads back without it.
        if groove.fills { try grooveFields.encode(true, forKey: .fills) }

        // Left out while nobody has touched them, so a preset, and an exercise that never turned them on, keep none.
        if notes != NotesSettings() {
            var noteFields = parts.nestedContainer(keyedBy: FieldKeys.self, forKey: .notes)
            try noteFields.encode(notes.isOn, forKey: .isOn)
            try noteFields.encode(notes.level, forKey: .level)
        }
    }
}

/// Each read gives `nil` for a field that's missing or can't be read, so the caller keeps its default.
private extension KeyedDecodingContainer where K == BandSetup.FieldKeys {
    func flag(_ key: K) -> Bool? { (try? decodeIfPresent(Bool.self, forKey: key)) ?? nil }

    func number(_ key: K) -> Int? { (try? decodeIfPresent(Int.self, forKey: key)) ?? nil }

    /// A level, held to 0–1.
    func level(_ key: K) -> Float? {
        ((try? decodeIfPresent(Float.self, forKey: key)) ?? nil).map { min(1, max(0, $0)) }
    }

    /// A choice by its stored name; one this build doesn't know reads as `nil`.
    func choice<Value: RawRepresentable>(_ type: Value.Type, _ key: K) -> Value? where Value.RawValue == String {
        ((try? decodeIfPresent(String.self, forKey: key)) ?? nil).flatMap(Value.init(rawValue:))
    }
}
