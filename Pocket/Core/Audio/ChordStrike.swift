import Foundation

/// What one strike plays of its chord (ADR 0362 D4, ADR 0431 D1). The guitar turns it into strings (`GuitarStrumming`) and
/// the keys into notes (`KeysHands`).
enum ChordStroke: Equatable, Sendable {
    /// The whole chord: a down-strum, or both hands.
    case strumDown
    /// An up-strum, across the top three strings. The keys play the whole chord.
    case strumUp
    /// The guitar's muted strums, which nothing offers yet (ADR 0362 D7).
    case mutedDown, mutedUp
    /// The chord without its lowest note.
    case upper
    /// Its top three notes together. The keys play the whole right hand.
    case pluck
    /// Its lowest note.
    case bass
    /// The bass's answer: the next string up, or the chord's fifth low on the keys.
    case fifth
    /// Travis's answer: the next string up from the low E, and from any other the bass again.
    case alternate
    /// The string Travis's thumb comes back to between the two.
    case middle
    /// One of its top three notes, 0 the lowest of them.
    case note(Int)

    var isMuted: Bool { self == .mutedDown || self == .mutedUp }

    /// One note, not a few together.
    var isOneNote: Bool {
        switch self {
        case .bass, .fifth, .alternate, .middle, .note: true
        case .strumDown, .strumUp, .mutedDown, .mutedUp, .upper, .pluck: false
        }
    }
}

/// One strike of a chord rhythm (ADR 0431 D1): where in its bar it falls, what it plays, how long it sounds and how hard it's
/// struck. A strum, a pattern and the player's own rhythm are each a bar of these, and both sounds play them. Pure.
struct ChordStrike: Equatable, Sendable {
    /// The beat of the bar it falls in, 0 for the first.
    let beat: Int
    /// How many fourths of that beat on: 2 is the *and*.
    let fourth: Int
    let stroke: ChordStroke
    /// How many beats it sounds for; `nil` rings until something stops it.
    let beats: Double?
    /// The guitar's harder pick, or the keys a little louder.
    let isLoud: Bool
    /// Its level against the same strike in another rhythm.
    var gain: Float = 1

    /// `place`: where it falls in beats from the downbeat, on a fourth of one. 1.5 is the *and* of 2.
    init(_ place: Double, _ stroke: ChordStroke, for beats: Double? = nil, loud: Bool = false) {
        beat = Int(place)
        fourth = Int((place - Double(Int(place))) * 4)
        self.stroke = stroke
        self.beats = beats
        isLoud = loud
    }

    /// Where it falls, in beats from the downbeat.
    var place: Double { Double(beat) + Double(fourth) / 4 }

    /// Where it ends, struck at `start`; `nil` rings.
    func end(from start: Int64, framesPerBeat: Double) -> Int64? {
        beats.map { start + Int64(($0 * framesPerBeat).rounded()) }
    }
}

extension StrumPattern {
    /// Its slots as strikes. An accented one is loud.
    var strikes: [ChordStrike] {
        slots.enumerated().compactMap { index, slot in
            let isOnTheBeat = index % slotsPerBeat == 0
            return GuitarStrumming.stroke(slot, onAnd: !isOnTheBeat).map {
                ChordStrike(beatOffset(ofSlot: index), $0, loud: slot.accented)
            }
        }
    }
}
