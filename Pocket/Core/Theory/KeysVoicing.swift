import Foundation

extension ChordGrip.Quality {
    /// The chord's notes as semitones above its root, in the order they're named: root, third, fifth,
    /// seventh, then any ninth and thirteenth (ADR 0358 D3). Read from each type's name, since the app's
    /// grips are fret shapes, not notes. Altered 7 is ♯5 ♯9, as the grips voice it (ADR 0329).
    var chordTones: [Int] {
        switch self {
        case .major: [0, 4, 7]
        case .minor: [0, 3, 7]
        case .diminished: [0, 3, 6]
        case .augmented: [0, 4, 8]
        case .fifth: [0, 7]
        case .sus2: [0, 2, 7]
        case .sus4: [0, 5, 7]
        case .dom7: [0, 4, 7, 10]
        case .min7: [0, 3, 7, 10]
        case .maj7: [0, 4, 7, 11]
        case .min7flat5: [0, 3, 6, 10]
        case .dim7: [0, 3, 6, 9]
        case .minMaj7: [0, 3, 7, 11]
        case .sixth: [0, 4, 7, 9]
        case .min6: [0, 3, 7, 9]
        case .dom9: [0, 4, 7, 10, 14]
        case .maj9: [0, 4, 7, 11, 14]
        case .min9: [0, 3, 7, 10, 14]
        case .dom13: [0, 4, 7, 10, 14, 21]
        case .dom7flat9: [0, 4, 7, 10, 13]
        case .dom7sharp9: [0, 4, 7, 10, 15]
        case .dom7sharp5: [0, 4, 8, 10]
        case .dom7alt: [0, 4, 8, 10, 15]
        }
    }

    /// A ninth or a thirteenth, whose fifth a pianist leaves out.
    var dropsItsFifth: Bool {
        switch self {
        case .dom9, .maj9, .min9, .dom13: true
        default: false
        }
    }
}

/// How the keys voice a chord (ADR 0358 D3): the way a pianist comps with two hands. The left hand plays
/// the root low, so every change is clear; the right hand moves to the nearest notes of the next chord.
///
/// This is the voicing of the examples Tomisin chose from ("bass and voice-led"), ported as it was
/// rendered: the same ranges, the same order of candidates and the same measure of nearness, so the app
/// plays what was heard. Pure; notes are MIDI numbers.
enum KeysVoicing {

    /// C2: the root sits between C2 and B2.
    static let lowestBass = 36
    /// The lowest of the upper notes sits between G3 and G4.
    static let upperFloor = 55
    static let upperCeiling = 67
    /// A play starts on the voicing centred nearest E♭4.
    static let firstCentre = 63.0
    /// The most upper notes a chord plays.
    static let mostUpperNotes = 4

    /// The root, between C2 and B2.
    static func bass(root: Int) -> Int { lowestBass + pitchClass(root) }

    /// The chord's own fifth in the same octave, the left hand's other note (ADR 0431 D2): flat in a diminished chord, sharp in
    /// an augmented one, and a plain fifth where the chord has none.
    static func lowFifth(root: Int, quality: ChordGrip.Quality) -> Int {
        bass(root: root + (quality.chordTones.first { (6...8).contains($0) } ?? 7))
    }

    /// Whether a note is the left hand's: every one of the right hand's is higher.
    static func isLow(_ midi: Int) -> Bool { midi < lowestBass + 12 }

    /// The pitch classes the right hand plays, in close order: rising from the root within an octave, so
    /// a ninth sits under the third, not above the seventh. A chord of three notes or fewer plays all of
    /// them; a larger one leaves its root to the left hand, and a ninth or thirteenth leaves out its
    /// fifth as well, up to four notes. For triads and sevenths this is the order they're named in, the
    /// order the examples stacked them in.
    static func upperClasses(root: Int, quality: ChordGrip.Quality) -> [Int] {
        let tones = quality.chordTones
        let kept = tones.count > 3
            ? Array(tones.dropFirst().filter { !(quality.dropsItsFifth && $0 == 7) }.prefix(mostUpperNotes))
            : tones
        return kept.map { $0 % 12 }.sorted().map { pitchClass(root + $0) }
    }

    /// Every stack of `classes`, one for each inversion (each turn of the order given) and each place its
    /// lowest note can take between `floor` and `ceiling`: an inversion starting on the pitch class of
    /// both ends comes twice. Each note is the next one up with its pitch class, so classes in close
    /// order give close-position stacks.
    static func closeVoicings(_ classes: [Int], floor: Int = upperFloor, ceiling: Int = upperCeiling) -> [[Int]] {
        var out: [[Int]] = []
        for start in classes.indices {
            let order = Array(classes[start...] + classes[..<start])
            for base in floor...ceiling where pitchClass(base) == order[0] {
                var notes = [base]
                for target in order.dropFirst() {
                    var next = notes[notes.count - 1] + 1
                    while pitchClass(next) != target { next += 1 }
                    notes.append(next)
                }
                out.append(notes)
            }
        }
        return out
    }

    /// The candidate closest to `previous`: the least total movement, note against note in order from
    /// the bottom, with three semitones for each note gained or lost. With nothing before it, the one
    /// centred nearest E♭4. The first of equals wins, as in the examples.
    static func nearest(_ candidates: [[Int]], to previous: [Int]?) -> [Int] {
        var best: [Int] = []
        var bestCost = Double.infinity
        for candidate in candidates {
            let cost = cost(of: candidate, from: previous)
            if cost < bestCost {
                best = candidate
                bestCost = cost
            }
        }
        return best
    }

    private static func cost(of candidate: [Int], from previous: [Int]?) -> Double {
        guard let previous else {
            let mean = Double(candidate.reduce(0, +)) / Double(max(1, candidate.count))
            return abs(mean - firstCentre)
        }
        let moved = zip(candidate.sorted(), previous.sorted()).reduce(0) { $0 + abs($1.0 - $1.1) }
        return Double(moved + abs(candidate.count - previous.count) * 3)
    }

    /// The right hand's notes for a chord, after `previous` (the last chord's right hand, `nil` at the
    /// start of a play).
    static func upper(root: Int, quality: ChordGrip.Quality, after previous: [Int]?) -> [Int] {
        nearest(closeVoicings(upperClasses(root: root, quality: quality)), to: previous)
    }

    /// The chord as the keys play it: the root low, then the right hand.
    static func notes(root: Int, quality: ChordGrip.Quality, after previous: [Int]?) -> (bass: Int, upper: [Int]) {
        (bass(root: root), upper(root: root, quality: quality, after: previous))
    }

    static func pitchClass(_ value: Int) -> Int { ((value % 12) + 12) % 12 }
}
