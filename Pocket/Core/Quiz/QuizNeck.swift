import Foundation

/// The neck the quizzes' notes sit on (ADR 0378 D6): the strings' open notes, the highest string first as
/// everywhere in the app, and frets 0 to 12, which keeps the guitar inside its recording, E2 to E5. Its
/// rules read the strings' open notes rather than knowing the guitar's, so a bass is another value of
/// this, not other rules (D12).
struct QuizNeck: Equatable, Sendable {
    /// High string first.
    let openMidi: [Int]
    /// How far above its own notes the recorded guitar plays this neck: nothing for the guitar, an octave
    /// for a bass, whose strings are the guitar's four lowest an octave down (D12).
    let playedUp: Int

    init(openMidi: [Int], playedUp: Int = 0) {
        self.openMidi = openMidi
        self.playedUp = playedUp
    }

    static let guitar = QuizNeck(openMidi: ChordVoicing.openMidi)
    static let bass = QuizNeck(openMidi: Instrument.bass.engineOpenMidi, playedUp: 12)
    static let frets = 0...12

    /// The neck a player of `instrument` sees.
    static func of(_ instrument: Instrument) -> QuizNeck {
        switch instrument {
        case .guitar: .guitar
        case .bass: .bass
        }
    }

    var strings: Range<Int> { openMidi.indices }

    /// The guitar's spot that plays `spot`: the same fret, on the guitar string tuned to this string's
    /// open note raised by `playedUp`. The guitar's own spots play as they are.
    func played(_ spot: NeckSpot) -> NeckSpot {
        guard strings.contains(spot.string),
              let string = ChordVoicing.openMidi.firstIndex(of: openMidi[spot.string] + playedUp) else { return spot }
        return NeckSpot(string: string, fret: spot.fret)
    }

    /// The spot on this neck that the guitar's `guitarSpot` plays: the inverse of `played(_:)`. `nil` where
    /// no string of this neck is played on that guitar string.
    func spot(playedAt guitarSpot: NeckSpot) -> NeckSpot? {
        guard ChordVoicing.openMidi.indices.contains(guitarSpot.string),
              let string = openMidi.firstIndex(of: ChordVoicing.openMidi[guitarSpot.string] - playedUp) else {
            return nil
        }
        return NeckSpot(string: string, fret: guitarSpot.fret)
    }

    /// The note a spot sounds, in MIDI; `nil` off the strings or past the 12th fret.
    func midi(_ spot: NeckSpot) -> Int? {
        guard strings.contains(spot.string), Self.frets.contains(spot.fret) else { return nil }
        return openMidi[spot.string] + spot.fret
    }

    /// Where `string` sounds `midi`; `nil` when that's not between its open note and its 12th fret.
    func spot(of midi: Int, on string: Int) -> NeckSpot? {
        guard strings.contains(string) else { return nil }
        let spot = NeckSpot(string: string, fret: midi - openMidi[string])
        return Self.frets.contains(spot.fret) ? spot : nil
    }

    /// Every place a pitch class is, from the open strings to the 12th fret: low string first, each from the nut.
    func places(of pitchClass: Int) -> [NeckSpot] {
        strings.reversed().flatMap { string in
            Self.frets.map { NeckSpot(string: string, fret: $0) }.filter { (midi($0) ?? -1) % 12 == pitchClass }
        }
    }

    /// Where a note goes beside `other`: on another string, as near its fret as it can be, then on the
    /// higher string.
    func spot(of midi: Int, beside other: NeckSpot) -> NeckSpot? {
        strings.filter { $0 != other.string }
            .compactMap { spot(of: midi, on: $0) }
            .min { (abs($0.fret - other.fret), $0.string) < (abs($1.fret - other.fret), $1.string) }
    }

    /// Two notes as a hand plays them: the lower on a lower string, as few frets apart as they can be, then
    /// as near the nut. `nil` when no two strings hold them.
    func pair(lower: Int, upper: Int) -> (lower: NeckSpot, upper: NeckSpot)? {
        let pairs = strings.flatMap { low in
            strings.filter { $0 < low }.compactMap { high -> (lower: NeckSpot, upper: NeckSpot)? in
                guard let bottom = spot(of: lower, on: low), let top = spot(of: upper, on: high) else { return nil }
                return (bottom, top)
            }
        }
        return pairs.min { first, second in
            (abs(first.lower.fret - first.upper.fret), max(first.lower.fret, first.upper.fret), first.lower.string)
                < (abs(second.lower.fret - second.upper.fret), max(second.lower.fret, second.upper.fret),
                   second.lower.string)
        }
    }

    /// Whether going from one string to the other crosses a pair of neighbouring strings that aren't a 4th
    /// apart: on the guitar, the G and B, where a shape shifts a fret (D4's explanation for Two notes).
    func crossesTheOddStep(_ first: Int, _ second: Int) -> Bool {
        let high = min(first, second), low = max(first, second)
        guard strings.contains(high), strings.contains(low) else { return false }
        return (high..<low).contains { openMidi[$0] - openMidi[$0 + 1] != 5 }
    }
}

/// A neck question keeps the instrument it was asked on, so a missed one comes back on the same neck
/// (ADR 0378 D5, D12). Kept by its raw value, which never changes.
extension Instrument: Codable {}
