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

    /// A scale over its root (ADR 0404 D6): the root's second strike, the climb's start, each note this long after
    /// the one below it, and the next scale's start.
    static let rootAgain = 1.2
    static let climbAfterRoot = 0.35
    static let climbGap = 0.3
    static let nextScale = 3.4
    /// A whole shape, low to high: each note this long after the one below it.
    static let shapeGap = 0.22
    /// A scale over an organ (ADR 0418 D4) starts this long after the organ begins to come in.
    static let climbAfterDrone = 0.5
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

    /// A scale climbing an octave, over its root an octave below, struck twice: how Make the mode plays each of its two.
    static func scale(_ scale: GuitarScale, root: Int) -> GuitarPhrase {
        guard let line = climb(scale, root: root) else { return GuitarPhrase() }
        let held = GuitarPhrase.note(line.root)
        return held.then(held, after: rootAgain).at(level: 0.75)
            .then(GuitarPhrase.line(line.climb, every: climbGap).at(level: 0.9), after: climbAfterRoot)
    }

    /// A scale, then a mode on the same root: what Make the mode plays.
    static func scale(_ scale: GuitarScale, thenMode mode: GuitarScale, root: Int) -> GuitarPhrase {
        let lowE = ChordVoicing.openMidi.count - 1
        return Self.scale(scale, root: root).then(.lettingGo(Array(0..<lowE)), after: nextScale)
            .then(Self.scale(mode, root: root), after: nextScale)
    }

    /// The same climb over an organ, which holds the root until the last note is let go (ADR 0418 D4): what Which scale?
    /// plays, and its guide.
    static func scaleOverADrone(_ scale: GuitarScale, root: Int) -> GuitarPhrase {
        guard let notes = climb(scale, root: root)?.climb, let top = notes.last.flatMap(GuitarPhrase.midi) else {
            return GuitarPhrase()
        }
        let phrase = GuitarPhrase().then(.line(notes, every: climbGap).at(level: 0.9), after: climbAfterDrone)
        return phrase.over(drone: root, for: phrase.lastPick + QuizGuitarScore.ringSeconds(midi: top))
    }

    /// The major scale from E3 to E4, to count up to an interval (ADR 0418 D3).
    static var oneToEight: GuitarPhrase { .line(climb(.major, root: 4)?.climb ?? [], every: countingGap) }

    /// The root on the low E string, and the eight notes that climb from an octave above it: in the scale's most
    /// common shape, or where that hasn't all eight between the nut and the 12th fret, or takes one of them on the
    /// low E string and cuts off the root it climbs over, the first of its others that will do. `nil` where none
    /// will, which is nowhere for major and its modes.
    static func climb(_ scale: GuitarScale, root: Int) -> (root: NeckSpot, climb: [NeckSpot])? {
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
                return (low, climb)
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
