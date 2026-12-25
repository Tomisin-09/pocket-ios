import XCTest
@testable import Pocket

/// Fill the gaps and Which progression? (ADR 0378 D2): progressions named by numerals, never after a song
/// (0218 D1), played in a key as the band voices them.
final class QuizProgressionTests: XCTestCase {

    private let jazz = [ProgressionStep(2, .min7), ProgressionStep(7, .dom7), ProgressionStep(0, .maj7, bars: 2)]

    private func template(_ id: String) -> [ProgressionStep] {
        ProgressionTemplate.catalog.first { $0.id == id }?.steps ?? []
    }

    private func fill(_ steps: [ProgressionStep], hidden: [Int]) -> FillQuestion {
        FillQuestion(steps: steps, tonic: 0, isMinor: false, template: nil, chips: .common, hidden: hidden)
    }

    func testTheCommonProgressionsAreTheBandsWithoutTheBlues() {
        XCTAssertEqual(QuizProgressions.common.map(\.id), ["one-four-five", "one-five-six-four", "six-four-one-five",
                                                          "one-six-four-five", "two-five-one", "descending-minor",
                                                          "rock-loop"])
        XCTAssertEqual(template("two-five-one"), jazz)
    }

    func testAProgressionPlaysInAKeyWithOpenShapesMajorOrMinorAsItReads() {
        var generator = SeededGenerator(seed: 12)
        var majorTonics = Set<Int>(), minorTonics = Set<Int>()
        for _ in 0..<200 {
            let major = QuizProgressions.key(for: template("six-four-one-five"), using: &generator)
            XCTAssertFalse(major.isMinor, "vi–IV–I–V starts on the vi, not a minor i")
            majorTonics.insert(major.tonic)
            let minor = QuizProgressions.key(for: template("descending-minor"), using: &generator)
            XCTAssertTrue(minor.isMinor)
            minorTonics.insert(minor.tonic)
        }
        XCTAssertEqual(majorTonics, [0, 7, 2, 9, 5], "C, G, D, A and F")
        XCTAssertEqual(minorTonics, [9, 4, 2], "A, E and D minor")
    }

    func testHidingNeverHidesTheFirstChordUnlessItHidesThemAll() {
        var generator = SeededGenerator(seed: 13)
        XCTAssertEqual(QuizProgressions.hidden(count: 4, hide: .listenOnly, using: &generator), [])
        XCTAssertEqual(QuizProgressions.hidden(count: 4, hide: .all, using: &generator), [0, 1, 2, 3])
        XCTAssertEqual(QuizProgressions.hidden(count: 3, hide: .three, using: &generator), [1, 2], "all but the 1st")
        for hide in [Hide.one, .two, .three] {
            var places = Set<Int>()
            for _ in 0..<100 {
                let hidden = QuizProgressions.hidden(count: 4, hide: hide, using: &generator)
                XCTAssertEqual(hidden.count, hide.rawValue)
                XCTAssertEqual(hidden, hidden.sorted())
                XCTAssertEqual(Set(hidden).count, hidden.count)
                XCTAssertFalse(hidden.contains(0))
                places.formUnion(hidden)
            }
            XCTAssertEqual(places, [1, 2, 3], "\(hide)")
        }
    }

    func testFourChordsStartOnTheOneFromTheChipsNoChordTwiceRunning() {
        var generator = SeededGenerator(seed: 14)
        for chords in FillChords.allCases where chords != .common {
            for _ in 0..<100 {
                let steps = QuizProgressions.four(from: chords.chips, using: &generator)
                let numerals = steps.map { Numeral($0) }
                XCTAssertEqual(steps.count, 4)
                XCTAssertEqual(steps.first, ProgressionStep(0))
                XCTAssertTrue(numerals.allSatisfy(chords.chips.contains), "\(chords)")
                XCTAssertFalse(zip(numerals, numerals.dropFirst()).contains { $0 == $1 })
            }
        }
        XCTAssertEqual(FillChords.allSix.chips.map(\.step.numeral), ["I", "ii", "iii", "IV", "V", "vi"])
    }

    func testFillTheGapsPlaysACommonProgressionOrFourFromTheChipsNeverTheOneJustAsked() {
        var generator = SeededGenerator(seed: 15)
        for chords in FillChords.allCases {
            var previous: FillQuestion?
            var templates = Set<String>()
            for _ in 0..<100 {
                let made = FillQuestion.make(chords: chords, hide: .two, previous: previous, using: &generator)
                XCTAssertEqual(made.chips, chords)
                XCTAssertNotEqual(made.steps, previous?.steps)
                XCTAssertEqual(made.isMinor, made.steps.readsAsMinor)
                XCTAssertEqual(made.key, ProgressionKey(tonic: made.tonic, isMinor: made.isMinor))
                XCTAssertEqual(made.hidden.count, 2)
                if chords == .common {
                    XCTAssertEqual(made.steps, QuizProgressions.common.first { $0.id == made.template }?.steps)
                    templates.insert(made.template ?? "")
                } else {
                    XCTAssertNil(made.template)
                    XCTAssertEqual(made.steps.count, 4)
                }
                previous = made
            }
            if chords == .common { XCTAssertEqual(templates, Set(QuizProgressions.common.map(\.id))) }
        }
    }

