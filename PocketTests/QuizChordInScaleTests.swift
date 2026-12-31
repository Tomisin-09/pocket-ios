import XCTest
@testable import Pocket

/// Chords in the scale (ADR 0436): one of a major key's chords inside its scale's shape, on three strings. What's true of a
/// place is held for every place there is, on a guitar and on a bass.
final class QuizChordInScaleTests: XCTestCase {
    private typealias Question = ChordInScaleQuestion

    private let instruments = [Instrument.guitar, .bass]

    /// The key's chords, by their distance from the I and their notes, written out here.
    private let chords: [Numeral: Set<Int>] = [.one: [0, 4, 7], .two: [2, 5, 9], .three: [4, 7, 11], .four: [5, 9, 0],
                                               .five: [7, 11, 2], .six: [9, 0, 4]]
    private let scale: Set<Int> = [0, 2, 4, 5, 7, 9, 11]

    private func every(_ way: Question.AsksFor, on instrument: Instrument) -> [Question] {
        Question.places(.allFive, on: instrument)
            .map { Question($0, asksFor: way, numbers: .allSix, instrument: instrument) }
    }

    /// C's scale in its most common shape, from the 7th fret, and its F on the G, B and high E strings.
    private func fourInC(_ way: Question.AsksFor) -> Question {
        Question(.init(key: 0, position: 1, numeral: .four, strings: .gbe), asksFor: way, numbers: .allSix)
    }

    private func spot(_ string: Int, _ fret: Int) -> NeckSpot { NeckSpot(string: string, fret: fret) }

    // MARK: - Where a chord is

    func testTheFInCsMostCommonShape() {
        let asked = fourInC(.chord)
        XCTAssertEqual(ScaleShape.mostCommon(.major, root: 0).position, 1)
        XCTAssertEqual(asked.frets, 7...10)
        XCTAssertEqual(asked.chord, [spot(2, 10), spot(1, 10), spot(0, 8)], "F, A and C")
        XCTAssertEqual(asked.missing, [spot(2, 7), spot(2, 9), spot(1, 8), spot(0, 7), spot(0, 10)], "D, E, G, B and D")
        XCTAssertEqual(asked.light, QuizNeckLight(strings: [0, 1, 2], frets: Set(7...10)))
    }

    func testEveryChordIsWholeOnItsStringsAndOneOfTheScalesOwn() {
        var seen: [Instrument: Int] = [:]
        for instrument in instruments {
            for asked in every(.chord, on: instrument) {
                let lit = asked.strings.strings(on: asked.neck)
                XCTAssertEqual(asked.chord.map(\.string), lit, "\(asked.place): one to a string, low to high")
                XCTAssertTrue(asked.chord.allSatisfy(asked.notes.contains), "\(asked.place)")
                let above = Set(asked.chord.compactMap(asked.neck.midi).map { ($0 - asked.key) % 12 })
                XCTAssertEqual(above, chords[asked.numeral], "\(asked.place)")
                XCTAssertTrue(asked.chord.allSatisfy(asked.light.contains))
                XCTAssertTrue(asked.notes.allSatisfy { asked.frets.contains($0.fret) })
                seen[instrument, default: 0] += 1
            }
        }
        XCTAssertEqual(seen, [.guitar: 635, .bass: 215])
    }

    /// Any three frets of the lit strings that are the chord, one to a string, are the three it says, however far apart: the
    /// answer is never in a second place, so "one on each" is all a player needs to be told.
    func testAChordIsInItsShapeOnce() {
        for instrument in instruments {
            for asked in every(.chord, on: instrument) {
                let onEach = asked.strings.strings(on: asked.neck).map { string in
                    asked.frets.map { spot(string, $0) }.filter { asked.isInTheChord($0) }
                }
                let shapes = onEach[0].flatMap { low in
                    onEach[1].flatMap { middle in onEach[2].map { [low, middle, $0] } }
                }.filter { shape in Set(shape.map { (asked.neck.midi($0) ?? 0) % 12 }).count == 3 }
                XCTAssertEqual(shapes, [asked.chord], "\(asked.place)")
            }
        }
    }

