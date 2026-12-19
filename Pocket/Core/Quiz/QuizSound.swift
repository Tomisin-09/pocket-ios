import Foundation

/// How each kind of question sounds (ADR 0378 D6), with the mockup's timings, as Tomisin heard them on the
/// phone on 2026-12-18 (slice 1). The Debug screen plays these too, so what was heard there is what a quiz
/// plays.
enum QuizSound {
    /// Triads: each note this long after the one below it, low to high…
    static let arpeggioGap = 0.35
    /// …and the three together this far in.
    static let chordAfterArpeggio = 1.3
    /// Chord tones: the ringed note this long after the strum.
    static let noteAfterChord = 1.1
    /// Find the note, every place: each place this long after the one below it (ADR 0379 D4).
    static let placesGap = 0.3
    /// Which chord?, picked: each string this long after the one below it (ADR 0379 D5)…
    static let pickGap = 0.26
    /// …and, picked then strummed, the strum this long after the last string picked.
    static let strumAfterPicks = 0.35

    /// Two notes: the first, then the second, then the two together.
    static func twoNotes(_ first: NeckSpot, _ second: NeckSpot) -> GuitarPhrase {
        GuitarPhrase.interval(first, second)
            .then(.interval(first, second, together: true), after: 2 * GuitarPhrase.intervalGap)
    }

    /// A chord's notes one at a time, low string to high, then strummed together.
    static func arpeggioThenChord(_ spots: [NeckSpot]) -> GuitarPhrase {
        let rising = spots.sorted { $0.string > $1.string }
        return rising.enumerated()
            .reduce(GuitarPhrase()) { phrase, step in
                phrase.then(.note(step.element), after: Double(step.offset) * arpeggioGap)
            }
            .then(.shape(frets(of: spots)), after: chordAfterArpeggio)
    }

    /// A chord as Which chord? plays it (ADR 0379 D5): strummed; picked a string at a time, low to high; or
    /// picked and then strummed.
    static func chord(_ frets: [Int?], plays: ChordPlays) -> GuitarPhrase {
        let rising = frets.indices.reversed().compactMap { string in
            frets[string].map { NeckSpot(string: string, fret: $0) }
        }
        let picked = rising.enumerated().reduce(GuitarPhrase()) { phrase, step in
            phrase.then(.note(step.element), after: Double(step.offset) * pickGap)
        }
        switch plays {
        case .strummed: return .shape(frets)
        case .picked: return picked
        case .both: return picked.then(.shape(frets), after: Double(rising.count) * pickGap + strumAfterPicks)
        }
    }

    /// A chord strummed, then one of its notes.
    static func chordThenNote(_ frets: [Int?], _ note: NeckSpot) -> GuitarPhrase {
        GuitarPhrase.shape(frets).then(.note(note), after: noteAfterChord)
    }

    /// The same, the chord given as the spots it's played at: what a Triads tile plays.
    static func chordThenNote(_ spots: [NeckSpot], _ note: NeckSpot) -> GuitarPhrase {
        chordThenNote(frets(of: spots), note)
    }

    /// Spots as a shape: each string's fret, high e first, `nil` where no spot is on the string.
    private static func frets(of spots: [NeckSpot]) -> [Int?] {
        ChordVoicing.openMidi.indices.map { string in spots.first { $0.string == string }?.fret }
    }

    /// A progression in a key, each chord as the band voices it.
    static func progression(_ steps: [ProgressionStep], in key: ProgressionKey) -> GuitarPhrase {
        GuitarPhrase.progression(roots: steps.map { (root: key.rootPitchClass(of: $0), quality: $0.quality) })
    }
}