    func testEachGapIsFilledWithItsChordTheSeventhLeftOut() {
        let question = fill(jazz, hidden: [0, 2])
        XCTAssertEqual(question.answer(at: 0), .two, "ii7 is filled with the ii chip")
        XCTAssertEqual(question.answer(at: 1), .five)
        XCTAssertEqual(question.answer(at: 2), .one)
        XCTAssertNil(question.answer(at: 3))
        XCTAssertTrue(question.isRight([0: .two, 2: .one]))
        XCTAssertTrue(question.isRight([0: .two, 1: .four, 2: .one]), "a chord that isn't hidden doesn't count")
        XCTAssertFalse(question.isRight([0: .two, 2: .six]))
        XCTAssertFalse(question.isRight([0: .two]), "every gap needs filling")
        XCTAssertTrue(fill(jazz, hidden: []).isListening)
        XCTAssertFalse(fill(jazz, hidden: []).isRight([:]), "listening only has nothing to get right")
        XCTAssertEqual(Numeral(ProgressionStep(0, .minor)), .minorOne)
        XCTAssertEqual(Numeral(ProgressionStep(10)), .flatSeven)
        XCTAssertEqual(Numeral(-4), .flatSix)
    }

    func testHearYoursPutsTheChipsInTheGapsAndPlaysARightOneAsWritten() {
        let inC = ProgressionKey(tonic: 0)
        let question = fill(jazz, hidden: [0, 1])
        XCTAssertEqual(question.sound, QuizSound.progression(jazz, in: inC))
        let yours = question.sound(of: [0: .two, 1: .four])
        XCTAssertEqual(yours, QuizSound.progression([jazz[0], ProgressionStep(5), jazz[2]], in: inC),
                       "the right ii plays as ii7, and the IV in the V's place plays as IV")
        XCTAssertNotEqual(yours, QuizSound.progression([ProgressionStep(2, .minor), ProgressionStep(5), jazz[2]],
                                                       in: inC))
    }

    /// The one just asked can come again, since it's the answer. The key never does: with the very same question never
    /// asked twice running, it would say this is another progression.
    func testWhichProgressionOffersTheCommonOnesOfItsLengthNeverTwiceRunningInOneKey() {
        var generator = SeededGenerator(seed: 16)
        var previous: WhichQuestion?
        var again = 0
        var answered = Set<String>(), places = Set<Int>()
        for _ in 0..<300 {
            let made = WhichQuestion.make(previous: previous, using: &generator)
            XCTAssertEqual(made.options.count, 4)
            XCTAssertEqual(made.templates.count, 4)
            XCTAssertTrue(made.options.allSatisfy { $0.count == made.steps.count })
            XCTAssertNotEqual(made.tonic, previous?.tonic)
            if made.steps == previous?.steps { again += 1 }
            XCTAssertEqual(made.isMinor, made.steps.readsAsMinor)
            for (steps, id) in zip(made.options, made.templates) {
                XCTAssertEqual(steps, id.map(template) ?? QuizProgressions.oneFiveFour)
            }
            XCTAssertEqual(made.templates.contains(nil), made.steps.count == 3, "I–V–IV is a three-chord one's 4th")
            answered.insert(made.templates[made.answer] ?? "I–V–IV")
            places.insert(made.answer)
            previous = made
        }
        XCTAssertEqual(answered, Set(QuizProgressions.common.map(\.id) + ["I–V–IV"]), "any of the four can be right")
        XCTAssertEqual(places, [0, 1, 2, 3], "the four come in any order")
        XCTAssertGreaterThan(again, 20, "one in eight or so")
    }

    func testWhichProgressionPlaysTheAnswerAndHearYoursThePickInTheSameKey() {
        let rock = template("rock-loop")
        let question = WhichQuestion(options: [template("one-four-five"), QuizProgressions.oneFiveFour, rock, jazz],
                                     templates: ["one-four-five", nil, "rock-loop", "two-five-one"], answer: 2,
                                     tonic: 7, isMinor: false)
        XCTAssertEqual(question.steps, rock)
        XCTAssertTrue(question.isRight(2))
        XCTAssertFalse(question.isRight(1))
        XCTAssertEqual(question.sound, QuizSound.progression(rock, in: ProgressionKey(tonic: 7)), "G, F, C")
        XCTAssertEqual(question.sound(ofPick: 1),
                       QuizSound.progression(QuizProgressions.oneFiveFour, in: ProgressionKey(tonic: 7)))
        XCTAssertNil(question.sound(ofPick: 4))
    }
}
