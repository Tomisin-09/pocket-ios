import XCTest
@testable import Pocket

/// Bass (ADR 0378 D12): a bass player sees a bass's four strings in the neck quizzes, and hears each note on
/// the guitar's four lowest strings at the same fret, an octave above a bass.
final class QuizBassTests: XCTestCase {

    private let bass = QuizNeck.bass

    func testABassNeckIsTheGuitarsFourLowestStringsAnOctaveDown() {
        XCTAssertEqual(bass.openMidi, [43, 38, 33, 28], "G2, D2, A1 and E1")
        XCTAssertEqual(bass.strings, 0..<4)
        XCTAssertEqual(bass.midi(NeckSpot(string: 3, fret: 0)), 28)
        XCTAssertNil(bass.midi(NeckSpot(string: 4, fret: 0)), "it has no fifth string")
        XCTAssertEqual(bass.openMidi.map { $0 + bass.playedUp }, Array(QuizNeck.guitar.openMidi[2...]))
        XCTAssertEqual(QuizNeck.of(.bass), bass)
        XCTAssertEqual(QuizNeck.of(.guitar), .guitar)
        XCTAssertFalse(bass.strings.contains { first in bass.strings.contains { bass.crossesTheOddStep(first, $0) } },
                       "4ths throughout, so no G–B step")
        XCTAssertEqual(bass.pair(lower: 33, upper: 45)?.lower, NeckSpot(string: 2, fret: 0))
        XCTAssertEqual(bass.pair(lower: 33, upper: 45)?.upper, NeckSpot(string: 0, fret: 2))
    }

    func testEachBassSpotPlaysOnTheGuitarStringTwoLowerAtTheSameFret() {
        for string in bass.strings {
            for fret in QuizNeck.frets {
                let spot = NeckSpot(string: string, fret: fret)
                let played = bass.played(spot)
                XCTAssertEqual(played, NeckSpot(string: string + 2, fret: fret))
                XCTAssertEqual(GuitarPhrase.midi(played), bass.midi(spot).map { $0 + 12 }, "an octave up")
                XCTAssertEqual(bass.spot(playedAt: played), spot)
            }
        }
        XCTAssertNil(bass.spot(playedAt: NeckSpot(string: 0, fret: 0)), "the high e isn't a bass string")
        XCTAssertNil(bass.spot(playedAt: NeckSpot(string: 1, fret: 3)))
        XCTAssertEqual(QuizNeck.guitar.played(NeckSpot(string: 1, fret: 3)), NeckSpot(string: 1, fret: 3))
        XCTAssertEqual(QuizNeck.guitar.spot(playedAt: NeckSpot(string: 1, fret: 3)), NeckSpot(string: 1, fret: 3))
    }

    func testNameTheNoteOnBassAsksTheFourStringsAndFindsTheNoteFromThem() {
        var generator = SeededGenerator(seed: 40)
        for options in NoteOptions.presets + [NoteRange.naturalsFifthToTwelfth.options, NoteRange.gMajor.options] {
            for _ in 0..<100 {
                let made = NameTheNoteQuestion.make(options: options, on: .bass, asked: [], using: &generator)
                XCTAssertEqual(made.instrument, .bass)
                XCTAssertTrue(bass.strings.contains(made.spot.string))
                XCTAssertTrue(options.strings(on: bass).contains(made.spot.string))
                XCTAssertTrue(options.fretList.contains(made.spot.fret))
                XCTAssertTrue(options.pitchClasses.contains(made.pitchClass))
                XCTAssertEqual(made.sound, .note(bass.played(made.spot)))
            }
        }
        let fifth = NameTheNoteQuestion(spot: NeckSpot(string: 3, fret: 5), options: .everything, instrument: .bass)
        XCTAssertEqual(fifth.pitchClass, 9, "the E string's 5th fret is A")
        XCTAssertEqual(fifth.route?.way, .onADot, "a dot of the E string")
        XCTAssertEqual(fifth.sound, .note(NeckSpot(string: 5, fret: 5)), "A2 on the guitar's low E")
        let gString = NameTheNoteQuestion(spot: NeckSpot(string: 0, fret: 5), options: .everything, instrument: .bass)
        XCTAssertEqual(gString.route?.way, .shape(.octaveSkippingAString, then: 0), "the A string's D, an octave up")
        XCTAssertEqual(gString.route?.landmarks, [NeckSpot(string: 2, fret: 3)], "C, the A string's dot at 3")
    }

    func testTwoNotesOnBassStaysOnFourStringsWithNoGBStep() throws {
        var generator = SeededGenerator(seed: 41)
        for _ in 0..<300 {
            let made = TwoNotesQuestion.make(intervals: .all, sameNote: true, on: .bass, asked: [], using: &generator)
            XCTAssertEqual(made.instrument, .bass)
            XCTAssertTrue(bass.strings.contains(made.root.string))
            XCTAssertTrue(bass.strings.contains(made.target.string))
            let rootNote = try XCTUnwrap(bass.midi(made.root)), note = try XCTUnwrap(bass.midi(made.target))
            XCTAssertEqual(note - rootNote, made.interval)
            XCTAssertFalse(made.crossesTheGBStep)
            XCTAssertEqual(made.sound, QuizSound.twoNotes(bass.played(made.root), bass.played(made.target)))
            for pick in made.choices { XCTAssertNotNil(made.sound(ofPick: pick)) }
        }
    }

