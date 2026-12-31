import XCTest
@testable import Pocket

/// Stay in position (ADR 0434 D3, D4): a progression's triads on three strings, inside a few frets.
final class QuizStayInPositionTests: XCTestCase {
    private typealias Question = StayInPositionQuestion

    /// I, V, vi and IV in C from the 3rd fret, as Tomisin first described it.
    private let loop = Question(steps: [Numeral.one, .five, .six, .four].map(\.step), tonic: 0, isMinor: false,
                                strings: .gbe, lowest: 3)

    private func spots(_ frets: [Int], on strings: TriadStrings = .gbe) -> [NeckSpot] {
        zip(strings.strings, frets).map { NeckSpot(string: $0, fret: $1) }
    }

    // MARK: - The spot

    func testASpotIsFiveFretsAndSixOnTheADAndG() {
        XCTAssertEqual(Question.frets(from: 3, on: .gbe), 3...7)
        XCTAssertEqual(Question.frets(from: 3, on: .dgb), 3...7)
        XCTAssertEqual(Question.frets(from: 3, on: .adg), 3...8)
        XCTAssertEqual(Question.spots(on: .gbe), 0...8)
        XCTAssertEqual(Question.spots(on: .adg), 0...7)
        XCTAssertEqual(Question.frets(from: 8, on: .adg), 7...12, "moved down, not past the 12th fret")
        XCTAssertEqual(Question.frets(from: -2, on: .gbe), 0...4)
    }

    func testTheLoopInCFromTheThirdFret() {
        XCTAssertEqual(loop.frets, 3...7)
        XCTAssertEqual((0..<4).map { loop.places(of: $0) }, [[spots([5, 5, 3])], [spots([4, 3, 3])], [spots([5, 5, 5])],
                                                             [spots([5, 6, 5])]])
        XCTAssertEqual((0..<4).map { loop.shapes(of: $0).map(\.inversion) }, [[0], [1], [1], [2]])
        XCTAssertEqual(Question.furthestMove((0..<4).compactMap { loop.places(of: $0).first }), 2)
        XCTAssertEqual(loop.template, "one-five-six-four")
    }

    /// Whatever's picked, a round has something to ask: every spot on every set of strings has a progression in a key.
    func testEverySpotHasAProgressionInEveryChoiceOfChordsAndKeys() {
        for strings in TriadStrings.allCases {
            for lowest in Question.spots(on: strings) {
                for (_, steps) in Question.common {
                    let fitting = NumberKeys.common.tonics.filter {
                        Question.fits(steps, in: ProgressionKey(tonic: $0, isMinor: steps.readsAsMinor), on: strings,
                                      from: lowest)
                    }
                    XCTAssertGreaterThanOrEqual(fitting.count, 3, "\(steps.numerals) on \(strings) from \(lowest)")
                }
                let six = NumberSet.allSix.numerals.map(\.step)
                let fitting = NumberKeys.common.tonics.filter {
                    Question.fits(six, in: ProgressionKey(tonic: $0), on: strings, from: lowest)
                }
                XCTAssertGreaterThanOrEqual(fitting.count, 2, "all six chords on \(strings) from \(lowest)")
            }
        }
    }

    /// Why the A, D and G have a sixth fret: with five, some spots have no key for a common progression, or only one.
    func testFiveFretsWouldLeaveGapsOnTheADAndG() {
        let gaps = (0...8).filter { lowest in
            Question.common.contains { _, steps in
                !NumberKeys.common.tonics.contains { tonic in
                    let key = ProgressionKey(tonic: tonic, isMinor: steps.readsAsMinor)
                    return steps.allSatisfy {
                        !Question.shapes(of: $0, in: key, on: .adg, frets: lowest...(lowest + 4)).isEmpty
                    }
                }
            }
        }
        XCTAssertFalse(gaps.isEmpty)
    }

    // MARK: - Asking

