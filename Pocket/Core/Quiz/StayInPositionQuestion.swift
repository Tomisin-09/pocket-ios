import Foundation

/// Stay in position (ADR 0434 D3): a progression in a key, on three neighbouring strings inside a few frets, and the player
/// finds each chord's triad there in turn. A chord is a different inversion from the one before it more often than not, which
/// is how the hand stays where it is.
///
/// A seventh is its triad, as Fill the gaps' chips have it.
struct StayInPositionQuestion: Equatable, Codable, Sendable {
    let steps: [ProgressionStep]
    let tonic: Int
    let isMinor: Bool
    let strings: TriadStrings
    /// The lowest fret of the spot.
    let lowest: Int
    var instrument: Instrument = .guitar

    var neck: QuizNeck { .of(instrument) }
    var key: ProgressionKey { ProgressionKey(tonic: tonic, isMinor: isMinor) }
    var frets: ClosedRange<Int> { Self.frets(from: lowest, on: strings) }

    /// The catalog's id where it's a common progression, for its name.
    var template: String? { Self.common.first { $0.steps == steps }?.id }

    // MARK: - The spot (ADR 0434 D3)

    /// How many frets a spot has. Five hold a shape of every chord on the top two sets of strings. The A, D and G are all a
    /// 4th apart, so a shape there reaches a fret further, and five leave some spots with no whole progression.
    static func reach(on strings: TriadStrings) -> Int { strings == .adg ? 6 : 5 }

    /// The spots' lowest frets, each spot ending by the 12th.
    static func spots(on strings: TriadStrings) -> ClosedRange<Int> {
        QuizNeck.frets.lowerBound...(QuizNeck.frets.upperBound - reach(on: strings) + 1)
    }

    /// Where *One spot* starts: frets 3 to 7, or to 8 on the A, D and G.
    static let firstSpot = 3

    /// A spot's frets, moved down where it would pass the 12th: a spot set on one set of strings can be too high on another.
    static func frets(from lowest: Int, on strings: TriadStrings) -> ClosedRange<Int> {
        let spots = spots(on: strings), first = min(max(lowest, spots.lowerBound), spots.upperBound)
        return first...(first + reach(on: strings) - 1)
    }

    // MARK: - The chords

    /// A chord's shapes in the spot, the lowest first: one, and on the A, D and G sometimes two.
    func shapes(of place: Int) -> [TriadShape] {
        guard steps.indices.contains(place) else { return [] }
        return Self.shapes(of: steps[place], in: key, on: strings, frets: frets)
    }

    static func shapes(of step: ProgressionStep, in key: ProgressionKey, on strings: TriadStrings,
                       frets: ClosedRange<Int>) -> [TriadShape] {
        guard let intervals = step.quality.triadIntervals else { return [] }
        return TriadShapes.fitting(root: key.rootPitchClass(of: step), intervals: intervals, on: strings, in: frets)
    }

    /// Where a chord's three notes are, each shape low string to high.
    func places(of place: Int) -> [[NeckSpot]] { shapes(of: place).map { $0.notes(on: neck) } }

    /// Whether a fret has one of a chord's notes, in a shape that fits or not. One that doesn't is a right note with nowhere to go,
    /// so it's heard and never struck (D4).
    func isInTheChord(_ spot: NeckSpot, of place: Int) -> Bool {
        guard steps.indices.contains(place), let intervals = steps[place].quality.triadIntervals,
              let note = neck.midi(spot) else { return false }
        let root = key.rootPitchClass(of: steps[place])
        return intervals.contains { (root + $0) % 12 == note % 12 }
    }

    /// A note's part in a chord.
    func tone(of spot: NeckSpot, in place: Int) -> ChordTone? {
        guard steps.indices.contains(place), let note = neck.midi(spot) else { return nil }
        return ChordTone(semitonesAboveRoot: note - key.rootPitchClass(of: steps[place]))
    }

    /// Where the answer can be: the three strings along the spot's frets.
    var light: QuizNeckLight { QuizNeckLight(strings: Set(strings.strings(on: neck)), frets: Set(frets)) }

    // MARK: - Its sound