    func testTheRestOfTheScaleIsFiveNotesOrSix() {
        for instrument in instruments {
            for asked in every(.scale, on: instrument) {
                let lit = Set(asked.strings.strings(on: asked.neck))
                XCTAssertTrue((5...6).contains(asked.missing.count), "\(asked.place)")
                XCTAssertEqual(Set(asked.missing).union(asked.chord),
                               Set(asked.notes.filter { lit.contains($0.string) }), "\(asked.place)")
                XCTAssertTrue(Set(asked.missing).isDisjoint(with: asked.chord))
            }
        }
    }

    /// The questions that are never asked, in shape order: a chord that isn't whole on those strings is across two shapes there.
    func testTheChordsAShapeHasntWhole() {
        func lacks(_ position: Int, on instrument: Instrument) -> [String] {
            let places = Question.places(.allFive, on: instrument).filter { $0.position == position }
            return NumberSet.allSix.numerals.flatMap { numeral in
                TriadStrings.on(.of(instrument)).filter { set in
                    !places.contains { $0.numeral == numeral && $0.strings == set }
                }.map { "\(QuizCopy.numeral(numeral)) \($0.label)" }
            }
        }
        XCTAssertEqual((1...5).map { lacks($0, on: .guitar) }, [
            ["ii D-G-B", "IV A-D-G", "vi A-D-G"],
            ["I D-G-B", "iii D-G-B", "IV G-B-e", "V A-D-G", "vi G-B-e"],
            ["ii A-D-G", "V G-B-e"],
            ["I A-D-G", "ii G-B-e", "iii A-D-G", "IV D-G-B", "vi D-G-B"],
            ["I G-B-e", "iii G-B-e"]
        ])
        XCTAssertEqual((1...5).map { lacks($0, on: .bass) },
                       [["IV A-D-G", "vi A-D-G"], ["V A-D-G"], ["ii A-D-G"], ["I A-D-G", "iii A-D-G"], []])
    }

    func testOnlyABasssMostCommonShapeLeavesAChordUnasked() {
        for numbers in NumberSet.allCases {
            XCTAssertEqual(Question.neverAsked(numbers, .mostCommon, on: .guitar), [])
            XCTAssertEqual(Question.neverAsked(numbers, .allFive, on: .guitar), [])
            XCTAssertEqual(Question.neverAsked(numbers, .allFive, on: .bass), [])
        }
        XCTAssertEqual(Question.neverAsked(.allSix, .mostCommon, on: .bass), [.four, .six])
        XCTAssertEqual(Question.neverAsked(.oneFourFive, .mostCommon, on: .bass), [.four])
        // And what's never asked is never offered as an answer.
        func offered(_ numbers: NumberSet, _ shapes: ScaleShapes, _ instrument: Instrument) -> [Numeral] {
            Question(.init(key: 0, position: 1, numeral: .one, strings: .adg), asksFor: .number, numbers: numbers,
                     instrument: instrument).choices(in: shapes)
        }
        XCTAssertEqual(NumberSet.allCases.map { offered($0, .mostCommon, .bass) },
                       [[.one, .five], [.one, .five], [.one, .two, .three, .five]])
        for numbers in NumberSet.allCases {
            XCTAssertEqual(offered(numbers, .allFive, .bass), numbers.numerals)
            XCTAssertEqual(offered(numbers, .mostCommon, .guitar), numbers.numerals)
        }
    }

    // MARK: - Answering

    /// While the scale is filled in, no note of it is ever struck. While the chord is looked for, no note of the chord is.
    func testARightNoteIsNeverStruckAndEveryOtherOneIs() {
        for instrument in instruments {
            for way in [Question.AsksFor.chord, .scale] {
                for asked in every(way, on: instrument) {
                    let right = way == .chord ? chords[asked.numeral] ?? [] : scale
                    for string in asked.light.strings {
                        for fret in asked.frets {
                            let place = spot(string, fret), above = ((asked.neck.midi(place) ?? 0) - asked.key) % 12
                            let tap = asked.look(at: place, found: [])
                            XCTAssertEqual(tap == .wrong, !right.contains(above), "\(asked.place), \(way), \(place)")
                            XCTAssertEqual(tap == .found, asked.target.contains(place))
                        }
                    }
                    for place in asked.target { XCTAssertEqual(asked.look(at: place, found: [place]), .heard) }
                }
            }
        }
    }

