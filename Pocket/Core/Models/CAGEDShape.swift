import Foundation

/// The five **CAGED positions** of the major scale (ADR 0065 build 2, Slice 2 rebuild). Each case is a
/// hand "box" — the major-scale note positions in one region of the neck — encoded once in the
/// reference key of **A** (root pitch class 9). Because a fretboard shape is key-independent, every
/// other key is the same box slid up or down; and because a scale or arpeggio is just a subset of the
/// major scale, every pentatonic, diatonic and arpeggio shape is this one box **filtered** to its
/// interval formula. Five geometries therefore encode every shape, correct by construction — the fix
/// for the formula generator that only held together at the E position.
///
/// Positions are numbered the way the CAGED reference numbers them: **E-shape = 1**, then D, C, A, G
/// climbing the neck. Minor-family scales reuse these boxes via their *relative major* root, so a
/// shape is never authored twice.
enum CAGEDShape: Int, CaseIterable, Identifiable {
    case position1 = 1   // E shape
    case position2       // D shape
    case position3       // C shape
    case position4       // A shape
    case position5       // G shape

    var id: Int { rawValue }

    /// The CAGED reference letter for this box — what a player actually recognises the shape as. Shown
    /// in the editors instead of a bare "Position N" so the numbering reads the way guitarists already
    /// think about it (a fixed E-shape=1…G-shape=5 index, not the classic minor-pentatonic box order).
    var shapeLetter: String {
        switch self {
        case .position1: return "E"
        case .position2: return "D"
        case .position3: return "C"
        case .position4: return "A"
        case .position5: return "G"
        }
    }

    /// The reference key the boxes are authored in — A major (pitch class 9).
    static let referenceRoot = 9

    /// The nearest valid position for a raw index (clamped to 1…5).
    init(clampedPosition raw: Int) {
        self = CAGEDShape(rawValue: min(max(1, raw), CAGEDShape.allCases.count)) ?? .position1
    }

    /// The major-scale box in the reference key (A), as `(string, fret)` notes — string 0 = high e …
    /// 5 = low E. Authored ascending by string; the generator re-sorts by pitch, so exact order here
    /// is only for readability. Every box holds all seven scale degrees across ~two octaves, skips none of
    /// them, and keeps each half step on one string (ADR 0403), as the published CAGED fingerings do:
    /// `PublishedShapesTests` holds the five to two printed sets.
    var referenceNotes: [FretNote] {
        switch self {
        case .position1:   // E shape · frets 4–7
            return Self.build([5: [4, 5, 7], 4: [4, 5, 7], 3: [4, 6, 7],
                               2: [4, 6, 7], 1: [5, 7], 0: [4, 5, 7]])
        case .position2:   // D shape · frets 6–10 (leans: the fifth sits on the G string, not the D)
            return Self.build([5: [7, 9, 10], 4: [7, 9], 3: [6, 7, 9],
                               2: [6, 7, 9], 1: [7, 9, 10], 0: [7, 9, 10]])
        case .position3:   // C shape · frets 9–13
            return Self.build([5: [9, 10, 12], 4: [9, 11, 12], 3: [9, 11, 12],
                               2: [9, 11, 13], 1: [9, 10, 12], 0: [9, 10, 12]])
        case .position4:   // A shape · frets 11–15 (the top 4th sits on the B string)
            return Self.build([5: [12, 14], 4: [11, 12, 14], 3: [11, 12, 14],
                               2: [11, 13, 14], 1: [12, 14, 15], 0: [12, 14]])
        case .position5:   // G shape · frets 1–5 (leans: the 7th sits on the G string, a fret behind the hand)
            return Self.build([5: [2, 4, 5], 4: [2, 4, 5], 3: [2, 4],
                               2: [1, 2, 4], 1: [2, 3, 5], 0: [2, 4, 5]])
        }
    }

    private static func build(_ byString: [Int: [Int]]) -> [FretNote] {
        byString.sorted { $0.key > $1.key }.flatMap { string, frets in
            frets.map { FretNote(string: string, fret: $0) }
        }
    }
}

// MARK: - Shared placement + filtering (pure — used by scales and arpeggios)

extension CAGEDShape {
    /// Open-string MIDI notes by our string index (5 = low E … 0 = high e).
    static let openMidi = [64, 59, 55, 50, 45, 40]

    /// The MIDI pitch of a note in standard tuning.
    static func midi(_ note: FretNote) -> Int { openMidi[note.string] + note.fret }

    /// The same pitch on another string.
    static func moved(_ note: FretNote, to string: Int) -> FretNote {
        FretNote(string: string, fret: note.fret + openMidi[note.string] - openMidi[string])
    }

