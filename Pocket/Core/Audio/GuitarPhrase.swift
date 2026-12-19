import Foundation

/// What the quizzes' guitar plays (ADR 0378 D6): strings picked at frets, each so far into the phrase, on
/// the recorded guitar. A note plays at its string and fret. An interval plays its two notes one after the
/// other, or together. A chord plays the shape the question shows, strummed down, low to high, 11 ms a
/// string, and a progression plays each chord as the band voices it (ADR 0362 D3, D4). Phrases join with
/// `then`, so a question's sound is built from these.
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
    }

    /// The fretting hand letting go: these strings stop at `time`, as a new chord's strum stops the strings it
    /// leaves out (ADR 0362 D4).
    struct Lift: Equatable, Sendable {
        let strings: [Int]
        let time: Double
    }

    private(set) var picks: [Pick] = []
    private(set) var lifts: [Lift] = []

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
        var phrase = GuitarPhrase()
        for (index, step) in chords.enumerated() {
            let strum = chord(root: step.root, quality: step.quality)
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
        joined.picks += next.picks.map { Pick(spot: $0.spot, time: $0.time + seconds, share: $0.share) }
        joined.lifts += next.lifts.map { Lift(strings: $0.strings, time: $0.time + seconds) }
        return joined
    }

    /// Spots picked as a down-strum crosses them, the lowest string first, sharing a lone note's power.
    private static func strum(_ spots: [NeckSpot]) -> GuitarPhrase {
        let crossed = spots.filter { midi($0) != nil }.sorted { $0.string > $1.string }
        let share = Float((1 / Double(max(1, crossed.count))).squareRoot())
        return GuitarPhrase(picks: crossed.enumerated().map { order, spot in
            Pick(spot: spot, time: Double(order) * GuitarStrumming.downGap, share: share)
        })
    }
}
