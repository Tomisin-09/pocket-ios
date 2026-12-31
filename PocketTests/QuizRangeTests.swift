import XCTest
@testable import Pocket

/// Every note a quiz plays stays inside the recording, E2 to E5, frets 0 to 12 (ADR 0378 D6): 150 questions
/// of each quiz in each of its settings, as the mockup was checked. The interval quizzes take sample sets,
/// played every way Hear the gap plays them. Every *Hear yours* a question offers is played too.
final class QuizRangeTests: XCTestCase {

    private static let perSetting = 150
    /// Each interval alone, the quick picks and all twelve.
    private let intervalSets = [IntervalSet.all, .thirdsFourthsAndFifths, .thirdsFifthsAndOctave]
        + IntervalSet.range.compactMap { IntervalSet([$0]) }

    private func assertInside(_ phrase: GuitarPhrase?, _ what: @autoclosure () -> String,
                              file: StaticString = #filePath, line: UInt = #line) {
        guard let phrase, !phrase.picks.isEmpty else {
            return XCTFail("\(what()) plays nothing", file: file, line: line)
        }
        for pick in phrase.picks {
            let spot = pick.spot
            guard QuizNeck.guitar.strings.contains(spot.string), QuizNeck.frets.contains(spot.fret),
                  let midi = GuitarPhrase.midi(spot), (40...76).contains(midi) else {
                return XCTFail("\(what()) plays \(spot)", file: file, line: line)
            }
        }
    }

    /// Questions of `quiz` as rounds ask them, twenty at a time.
    private func questions(_ quiz: Quiz, _ settings: QuizSettings, on instrument: Instrument = .guitar,
                           seed: UInt64) -> [QuizQuestion] {
        var generator = SeededGenerator(seed: seed)
        var asked = QuizAsked()
        return (0..<Self.perSetting).map { index in
            if index.isMultiple(of: 20) { asked = QuizAsked() }
            let question = QuizMaker.question(for: quiz, settings: settings, on: instrument, asked: asked,
                                              using: &generator)
            asked.record(question)
            return question
        }
    }

    func testNameTheNoteTriadsAndChordTonesInEachSetting() {
        var count = 0
        for options in QuizNameTheNoteTests.optionsToTry {
            var settings = QuizSettings()
            settings.nameTheNote = options
            for question in questions(.nameTheNote, settings, seed: 1) { assertInside(question.sound, "\(question)") }
            count += 1
        }
        for kinds in TriadKinds.allCases {
            var settings = QuizSettings()
            settings.triadKinds = kinds
            for question in questions(.triads, settings, seed: 2) { assertInside(question.sound, "\(question)") }
            count += 1
        }
        for kinds in QuizChordToneTests.kindsToTry {
            var settings = QuizSettings()
            settings.chordToneKinds = kinds
            settings.chordTonesByEarKinds = kinds
            for quiz in [Quiz.chordTones, .chordTonesByEar] {
                for question in questions(quiz, settings, seed: 3) { assertInside(question.sound, "\(question)") }
                count += 1
            }
        }
        XCTAssertEqual(count, QuizNameTheNoteTests.optionsToTry.count + TriadKinds.allCases.count
                       + 2 * QuizChordToneTests.kindsToTry.count)
    }

    func testTwoNotesWithSampleSetsAndEveryPickAndTapHeard() {
        var count = 0
        for intervals in intervalSets {
            var settings = QuizSettings()
            settings.twoNotesIntervals = intervals
            for case .twoNotes(let question) in questions(.twoNotes, settings, seed: 4) {
                assertInside(question.sound, "\(question)")
                for pick in question.choices { assertInside(question.sound(ofPick: pick), "\(question), \(pick)") }
                for fret in QuizNeck.frets {
                    let tap = NeckSpot(string: question.answerString, fret: fret)
                    assertInside(question.sound(ofTap: tap), "\(question), \(tap)")
                }
                count += 1
            }
        }
        XCTAssertEqual(count, intervalSets.count * Self.perSetting)
    }

    func testHearTheGapWithSampleSetsEveryWayItPlays() {
        var count = 0
        for intervals in intervalSets {
            for plays in GapPlays.allCases {
                var settings = QuizSettings()
                settings.gapIntervals = intervals
                settings.gapPlays = plays
                for case .hearTheGap(let question) in questions(.hearTheGap, settings, seed: 5) {
                    assertInside(question.sound, "\(question)")
                    for pick in question.choices { assertInside(question.sound(ofPick: pick), "\(question), \(pick)") }
                    count += 1
                }
            }
        }
        XCTAssertEqual(count, intervalSets.count * GapPlays.allCases.count * Self.perSetting)
    }

