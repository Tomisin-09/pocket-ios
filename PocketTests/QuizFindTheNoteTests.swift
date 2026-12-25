import XCTest
@testable import Pocket

/// Find the note (ADR 0379 D4): a note's name, and where it is, on one string or every place the options ask
/// it, and how it sounds.
final class QuizFindTheNoteTests: XCTestCase {

    private func spot(_ string: Int, _ fret: Int) -> NeckSpot { NeckSpot(string: string, fret: fret) }

    private func pitchClass(_ spot: NeckSpot, on neck: QuizNeck = .guitar) -> Int? { neck.midi(spot).map { $0 % 12 } }

    private func asking(_ asksFor: NoteOptions.AskFor, in options: NoteOptions = .everything) -> NoteOptions {
        var options = options
        options.asksFor = asksFor
        return options
    }

    private var everyPlace: NoteOptions { asking(.everyPlace) }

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
        for _ in 0..<50 {
            let question = FindTheNoteQuestion.make(options: asking(.everyPlace, in: naturals), asked: [],
                                                    using: &generator)
            XCTAssertTrue(naturals.pitchClasses.contains(question.pitchClass))
        }
    }

    /// G, every place on a guitar's first twelve frets: seven of them, low string first.
    func testThePlacesAreTheOptionsAndTheRingsAreEveryPlaceOnTheNeck() {
        let gEverywhere = FindTheNoteQuestion(pitchClass: 7, spot: nil, options: everyPlace)
        XCTAssertEqual(gEverywhere.places, [spot(5, 3), spot(4, 10), spot(3, 5), spot(2, 0), spot(2, 12),
                                            spot(1, 8), spot(0, 3)])
        XCTAssertEqual(gEverywhere.everywhere, gEverywhere.places)
        let gLow = FindTheNoteQuestion(pitchClass: 7, spot: nil, options: asking(.everyPlace, in: .rootStrings))
        XCTAssertEqual(gLow.places, [spot(5, 3), spot(4, 10)], "the low E and A only")
        XCTAssertEqual(gLow.everywhere.count, 7, "the rings show the rest of the neck")
        let open = asking(.everyPlace, in: .openPosition)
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

    /// ADR 0404 D1: a fret outside the settings is never right or wrong, so the neck lights where the answer can
    /// be and a tap counts there and nowhere else.
    func testATapCountsOnlyWhereTheSettingsAsk() {
        var low = NoteOptions(notes: .all, frets: .own)
        low.setOwn(low: 0, high: 5)
        let lowE = FindTheNoteQuestion(pitchClass: 4, spot: spot(5, 0), options: low)
        XCTAssertEqual(lowE.light, QuizNeckLight(strings: [5], frets: Set(0...5)))
        XCTAssertTrue(lowE.answers(spot(5, 0)))
        XCTAssertFalse(lowE.answers(spot(5, 12)), "the octave is right, but it's outside the frets set")
        XCTAssertFalse(lowE.answers(spot(5, 6)))
        let dots = FindTheNoteQuestion(pitchClass: 7, spot: nil, options: asking(.everyPlace, in: .theDots))
        XCTAssertEqual(dots.light, QuizNeckLight(strings: [4, 5], frets: [3, 5, 7, 9, 12]))
        XCTAssertTrue(dots.answers(spot(4, 9)))
        XCTAssertFalse(dots.answers(spot(4, 10)), "between the dots")
        XCTAssertFalse(dots.answers(spot(3, 5)), "a string that isn't set")
        for options in QuizNameTheNoteTests.optionsToTry {
            for asksFor in [NoteOptions.AskFor.oneString, .everyPlace] {
                var generator = SeededGenerator(seed: 53)
                let question = FindTheNoteQuestion.make(options: asking(asksFor, in: options), asked: [],
                                                        using: &generator)
                XCTAssertTrue(question.places.allSatisfy { question.isEveryPlace ? question.answers($0) : true })
                if let place = question.spot { XCTAssertTrue(question.answers(place), "\(options): the place asked") }
            }
        }
    }

    /// ADR 0404 D3: *Both* asks half one way and half the other, and never the same note twice running.
    func testBothAsksHalfOnOneStringAndHalfForEveryPlace() {
        var generator = SeededGenerator(seed: 54)
        var first = Set<Bool>()
        for _ in 0..<20 {
            var asked: [FindTheNoteQuestion] = []
            for index in 0..<20 {
                let question = FindTheNoteQuestion.make(options: asking(.both), asked: asked, using: &generator)
                XCTAssertNotEqual(question.pitchClass, asked.last?.pitchClass, "not the note just asked")
                asked.append(question)
                let every = asked.filter(\.isEveryPlace).count
                XCTAssertLessThanOrEqual(abs(2 * every - asked.count), 1, "even all the way: \(index)")
            }
            first.insert(asked[0].isEveryPlace)
        }
        XCTAssertEqual(first, [true, false], "a round can start either way")
    }

    /// The answer counts the other places its neck shows, the one the way to it starts from among them: G on the D
    /// string is found from the low E's 3rd fret, which is a G too.
    func testTheOtherPlacesCountTheOneTheWayStartsFrom() throws {
        let gOnD = FindTheNoteQuestion(pitchClass: 7, spot: spot(3, 5), options: .openPosition)
        XCTAssertEqual(try XCTUnwrap(NeckRoute(to: spot(3, 5), on: .guitar)).landmarks, [spot(5, 3)])
        XCTAssertEqual(gOnD.others(than: spot(3, 5), within: 0...5), [spot(5, 3), spot(2, 0), spot(0, 3)])
        XCTAssertEqual(gOnD.others(than: spot(3, 5), within: 0...12).count, 6, "all seven but this one")
        XCTAssertEqual(gOnD.others(than: spot(3, 5), within: 4...6), [])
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