    /// The fret the hand sits at: the lowest that more than one string uses (ADR 0403 D3). Four boxes start
    /// there. The G shape leans one note, its 7th, a fret behind it.
    static func handFret(of box: [FretNote]) -> Int {
        let shared = Dictionary(grouping: box, by: \.fret).filter { Set($0.value.map(\.string)).count > 1 }
        return shared.keys.min() ?? box.map(\.fret).min() ?? 0
    }

    /// The interval (semitones above `root`, 0…11) sounding at a note.
    static func degree(of note: FretNote, root: Int) -> Int {
        (((GuitarScale.pitchClass(string: note.string, fret: note.fret) - root) % 12) + 12) % 12
    }

    /// The conventional name of a string by our index (5 = low E … 0 = high e), as a player says it.
    static func stringName(_ string: Int) -> String {
        ["high e", "B", "G", "D", "A", "low E"][min(max(0, string), 5)]
    }

    /// The **flagship box** for a scale/arpeggio in a key (ADR 0091): the root-position 6th-string box a
    /// player learns first — the famous 5th-fret box for the minor pentatonic, which is the G-shape /
    /// position 5 here, *not* position 1. Defined as the box whose ascending run **begins on the tonic
    /// on the low E (6th) string**, at its lowest fret. A box can *pass through* a
    /// low-E root without starting there (position 4's A-shape tops out on the root at fret 5 but opens
    /// on the ♭7 below it), so "begins on" — the first note played — is what picks the shape a player
    /// recognises. Falls back to the lowest low-E root, then position 1, for scales whose 6th-string box
    /// doesn't open on the tonic. Two boxes can have that root at one fret: Lydian's, and the minor arpeggio's. The one
    /// that goes on up the string from it has it, as major's does, so it's the same box in every key (ADR 0421 D7).
    /// Drives the default and the "Most common" badge.
    static func flagshipPosition(root: Int, source: BoxSource, degrees: Set<Int>) -> Int {
        let isLowERoot = { (note: FretNote) in note.string == 5 && degree(of: note, root: root) == 0 }
        let rooted = (1...allCases.count).compactMap { position -> RootedBox? in
            // `filteredBox` returns the box ascending by pitch, so `first` is the note the run opens on.
            let box = filteredBox(position: position, root: root, source: source, degrees: degrees)
            guard let first = box.first, let start = box.map(\.fret).min(),
                  let fret = box.filter(isLowERoot).map(\.fret).min() else { return nil }
            return RootedBox(position: position, root: fret, start: start, opensOnIt: isLowERoot(first))
        }
        let opening = rooted.filter(\.opensOnIt)
        return (opening.isEmpty ? rooted : opening)
            .min { ($0.root, -$0.start) < ($1.root, -$1.start) }?.position ?? 1
    }

    /// A box with a root on the low E string: the fret that's at, and the box's own lowest.
    private struct RootedBox {
        let position: Int
        let root: Int
        let start: Int
        let opensOnIt: Bool
    }

    /// A **plain-language anchor** for a box (ADR 0091): where its lowest root note sits, e.g.
    /// "Root on low E · Fret 5" — the concrete location shown in place of a CAGED letter, so a player
    /// reads a box by where their hand goes rather than by a shape name they may not know. Reads the
    /// generated notes, so it stays true for every scale, quality and key. Falls back to the lowest
    /// fretted note when a run holds no root (a one-octave box trim can omit it).
    ///
    /// Sentence-capitalised because it is displayed as a **label**, not as running prose (2026-07-28).
    /// The string names stay as they are read — "low E", "high e" — so the case still carries the
    /// thick-string/thin-string distinction a player relies on.
    static func rootAnchor(in notes: [FretNote], root: Int) -> String {
        guard let anchor = rootAnchorNote(in: notes, root: root) else {
            let fret = notes.map(\.fret).filter { $0 > 0 }.min() ?? notes.map(\.fret).min() ?? 1
            return "From fret \(fret)"
        }
        return anchor.fret == 0
            ? "Root: open \(stringName(anchor.string))"
            : "Root on \(stringName(anchor.string)) · Fret \(anchor.fret)"
    }

    /// The note `rootAnchor` names: the box's lowest root, or `nil` when it holds none. A suggested
    /// exercise name reads its fret (ADR 0334 D2).
    static func rootAnchorNote(in notes: [FretNote], root: Int) -> FretNote? {
        notes.filter { degree(of: $0, root: root) == 0 }.min { midi($0) < midi($1) }
    }

