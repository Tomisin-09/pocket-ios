import XCTest
@testable import Pocket

/// Find the note (ADR 0379 D4): a note's name, and where it is, on one string or every place the options ask
/// it, and how it sounds.
final class QuizFindTheNoteTests: XCTestCase {

    private func spot(_ string: Int, _ fret: Int) -> NeckSpot { NeckSpot(string: string, fret: fret) }

    private func pitchClass(_ spot: NeckSpot, on neck: QuizNeck = .guitar) -> Int? { neck.midi(spot).map { $0 % 12 } }

    private var everyPlace: NoteOptions {
        var options = NoteOptions.everything
        options.everyPlace = true
        return options
    }

    func testOneStringAsksANoteAtAPlaceTheOptionsAskNeverTheOneJustAsked() {
        var generator = SeededGenerator(seed: 51)
        for instrument in [Instrument.guitar, .bass] {
            let neck = QuizNeck.of(instrument)
            for options in QuizNameTheNoteTests.optionsToTry {
                let pool = options.askedPlaces(on: neck)
                var asked: [FindTheNoteQuestion] = []
                for index in 0..<60 {
                    if index.isMultiple(of: 20) { asked = [] }
                    let question = FindTheNoteQuestion.make(options: options, on: instrument, asked: asked,
                                                            using: &generator)
                    let place = question.spot ?? spot(-1, -1)
                    XCTAssertFalse(question.isEveryPlace)
                    XCTAssertTrue(pool.contains(place), "\(options): \(place)")
                    XCTAssertEqual(pitchClass(place, on: neck), question.pitchClass)
                    XCTAssertEqual(question.instrument, instrument)
                    if Set(pool.compactMap { pitchClass($0, on: neck) }).count > 1, let last = asked.last {
                        XCTAssertNotEqual(question.pitchClass, last.pitchClass, "\(options): not the note just asked")
                    }
                    asked.append(question)
                }
            }
        }
    }

    func testEveryPlaceAsksEachNoteBeforeOneComesAgain() {
        var generator = SeededGenerator(seed: 52)
        var asked: [FindTheNoteQuestion] = []
        for _ in 0..<12 {
            let question = FindTheNoteQuestion.make(options: everyPlace, asked: asked, using: &generator)
            XCTAssertTrue(question.isEveryPlace)
            XCTAssertNil(question.spot)
            asked.append(question)
        }
        XCTAssertEqual(Set(asked.map(\.pitchClass)), Set(0...11), "all twelve, once each")
        let naturals = NoteOptions(notes: .naturals, frets: .whole)
        var withNaturals = naturals
        withNaturals.everyPlace = true
        for _ in 0..<50 {
            let question = FindTheNoteQuestion.make(options: withNaturals, asked: [], using: &generator)
            XCTAssertTrue(naturals.pitchClasses.contains(question.pitchClass))
        }
    }

    /// G, every place on a guitar's first twelve frets: seven of them, low string first.
    func testThePlacesAreTheOptionsAndTheRingsAreEveryPlaceOnTheNeck() {
        let gEverywhere = FindTheNoteQuestion(pitchClass: 7, spot: nil, options: everyPlace)
        XCTAssertEqual(gEverywhere.places, [spot(5, 3), spot(4, 10), spot(3, 5), spot(2, 0), spot(2, 12),
                                            spot(1, 8), spot(0, 3)])
        XCTAssertEqual(gEverywhere.everywhere, gEverywhere.places)
        var lowTwo = NoteOptions.rootStrings
        lowTwo.everyPlace = true
        let gLow = FindTheNoteQuestion(pitchClass: 7, spot: nil, options: lowTwo)
        XCTAssertEqual(gLow.places, [spot(5, 3), spot(4, 10)], "the low E and A only")
        XCTAssertEqual(gLow.everywhere.count, 7, "the rings show the rest of the neck")
        var open = NoteOptions.openPosition
        open.everyPlace = true
        XCTAssertEqual(FindTheNoteQuestion(pitchClass: 7, spot: nil, options: open).places,
                       [spot(5, 3), spot(3, 5), spot(2, 0), spot(0, 3)], "frets 0 to 5")
        let bassG = FindTheNoteQuestion(pitchClass: 7, spot: nil, options: everyPlace, instrument: .bass)
        XCTAssertEqual(bassG.places, [spot(3, 3), spot(2, 10), spot(1, 5), spot(0, 0), spot(0, 12)])
    }

    func testOnOneStringATapOnThatStringAnswersAndAnyFretWithTheNoteIsRight() {
        let lowE = FindTheNoteQuestion(pitchClass: 4, spot: spot(5, 0), options: .everything)
        XCTAssertTrue(lowE.answers(spot(5, 7)))
        XCTAssertFalse(lowE.answers(spot(4, 7)), "another string plays, and waits")
        XCTAssertTrue(lowE.isRight(spot(5, 0)))
        XCTAssertTrue(lowE.isRight(spot(5, 12)), "the octave is the same note")
        XCTAssertFalse(lowE.isRight(spot(5, 11)))
        let bass = FindTheNoteQuestion(pitchClass: 9, spot: spot(3, 5), options: .everything, instrument: .bass)
        XCTAssertTrue(bass.isRight(spot(3, 5)))
        XCTAssertTrue(bass.isRight(spot(2, 0)), "the open A")
    }

    func testItPlaysTheOnePlaceOrEveryPlaceRisingAPlaceGapApart() {
        let one = FindTheNoteQuestion(pitchClass: 7, spot: spot(3, 5), options: .everything)
        XCTAssertEqual(one.sound, .note(spot(3, 5)))
        let every = FindTheNoteQuestion(pitchClass: 7, spot: nil, options: everyPlace)
        let picks = every.sound.picks
        XCTAssertEqual(picks.count, 7)
        XCTAssertEqual(picks.map(\.time), (0..<7).map { Double($0) * QuizSound.placesGap })
        XCTAssertEqual(QuizSound.placesGap, 0.3, "the mockup's")
        let pitches = picks.compactMap { GuitarPhrase.midi($0.spot) }
        XCTAssertEqual(pitches, pitches.sorted(), "low to high")
        XCTAssertEqual(Set(pitches.map { $0 % 12 }), [7])
        let bass = FindTheNoteQuestion(pitchClass: 7, spot: nil, options: everyPlace, instrument: .bass)
        let rising = bass.places.sorted { (bass.neck.midi($0) ?? 0) < (bass.neck.midi($1) ?? 0) }
        XCTAssertEqual(bass.sound.picks.map(\.spot), rising.map(bass.neck.played), "on the recorded guitar")
    }

    func testAQuestionIsKeptAndReadBackAsItWas() throws {
        let questions: [QuizQuestion] = [
            .findTheNote(FindTheNoteQuestion(pitchClass: 7, spot: spot(3, 5), options: .theDots)),
            .findTheNote(FindTheNoteQuestion(pitchClass: 10, spot: nil, options: everyPlace, instrument: .bass))
        ]
        let read = try JSONDecoder().decode([QuizQuestion].self, from: JSONEncoder().encode(questions))
        XCTAssertEqual(read, questions)
        XCTAssertEqual(read.map(\.quiz), [.findTheNote, .findTheNote])
        XCTAssertEqual(read.map(\.instrument), [.guitar, .bass])
    }
}
