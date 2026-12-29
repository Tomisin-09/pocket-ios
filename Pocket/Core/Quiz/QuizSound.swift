import Foundation

/// How each kind of question sounds (ADR 0378 D6), with the mockup's timings, as Tomisin heard them on the
/// phone on 2026-12-18 (slice 1). The Debug screen plays these too, so what was heard there is what a quiz
/// plays.
enum QuizSound {
    /// Triads: each note this long after the one below it, low to high…
    static let arpeggioGap = 0.35
    /// …and the three together this far in.
    static let chordAfterArpeggio = 1.3
    /// Chord tones: the ringed note this long after the strum.
    static let noteAfterChord = 1.1
    /// Find the note, every place: each place this long after the one below it (ADR 0379 D4).
    static let placesGap = 0.3
    /// Which chord?, picked: each string this long after the one below it (ADR 0379 D5)…
    static let pickGap = 0.26
    /// …and, picked then strummed, the strum this long after the last string picked.
    static let strumAfterPicks = 0.35

    /// A scale over its root (ADR 0404 D6): each note this long after the one below it, and the next scale this long after
    /// the last, first note to first note.
    static let climbGap = 0.3
    static let nextScale = 3.4
    /// A whole shape, low to high: each note this long after the one below it.
    static let shapeGap = 0.22
    /// A scale over an organ (ADR 0418 D4) starts this long after the organ begins to come in.
    static let climbAfterDrone = 0.5
    /// Make the mode: when the mode's first note is picked, which is when its guide moves the note.
    static let modeStarts = climbAfterDrone + nextScale
    /// The same from major, a note found: where it goes, this long after where it was (ADR 0422 D2).
    static let noteMoves = 0.35
    /// The scale to count up to in Hear the gap's guide is slow enough to sing: each note this long after the last.
    static let countingGap = 0.42

    /// Two notes: the first, then the second, then the two together.
    static func twoNotes(_ first: NeckSpot, _ second: NeckSpot) -> GuitarPhrase {
        GuitarPhrase.interval(first, second)
            .then(.interval(first, second, together: true), after: 2 * GuitarPhrase.intervalGap)
    }

    /// Places on a neck one after the other, low to high: Find the note's every place.
    static func lowToHigh(_ spots: [NeckSpot], on neck: QuizNeck) -> GuitarPhrase {
        spots.sorted { (neck.midi($0) ?? 0) < (neck.midi($1) ?? 0) }.enumerated()
            .reduce(GuitarPhrase()) { phrase, step in
                phrase.then(.note(neck.played(step.element)), after: Double(step.offset) * placesGap)
            }
    }

    /// A chord's notes one at a time, low string to high, then strummed together.
    static func arpeggioThenChord(_ spots: [NeckSpot]) -> GuitarPhrase {
        let rising = spots.sorted { $0.string > $1.string }
        return rising.enumerated()
            .reduce(GuitarPhrase()) { phrase, step in
                phrase.then(.note(step.element), after: Double(step.offset) * arpeggioGap)
            }
            .then(.shape(frets(of: spots)), after: chordAfterArpeggio)
    }

    /// A chord as Which chord? plays it (ADR 0379 D5): strummed; picked a string at a time, low to high; or
    /// picked and then strummed.
    static func chord(_ frets: [Int?], plays: ChordPlays) -> GuitarPhrase {
        let rising = frets.indices.reversed().compactMap { string in
            frets[string].map { NeckSpot(string: string, fret: $0) }
        }
        let picked = rising.enumerated().reduce(GuitarPhrase()) { phrase, step in
            phrase.then(.note(step.element), after: Double(step.offset) * pickGap)
        }
        switch plays {
        case .strummed: return .shape(frets)
        case .picked: return picked
        case .both: return picked.then(.shape(frets), after: Double(rising.count) * pickGap + strumAfterPicks)
        }
    }

    /// A scale climbing an octave over an organ, which holds the root until the last note is let go (ADR 0418 D4): what
    /// Which scale? plays, and its guide.
    static func scaleOverADrone(_ scale: GuitarScale, root: Int) -> GuitarPhrase {
        overADrone(climb(scale, root: root) ?? [], every: climbGap, root: root)
    }

