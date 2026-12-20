import SwiftUI

/// The name step of the New exercise form (ADR 0334). The field opens on the name the options suggest,
/// follows them while the player leaves it alone (`SuggestedExerciseName.follow`), and an empty field
/// falls back to the suggestion when Create saves. A template with nothing to read keeps the example
/// placeholder and needs a typed name, as before.
extension ConfigureExerciseForm {
    /// The name the current options suggest, or `nil` when there's nothing to read (D3).
    var suggestedName: String? {
        SuggestedExerciseName.suggestion(
            for: Self.nameSource(editor: template.bespokeEditor, fretboard: fretboardContent,
                                 strum: strum, chords: chords, sheet: strumChords),
            instrument: instrument, preference: AppSettings.accidentalPreference)
    }

    /// The name the form opens on: the one its seeded content suggests, every editor in its generate
    /// mode and an Arpeggios form on the triads a door passed in, as `fretboardContent` reads them.
    static func openingName(template: ExerciseTemplate, instrument: Instrument, triads: TriadRun?,
                            beatsPerBar: Int) -> String {
        let fretboard: FretboardContent? = switch template.bespokeEditor {
        case .run?: .run(seededRun(template: template, instrument: instrument))
        case .scale?: .scale(seededScale(template: template, instrument: instrument))
        case .arpeggio?: triads.flatMap { instrument == .guitar ? .triads($0) : nil }
            ?? .arpeggio(seededArpeggio(template: template, instrument: instrument))
        default: nil
        }
        let source = nameSource(editor: template.bespokeEditor, fretboard: fretboard,
                                strum: seededStrum(template: template, beatsPerBar: beatsPerBar),
                                chords: template.defaultChordProgression ?? .empty,
                                sheet: seededSheet(template: template, beatsPerBar: beatsPerBar))
        return SuggestedExerciseName.suggestion(for: source, instrument: instrument,
                                                preference: AppSettings.accidentalPreference) ?? ""
    }

    /// A strumming template's groove, cut to the bar.
    static func seededStrum(template: ExerciseTemplate, beatsPerBar: Int) -> StrumPattern {
        let seed = template.defaultStrumPattern ?? .downstrokes(beatsPerBar: beatsPerBar)
        return seed.resized(slotsPerBeat: seed.slotsPerBeat, beatsPerBar: beatsPerBar)
    }

    /// A Chords & Strum template's sheet, its groove cut to the bar like `seededStrum`.
    static func seededSheet(template: ExerciseTemplate, beatsPerBar: Int) -> StrumChordSheet {
        let seed = template.defaultStrumChordSheet ?? .empty
        return StrumChordSheet(
            strumPattern: seed.strumPattern.resized(slotsPerBeat: seed.strumPattern.slotsPerBeat,
                                                    beatsPerBar: beatsPerBar),
            chordProgression: seed.chordProgression)
    }

    /// The payload a template's name is read from: the one its editor authors, as `plan` carries it.
    /// A drill drawn by hand reaches here as `.custom` and reads as nothing. `nonisolated` because it
    /// touches no view state and a unit test calls it; on a `View` it would otherwise be main-actor
    /// isolated, which CI's Swift 6 toolchain refuses from XCTest's nonisolated context.
    nonisolated static func nameSource(editor: ExerciseTemplate.BespokeEditor?, fretboard: FretboardContent?,
                                       strum: StrumPattern, chords: ChordProgression,
                                       sheet: StrumChordSheet) -> SuggestedExerciseName.Source? {
        switch editor {
        case .strumming?: return .strum(strum)
        case .chords?: return .chords(chords)
        case .strumChords?: return .strumChords(sheet)
        case .run?, .scale?, .arpeggio?, .fretboardGrid?: return fretboard.map { .fretboard($0) }
        // A Puzzles exercise is named from its puzzles, on its own form (`QuizExerciseName`, ADR 0380 D2).
        case .freeform?, .quiz?, nil: return nil
        }
    }

    /// The example in the empty field when the options suggest nothing (D3), and while the player is
    /// choosing chords for a template that names its chords.
    var namePlaceholder: String {
        switch template {
        case .strumming: return "e.g. Folk strum"
        case .scales: return "e.g. A minor pentatonic"
        case .arpeggios: return "e.g. A minor 7 arpeggio"
        case .chords: return "e.g. G–C–D changes"
        case .strumChords: return "e.g. Verse groove"
        default: return "e.g. Spider"
        }
    }
}
