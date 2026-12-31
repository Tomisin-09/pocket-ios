import XCTest
@testable import Pocket

/// **A guess is no better than a guess.** Where a puzzle's answer is one of a few, nothing but the question says which: not
/// the answer before it, and not that one of them is right more often (ADR 0404 D3). Whole rounds are made here, since it's
/// how they're put together that gave answers away.
final class QuizFairAnswersTests: XCTestCase {

    private func round(_ quiz: Quiz, _ settings: QuizSettings, length: Int = 20, missed: [QuizQuestion] = [],
                       on instrument: Instrument = .guitar, seed: UInt64) -> [QuizQuestion] {
        var generator = SeededGenerator(seed: seed)
        let kept = missed.enumerated().map { place, question in
            MissedQuestion(question: question, missed: Date(timeIntervalSinceReferenceDate: Double(place)))
        }
        return QuizRound.make(quizzes: [quiz], settings: settings, length: length, missed: kept, on: instrument,
                              using: &generator)
            .map(\.question)
    }

    /// The answer, as one of those offered.
    private func answer(_ question: QuizQuestion) -> String {
        switch question {
        case .hearTheGap(let asked): "\(asked.interval)"
        case .whichScale(let asked): "\(asked.scale)"
        case .whichChord(let asked): "\(asked.quality)"
        case .chordTones(let asked), .chordTonesByEar(let asked): "\(asked.choices.firstIndex(of: asked.tone) ?? 9)"
        case .whichProgression(let asked): "\(asked.steps)"
        default: "another puzzle"
        }
    }

    /// With two to tell apart, the last answer comes again half the time. When a round never asked it twice running, the
    /// answers took turns, and the second question on could be answered without listening.
    func testTheLastAnswerNeverGivesTheNextOneAway() {
        var two = QuizSettings()
        two.gapIntervals = IntervalSet([3, 4]) ?? .all
        two.whichScales = ScaleSet([.major, .mixolydian]) ?? .toHear
        two.whichChordKinds = .majorAndMinor
        let half = 0.42...0.58, oneInEight = 0.07...0.18
        for (quiz, share) in [(Quiz.hearTheGap, half), (.whichScale, half), (.whichChord, half),
                              (.whichProgression, oneInEight)] {
            for back in [0, 5] {
                var all: [Bool] = []
                for seed in UInt64(0)..<40 {
                    let before = round(quiz, two, length: 10, seed: seed + 500).prefix(back)
                    let asked = round(quiz, two, missed: Array(before), seed: seed)
                    all += zip(asked, asked.dropFirst()).map { answer($0) == answer($1) }
                }
                XCTAssertEqual(all.count, 40 * 19)
                let again = Double(all.filter { $0 }.count) / Double(all.count)
                XCTAssertTrue(share.contains(again), "\(quiz), \(back) back: \(again) the same again")
            }
        }
    }

    /// Where a question by ear starts: its first note, its root or its key.
    private func start(_ question: QuizQuestion) -> Int? {
        switch question {
        case .hearTheGap(let asked): asked.first
        case .whichScale(let asked): asked.root
        case .whichChord(let asked): asked.root
        case .whichProgression(let asked): asked.tonic
        default: nil
        }
    }

    /// The very same question never comes twice running. So where one starts just as the last did, its answer has changed,
    /// and with two to tell apart that's all there is to know.
    func testNothingHeardStartsWhereTheLastOneDid() {
        for quiz in [Quiz.hearTheGap, .whichScale, .whichChord, .whichProgression] {
            for back in [0, 5] {
                for seed in UInt64(0)..<40 {
                    let before = round(quiz, QuizSettings(), length: 10, seed: seed + 500).prefix(back)
                    let starts = round(quiz, QuizSettings(), missed: Array(before), seed: seed).compactMap(start)
                    XCTAssertEqual(starts.count, 20)
                    let again = zip(starts, starts.dropFirst()).filter { $0 == $1 }
                    XCTAssertEqual(again.count, 0, "\(quiz), \(back) back: \(starts)")
                }
            }
        }
    }

