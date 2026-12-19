import XCTest
@testable import Pocket

/// Numbers in a key (ADR 0379 D6): a major key and a number's chord, or a chord's number, from the numbers and
/// keys picked, asked the ways picked; the key's I heard before the chord; each chord spelled from its degree.
final class QuizNumbersTests: XCTestCase {

    private func question(_ key: Int, _ numeral: Numeral, _ asksFor: NumbersQuestion.AsksFor = .chord,
                          numbers: NumberSet = .allSix) -> NumbersQuestion {
        NumbersQuestion(key: key, numeral: numeral, asksFor: asksFor, numbers: numbers)
    }

    private func pitchClasses(_ picks: some Sequence<GuitarPhrase.Pick>) -> Set<Int> {
        Set(picks.compactMap { GuitarPhrase.midi($0.spot).map { $0 % 12 } })
    }

    func testTheNumbersAndKeysAreTheSheetsChoices() {
        XCTAssertEqual(NumberSet.oneFourFive.numerals, [.one, .four, .five])
        XCTAssertEqual(NumberSet.addTheSix.numerals, [.one, .four, .five, .six])
        XCTAssertEqual(NumberSet.allSix.numerals, [.one, .two, .three, .four, .five, .six])
        XCTAssertEqual(NumberKeys.common.tonics, [0, 7, 2, 9, 4, 5], "C, G, D, A, E and F")
        XCTAssertEqual(NumberKeys.all.tonics, Array(0...11))
        XCTAssertEqual(NumbersQuestion.keyChords, NumberSet.allSix.numerals)
    }

    func testItAsksFromThosePickedTheWaysPickedNeverThePairJustAsked() {
        var generator = SeededGenerator(seed: 71)
        for numbers in NumberSet.allCases {
            for keys in NumberKeys.allCases {
                for asks in NumbersAsk.allCases {
                    var asked: [NumbersQuestion] = []
                    var ways = Set<NumbersQuestion.AsksFor>()
                    let pool = keys.tonics.count * numbers.numerals.count * (asks == .both ? 2 : 1)
                    for index in 0..<60 {
                        if index.isMultiple(of: 20) { asked = [] }
                        let made = NumbersQuestion.make(numbers: numbers, keys: keys, asks: asks, asked: asked,
                                                        using: &generator)
                        XCTAssertTrue(keys.tonics.contains(made.key))
                        XCTAssertTrue(numbers.numerals.contains(made.numeral))
                        XCTAssertEqual(made.choices, numbers.numerals)
                        XCTAssertEqual(made.numbers, numbers)
                        if let last = asked.last {
                            XCTAssertFalse(last.key == made.key && last.numeral == made.numeral, "not the last pair")
                        }
                        if asked.count < pool - 1 {
                            XCTAssertFalse(asked.contains(made), "\(numbers), \(keys): asked again too soon")
                        }
                        ways.insert(made.asksFor)
                        asked.append(made)
                    }
                    let expected: Set<NumbersQuestion.AsksFor> = switch asks {
                    case .both: [.chord, .number]
                    case .chord: [.chord]
                    case .number: [.number]
                    }
                    XCTAssertEqual(ways, expected, "\(asks)")
                }
            }
        }
    }

    /// The V in G: the key's G, then D a chord's length later (the mockup's 1.15 s).
    func testHearItPlaysTheKeysOneThenTheChord() throws {
        let five = question(7, .five)
        XCTAssertTrue(five.isRight(.five))
        XCTAssertFalse(five.isRight(.four))
        let picks = five.sound.picks
        let second = picks.filter { $0.time >= GuitarPhrase.chordSeconds }
        XCTAssertEqual(pitchClasses(picks.filter { $0.time < GuitarPhrase.chordSeconds }), [7, 11, 2], "G")
        XCTAssertEqual(pitchClasses(second), [2, 6, 9], "D")
        XCTAssertEqual(try XCTUnwrap(second.map(\.time).min()), 1.15, accuracy: 0.0001)
        XCTAssertEqual(question(7, .one).sound.picks.filter { $0.time >= 1 }, [], "the I once, not twice")
        XCTAssertEqual(pitchClasses(five.sound(of: .six).picks.filter { $0.time >= 1.15 }), [4, 7, 11], "Em")
        XCTAssertEqual(pitchClasses(five.strum(.two).picks), [9, 0, 4], "Am, on its own")
        XCTAssertEqual(five.strum(.two).picks.filter { $0.time >= 1 }, [])
    }

    func testEachChordIsSpelledFromItsDegree() {
        let sharps = question(6, .three)
        XCTAssertEqual(QuizCopy.chord(.three, in: sharps, preference: .sharps), "A♯m", "F♯ major's iii")
        XCTAssertEqual(QuizCopy.chord(.three, in: sharps, preference: .flats), "B♭m", "G♭ major's")
        XCTAssertEqual(NumbersQuestion.keyChords.map { QuizCopy.chord($0, in: question(4, .one), preference: .flats) },
                       ["E", "F♯m", "G♯m", "A", "B", "C♯m"], "E major, whatever the preference")
        XCTAssertEqual(NumbersQuestion.keyChords.map { QuizCopy.chord($0, in: question(3, .one), preference: .sharps) },
                       ["E♭", "Fm", "Gm", "A♭", "B♭", "Cm"], "E♭ major")
        XCTAssertEqual(NumbersQuestion.keyChords.map(QuizCopy.numeral), ["I", "ii", "iii", "IV", "V", "vi"])
    }

    func testAQuestionIsKeptAndReadBackAsItWas() throws {
        let kept = [QuizQuestion.numbersInAKey(question(9, .four, .number, numbers: .addTheSix)),
                    .numbersInAKey(question(5, .six, .chord))]
        let read = try JSONDecoder().decode([QuizQuestion].self, from: JSONEncoder().encode(kept))
        XCTAssertEqual(read, kept)
        XCTAssertEqual(read.map(\.sound), kept.map(\.sound))
        XCTAssertEqual(read.map(\.quiz), [.numbersInAKey, .numbersInAKey])
    }
}
