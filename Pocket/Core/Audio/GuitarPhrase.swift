import Foundation

/// What the quizzes' guitar plays (ADR 0378 D6): strings picked at frets, each so far into the phrase, on
/// the recorded guitar. A note plays at its string and fret. An interval plays its two notes one after the
/// other, or together. A chord plays the shape the question shows, strummed down, low to high, 11 ms a
/// string, and a progression plays each chord as the band voices it (ADR 0362 D3, D4). Phrases join with
/// `then`, so a question's sound is built from these. An exercise editor's **Hear** plays a drill
/// (`drill(_:bpm:)`, ADR 0381), each note held for as long as it's written.
///
/// **Every phrase is about as loud as one note.** Strings picked together share a note's power, so a strum
/// of six strings plays each at a sixth of it, and a round that goes from a note to a chord doesn't jump in
/// level. Every note alone is as loud as the next (`QuizGuitarScore.noteLoudness`).
///
/// Pure: `QuizGuitarScore` puts a phrase on the player's timeline.
struct GuitarPhrase: Equatable, Sendable {

    /// A string picked at a fret, `time` seconds into the phrase, at `share` of a lone note's level: each of n
    /// strings picked together plays at 1/√n, so between them they carry one note's power.
    struct Pick: Equatable, Sendable {
        let spot: NeckSpot
        let time: Double
        let share: Float
        /// Rings on until a lift or the string struck again stops it, as a drill's note does for its written
        /// length (ADR 0381), not for its pitch's time (`QuizGuitarScore.ringSeconds(midi:)`).
        var held = false
    }

    /// The fretting hand letting go: these strings stop at `time`, as a new chord's strum stops the strings it
    /// leaves out (ADR 0362 D4).
    struct Lift: Equatable, Sendable {
        let strings: [Int]
        let time: Double
    }

    /// An organ holding one note under the phrase (ADR 0418 D4), from its start until `seconds` into it, when it fades.
    struct Drone: Equatable, Sendable {
        let pitchClass: Int
        let seconds: Double
    }

    private(set) var picks: [Pick] = []
    private(set) var lifts: [Lift] = []
    private(set) var drone: Drone?

    /// One note, then the other this long after it: an interval one after the other, as the mockup played it.
    static let intervalGap = 0.8
    /// How long each chord of a progression lasts before the next is strummed, as the mockup played it.
    static let chordSeconds = 1.15

    /// The note a spot sounds in standard tuning, in MIDI; `nil` for a string the guitar doesn't have.
    static func midi(_ spot: NeckSpot) -> Int? {
        ChordVoicing.openMidi.indices.contains(spot.string) ? ChordVoicing.openMidi[spot.string] + spot.fret : nil
    }

    /// When the last string is picked, in seconds from the start.
    var lastPick: Double { picks.map(\.time).max() ?? 0 }

    // MARK: - Phrases

    /// One note, picked alone.
    static func note(_ spot: NeckSpot) -> GuitarPhrase {
        GuitarPhrase(picks: [Pick(spot: spot, time: 0, share: 1)])
    }

    /// Two notes: the first, then the second `intervalGap` later, the first letting go as the second is
    /// picked, so one after the other never sounds like the two together; or together, picked as a
    /// down-strum crosses them, the lower string first. Two notes on one string can't sound together: the
    /// second stops the first, as a string struck again does.
    static func interval(_ first: NeckSpot, _ second: NeckSpot, together: Bool = false) -> GuitarPhrase {
        guard together else {
            let lifts = first.string == second.string ? [] : [Lift(strings: [first.string], time: intervalGap)]
            return GuitarPhrase(picks: [Pick(spot: first, time: 0, share: 1),
                                        Pick(spot: second, time: intervalGap, share: 1)],
                                lifts: lifts)
        }
        return strum([first, second])
    }