    func testEveryQuestionKeepsToTheSettingsAndEveryChordHasAShape() {
        for instrument in [Instrument.guitar, .bass] {
            for chords in FillChords.allCases {
                for strings in TriadStrings.allCases {
                    for from in [nil, 0, 3, 8] as [Int?] {
                        var generator = SeededGenerator(seed: UInt64(31 + (from ?? 20))), asked: [Question] = []
                        for _ in 0..<15 {
                            let made = Question.make(chords: chords, keys: .common, strings: strings, from: from,
                                                     on: instrument, asked: asked, using: &generator)
                            let what = "\(made.steps.numerals) \(made.tonic) \(strings) \(made.lowest) \(instrument)"
                            XCTAssertTrue(made.isIn(chords, keys: .common, strings: strings, from: from), what)
                            XCTAssertNotEqual(made.steps, asked.last?.steps, "another progression each time")
                            XCTAssertNotEqual(made.tonic, asked.last?.tonic, "in another key: \(what)")
                            for place in made.steps.indices {
                                let places = made.places(of: place)
                                XCTAssertFalse(places.isEmpty, what)
                                XCTAssertTrue(places.joined().allSatisfy(made.light.contains), what)
                                XCTAssertTrue(places.joined().allSatisfy { made.isInTheChord($0, of: place) }, what)
                            }
                            asked.append(made)
                        }
                    }
                }
            }
        }
    }

    func testABassIsAskedOnItsADAndG() {
        var generator = SeededGenerator(seed: 41)
        let made = Question.make(chords: .common, keys: .common, strings: .gbe, from: 3, on: .bass, asked: [],
                                 using: &generator)
        XCTAssertEqual(made.strings, .adg)
        XCTAssertEqual(made.frets, 3...8)
        XCTAssertEqual(made.light.strings, [0, 1, 2])
    }

    func testAQuestionThatsBackKeepsToTheSettings() {
        XCTAssertTrue(loop.isIn(.common, keys: .common, strings: .gbe, from: nil))
        XCTAssertTrue(loop.isIn(.common, keys: .common, strings: .gbe, from: 3))
        XCTAssertTrue(loop.isIn(.addTheSix, keys: .all, strings: .gbe, from: nil))
        XCTAssertFalse(loop.isIn(.oneFourFive, keys: .common, strings: .gbe, from: nil), "it has a vi")
        XCTAssertFalse(loop.isIn(.common, keys: .common, strings: .dgb, from: nil))
        XCTAssertFalse(loop.isIn(.common, keys: .common, strings: .gbe, from: 4))
        let sharp = Question(steps: loop.steps, tonic: 1, isMinor: false, strings: .gbe, lowest: 4)
        XCTAssertFalse(sharp.isIn(.common, keys: .common, strings: .gbe, from: nil))
        XCTAssertTrue(sharp.isIn(.common, keys: .all, strings: .gbe, from: nil))
    }

    // MARK: - Playing it

    func testEachChordInTurnAndThenItsRight() {
        var hunt = StayHunt(loop)
        for place in 0..<4 {
            XCTAssertEqual(hunt.place, place)
            let shape = loop.places(of: place)[0]
            XCTAssertEqual(hunt.tap(shape[1]), .found)
            XCTAssertEqual(hunt.tap(shape[1]), .heard, "found already")
            XCTAssertEqual(hunt.tap(shape[0]), .found)
            XCTAssertFalse(hunt.isRight)
            XCTAssertEqual(hunt.tap(shape[2]), .chord(shape))
            XCTAssertEqual(hunt.found, [])
        }
        XCTAssertNil(hunt.place)
        XCTAssertTrue(hunt.isRight)
        XCTAssertEqual(hunt.all, (0..<4).map { loop.places(of: $0)[0] })
        XCTAssertEqual(hunt.tap(spots([5, 5, 3])[0]), .heard, "nothing left to look for")
    }