    func testANumberIsRightAloneAndIsAlwaysAmongTheAnswers() {
        for numbers in NumberSet.allCases {
            for numeral in numbers.numerals {
                let asked = Question(.init(key: 7, position: 5, numeral: numeral, strings: .adg), asksFor: .number,
                                     numbers: numbers)
                XCTAssertEqual(asked.choices(in: .allFive), numbers.numerals)
                XCTAssertEqual(asked.choices(in: .allFive).filter(asked.isRight), [numeral])
                XCTAssertEqual(asked.target, [], "nothing to find on the neck")
            }
        }
    }

    func testAChordsNotesByWhatTheyAreInTheScale() {
        let numbers = NumberSet.allSix.numerals.map { Question.degrees(of: $0).map(\.mark) }
        XCTAssertEqual(numbers, [["R", "3", "5"], ["2", "4", "6"], ["3", "5", "7"], ["4", "6", "R"], ["5", "7", "2"],
                                 ["6", "R", "3"]])
        let asked = fourInC(.chord)
        XCTAssertEqual(asked.chord.map(asked.tone), [.root, .third, .fifth])
        XCTAssertNil(asked.tone(of: spot(2, 7)), "D isn't in F")
    }

    // MARK: - Asking

    private func round(_ settings: QuizSettings = QuizSettings(), on instrument: Instrument = .guitar, count: Int,
                       seed: UInt64) -> [Question] {
        var generator = SeededGenerator(seed: seed), asked: [Question] = []
        for _ in 0..<count {
            asked.append(Question.make(numbers: settings.scaleChordNumbers, asks: settings.scaleChordsAsk,
                                       shapes: settings.scaleChordShapes, on: instrument, asked: asked,
                                       using: &generator))
        }
        return asked
    }

    func testItKeepsToItsSettings() throws {
        var settings = QuizSettings()
        for instrument in instruments {
            for numbers in NumberSet.allCases {
                for shapes in ScaleShapes.allCases {
                    for ways in [[Question.AsksFor.chord], [.number, .scale], Question.AsksFor.allCases] {
                        settings.scaleChordNumbers = numbers
                        settings.scaleChordShapes = shapes
                        settings.scaleChordsAsk = try XCTUnwrap(ScaleChordAsks(ways))
                        for asked in round(settings, on: instrument, count: 15, seed: 61) {
                            XCTAssertTrue(ways.contains(asked.asksFor))
                            XCTAssertTrue(numbers.numerals.contains(asked.numeral))
                            XCTAssertEqual(asked.numbers, numbers)
                            XCTAssertEqual(asked.instrument, instrument)
                            XCTAssertFalse(asked.chord.isEmpty)
                            if shapes == .mostCommon {
                                XCTAssertEqual(asked.shape, ScaleShape.mostCommon(.major, root: asked.key))
                            }
                        }
                    }
                }
            }
        }
    }

