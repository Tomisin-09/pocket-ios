import Foundation

/// The ceilings on a drill's **own content**: its template's run, chords or strum pattern, and its beat
/// row (ADR 0356 D7).
///
/// ADR 0356 held every number a received file's records carry to the range its editor allows, but
/// left a drill's content to its shape: each template decodes its own, with floors and no ceilings,
/// and some with no floors either. A pass count of a trillion looped a trillion times; a fret near
/// `Int.max` overflowed the first addition it met, which Swift traps on; a beat grouping of
/// `[Int.max, 1]` overflowed the sum that checks it. Here each content type is held to what its editor
/// makes, by the same rule as 0356 D1: **if Red Moon's own editors can't make it, the content can't
/// hold it.**
///
/// **Held where it is read, not where it arrives.** Every decode of a drill's content goes through
/// two places, `Exercise`'s template accessors and `MetronomeSetup.decoding`, and each applies `held`.
/// So a received file, a restored archive and anything already in a store are held alike, and no
/// screen past them sees a number its editor couldn't have made. The stored bytes are left as they
/// are: an editor that saves writes the held value back.
///
/// **Never narrower than an editor.** A value any editor writes passes through unchanged
/// (`DrillContentLimitsTests` pins each preset and default), so a player's own drills never move. A
/// count with no editor ceiling (a drawn run's length) is held to a length no real drill reaches.
enum DrillContentLimits {

    /// The frets a note can sit on: open to the 24th, the top of a real neck.
    static let frets = 0...FretboardRun.maxFret
    /// The fret a shape is anchored on: the first to the top of the neck.
    static let anchorFrets = 1...FretboardRun.maxFret
    /// How far a run's anchor moves per pass or per string, either way. A whole neck at most.
    static let fretShift = -FretboardRun.maxFret...FretboardRun.maxFret
    /// Passes in a climbing run: the editor's ceiling, unchanged since it was set (ADR 0083).
    static let passes = 1...FretboardRun.passCountUICap
    /// The fingers a generated run is laid with, 1 (index) to 4 (little), and how many it may list.
    static let fingers = 1...4
    static let mostFingers = 16
    /// The most strings any instrument's board draws.
    static let mostStrings = Instrument.allCases.map(\.stringCount).max() ?? 6
    /// Notes or strum slots a beat, as the door holds them (ADR 0356 D1).
    static let notesPerBeat = ReceivedPracticeLimits.notesPerBeat
    /// The slots in one cycle of a run or strum pattern: past any real drill, and the length the door's
    /// shape check already allows a list (ADR 0356 D2).
    static let mostSlots = ReceivedPracticeLimits.mostContentItems
    /// A drawn note's length, in twelfths of a beat: a sixteenth's three to a quarter's twelve, and a
    /// finishing rest's one at the least (ADR 0341 D5, D7).
    static let lengthTwelfths = 1...NoteLength.twelfthsPerBeat
    /// A drawn bend, in semitones (ADR 0336 D6).
    static let bendSemitones = 1...3
    /// The beats one chord of a progression holds: the progression editor's stepper.
    static let beatsPerChord = 1...16
    /// The bars one step of a Triads progression holds: the progression builder's ceiling, unchanged since
    /// it was set (ADR 0218).
    static let barsPerStep = 1...ProgressionDraft.maxBars
    /// The chords a progression, or the steps a Triads progression, may have: past any real one.
    static let mostChords = 64
    /// A beat row's beats and groups: the meters offered top out at 12/8, as the door holds them.
    static let beatsInABar = ReceivedPracticeLimits.beatsPerBar

    /// A pitch class, 0 = C … 11 = B, from any whole number.
    static func pitchClass(_ value: Int) -> Int { ((value % 12) + 12) % 12 }
}

// MARK: - The fretboard family

