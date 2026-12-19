import Foundation

/// Name the note (ADR 0378 D2): a dot on the neck, and which note it is.
struct NameTheNoteQuestion: Equatable, Codable, Sendable {
    /// The dot.
    let spot: NeckSpot
    /// What the quiz was set to, so the answers line up as they did when it was asked.
    let range: NoteRange
    /// The neck it was asked on: a bass player's has four strings (D12).
    var instrument: Instrument = .guitar

    var neck: QuizNeck { .of(instrument) }

    /// The note the dot is, as a pitch class.
    var pitchClass: Int { (neck.midi(spot) ?? 0) % 12 }

    /// The answers offered: the range's notes (D2).
    var choices: [Int] { range.pitchClasses }

    func isRight(_ pick: Int) -> Bool { pick == pitchClass }

    /// What *Hear it* plays: the note at its string and fret (D6), on a bass the guitar's string an
    /// octave up (D12).
    var sound: GuitarPhrase { .note(neck.played(spot)) }

    /// The way the answer shows to the note (D4), from one the player already knows.
    enum Landmark: Equatable, Sendable {
        /// An open string: the strings' own names.
        case openString
        /// The 12th fret: the open string, an octave up.
        case octave(above: NeckSpot)
        /// The same note as the next string up, open: the 5th fret, or the 4th on the G string.
        case nextStringOpen(NeckSpot)
        /// Counted a fret at a time from the open string up, or from the 12th fret down: the notes passed,
        /// as pitch classes, the last of them the answer.
        case counted(from: NeckSpot, through: [Int])
    }

    var landmark: Landmark {
        let open = neck.openMidi
        let string = spot.string, fret = spot.fret
        guard open.indices.contains(string), fret > 0 else { return .openString }
        if fret == 12 { return .octave(above: NeckSpot(string: string, fret: 0)) }
        if string > 0, fret == open[string - 1] - open[string] {
            return .nextStringOpen(NeckSpot(string: string - 1, fret: 0))
        }
        if fret <= 6 {
            return .counted(from: NeckSpot(string: string, fret: 0),
                            through: (1...fret).map { (open[string] + $0) % 12 })
        }
        return .counted(from: NeckSpot(string: string, fret: 12),
                        through: (fret...11).reversed().map { (open[string] + $0) % 12 })
    }

    /// A dot somewhere in the range on a note it asks about, at a spot the round hasn't asked yet while one
    /// is left.
    static func make(range: NoteRange, on instrument: Instrument = .guitar, asked: [NeckSpot],
                     using generator: inout some RandomNumberGenerator) -> NameTheNoteQuestion {
        let neck = QuizNeck.of(instrument)
        let spots = neck.strings.flatMap { string in
            range.frets.map { NeckSpot(string: string, fret: $0) }
        }
        let pool = spots.filter { spot in
            neck.midi(spot).map { range.pitchClasses.contains($0 % 12) } ?? false
        }
        let fresh = pool.filter { !asked.contains($0) }
        let spot = (fresh.isEmpty ? pool : fresh).randomElement(using: &generator)
            ?? NeckSpot(string: neck.strings.upperBound - 1, fret: 0)
        return NameTheNoteQuestion(spot: spot, range: range, instrument: instrument)
    }
}
