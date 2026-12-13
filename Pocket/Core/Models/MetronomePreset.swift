import Foundation
import SwiftData

/// **A metronome preset** (ADR 0346): a name, a tempo and a bar, kept by the metronome and loaded back
/// onto it, with the subdivision, the swing and the whole band (ADR 0364). Not an exercise — *Make
/// exercise…* copies one into Practice, and the two then go their own ways.
///
/// The meter is stored as an exercise's is (its own columns, with the beat row and grouping in one
/// `MetronomeSetup` payload, ADR 0325), so one reading of it serves both. Model discipline per ADR
/// 0011/0036: a business `uid`, primitive columns, and a declaration default on every other
/// non-optional attribute. A brand-new entity is additive, so registering it costs no migration.
@Model
final class MetronomePreset {
    /// Stable business id — list identity and the archive's key (never `persistentModelID`, ADR 0090).
    var uid: UUID
    var name: String = ""
    /// When it was saved. The list sorts newest first.
    var createdAt: Date = Date.now
    var bpm: Int = 90
    var beatsPerBar: Int = 4
    var noteValue: Int = 4
    var accentBeats: [Int] = [0]
    /// The beat row and grouping (ADR 0325, 0326), the subdivision, the swing and the band (ADR 0364);
    /// `nil` plays the meter's own, with none, straight and the click alone.
    var metronomeSetupPayload: Data?

    /// The longest name a preset takes (ADR 0346 D2): it has to fit on the metronome's screen.
    static let nameLimit = 24

    init(uid: UUID = UUID(), name: String, createdAt: Date = .now) {
        self.uid = uid
        self.name = name
        self.createdAt = createdAt
    }

    convenience init(name: String, setting: MetronomePresetSetting) {
        self.init(name: Self.committedName(name))
        write(setting)
    }

    /// A typed name as it is kept: trimmed, and no longer than the limit.
    static func committedName(_ typed: String) -> String {
        let trimmed = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        return String(trimmed.prefix(nameLimit)).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// What it puts on the metronome. The tempo is held to the metronome's range, and a swing its
    /// subdivision can't play reads as straight, as the metronome would play it.
    var setting: MetronomePresetSetting {
        let range = StandaloneMetronomeEngine.bpmRange
        let signature = TimeSignature.forStored(beats: beatsPerBar, noteValue: noteValue,
                                                accentBeats: accentBeats)
        let setup = MetronomeSetup.decoding(metronomeSetupPayload) ?? MetronomeSetup()
        let subdivision = setup.subdivision ?? .none
        return MetronomePresetSetting(bpm: min(range.upperBound, max(range.lowerBound, bpm)),
                                      signature: signature, beats: setup.beatStates(for: signature),
                                      grouping: setup.grouping(for: signature), subdivision: subdivision,
                                      swing: Swing.applies(to: subdivision) ? setup.swing ?? .straight : .straight,
                                      band: setup.band)
    }

    /// Save and *Update*: the tempo, the whole bar, the subdivision, the swing and the band, written over
    /// any setup fields this build doesn't know. A preset saved by this build always holds its band
    /// (ADR 0364 D9), so *no band* means only one saved before it.
    func write(_ setting: MetronomePresetSetting) {
        bpm = setting.bpm
        beatsPerBar = setting.signature.beats
        noteValue = setting.signature.noteValue
        accentBeats = MetronomeSetup.accentBeats(of: setting.beats)
        let stored = MetronomeSetup.storing(setting.beats, grouping: setting.grouping, for: setting.signature)
        var setup = MetronomeSetup.decoding(metronomeSetupPayload) ?? MetronomeSetup()
        setup.beats = stored.beats
        setup.grouping = stored.grouping
        let feel = MetronomeSetup(subdivision: setting.subdivision, swing: setting.swing)
        setup.subdivision = feel.subdivision
        setup.swing = feel.swing
        setup.band = setting.band ?? setup.band
        metronomeSetupPayload = MetronomeSetup.payload(setup, over: metronomeSetupPayload)
    }
}