    /// Place the `position` box for a run whose tonic is `root`, borrowing the box `source` names (the
    /// CAGED box of a major `source.semitones` above it, or one of the ADR 0328 families), and keep the
    /// notes whose interval above the tonic is in `degrees` — a scale, a pentatonic, or an arpeggio, all
    /// the same box filtered differently. Ascending, with G–B-boundary unisons de-duped (thinner string
    /// kept) so a run never repeats a pitch.
    static func filteredBox(position: Int, root: Int, source: BoxSource, degrees: Set<Int>) -> [FretNote] {
        let familyRoot = (((root + source.semitones) % 12) + 12) % 12
        let inScale = familyBox(source.family, position: position, familyRoot: familyRoot)
            .filter { degrees.contains(degree(of: $0, root: root)) }
            .sorted { lhs, rhs in
                midi(lhs) != midi(rhs) ? midi(lhs) < midi(rhs) : lhs.string < rhs.string
            }
        return dedupingUnisons(inScale)
    }

    /// Keep the run to `octaves` octaves: the whole box for two; for one, its lower octave, or its upper
    /// when the run asks for it (ADR 0338). Measured on the guitar's strings.
    static func trimmed(_ notes: [FretNote], toOctaves octaves: Int,
                        keeping octave: BoxOctave = .lower) -> [FretNote] {
        BoxOctave.trimmed(notes, toOctaves: octaves, keeping: octave, pitch: midi)
    }

    /// Drop the notes below a run's **lowest root**, so an ascent begins on the tonic rather than on
    /// whichever box tone happens to be lowest (2026-07-28). Standard practice for learning a box — the
    /// run then starts and ends on the note the shape is named for — and pure: `notes` ascend, so the
    /// first root found *is* the lowest one, and the result still climbs strictly. A run holding no root
    /// (a one-octave trim can omit it) is returned untouched.
    static func startingAtLowestRoot(_ notes: [FretNote], root: Int) -> [FretNote] {
        guard let start = notes.firstIndex(where: { degree(of: $0, root: root) == 0 }) else { return notes }
        return Array(notes[start...])
    }

    /// Keep a run from its lowest root to its highest (ADR 0421). `notes` ascend, and one with fewer than two roots is
    /// returned untouched: there'd be nowhere to turn round.
    static func rootToRoot(_ notes: [FretNote], root: Int) -> [FretNote] {
        let roots = notes.indices.filter { degree(of: notes[$0], root: root) == 0 }
        guard let first = roots.first, let last = roots.last, first < last else { return notes }
        return Array(notes[first...last])
    }

    /// How many octaves a box holds from its lowest root to its highest: two in two of a scale's five boxes, the most
    /// common one always among them, and one in the other three.
    static func octavesRootToRoot(in notes: [FretNote], root: Int) -> Int {
        let roots = notes.filter { degree(of: $0, root: root) == 0 }.map(midi)
        return ((roots.max() ?? 0) - (roots.min() ?? 0)) / 12
    }

    /// The `position` major box in the key of `majorRoot`, placed on the neck — the box every family
    /// starts from (ADR 0328), unfiltered and in authored order.
    static func placedMajorBox(position: Int, majorRoot: Int) -> [FretNote] {
        let delta = (((majorRoot - referenceRoot) % 12) + 12) % 12
        let placed = CAGEDShape(clampedPosition: position).referenceNotes
            .map { FretNote(string: $0.string, fret: $0.fret + delta) }
        return dropToPlayableRegion(placed)
    }

    /// Slide a transposed box down whole octaves until the hand sits within the first twelve frets, so a
    /// shape stays on the neck and near the nut whatever the key. In G the G shape's leaning note would be
    /// behind the nut; there it is the open-position scale's F♯, on the string below (ADR 0403 D3).
    private static func dropToPlayableRegion(_ notes: [FretNote]) -> [FretNote] {
        let hand = handFret(of: notes)
        guard hand > 11 else { return notes }
        let drop = (hand / 12) * 12
        return notes.map { note in
            let dropped = FretNote(string: note.string, fret: note.fret - drop)
            return dropped.fret < 0 ? moved(dropped, to: dropped.string + 1) : dropped
        }
    }

    /// Drop repeated pitches (a box can voice the same note on neighbouring strings, e.g. across the
    /// G–B boundary); keep the one on the thinner string so a linear run keeps climbing. Assumes the
    /// notes are already ordered by pitch then string.
    private static func dedupingUnisons(_ notes: [FretNote]) -> [FretNote] {
        var result: [FretNote] = []
        for note in notes where midi(note) != result.last.map(midi) {
            result.append(note)
        }
        return result
    }
}