    func testTheProgressionsInEachSettingAndEveryChipInEveryGap() {
        var count = 0
        for chords in FillChords.allCases {
            for hide in Hide.allCases {
                var settings = QuizSettings()
                settings.fillChords = chords
                settings.hide = hide
                for case .fillTheGaps(let question) in questions(.fillTheGaps, settings, seed: 6) {
                    assertInside(question.sound, "\(question)")
                    // Which chord a chip plays depends on the key, not the gap, so one gap hears every chip.
                    if let place = question.hidden.first {
                        for chip in chords.chips {
                            assertInside(question.sound(of: [place: chip]), "\(question), \(chip) at \(place)")
                        }
                    }
                    count += 1
                }
            }
        }
        for case .whichProgression(let question) in questions(.whichProgression, QuizSettings(), seed: 7) {
            assertInside(question.sound, "\(question)")
            for pick in question.options.indices { assertInside(question.sound(ofPick: pick), "\(question), \(pick)") }
            count += 1
        }
        XCTAssertEqual(count, (FillChords.allCases.count * Hide.allCases.count + 1) * Self.perSetting)
    }

    /// The scale puzzles (ADR 0404 D6): each of Which scale?'s seven on every root, and everything the two on the
    /// neck can ask, in the most common shape and all five, on both necks.
    func testEveryScaleAndShapeTheScalePuzzlesPlay() {
        for scale in ScaleSet.toHear.scales {
            for root in 0..<12 {
                assertInside(WhichScaleQuestion(root: root, scale: scale, scales: .toHear).sound, "\(scale) on \(root)")
            }
        }
        var count = 0
        for instrument in [Instrument.guitar, .bass] {
            for drawn in ScaleShapes.allCases {
                let starts = ModeStart.allCases.flatMap { start in start.offers.scales.map { (start, $0) } }
                for question in starts.flatMap({
                    MakeTheModeQuestion.questions($1, from: $0, drawn, on: instrument)
                }) {
                    assertInside(question.sound, "\(question)")
                    for place in question.places {
                        assertInside(question.sound(moving: place), "\(question) at \(place)")
                    }
                    count += 1
                }
                for shape in ScaleSet.toFinish.scales.flatMap({
                    ScaleShape.drawable($0, drawn, on: .of(instrument))
                }) {
                    let question = FinishTheScaleQuestion(root: shape.root, scale: shape.scale,
                                                          position: shape.position, missing: [],
                                                          instrument: instrument)
                    assertInside(question.sound, "\(question)")
                    count += 1
                }
            }
        }
        XCTAssertGreaterThan(count, 600, "both puzzles, every shape")
    }

    /// Chords in the scale (ADR 0436): every chord it can ask for, in every shape on both necks. Another number's, heard beside
    /// one at the neck's end, can reach the 15th fret, which the recording has for a string alone (ADR 0381).
    func testEveryChordInTheScaleAndEveryNumberBesideIt() {
        var count = 0, highest = 0
        for instrument in [Instrument.guitar, .bass] {
            for place in ChordInScaleQuestion.places(.allFive, on: instrument) {
                let question = ChordInScaleQuestion(place, asksFor: .number, numbers: .allSix, instrument: instrument)
                assertInside(question.sound, "\(question)")
                for pick in question.choices(in: .allFive) where pick != question.numeral {
                    let picks = question.sound(of: pick).picks
                    XCTAssertGreaterThanOrEqual(picks.count, 3, "\(question), \(pick)")
                    XCTAssertTrue(picks.compactMap { GuitarPhrase.midi($0.spot) }.allSatisfy((40...79).contains))
                    highest = max(highest, picks.map(\.spot.fret).max() ?? 0)
                }
                count += 1
            }
        }
        XCTAssertEqual(count, 635 + 215)
        XCTAssertLessThanOrEqual(highest, 15)
        XCTAssertGreaterThanOrEqual(GuitarBank.mediumOnly.last ?? 0, 79)
    }

    func testTheNeckQuizzesOnBassPlayInsideTheRecordingToo() {
        var count = 0
        for options in QuizNameTheNoteTests.optionsToTry {
            var settings = QuizSettings()
            settings.nameTheNote = options
            for question in questions(.nameTheNote, settings, on: .bass, seed: 8) {
                assertInside(question.sound, "\(question)")
                count += 1
            }
        }
        for intervals in intervalSets {
            var settings = QuizSettings()
            settings.twoNotesIntervals = intervals
            for case .twoNotes(let question) in questions(.twoNotes, settings, on: .bass, seed: 9) {
                assertInside(question.sound, "\(question)")
                for pick in question.choices { assertInside(question.sound(ofPick: pick), "\(question), \(pick)") }
                for fret in QuizNeck.frets {
                    let tap = NeckSpot(string: question.answerString, fret: fret)
                    assertInside(question.sound(ofTap: tap), "\(question), \(tap)")
                }
                count += 1
            }
        }
        for kinds in TriadKinds.allCases {
            var settings = QuizSettings()
            settings.triadKinds = kinds
            for question in questions(.triads, settings, on: .bass, seed: 10) {
                assertInside(question.sound, "\(question)")
                count += 1
            }
        }
        let expected = (QuizNameTheNoteTests.optionsToTry.count + intervalSets.count + TriadKinds.allCases.count)
            * Self.perSetting
        XCTAssertEqual(count, expected)
    }
}
