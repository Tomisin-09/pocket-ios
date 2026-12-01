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
    /// The natural-minor box (its relative major's) with every ♭7 a fret higher (D2).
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

    /// D2: the relative major's box (a minor 3rd above the tonic) with the ♭7 a fret higher on its
    /// string. The root is a whole step above the ♭7, so the raised 7th lands between them.
    private static func harmonicMinorBox(position: Int, tonic: Int) -> [FretNote] {
        placedMajorBox(position: position, majorRoot: tonic + 3).map { note in
            degree(of: note, root: tonic) == 10 ? FretNote(string: note.string, fret: note.fret + 1) : note
        }
    }

    /// D3: the tonic's major box with the 3rd a fret lower. A lowered 3rd below the box's lowest fret
    /// moves to the next string down at the same pitch (five frets up, four from the B to the G), which
    /// keeps every box within five frets. The low E has no string below; that note would be the box's
    /// lowest, under its lowest root, so it is left out.
    private static func melodicMinorBox(position: Int, tonic: Int) -> [FretNote] {
        let major = placedMajorBox(position: position, majorRoot: tonic)
        let lowest = major.map(\.fret).min() ?? 0
        let lowE = 5, bString = 1
        return major.compactMap { note in
            guard degree(of: note, root: tonic) == 4 else { return note }
            let lowered = note.fret - 1
            guard lowered < lowest else { return FretNote(string: note.string, fret: lowered) }
            guard note.string < lowE else { return nil }
            let reach = note.string == bString ? 4 : 5
            return FretNote(string: note.string + 1, fret: lowered + reach)
        }
    }

    /// D4: five frets from the lowest fret of the tonic's major box in this position, every fret of every
    /// string. A diminished run keeps its eight notes; a diminished arpeggio its four or five. Four frets
    /// would leave the semitone between strings a 4th apart uncovered and skip scale notes.
    private static func diminishedWindow(position: Int, tonic: Int) -> [FretNote] {
        let start = placedMajorBox(position: position, majorRoot: tonic).map(\.fret).min() ?? 0
        return (0..<openMidi.count).flatMap { string in
            (start..<(start + 5)).map { FretNote(string: string, fret: $0) }
        }
    }
}