    /// A round is shared between the ways that are on: ten questions are four of one and three of each other. Over a long one,
    /// each of the six numbers comes up about as often as the others.
    func testTheWaysAndTheNumbersAreAskedEvenly() throws {
        var settings = QuizSettings()
        settings.scaleChordShapes = .allFive
        let asked = round(settings, count: 900, seed: 62)
        for way in Question.AsksFor.allCases {
            XCTAssertEqual(asked.filter { $0.asksFor == way }.count, 300, "\(way)")
        }
        for (ways, shares) in [(Question.AsksFor.allCases, [3, 3, 4]), ([.chord, .number], [5, 5]), ([.scale], [10])] {
            settings.scaleChordsAsk = try XCTUnwrap(ScaleChordAsks(ways))
            var firsts: Set<Question.AsksFor> = []
            for seed in UInt64(0)..<30 {
                let ten = round(settings, count: 10, seed: seed)
                firsts.formUnion(ten.prefix(1).map(\.asksFor))
                XCTAssertEqual(ways.map { way in ten.filter { $0.asksFor == way }.count }.sorted(), shares, "\(seed)")
            }
            XCTAssertEqual(firsts, Set(ways), "any of them can come first")
        }
        for numeral in NumberSet.allSix.numerals {
            XCTAssertEqual(Double(asked.filter { $0.numeral == numeral }.count), 150, accuracy: 45, "\(numeral)")
        }
        XCTAssertEqual(Set(asked.map(\.key)), Set(0..<12).subtracting([6]), "F♯'s scale has an E♯, and G♭'s a C♭")
        XCTAssertEqual(Set(asked.map(\.strings)), Set(TriadStrings.allCases))
        // E♭'s and E's most common shapes run past the 12th fret.
        for instrument in instruments {
            let keys = Question.places(.mostCommon, on: instrument).map(\.key)
            XCTAssertEqual(Set(keys), Set(0..<12).subtracting([3, 4, 6]), "\(instrument)")
        }
    }

    func testItNeverAsksTheSameChordTwiceRunningNorAPlaceAgainWhileThereAreOthers() {
        for seed in UInt64(0)..<20 {
            let asked = round(count: 40, seed: seed)
            for (one, next) in zip(asked, asked.dropFirst()) {
                XCTAssertNotEqual([one.key, one.numeral.semitones], [next.key, next.numeral.semitones])
            }
            XCTAssertEqual(Set(asked.map(\.place)).count, 40)
        }
        // With three numbers on a bass the places run out, and it still never repeats the last one.
        var settings = QuizSettings()
        settings.scaleChordNumbers = .oneFourFive
        let few = round(settings, on: .bass, count: 60, seed: 63)
        XCTAssertLessThan(Set(few.map(\.place)).count, 60)
        XCTAssertTrue(zip(few, few.dropFirst()).allSatisfy { ($0.key, $0.numeral) != ($1.key, $1.numeral) })
    }

    // MARK: - Its sound

    /// The key's I first, then the chord on the frets it's at, on those strings alone.
    func testItPlaysTheKeysOneAndThenTheChordWhereItIs() {
        for instrument in instruments {
            for asked in every(.chord, on: instrument) {
                let picks = asked.sound.picks, start = asked.numeral == .one ? 0 : GuitarPhrase.chordSeconds
                let last = picks.filter { $0.time >= start }.map(\.spot)
                XCTAssertEqual(last, asked.chord.map(asked.neck.played), "\(asked.place)")
                let home = Set(picks.filter { $0.time < start }.compactMap { GuitarPhrase.midi($0.spot) }
                    .map { (($0 - asked.key) % 12 + 12) % 12 })
                XCTAssertEqual(home, asked.numeral == .one ? [] : [0, 4, 7], "\(asked.place)")
            }
        }
    }

    /// *Hear yours*, and a chip after the answer: that number's chord, on the same strings, near the one asked.
    func testAnotherNumbersChordIsHeardOnTheSameStrings() {
        for instrument in instruments {
            for asked in every(.number, on: instrument) {
                let strings = asked.chord.map { asked.neck.played($0).string }
                for pick in asked.choices(in: .allFive) where pick != asked.numeral {
                    let picks = asked.sound(of: pick).picks
                    let start = pick == .one ? 0 : GuitarPhrase.chordSeconds
                    let last = picks.filter { $0.time >= start }.map(\.spot)
                    XCTAssertEqual(last.map(\.string), strings, "\(asked.place), \(pick)")
                    let above = Set(last.compactMap { GuitarPhrase.midi($0) }.map { (($0 - asked.key) % 12 + 12) % 12 })
                    XCTAssertEqual(above, chords[pick], "\(asked.place), \(pick)")
                    let far = zip(last, asked.chord).map { abs($0.fret - $1.fret) }.max() ?? 99
                    XCTAssertLessThanOrEqual(far, 7, "\(asked.place), \(pick)")
                }
            }
        }
    }
}

