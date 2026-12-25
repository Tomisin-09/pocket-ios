import Foundation

/// A note's place in a scale (ADR 0404 D6): its number, and whether it's a fret below or above the major
/// scale's. A Lydian 4th is ♯4 and never ♭5, since the scale has a 5th of its own.
struct ScaleDegree: Equatable, Hashable, Sendable {
    /// 1 to 7.
    let number: Int
    /// Frets from the major scale's note of the same number: -1 for a flat, 1 for a sharp.
    let shift: Int

    /// Semitones above the root.
    var semitones: Int { NoteOptions.majorScale[number - 1] + shift }

    /// As a dot is marked: R, ♭3, ♯4, 5.
    var mark: String { number == 1 ? "R" : (shift == 0 ? "" : (shift < 0 ? "♭" : "♯")) + "\(number)" }

    /// A scale's degrees, rising. A scale of seven has one of each number; a pentatonic takes the numbers its
    /// notes have in the major and the minor scale.
    static func of(_ scale: GuitarScale) -> [ScaleDegree] {
        let intervals = scale.intervals
        let numbers = intervals.count == 7 ? Array(1...7) : intervals.map { [1, 2, 2, 3, 3, 4, 5, 5, 6, 6, 7, 7][$0] }
        return zip(numbers, intervals).map { ScaleDegree(number: $0, shift: $1 - NoteOptions.majorScale[$0 - 1]) }
    }
}

/// A key's letters (ADR 0404 D6): its tonic's, and each degree on the next one along, so a scale names every
/// note once and two scales on one root agree.
struct ScaleSpelling: Equatable, Sendable {
    /// 0 is C.
    private let letter: Int
    private let shift: Int

    private static let letters = Array("CDEFGAB")

    /// The spelling of a root under which all of these scales' notes have plain names: no double sharps or
    /// flats, and no E♯, B♯, C♭ or F♭. Where both a sharp and a flat tonic do, the one with fewer sharps and
    /// flats, then the player's. `nil` where neither does.
    static func plain(root: Int, for scales: [GuitarScale], preference: NoteSpelling = .default) -> ScaleSpelling? {
        let degrees = scales.flatMap(ScaleDegree.of)
        let spelled = tonics(of: root, preference: preference).compactMap { tonic -> (ScaleSpelling, marks: Int)? in
            let shifts = degrees.map(tonic.shift(of:))
            let isPlain = zip(degrees, shifts).allSatisfy { degree, shift in
                shift == 0 || (abs(shift) == 1 && !NoteOptions.majorScale.contains((root + degree.semitones) % 12))
            }
            return isPlain ? (tonic, shifts.filter { $0 != 0 }.count) : nil
        }
        return spelled.min { $0.marks < $1.marks }?.0
    }

    /// A root's own name for one scale: the plain one where there is one, otherwise the player's.
    static func rootName(_ root: Int, for scale: GuitarScale, preference: NoteSpelling) -> String {
        plain(root: root, for: [scale], preference: preference)?.name(ScaleDegree(number: 1, shift: 0))
            ?? preference.name(pitchClass: root)
    }

    /// A degree's name: "F♯".
    func name(_ degree: ScaleDegree) -> String {
        let shift = shift(of: degree)
        let sign = shift == 0 ? "" : String(repeating: shift < 0 ? "♭" : "♯", count: abs(shift))
        return String(Self.letters[(letter + degree.number - 1) % 7]) + sign
    }

    /// The ways a root can be named, the player's first: one for a natural, two for the rest.
    private static func tonics(of root: Int, preference: NoteSpelling) -> [ScaleSpelling] {
        if let letter = NoteOptions.majorScale.firstIndex(of: root) { return [ScaleSpelling(letter: letter, shift: 0)] }
        return (preference == .flats ? [-1, 1] : [1, -1]).compactMap { shift in
            NoteOptions.majorScale.firstIndex(of: (root - shift + 12) % 12)
                .map { ScaleSpelling(letter: $0, shift: shift) }
        }
    }

    /// How many frets a degree's note is from its letter's natural.
    private func shift(of degree: ScaleDegree) -> Int {
        let place = letter + degree.number - 1
        let natural = NoteOptions.majorScale[place % 7] + 12 * (place / 7)
        return NoteOptions.majorScale[letter] + shift + degree.semitones - natural
    }
}