    /// One kind of chord has few strings that ring its rarer tones. A round that never asked one twice ran out of them, and
    /// its last answers were mostly the root, or the 5th.
    func testOneKindOfChordAloneIsAsEvenToTheEndOfALongRound() {
        for kind in [ChordGrip.Quality.sus2, .sus4, .minor, .min7] {
            var settings = QuizSettings()
            settings.chordToneKinds = ChordKinds([kind]) ?? .allFive
            let ends = (UInt64(0)..<300).flatMap { round(.chordTones, settings, seed: $0).suffix(5) }
            let counts = Dictionary(grouping: ends, by: answer).mapValues(\.count), tones = ChordTone.of(kind).count
            XCTAssertEqual(counts.count, tones, "\(kind)")
            for (tone, count) in counts {
                XCTAssertEqual(Double(count) / Double(ends.count), 1 / Double(tones), accuracy: 0.05,
                               "\(kind): \(tone)")
            }
        }
    }

    /// Most chord shapes sound their root two or three times, more of the chords are major than minor, and I–V–IV was
    /// offered and never right.
    func testEveryAnswerIsRightAsOftenAsTheOthers() {
        var settings = QuizSettings()
        settings.whichChordKinds = .majorAndMinor
        settings.chordToneKinds = .majorAndMinor
        settings.chordTonesByEarKinds = .majorAndMinor
        for (quiz, answers) in [(Quiz.hearTheGap, 4), (.whichScale, 4), (.whichChord, 2), (.chordTones, 3),
                                (.chordTonesByEar, 3), (.whichProgression, 8)] {
            let all = (UInt64(0)..<150).flatMap { round(quiz, settings, seed: $0) }
            let counts = Dictionary(grouping: all, by: answer).mapValues(\.count)
            XCTAssertEqual(counts.count, answers, "\(quiz)")
            for (answer, count) in counts {
                XCTAssertEqual(Double(count) / Double(all.count), 1 / Double(answers), accuracy: 0.035,
                               "\(quiz): \(answer)")
            }
        }
    }

    /// Naming a chord in the scale, each number offered is right as often as the others. On a bass in the most common shape the IV
    /// and vi are never whole, so they were offered and could never be right.
    func testEveryNumberOfferedInTheScaleIsRightAsOftenAsTheOthers() throws {
        var settings = QuizSettings()
        settings.scaleChordsAsk = try XCTUnwrap(ScaleChordAsks([.number]))
        for instrument in [Instrument.guitar, .bass] {
            for (shapes, numbers) in ScaleShapes.allCases.flatMap({ one in NumberSet.allCases.map { (one, $0) } }) {
                settings.scaleChordShapes = shapes
                settings.scaleChordNumbers = numbers
                let all = (UInt64(0)..<75).flatMap { round(.chordsInTheScale, settings, on: instrument, seed: $0) }
                var counts: [Numeral: Int] = [:], offers: Set<[Numeral]> = []
                for case .chordsInTheScale(let asked) in all {
                    counts[asked.numeral, default: 0] += 1
                    offers.insert(asked.choices(in: shapes))
                }
                let offered = try XCTUnwrap(offers.first), name = "\(instrument), \(shapes), \(numbers)"
                XCTAssertEqual(offers.count, 1, name)
                XCTAssertEqual(counts.values.reduce(0, +), 1_500, name)
                XCTAssertEqual(Set(counts.keys), Set(offered), name)
                for (numeral, count) in counts {
                    XCTAssertEqual(Double(count) / 1_500, 1 / Double(offered.count), accuracy: 0.05,
                                   "\(name): \(QuizCopy.numeral(numeral))")
                }
            }
        }
    }

    /// Where a round has used a root in Which scale?, a player who remembers its low note learns nothing from it: what
    /// comes back on it is as likely to be the same scale.
    func testARootThatComesBackDoesntSayItsAnotherScale() {
        var two = QuizSettings()
        two.whichScales = ScaleSet([.major, .mixolydian]) ?? .toHear
        var same = 0, back = 0
        for seed in UInt64(0)..<150 {
            var had: [Int: GuitarScale] = [:]
            for case .whichScale(let asked) in round(.whichScale, two, seed: seed) {
                if let before = had[asked.root] {
                    back += 1
                    if before == asked.scale { same += 1 }
                }
                had[asked.root] = asked.scale
            }
        }
        XCTAssertGreaterThan(back, 500, "eight of a round's twenty")
        XCTAssertEqual(Double(same) / Double(back), 0.5, accuracy: 0.06)
    }
}