    /// The whole progression, each chord in its lowest shape in the spot.
    var sound: GuitarPhrase { sound(of: steps.indices.map { places(of: $0).first ?? [] }) }

    /// The same, in the shapes found.
    func sound(of shapes: [[NeckSpot]]) -> GuitarPhrase { .shapes(shapes.map(frets)) }

    /// One chord, strummed as it's found.
    func strum(_ notes: [NeckSpot]) -> GuitarPhrase { .shape(frets(of: notes)) }

    /// A shape as the guitar plays it: each of its strings' frets, high e first.
    private func frets(of notes: [NeckSpot]) -> [Int?] {
        let played = notes.map(neck.played)
        return ChordVoicing.openMidi.indices.map { string in played.first { $0.string == string }?.fret }
    }

    /// The furthest any one string's note moves from a chord to the next.
    static func furthestMove(_ shapes: [[NeckSpot]]) -> Int {
        zip(shapes, shapes.dropFirst()).flatMap { before, after in
            zip(before, after).map { abs($0.fret - $1.fret) }
        }.max() ?? 0
    }

    // MARK: - Asking

    /// The common progressions as their triads.
    static let common: [(id: String, steps: [ProgressionStep])] = QuizProgressions.common.map { template in
        (template.id, template.steps.map { Numeral($0).step })
    }

    /// Whether every chord of a progression in a key has a shape in a spot.
    static func fits(_ steps: [ProgressionStep], in key: ProgressionKey, on strings: TriadStrings,
                     from lowest: Int) -> Bool {
        let frets = frets(from: lowest, on: strings)
        return steps.allSatisfy { !shapes(of: $0, in: key, on: strings, frets: frets).isEmpty }
    }

    /// The strings to ask on: those set, or the neck's own where it hasn't got them.
    static func strings(_ picked: TriadStrings, on neck: QuizNeck) -> TriadStrings {
        let has = TriadStrings.on(neck)
        return has.contains(picked) ? picked : has.first ?? .adg
    }

    /// A progression, never the one just asked while there's another, in a spot and in a key it fits there: another key
    /// than the last where there is one. `from` is the spot's lowest fret, or `nil` for anywhere.
    static func make(chords: FillChords, keys: NumberKeys, strings picked: TriadStrings, from lowest: Int? = nil,
                     on instrument: Instrument = .guitar, asked: [StayInPositionQuestion],
                     using generator: inout some RandomNumberGenerator) -> StayInPositionQuestion {
        let strings = strings(picked, on: .of(instrument)), last = asked.last
        var made: StayInPositionQuestion?
        for _ in 0..<400 {
            let steps = chords == .common ? common.randomElement(using: &generator)?.steps ?? []
                : QuizProgressions.four(from: chords.chips, using: &generator)
            let from = lowest ?? Int.random(in: spots(on: strings), using: &generator)
            let spot = frets(from: from, on: strings).lowerBound
            let minor = steps.readsAsMinor
            let fitting = keys.tonics.filter {
                fits(steps, in: ProgressionKey(tonic: $0, isMinor: minor), on: strings, from: spot)
            }
            let others = fitting.filter { $0 != last?.tonic }
            guard steps != last?.steps,
                  let tonic = (others.isEmpty ? fitting : others).randomElement(using: &generator) else { continue }
            let question = StayInPositionQuestion(steps: steps, tonic: tonic, isMinor: minor, strings: strings,
                                                  lowest: spot, instrument: instrument)
            made = question
            if !asked.contains(question) { return question }
        }
        // I, IV and V in C, in the spot at the nut, which every set of strings has.
        return made ?? StayInPositionQuestion(steps: [ProgressionStep(0), ProgressionStep(5), ProgressionStep(7)],
                                              tonic: 0, isMinor: false, strings: strings, lowest: 0,
                                              instrument: instrument)
    }

    /// Whether these settings would ask it.
    func isIn(_ chords: FillChords, keys: NumberKeys, strings picked: TriadStrings, from lowest: Int?) -> Bool {
        (chords == .common ? template != nil : QuizProgressions.isFour(steps, from: chords.chips))
            && keys.tonics.contains(tonic) && strings == Self.strings(picked, on: neck)
            && lowest.map { Self.frets(from: $0, on: strings) == frets } ?? true
    }
}
