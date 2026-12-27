import Foundation

/// **A drill's notes as its run plays them** (ADR 0416): each slot where it falls in the drill's own beats, with the
/// strings picked there on the recorded guitar. The board lights the same slots at the same moments
/// (`FretboardDrill.activeNoteIndex(atBeat:)`), and the line goes round when the board does.
///
/// It reads a slot as **Hear** does (`GuitarPhrase.drill`): a tie holds the note before it on, a rest lets everything go,
/// a slot's notes are strummed down, the lowest string first, and a bend sounds where it lands.
///
/// Counted in whole parts of a beat, so a run of any length comes round exactly where it should however long it plays.
/// Pure: `DrillNotesSchedule` puts it on the click's timeline.
struct DrillLine: Equatable, Sendable {

    /// What the hands do at one slot.
    struct Step: Equatable, Sendable {
        /// Where the slot begins, in parts of a beat from the drill's first.
        let start: Int
        /// A tie: what's sounding sounds on, and nothing is picked.
        var holds = false
        /// The strings picked, in the order the pick crosses them. Empty for a rest.
        var picks: [NeckSpot] = []
    }

    /// The parts a beat is counted in: the drill's notes to a beat, or twelfths where each has a length of its own.
    let partsPerBeat: Int
    /// Once through, in those parts.
    let length: Int
    let steps: [Step]
    /// Whether the click's swing reaches its notes (`FretboardDrill.takesSwing`).
    let takesSwing: Bool

    /// `nil` for a drill with nothing to play: one on another neck than the guitar's, as Hear has none, or all rests.
    init?(_ drill: FretboardDrill) {
        guard drill.editorOpenMidi == FretboardDrill.guitarOpenMidi, drill.noteCount > 0 else { return nil }
        let lengths = drill.unevenLengths
        partsPerBeat = lengths == nil ? max(1, drill.notesPerBeat) : NoteLength.twelfthsPerBeat
        var steps: [Step] = []
        var start = 0
        var before: FretNote?
        for index in drill.notes.indices {
            let notes = drill.sounding(at: index)
            let alone = notes.count == 1 ? notes.first : nil
            let holds = alone?.tied == true && before != nil && before?.position == alone?.position
            let picks = holds ? [] : GuitarPhrase.crossed(notes.map(GuitarPhrase.landing))
            steps.append(Step(start: start, holds: holds, picks: picks))
            before = alone
            start += lengths?[index] ?? 1
        }
        guard start > 0, steps.contains(where: { !$0.picks.isEmpty }) else { return nil }
        length = start
        self.steps = steps
        takesSwing = drill.takesSwing
    }

    /// A slot that begins inside a beat, and which part of the beat it begins on.
    struct Placed: Equatable, Sendable {
        let part: Int
        let step: Step
    }

    /// The slots that begin inside the run's beat `beat`, counted from its first at 0, in order. A drill that doesn't
    /// come round on a beat starts again part-way through one, so a beat can hold the end of one pass and the start of
    /// the next.
    func steps(inBeat beat: Int) -> [Placed] {
        guard beat >= 0 else { return [] }
        let opens = beat * partsPerBeat
        var placed: [Placed] = []
        var pass = (opens / length) * length
        while pass < opens + partsPerBeat {
            for step in steps where pass + step.start >= opens && pass + step.start < opens + partsPerBeat {
                placed.append(Placed(part: pass + step.start - opens, step: step))
            }
            pass += length
        }
        return placed
    }
}

extension FretboardDrill {
    /// Whether the click's swing reaches its notes (ADR 0416 D3): each begins on a beat, a half or a quarter of one. A
    /// drill with a triplet anywhere in it plays, and lights, straight.
    var takesSwing: Bool {
        guard let lengths = unevenLengths else { return 4 % max(1, notesPerBeat) == 0 }
        return lengths.allSatisfy { $0 * 4 % NoteLength.twelfthsPerBeat == 0 }
    }
}

extension MetronomeTimeline.Beat {
    /// Where `part` of `parts` equal parts of the beat falls. `swung`, a half is the click's own *and*, late as its
    /// eighths are, and a quarter falls between, late where the click plays sixteenths, as a groove's do (ADR 0390 D2).
    func sample(ofPart part: Int, of parts: Int, swung: Bool) -> Int64 {
        guard part > 0, parts > 0 else { return sample }
        let even = sample + Int64((Double(part) / Double(parts) * framesPerBeat).rounded())
        guard swung, part * 4 % parts == 0 else { return even }
        let half = Double(andSample - sample)
        let split = ticksPerBeat % 4 == 0 ? swing : 0.5
        switch part * 4 / parts {
        case 1: return sample + Int64((split * half).rounded())
        case 2: return andSample
        case 3: return andSample + Int64((split * (framesPerBeat - half)).rounded())
        default: return even
        }
    }
}