    /// One wrong note makes the whole question a miss, however many follow. Its mark is its chord's: not on the neck for the next,
    /// and still there to look back at.
    func testAWrongNoteIsKeptWithItsChordAndTheQuestionIsAMiss() {
        var hunt = StayHunt(loop)
        let wrong = NeckSpot(string: 1, fret: 6)
        XCTAssertEqual(hunt.tap(wrong), .struck, "F isn't in C")
        XCTAssertEqual(hunt.tap(wrong), .heard)
        XCTAssertEqual(hunt.strays(of: 0), [wrong])
        for spot in loop.places(of: 0)[0] { _ = hunt.tap(spot) }
        XCTAssertEqual(hunt.strays(of: 1), [], "the neck starts clean for the G")
        XCTAssertEqual(hunt.tap(wrong), .struck, "F isn't in G either")
        for place in 1..<4 { for spot in loop.places(of: place)[0] { _ = hunt.tap(spot) } }
        XCTAssertNil(hunt.place)
        XCTAssertEqual((0..<4).map { hunt.strays(of: $0) }, [[wrong], [wrong], [], []])
        XCTAssertFalse(hunt.isRight)
    }

    func testATapOffTheThreeStringsOrTheSpotIsOnlyHeard() {
        var hunt = StayHunt(loop)
        XCTAssertEqual(hunt.tap(NeckSpot(string: 3, fret: 4)), .heard)
        XCTAssertEqual(hunt.tap(NeckSpot(string: 0, fret: 12)), .heard)
        XCTAssertFalse(hunt.hasStruck)
    }

    /// Every note of a chord in its spot is in a shape there, or heard and left alone. None is ever struck.
    func testARightNoteIsNeverStruck() {
        var alone = 0
        for strings in TriadStrings.allCases {
            for lowest in Question.spots(on: strings) {
                for tonic in 0..<12 {
                    for (_, steps) in Question.common {
                        let key = ProgressionKey(tonic: tonic, isMinor: steps.readsAsMinor)
                        guard Question.fits(steps, in: key, on: strings, from: lowest) else { continue }
                        let question = Question(steps: steps, tonic: tonic, isMinor: key.isMinor, strings: strings,
                                                lowest: lowest)
                        for string in question.light.strings {
                            for fret in question.frets {
                                let spot = NeckSpot(string: string, fret: fret)
                                guard question.isInTheChord(spot, of: 0) else { continue }
                                var hunt = StayHunt(question)
                                let tap = hunt.tap(spot)
                                XCTAssertTrue(tap == .found || tap == .heard)
                                if tap == .heard { alone += 1 }
                            }
                        }
                    }
                }
            }
        }
        XCTAssertGreaterThan(alone, 0, "some spots do hold a note of the chord with no shape around it")
    }

    /// Where a spot has two shapes of a chord, either one is right, and the first note picks which.
    func testEitherShapeIsRightWhereASpotHasTwo() {
        XCTAssertFalse(withTwoShapes.isEmpty)
        for question in withTwoShapes {
            let places = question.places(of: 0)
            XCTAssertEqual(places.count, 2)
            for place in places {
                var hunt = StayHunt(question)
                XCTAssertEqual(place.map { hunt.tap($0) }, [.found, .found, .chord(place)])
                XCTAssertTrue(hunt.isRight)
            }
        }
    }

    /// Given up with a note of one of the two found, the answer finishes that one, not the lower.
    func testGivenUpAChordIsFinishedWhereItWasBegun() {
        for question in withTwoShapes {
            let places = question.places(of: 0)
            for (place, other) in [(places[0], places[1]), (places[1], places[0])] {
                let own = place.filter { !other.contains($0) }
                XCTAssertFalse(own.isEmpty)
                for spot in own {
                    var hunt = StayHunt(question)
                    XCTAssertEqual(hunt.shape(of: 0), places[0], "nothing found yet")
                    XCTAssertEqual(hunt.tap(spot), .found)
                    XCTAssertEqual(hunt.shape(of: 0), place)
                    XCTAssertEqual(hunt.all, [place])
                }
            }
        }
    }

    /// A major chord on its own, wherever six frets of the A, D and G hold two of its shapes.
    private var withTwoShapes: [Question] {
        Question.spots(on: .adg).flatMap { lowest in
            (0..<12).map { tonic in
                Question(steps: [ProgressionStep(0)], tonic: tonic, isMinor: false, strings: .adg, lowest: lowest)
            }
        }.filter { $0.places(of: 0).count > 1 }
    }