// MARK: - Kept, and back again

extension QuizChordInScaleTests {
    func testItComesBackAsItWas() throws {
        for way in ChordInScaleQuestion.AsksFor.allCases {
            let asked = QuizQuestion.chordsInTheScale(fourInC(way))
            XCTAssertEqual(try JSONDecoder().decode(QuizQuestion.self, from: JSONEncoder().encode(asked)), asked)
        }
    }

    func testAQuestionThatsBackKeepsToTheSettingsAndTakesTheirNumbers() throws {
        let asked = QuizQuestion.chordsInTheScale(fourInC(.number))
        var generator = SeededGenerator(seed: 64)
        var settings = QuizSettings()
        XCTAssertEqual(asked.within(settings, using: &generator), asked)
        settings.scaleChordNumbers = .addTheSix
        guard case .chordsInTheScale(let back)? = asked.within(settings, using: &generator) else {
            return XCTFail("it has the IV")
        }
        XCTAssertEqual(back.choices(in: .mostCommon), NumberSet.addTheSix.numerals, "the answers are the ones set now")
        XCTAssertTrue(asked.isTheSame(as: .chordsInTheScale(back)))

        settings.scaleChordsAsk = try XCTUnwrap(ScaleChordAsks([.chord, .scale]))
        XCTAssertNil(asked.within(settings, using: &generator), "it isn't asked to name one now")
        let two = QuizQuestion.chordsInTheScale(ChordInScaleQuestion(
            .init(key: 0, position: 3, numeral: .two, strings: .gbe), asksFor: .chord, numbers: .allSix))
        settings = QuizSettings()
        XCTAssertNil(two.within(settings, using: &generator), "that isn't the most common shape")
        settings.scaleChordShapes = .allFive
        XCTAssertEqual(two.within(settings, using: &generator), two)
        settings.scaleChordNumbers = .oneFourFive
        XCTAssertNil(two.within(settings, using: &generator), "the ii isn't asked now")
    }

    /// The same chord in the same shape is another question on the other neck, and another when it's asked another way.
    func testItsAnotherQuestionOnTheOtherNeckOrAskedAnotherWay() {
        let place = ChordInScaleQuestion.Place(key: 0, position: 2, numeral: .two, strings: .adg)
        func asked(_ way: ChordInScaleQuestion.AsksFor, _ instrument: Instrument,
                   among numbers: NumberSet = .allSix) -> QuizQuestion {
            .chordsInTheScale(ChordInScaleQuestion(place, asksFor: way, numbers: numbers, instrument: instrument))
        }
        XCTAssertTrue(asked(.chord, .bass).isTheSame(as: asked(.chord, .bass)))
        XCTAssertFalse(asked(.chord, .guitar).isTheSame(as: asked(.chord, .bass)))
        XCTAssertFalse(asked(.chord, .bass).isTheSame(as: asked(.scale, .bass)))
        XCTAssertTrue(asked(.number, .bass).isTheSame(as: asked(.number, .bass, among: .addTheSix)))
    }

    func testTheWaysAreNeverNoneAndLeaveOutWhatThisBuildDoesntKnow() throws {
        XCTAssertNil(ScaleChordAsks([]))
        let one = try XCTUnwrap(ScaleChordAsks([.scale]))
        XCTAssertNil(one.flipping(.scale), "the last one stays")
        XCTAssertEqual(one.flipping(.chord)?.ways, [.chord, .scale], "in the sheet's order")
        XCTAssertEqual(ScaleChordAsks.all.flipping(.number)?.ways, [.chord, .scale])
        let read = { (kept: String) in try JSONDecoder().decode(ScaleChordAsks.self, from: Data(kept.utf8)) }
        XCTAssertEqual(try read(#"["number","sing"]"#).ways, [.number])
        XCTAssertThrowsError(try read(#"["sing"]"#))
        XCTAssertEqual(String(data: try JSONEncoder().encode(ScaleChordAsks.all), encoding: .utf8),
                       #"["chord","number","scale"]"#)
    }
}
