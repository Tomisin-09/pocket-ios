import Foundation

/// How Two notes' questions are made (ADR 0378 D2), as the mockup made them: a root anywhere to the 12th
/// fret, and the other note on another string no more than five frets from it.
extension TwoNotesQuestion {
    /// How many roots to try before settling for a question the round already asked.
    private static let tries = 4000

    /// What's picked: the intervals, and the same note where its chip is on (ADR 0404 D4).
    private struct Picked {
        let intervals: IntervalSet
        let sameNote: Bool

        /// What *Put* asks for: the same note as often as any one interval.
        var forPut: [Int] { intervals.semitones + (sameNote ? [0] : []) }
    }

    /// A question from the intervals picked, asking one of the three things at random. *Move* asks only
    /// when two picked intervals are at most four frets apart (`IntervalSet.canMove`). Where every question
    /// has been asked, one is asked again.
    static func make(intervals: IntervalSet, sameNote: Bool, on instrument: Instrument = .guitar,
                     asked: [TwoNotesQuestion],
                     using generator: inout some RandomNumberGenerator) -> TwoNotesQuestion {
        let picked = Picked(intervals: intervals, sameNote: sameNote)
        let asks: [Ask] = intervals.canMove ? [.whichInterval, .put, .move] : [.whichInterval, .put]
        let ask = asks.randomElement(using: &generator) ?? .put
        let low = QuizNeck.of(instrument).strings.upperBound - 2
        return attempt(ask, picked, instrument, asked, &generator)
            ?? attempt(.put, picked, instrument, asked, &generator)
            ?? attempt(.whichInterval, picked, instrument, [], &generator)
            ?? TwoNotesQuestion(ask: .put, root: NeckSpot(string: low, fret: 3), interval: 7, from: nil,
                                target: NeckSpot(string: low - 1, fret: 5), choices: [], instrument: instrument)
    }

    private static func attempt(_ ask: Ask, _ picked: Picked, _ instrument: Instrument,
                                _ asked: [TwoNotesQuestion],
                                _ generator: inout some RandomNumberGenerator) -> TwoNotesQuestion? {
        var last: TwoNotesQuestion?
        for _ in 0..<tries {
            let root = NeckSpot(string: Int.random(in: QuizNeck.of(instrument).strings, using: &generator),
                                fret: Int.random(in: QuizNeck.frets, using: &generator))
            let made = ask == .move ? move(from: root, picked.intervals, instrument, &generator)
                : place(ask, from: root, picked, instrument, &generator)
            guard let made else { continue }
            last = made
            if !asked.contains(where: { $0.asksTheSame(as: made) }) { return made }
        }
        return last
    }

    /// Where an interval's other note can go: on any other string, within reach of the root. The guide shows them all
    /// (ADR 0418 D3).
    static func places(for interval: Int, from root: NeckSpot, on neck: QuizNeck) -> [NeckSpot] {
        guard let note = neck.midi(root) else { return [] }
        return neck.strings.filter { $0 != root.string }
            .compactMap { neck.spot(of: note + interval, on: $0) }
            .filter { abs($0.fret - root.fret) <= reach }
    }

    /// *Which interval?* or *Put*: an interval picked (or, for *Put*, the same note where it's picked too) on
    /// another string within reach of the root. *Which interval?* asks only where each of its four answers can be
    /// played to the 12th fret, so *Hear yours* stays inside the recording whichever is picked (D6).
    private static func place(_ ask: Ask, from root: NeckSpot, _ picked: Picked, _ instrument: Instrument,
                              _ generator: inout some RandomNumberGenerator) -> TwoNotesQuestion? {
        let pool = ask == .put ? picked.forPut : picked.intervals.semitones
        guard let interval = pool.randomElement(using: &generator),
              let target = places(for: interval, from: root, on: .of(instrument)).randomElement(using: &generator)
        else { return nil }
        let choices = ask == .whichInterval ? picked.intervals.choices(around: interval, using: &generator) : []
        let made = TwoNotesQuestion(ask: ask, root: root, interval: interval, from: nil, target: target,
                                    choices: choices, instrument: instrument)
        return choices.allSatisfy { made.sound(ofPick: $0) != nil } ? made : nil
    }

    /// *Move*: two different intervals picked, at most four frets apart, both on one other string, the
    /// three notes inside the hand's reach.
    private static func move(from root: NeckSpot, _ intervals: IntervalSet, _ instrument: Instrument,
                             _ generator: inout some RandomNumberGenerator) -> TwoNotesQuestion? {
        let neck = QuizNeck.of(instrument)
        guard let rootNote = neck.midi(root),
              let from = intervals.semitones.randomElement(using: &generator),
              let interval = intervals.semitones.randomElement(using: &generator),
              from != interval, abs(interval - from) <= 4 else { return nil }
        let string = Int.random(in: neck.strings, using: &generator)
        guard string != root.string,
              let start = neck.spot(of: rootNote + from, on: string),
              let target = neck.spot(of: rootNote + interval, on: string) else { return nil }
        let frets = [root.fret, start.fret, target.fret]
        guard let lowest = frets.min(), let highest = frets.max(), highest - lowest <= reach else { return nil }
        return TwoNotesQuestion(ask: .move, root: root, interval: interval, from: from, target: target,
                                choices: [], instrument: instrument)
    }
}