    func testGivenUpTheAnswerShowsWhatWasFoundAndThenTheLowest() {
        var hunt = StayHunt(loop)
        for spot in loop.places(of: 0)[0] { _ = hunt.tap(spot) }
        _ = hunt.tap(loop.places(of: 1)[0][0])
        XCTAssertTrue(hunt.hasFound(0))
        XCTAssertFalse(hunt.hasFound(1), "only part of it")
        XCTAssertEqual(hunt.all, (0..<4).map { loop.places(of: $0)[0] })
    }

    // MARK: - Its sound

    func testItPlaysEachChordInItsShapeOnThoseStringsAlone() {
        let highFirst: [[Int?]] = [[3, 5, 5], [3, 3, 4], [5, 5, 5], [5, 6, 5]]
        XCTAssertEqual(loop.sound, .shapes(highFirst.map { $0 + [nil, nil, nil] }))
        XCTAssertEqual(loop.strum(loop.places(of: 1)[0]), .shape([3, 3, 4, nil, nil, nil]))
    }

    /// A bass's A, D and G are the guitar's, an octave up on the recorded guitar, at the same frets (ADR 0378 D12).
    func testABasssChordsPlayOnTheGuitarsStringsOfTheSameNames() {
        let question = Question(steps: [ProgressionStep(0)], tonic: 0, isMinor: false, strings: .adg, lowest: 0,
                                instrument: .bass)
        XCTAssertEqual(question.places(of: 0)[0].map(\.string), [2, 1, 0])
        XCTAssertEqual(question.sound, .shapes([[nil, nil, 0, 2, 3, nil]]))
    }

    // MARK: - Kept, and its words

    func testItComesBackAsItWas() throws {
        let data = try JSONEncoder().encode(QuizQuestion.stayInPosition(loop))
        XCTAssertEqual(try JSONDecoder().decode(QuizQuestion.self, from: data), .stayInPosition(loop))
    }

    func testItsWords() {
        XCTAssertEqual(QuizCopy.stayTitle(loop, 2, preference: .sharps), "Find the Am chord")
        XCTAssertEqual(QuizCopy.sub(loop, preference: .sharps),
                       "In C major, on the G, B and high E strings, frets\u{A0}3\u{A0}to\u{A0}7")
        XCTAssertEqual(QuizCopy.stayName(loop, preference: .sharps), "Four-chord loop, in C major")
        XCTAssertEqual(QuizCopy.stayHeadline(loop, right: true), "All 4 found")
        XCTAssertEqual(QuizCopy.stayHeadline(loop, right: false), "Here are all 4")
        XCTAssertEqual(QuizCopy.furthestLine(2), "From chord to chord, no string moves more than 2\u{A0}frets.")
        let row = QuizCopy.missed(.stayInPosition(loop), preference: .sharps)
        XCTAssertEqual(row.name, "\(loop.steps.numerals) in C")
        XCTAssertEqual(row.detail, "Fretboard · \(QuizCopy.letters(.gbe)), frets\u{A0}3\u{A0}to\u{A0}7")
    }

    /// On the iPhone SE its row broke after a hyphen: *G-B-* over *e, anywhere*.
    func testASetOfStringsIsNeverSplitOverTwoLines() {
        XCTAssertEqual(QuizCopy.letters(.gbe), "G-\u{2060}B-\u{2060}e")
    }

    func testItsRowSaysTheChordsTheStringsAndWhere() {
        var settings = QuizSettings()
        XCTAssertEqual(QuizCopy.value(of: .stayInPosition, in: settings),
                       "Common progressions, \(QuizCopy.letters(.gbe)), anywhere")
        settings.stayFrom = 8
        settings.stayStrings = .adg
        settings.stayKeys = .all
        XCTAssertEqual(QuizCopy.value(of: .stayInPosition, in: settings),
                       "Common progressions, \(QuizCopy.letters(.adg)), frets\u{A0}7\u{A0}to\u{A0}12, all twelve keys")
        settings.stayKeys = .common
        XCTAssertEqual(QuizCopy.value(of: .stayInPosition, in: settings, on: .bass),
                       "Common progressions, frets\u{A0}7\u{A0}to\u{A0}12")
    }
}