    /// A shape, its frets high e first (`nil` where a string is left out), strummed down: low to high,
    /// `GuitarStrumming.downGap` apart.
    static func shape(_ frets: [Int?]) -> GuitarPhrase {
        strum(frets.enumerated().compactMap { string, fret in fret.map { NeckSpot(string: string, fret: $0) } })
    }

    /// A chord as the band voices it: an open shape where one fits, otherwise the lowest grip (ADR 0362 D3).
    static func chord(root: Int, quality: ChordGrip.Quality) -> GuitarPhrase {
        shape(ProgressionResolver.shape(root: root, quality: quality).frets)
    }

    /// Chords one after another, each as the band voices it, strummed down and lasting `seconds`. Each
    /// new chord's strum stops the strings it leaves out, as the band's does.
    static func progression(_ chords: [LoopChord], every seconds: Double = chordSeconds) -> GuitarPhrase {
        progression(roots: chords.map { (root: $0.pitchClass, quality: $0.quality) }, every: seconds)
    }

    /// The same, each chord given by its root's pitch class and its quality, as a quiz's progression in a key
    /// gives them.
    static func progression(roots chords: [(root: Int, quality: ChordGrip.Quality)],
                            every seconds: Double = chordSeconds) -> GuitarPhrase {
        shapes(chords.map { ProgressionResolver.shape(root: $0.root, quality: $0.quality).frets }, every: seconds)
    }

    /// Shapes strummed one after another, each as it's drawn, as a chord exercise's Hear plays its chords
    /// (ADR 0414 D3): frets high e first, `nil` where a string is left out.
    static func shapes(_ shapes: [[Int?]], every seconds: Double = chordSeconds) -> GuitarPhrase {
        var phrase = GuitarPhrase()
        for (index, frets) in shapes.enumerated() {
            let strum = shape(frets)
            let downbeat = Double(index) * seconds
            let sounding = Set(strum.picks.map(\.spot.string))
            let leftOut = ChordVoicing.openMidi.indices.filter { !sounding.contains($0) }
            if index > 0, !leftOut.isEmpty {
                phrase.lifts.append(Lift(strings: leftOut, time: downbeat))
            }
            phrase = phrase.then(strum, after: downbeat)
        }
        return phrase
    }

    /// This phrase, then `next` from `seconds` in. What this one left ringing rings on, unless `next`
    /// strikes its string again or lets it go.
    func then(_ next: GuitarPhrase, after seconds: Double) -> GuitarPhrase {
        var joined = self
        joined.picks += next.picks.map {
            Pick(spot: $0.spot, time: $0.time + seconds, share: $0.share, held: $0.held)
        }
        joined.lifts += next.lifts.map { Lift(strings: $0.strings, time: $0.time + seconds) }
        return joined
    }

    /// The same over an organ holding `pitchClass` for `seconds`. A phrase joined on by `then` leaves it as it is.
    func over(drone pitchClass: Int, for seconds: Double) -> GuitarPhrase {
        var held = self
        held.drone = Drone(pitchClass: pitchClass, seconds: seconds)
        return held
    }

    // MARK: - A scale, as the scale puzzles play it (ADR 0404)

    /// Notes one after another, `gap` apart, each letting go as the next is picked, so a scale climbs as a line
    /// and never rings into a chord. The last rings on.
    static func line(_ spots: [NeckSpot], every gap: Double) -> GuitarPhrase {
        var phrase = GuitarPhrase()
        for (index, spot) in spots.enumerated() {
            let time = Double(index) * gap
            if index > 0, spots[index - 1].string != spot.string {
                phrase.lifts.append(Lift(strings: [spots[index - 1].string], time: time))
            }
            phrase = phrase.then(note(spot), after: time)
        }
        return phrase
    }

    /// The same, each pick at `level` of what it was: a root held under a scale, softer than the scale over it.
    func at(level: Float) -> GuitarPhrase {
        GuitarPhrase(picks: picks.map { Pick(spot: $0.spot, time: $0.time, share: $0.share * level, held: $0.held) },
                     lifts: lifts, drone: drone)
    }

