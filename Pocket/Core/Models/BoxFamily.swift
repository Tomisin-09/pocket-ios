import Foundation

/// Where a scale or arpeggio gets its five boxes (ADR 0328 D1). Until 1.7 every one was the CAGED
/// **major** box filtered to a formula. The scales outside the major scale — harmonic minor, melodic
/// minor, the symmetric diminished — each change that box in one rule, so they sit in the same five hand
/// positions and a player can change scale without moving.
///
/// Pure and Foundation-only, like the rest of the generator (AGENTS.md: pure logic stays pure).
enum BoxFamily: Equatable, Sendable {
    /// The CAGED major box (ADR 0065). Every scale and arpeggio before ADR 0328.
    case major
    /// The natural-minor box (its relative major's) with every ♭7 a fret higher (D2), inside the box's five
    /// frets (ADR 0403 D4).
    case harmonicMinor
    /// The tonic's major box with every 3rd a fret lower (D3). A lowered 3rd that would fall below the
    /// box moves to the next string down at the same pitch; on the low E it is left out.
    case melodicMinor
    /// Five frets from where the tonic's major box starts, every note in them (D4). A run's formula
    /// filters it like any other box.
    case diminished
}

/// A family plus the semitones from a run's tonic up to the family's root (ADR 0328 D1): the parent
/// major for `.major` (what `relativeMajorSemitones` always meant), the parent minor's tonic for the two
/// minors, and 0 for `.diminished`, which is placed from the run's own tonic.
struct BoxSource: Equatable, Sendable {
    var family: BoxFamily
    var semitones: Int

    /// The pre-1.7 box: the CAGED box of the major `semitones` above the tonic.
    static func major(_ semitones: Int) -> BoxSource { BoxSource(family: .major, semitones: semitones) }

    /// Semitones from the tonic up to the major key whose box this is (ADR 0328 D7). That key spells the
    /// run (ADR 0123), so a new scale's spelling follows from its box with nothing chosen per case.
    var majorKeySemitones: Int {
        switch family {
        case .major, .melodicMinor, .diminished: return semitones
        case .harmonicMinor: return semitones + 3
        }
    }

    /// The caption under a box's title: the CAGED letter of the major box it was built from, or, for the
    /// diminished window, which isn't a CAGED shape, just its position number.
    func shapeCaption(position: Int) -> String {
        let shape = CAGEDShape(clampedPosition: position)
        return family == .diminished ? "Position \(shape.rawValue)" : "CAGED \(shape.shapeLetter) shape"
    }
}

// MARK: - The family boxes (pure, unit-tested)

extension CAGEDShape {
    /// Every note of the `family` box at `position` whose root is `familyRoot`, before a run filters it to
    /// its own formula. Unsorted, and may hold a unison across the G–B strings; `filteredBox` orders and
    /// de-dupes.
    static func familyBox(_ family: BoxFamily, position: Int, familyRoot: Int) -> [FretNote] {
        switch family {
        case .major:
            return placedMajorBox(position: position, majorRoot: familyRoot)
        case .harmonicMinor:
            return harmonicMinorBox(position: position, tonic: familyRoot)
        case .melodicMinor:
            return melodicMinorBox(position: position, tonic: familyRoot)
        case .diminished:
            return diminishedWindow(position: position, tonic: familyRoot)
        }
    }

    /// D2: the relative major's box (a minor 3rd above the tonic) with the ♭7 a fret higher. The root is a
    /// whole step above the ♭7, so the raised 7th lands between them.
    private static func harmonicMinorBox(position: Int, tonic: Int) -> [FretNote] {
        let natural = placedMajorBox(position: position, majorRoot: tonic + 3)
        return natural.map { degree(of: $0, root: tonic) == 10 ? raised($0, in: natural) : $0 }
    }

    /// `note` a fret higher, inside the five frets `box` covers (ADR 0403 D4). Past the fifth it is the same
    /// pitch on the next string, right under the note it leads to; above the high e there is no next string.
    static func raised(_ note: FretNote, in box: [FretNote]) -> FretNote {
        let higher = FretNote(string: note.string, fret: note.fret + 1)
        let lastFret = (box.map(\.fret).min() ?? 0) + 4
        guard higher.fret > lastFret, note.string > 0 else { return higher }
        return moved(higher, to: note.string - 1)
    }

    /// D3: the tonic's major box with the 3rd a fret lower. A lowered 3rd below the hand moves to the next
    /// string down at the same pitch, which keeps every box within five frets and its half step from the 2nd
    /// on one string. The low E has no string below; that note would be the box's lowest, under its lowest
    /// root, so it is left out.
    private static func melodicMinorBox(position: Int, tonic: Int) -> [FretNote] {
        let major = placedMajorBox(position: position, majorRoot: tonic)
        let hand = handFret(of: major), lowE = 5
        return major.compactMap { note in
            guard degree(of: note, root: tonic) == 4 else { return note }
            let lowered = FretNote(string: note.string, fret: note.fret - 1)
            guard lowered.fret < hand else { return lowered }
            return note.string < lowE ? moved(lowered, to: note.string + 1) : nil
        }
    }

    /// D4: five frets from where the hand sits in the tonic's major box in this position, every fret of every
    /// string. A diminished run keeps its eight notes; a diminished arpeggio its four or five. Four frets
    /// would leave the semitone between strings a 4th apart uncovered and skip scale notes.
    private static func diminishedWindow(position: Int, tonic: Int) -> [FretNote] {
        let start = handFret(of: placedMajorBox(position: position, majorRoot: tonic))
        return (0..<openMidi.count).flatMap { string in
            (start..<(start + 5)).map { FretNote(string: string, fret: $0) }
        }
    }
}