    func testTriadsOnBassUseTheADGStringsAndPlayOnTheGuitarsAtTheSameFrets() {
        var generator = SeededGenerator(seed: 42)
        var inversions = Set<TriadQuestion.Inversion>()
        for kinds in TriadKinds.allCases {
            for _ in 0..<150 {
                let made = TriadQuestion.make(kinds: kinds, on: .bass, asked: [], using: &generator)
                XCTAssertEqual(made.instrument, .bass)
                XCTAssertEqual(made.notes.map(\.string), [2, 1, 0], "A, D and G")
                XCTAssertEqual(Set(made.tones), [.root, made.isMinor ? .flatThird : .third, .fifth])
                let guitar = made.notes.map { NeckSpot(string: $0.string + 2, fret: $0.fret) }
                XCTAssertEqual(made.sound, QuizSound.arpeggioThenChord(guitar))
                inversions.insert(made.inversion)
            }
        }
        XCTAssertEqual(inversions, Set(TriadQuestion.Inversion.allCases))
    }

    /// A scale's shape on a bass is the guitar's on its four lowest strings. The open shape that shares G major's notes
    /// would lose its B, which the guitar has as an open string: on the G string it's at the 4th fret, inside the shape.
    func testTheOpenScaleShapesHaveTheirBOnABass() {
        let open: [(root: Int, scale: GuitarScale)] = [(7, .major), (4, .naturalMinor), (9, .dorian), (11, .phrygian),
                                                       (0, .lydian), (2, .mixolydian), (6, .locrian)]
        for (root, scale) in open {
            let shape = ScaleShape(root: root, scale: scale, position: 5)
            let notes = shape.notes(on: bass)
            XCTAssertEqual(notes.map(\.fret).max(), 4, "\(scale)")
            XCTAssertEqual(notes.last, NeckSpot(string: 0, fret: 4), "\(scale): the B, last since it's the highest")
        }
        let puzzles = Set(ScaleSet.toHear.scales + ScaleSet.toFinish.scales)
        var added = 0
        for scale in puzzles {
            for root in 0...11 {
                for position in 1...scale.positionCount {
                    let shape = ScaleShape(root: root, scale: scale, position: position)
                    let guitars = shape.notes(on: .guitar).compactMap(bass.spot(playedAt:))
                    let notes = shape.notes(on: bass)
                    XCTAssertEqual(Array(notes.prefix(guitars.count)), guitars, "\(shape)")
                    XCTAssertEqual(Set(notes).count, notes.count)
                    let pitches = notes.compactMap(bass.midi)
                    XCTAssertEqual(pitches, pitches.sorted(), "\(shape): low to high")
                    added += notes.count - guitars.count
                }
            }
        }
        XCTAssertEqual(added, open.count, "those seven and no others")
    }

    func testHearTheGapsShapeIsTheSameOnBassItsAStringBeingItsSecondLowest() {
        let third = GapQuestion(interval: 3, direction: .ascending, first: 50, choices: [])
        XCTAssertEqual(third.shape(on: bass), GapQuestion.Shape(root: NeckSpot(string: 2, fret: 5),
                                                                sameString: NeckSpot(string: 2, fret: 8),
                                                                nextString: NeckSpot(string: 1, fret: 3)))
        let sixth = GapQuestion(interval: 8, direction: .ascending, first: 50, choices: [])
        XCTAssertEqual(sixth.shape(on: bass).nextString, NeckSpot(string: 0, fret: 3), "past a 5th, on the G")
        XCTAssertEqual(sixth.shape(on: .guitar).nextString, NeckSpot(string: 2, fret: 3))
    }

    func testABassRoundAsksOnBassAndANeckQuestionMissedOnGuitarWaitsForTheGuitar() {
        let onGuitar = NameTheNoteQuestion(spot: NeckSpot(string: 5, fret: 1), options: .everything)
        let onBass = NameTheNoteQuestion(spot: NeckSpot(string: 3, fret: 1), options: .everything, instrument: .bass)
        let gap = GapQuestion(interval: 7, direction: .ascending, first: 45, choices: [3, 4, 7, 12])
        let missed = [QuizQuestion.nameTheNote(onGuitar), .nameTheNote(onBass), .hearTheGap(gap)].enumerated()
            .map { MissedQuestion(question: $1, missed: Date(timeIntervalSinceReferenceDate: Double($0))) }
        var generator = SeededGenerator(seed: 43)
        var settings = QuizSettings()
        settings.nameTheNote = .everything
        let items = QuizRound.make(quizzes: [.nameTheNote, .twoNotes, .triads, .hearTheGap], settings: settings,
                                   length: 12, missed: missed, on: .bass, using: &generator)
        XCTAssertEqual(items.count, 12)
        let back = items.filter(\.isBack).map(\.question)
        XCTAssertEqual(back.count, 2)
        XCTAssertTrue(back.contains(.nameTheNote(onBass)))
        XCTAssertTrue(back.contains(.hearTheGap(gap)), "Hear the gap has no neck of its own")
        XCTAssertFalse(back.contains(.nameTheNote(onGuitar)))
        for item in items where item.question.quiz != .hearTheGap {
            XCTAssertEqual(item.question.instrument, .bass, "\(item.question)")
        }
    }

    func testABassQuestionIsKeptWithItsInstrument() throws {
        let question = QuizQuestion.twoNotes(TwoNotesQuestion(ask: .put, root: NeckSpot(string: 2, fret: 3),
                                                              interval: 7, from: nil,
                                                              target: NeckSpot(string: 1, fret: 5), choices: [],
                                                              instrument: .bass))
        let data = try JSONEncoder().encode(question)
        XCTAssertEqual(try JSONDecoder().decode(QuizQuestion.self, from: data), question)
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual((object["question"] as? [String: Any])?["instrument"] as? String, "bass")
        XCTAssertNil(QuizQuestion.hearTheGap(GapQuestion(interval: 7, direction: .ascending, first: 45,
                                                         choices: [])).instrument)
    }
}
