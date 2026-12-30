import Foundation

/// The keys' two hands on the chords' notes (ADR 0358 D3, ADR 0431 D2): the left plays the bass, and the right moves to the
/// nearest notes of the next chord, together or one at a time. A new chord lets go of the last. The whole chord struck again
/// lets go of what's under it, the right hand alone leaves the bass, and a single note stops only itself, or, low down, the
/// low note before it. Pure: `ChordSchedule` holds one and hands it its notes.
struct KeysHands: Sendable {

    private var held: LoopChord?
    private var bass = KeysVoicing.lowestBass
    /// The right hand's notes, low to high, for the next chord's to move smoothly from.
    private var upper: [Int]?

    /// The right hand by itself, a low note and one of the right hand's, against both hands together.
    static let pluckGain = GuitarStrumming.decibels(1.7)
    static let lowNoteGain = GuitarStrumming.decibels(2.5)
    static let noteGain = GuitarStrumming.decibels(3.4)
    /// The player's own louder strikes.
    static let loudGain = GuitarStrumming.decibels(2.6)
    /// A busy bar's, for every rhythm to be about as loud (ADR 0431 D7).
    static let busyGain = GuitarStrumming.decibels(-2.5)

    /// Whether a bar strikes a chord as often as every beat, or a note as often as every eighth. A note counts half a chord.
    static func isBusy(_ bar: [ChordStrike], eighths: Int) -> Bool {
        bar.reduce(0) { $0 + ($1.stroke.isOneNote ? 1 : 2) } >= eighths
    }

    /// One strike at `start`: what it stops and what it sounds.
    mutating func play(_ strike: ChordStrike, _ chord: LoopChord, at start: Int64, framesPerBeat: Double,
                       notes: inout [ChordSchedule.Note]) {
        let isNew = chord != held
        if isNew {
            let voiced = KeysVoicing.notes(root: chord.pitchClass, quality: chord.quality, after: upper)
            (bass, upper) = (voiced.bass, voiced.upper)
            held = chord
        }
        let struck = keys(strike.stroke, of: chord)
        let isLow = struck.contains(where: KeysVoicing.isLow)
        for index in notes.indices where notes[index].start <= start && notes[index].end > start {
            guard notes[index].voice == .key else { continue }
            let midi = notes[index].midi
            let isUnder = KeysVoicing.isLow(midi) ? isLow : !strike.stroke.isOneNote || struck.contains(midi)
            guard isNew || isUnder else { continue }
            notes[index].end = start
            notes[index].damp = nil
        }
        let end = strike.end(from: start, framesPerBeat: framesPerBeat)
        for midi in struck {
            notes.append(ChordSchedule.Note(midi: midi, start: start, end: end ?? .max, voice: .key,
                                            gain: gain(of: strike)))
        }
    }

    private func keys(_ stroke: ChordStroke, of chord: LoopChord) -> [Int] {
        let upper = upper ?? []
        switch stroke {
        case .strumDown, .strumUp, .mutedDown, .mutedUp: return [bass] + upper
        case .upper, .pluck: return upper
        case .bass: return [bass]
        case .fifth, .alternate: return [KeysVoicing.lowFifth(root: chord.pitchClass, quality: chord.quality)]
        case .middle: return Array(upper.prefix(1))
        case .note(let place):
            // The last of the three is the highest, so a chord of four notes is heard to its top.
            let top = upper.count - 1
            let index = place >= GuitarStrumming.pluckStrings - 1 ? top : min(max(0, place), top)
            return upper.indices.contains(index) ? [upper[index]] : []
        }
    }

    private func gain(of strike: ChordStrike) -> Float {
        let level: Float = switch strike.stroke {
        case .bass, .fifth, .alternate: Self.lowNoteGain
        case .middle, .note: Self.noteGain
        case .pluck: Self.pluckGain
        case .strumDown, .strumUp, .mutedDown, .mutedUp, .upper: 1
        }
        return level * strike.gain * (strike.isLoud ? Self.loudGain : 1)
    }
}