extension FretboardContent {
    /// This content with every number held to its editor's range (ADR 0356 D7).
    var held: FretboardContent {
        switch self {
        case .run(let run): .run(run.held)
        case .scale(let scaleRun): .scale(scaleRun.held)
        case .arpeggio(let arpeggioRun): .arpeggio(arpeggioRun.held)
        case .triads(let triadRun): .triads(triadRun.held)
        case .custom(let drill): .custom(drill.held)
        }
    }
}

extension FretboardRun {
    /// This run with its fingers, anchor, strings, climb and passes held to the run editor's ranges.
    var held: FretboardRun {
        typealias Limits = DrillContentLimits
        var run = self
        run.fingers = fingers.prefix(Limits.mostFingers).map { $0.clamped(to: Limits.fingers) }
        run.baseFret = baseFret.clamped(to: Limits.anchorFrets)
        run.fromString = fromString.clamped(to: 0...(Limits.mostStrings - 1))
        run.toString = toString.clamped(to: 0...(Limits.mostStrings - 1))
        run.notesPerBeat = notesPerBeat.clamped(to: Limits.notesPerBeat)
        run.fretShiftPerPass = fretShiftPerPass.clamped(to: Limits.fretShift)
        run.passCount = passCount.clamped(to: Limits.passes)
        run.fretShiftPerString = fretShiftPerString.clamped(to: Limits.fretShift)
        return run
    }
}

extension ScaleRun {
    /// Its decoder already holds the root, position and octaves; the note rate is the one left.
    var held: ScaleRun {
        var run = self
        run.notesPerBeat = notesPerBeat.clamped(to: DrillContentLimits.notesPerBeat)
        return run
    }
}

extension ArpeggioRun {
    /// Its decoder already holds the root, position and octaves; the note rate is the one left.
    var held: ArpeggioRun {
        var run = self
        run.notesPerBeat = notesPerBeat.clamped(to: DrillContentLimits.notesPerBeat)
        return run
    }
}

extension TriadRun {
    /// Its decoder already holds the tonic, the fret range and the inversion. Left: the note rate, and a
    /// progression's length and each step's bars, which together size the run.
    var held: TriadRun {
        typealias Limits = DrillContentLimits
        var run = self
        run.notesPerBeat = notesPerBeat.clamped(to: Limits.notesPerBeat)
        run.progression = progression.map { progression in
            var held = progression
            held.steps = progression.steps.prefix(Limits.mostChords).map { step in
                var held = step
                held.bars = step.bars.clamped(to: Limits.barsPerStep)
                return held
            }
            return held
        }
        return run
    }
}

extension FretboardDrill {
    /// A drawn run with its rate, strings and notes held, every note on the board it is drawn on. Its
    /// lengths are kept whole or not at all: a list with a length no note or rest has is dropped, and the
    /// run plays the even grid, as `unevenLengths` already does for a list that doesn't fit. Clamped, a
    /// list it ignored could come to be played.
    var held: FretboardDrill {
        typealias Limits = DrillContentLimits
        var drill = self
        drill.notesPerBeat = notesPerBeat.clamped(to: Limits.notesPerBeat)
        drill.stringCount = stringCount.clamped(to: 1...Limits.mostStrings)
        let strings = 0...(drill.stringCount - 1)
        drill.notes = notes.prefix(Limits.mostSlots).map { $0.map { $0.held(on: strings) } }
        drill.lengths = lengths.flatMap { lengths in
            lengths.count <= Limits.mostSlots && lengths.allSatisfy(Limits.lengthTwelfths.contains) ? lengths : nil
        }
        drill.rootPitchClass = rootPitchClass.map(Limits.pitchClass)
        return drill
    }
}

extension FretNote {
    /// This note on one of `strings`, at a fret on the neck, with a bend of a drawable size.
    func held(on strings: ClosedRange<Int>) -> FretNote {
        typealias Limits = DrillContentLimits
        var note = self
        note.string = string.clamped(to: strings)
        note.fret = fret.clamped(to: Limits.frets)
        note.bend = bend.map { $0.clamped(to: Limits.bendSemitones) }
        note.release = release.map { $0.clamped(to: Limits.bendSemitones) }
        return note
    }
}