    /// A whole shape from the bottom to the top, over the same organ: what Finish the scale plays, and its guide (ADR
    /// 0422 D4).
    static func shape(_ notes: [NeckSpot], root: Int, on neck: QuizNeck) -> GuitarPhrase {
        overADrone(notes.map(neck.played), every: shapeGap, root: root)
    }

    private static func overADrone(_ notes: [NeckSpot], every gap: Double, root: Int) -> GuitarPhrase {
        guard let top = notes.last.flatMap(GuitarPhrase.midi) else { return GuitarPhrase() }
        let phrase = GuitarPhrase().then(.line(notes, every: gap).at(level: 0.9), after: climbAfterDrone)
        return phrase.over(drone: root, for: phrase.lastPick + QuizGuitarScore.ringSeconds(midi: top))
    }

    /// A scale, then a mode on the same root, over one organ that holds on from the first to the second (ADR 0418 D7): what
    /// Make the mode plays. The scale's last note rings until the mode's first.
    static func scale(_ scale: GuitarScale, thenMode mode: GuitarScale, root: Int) -> GuitarPhrase {
        let first = scaleOverADrone(scale, root: root), second = scaleOverADrone(mode, root: root)
        guard let opens = second.picks.first?.spot, let held = second.drone else { return first }
        let others = ChordVoicing.openMidi.indices.filter { $0 != opens.string }
        return first.then(.lettingGo(others), after: modeStarts).then(second, after: nextScale)
            .over(drone: root, for: nextScale + held.seconds)
    }

    /// The major scale from E3 to E4, to count up to an interval (ADR 0418 D3).
    static var oneToEight: GuitarPhrase { .line(climb(.major, root: 4) ?? [], every: countingGap) }

    /// The eight notes that climb from an octave above the root's lowest place on the low E string: in the scale's most
    /// common shape, or where that hasn't all eight between the nut and the 12th fret, or takes one of them on the low E
    /// string (which the root was plucked on, before the organ held it), the first of its others that will do. `nil`
    /// where none will, which is nowhere for major and its modes.
    static func climb(_ scale: GuitarScale, root: Int) -> [NeckSpot]? {
        let neck = QuizNeck.guitar
        let low = NeckSpot(string: neck.strings.upperBound - 1, fret: (root - neck.openMidi[5] % 12 + 12) % 12)
        guard let bottom = neck.midi(low) else { return nil }
        let shapes = [ScaleShape.mostCommon(scale, root: root)]
            + (1...scale.positionCount).map { ScaleShape(root: root, scale: scale, position: $0) }
        for shape in shapes {
            let climb = shape.notes(on: neck).filter { spot in
                neck.midi(spot).map { (bottom + 12...bottom + 24).contains($0) } ?? false
            }
            if climb.count == scale.intervals.count + 1, !climb.contains(where: { $0.string == low.string }) {
                return climb
            }
        }
        return nil
    }

    /// A chord strummed, then one of its notes.
    static func chordThenNote(_ frets: [Int?], _ note: NeckSpot) -> GuitarPhrase {
        GuitarPhrase.shape(frets).then(.note(note), after: noteAfterChord)
    }

    /// The same, the chord given as the spots it's played at: what a Triads tile plays.
    static func chordThenNote(_ spots: [NeckSpot], _ note: NeckSpot) -> GuitarPhrase {
        chordThenNote(frets(of: spots), note)
    }

    /// Spots as a shape: each string's fret, high e first, `nil` where no spot is on the string.
    private static func frets(of spots: [NeckSpot]) -> [Int?] {
        ChordVoicing.openMidi.indices.map { string in spots.first { $0.string == string }?.fret }
    }

    /// A progression in a key, each chord as the band voices it.
    static func progression(_ steps: [ProgressionStep], in key: ProgressionKey) -> GuitarPhrase {
        GuitarPhrase.progression(roots: steps.map { (root: key.rootPitchClass(of: $0), quality: $0.quality) })
    }
}