    /// Nothing picked, these strings let go.
    static func lettingGo(_ strings: [Int]) -> GuitarPhrase {
        GuitarPhrase(lifts: [Lift(strings: strings, time: 0)])
    }

    // MARK: - A drill, as Hear plays it (ADR 0381)

    /// One pass of `drill` at `bpm`, as an exercise editor's **Hear** plays it with the board's walk: each slot
    /// picked on its beat and held for as long as it's written, so a note sounds for as long as the board
    /// lights it. A slot's notes sound together, strummed down, as a Triads run played Together lights them.
    /// A note lets go as the next is picked on another string, as an interval's first note does, and at a
    /// rest and the end of the pass; picked again on its own string, it's struck again. A tie holds the note
    /// before it on, unpicked. A bend sounds where it lands, the note it's named as, since a recording can't
    /// be bent; vibrato and the joins into a note (hammer-on, pull-off, slide) are picked like any note.
    /// An up-and-back run ends on the note it started from (`FretboardDrill.onePass`, ADR 0414 D2).
    /// Nothing for a drill on another neck than the guitar's.
    static func drill(_ drill: FretboardDrill, bpm: Int) -> GuitarPhrase {
        guard drill.editorOpenMidi == FretboardDrill.guitarOpenMidi else { return GuitarPhrase() }
        let beat = 60 / Double(max(1, bpm))
        var phrase = GuitarPhrase()
        var ringing: [Int] = []
        var holdable: FretNote?
        for (step, index) in drill.onePass.enumerated() {
            let time = drill.beatOffset(ofNote: step) * beat
            let notes = drill.sounding(at: index)
            if notes.count == 1, let note = notes.first, note.tied == true,
               holdable?.string == note.string, holdable?.fret == note.fret {
                continue
            }
            let spots = notes.map(landing)
            let struck = Set(spots.map(\.string))
            let lifted = ringing.filter { !struck.contains($0) }
            if !lifted.isEmpty { phrase.lifts.append(Lift(strings: lifted, time: time)) }
            ringing = struck.sorted()
            holdable = notes.count == 1 ? notes.first : nil
            guard let first = spots.first else { continue }
            phrase = phrase.then((spots.count == 1 ? note(first) : strum(spots)).holding, after: time)
        }
        if !ringing.isEmpty {
            phrase.lifts.append(Lift(strings: ringing, time: drill.onePassInBeats * beat))
        }
        return phrase
    }

    /// Where a drawn note sounds: on its fret, or where its bend lands.
    static func landing(_ note: FretNote) -> NeckSpot {
        let fretted = note.fretted
        return NeckSpot(string: note.string, fret: fretted.fret + (fretted.releases ? 0 : fretted.bend))
    }

    /// The same, every pick held until a lift stops it.
    private var holding: GuitarPhrase {
        GuitarPhrase(picks: picks.map { Pick(spot: $0.spot, time: $0.time, share: $0.share, held: true) },
                     lifts: lifts, drone: drone)
    }

    /// `spots` in the order a down-strum crosses them, the lowest string first, without any the guitar hasn't got.
    static func crossed(_ spots: [NeckSpot]) -> [NeckSpot] {
        spots.filter { midi($0) != nil }.sorted { $0.string > $1.string }
    }

    /// Each of `count` strings picked together: its share of a lone note's level, so between them they carry its power.
    static func share(of count: Int) -> Float { Float((1 / Double(max(1, count))).squareRoot()) }

    /// Spots picked as a down-strum crosses them, sharing a lone note's power.
    private static func strum(_ spots: [NeckSpot]) -> GuitarPhrase {
        let crossed = crossed(spots)
        let share = share(of: crossed.count)
        return GuitarPhrase(picks: crossed.enumerated().map { order, spot in
            Pick(spot: spot, time: Double(order) * GuitarStrumming.downGap, share: share)
        })
    }
}
