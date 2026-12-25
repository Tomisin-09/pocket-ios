import XCTest
@testable import Pocket

/// Name the note (ADR 0378 D2): a dot on the neck, and which note it is, asked from the notes, frets and
/// strings the options pick (ADR 0379 D1). The way the answer finds it is `QuizRouteTests`.
final class QuizNameTheNoteTests: XCTestCase {

    /// A spread of options: the presets, each kind of notes and frets, a key with sharps and one with flats,
    /// the player's own range and one string.
    static var optionsToTry: [NoteOptions] {
        var all = NoteOptions.presets
        for notes in NoteOptions.Notes.allCases {
            for frets in NoteOptions.Frets.allCases {
                all.append(NoteOptions(notes: notes, key: notes == .key ? 2 : 7, frets: frets, strings: [1, 2, 4]))
            }
        }
        var own = NoteOptions(notes: .key, key: 6, frets: .own)
        own.setOwn(low: 9, high: 11)
        all.append(own)
        all.append(NoteOptions(notes: .key, key: 10, frets: .whole, strings: [3]))
        return all
    }

    func testItAsksOnlyTheOptionsNotesAtTheirFretsOnTheirStrings() {
        var generator = SeededGenerator(seed: 1)
        let neck = QuizNeck.guitar
        for options in Self.optionsToTry {
            let strings = options.strings(on: neck)
            let places = options.places(on: neck)
            XCTAssertFalse(places.isEmpty, "\(options) asks somewhere")
            var notes = Set<Int>()
            for _ in 0..<300 {
                let question = NameTheNoteQuestion.make(options: options, asked: [], using: &generator)
                XCTAssertTrue(places.contains(question.spot), "\(options): \(question.spot)")
                XCTAssertTrue(options.fretList.contains(question.spot.fret), "\(options): fret \(question.spot.fret)")
                XCTAssertTrue(strings.contains(question.spot.string), "\(options): string \(question.spot.string)")
                XCTAssertTrue(options.pitchClasses.contains(question.pitchClass), "\(options)")
                XCTAssertEqual(question.choices, options.pitchClasses)
                XCTAssertEqual(question.options, options)
                notes.insert(question.pitchClass)
            }
            let placed = Set(places.compactMap { neck.midi($0).map { $0 % 12 } })
            XCTAssertEqual(notes, placed, "\(options): every note it asks somewhere comes up")
        }
    }

    /// Sharps and flats on the D string's dots ask no place: a round asks them along the whole D string.
    func testOptionsThatAskNoPlaceAskAlongTheWholeOfTheirStrings() {
        let none = NoteOptions(notes: .sharpsAndFlats, frets: .dots, strings: [2])
        XCTAssertTrue(none.places(on: .guitar).isEmpty)
        let asked = none.askedPlaces(on: .guitar)
        XCTAssertEqual(asked.map(\.string), Array(repeating: 3, count: 5), "the D string")
        XCTAssertEqual(Set(asked.compactMap { QuizNeck.guitar.midi($0).map { $0 % 12 } }), [1, 3, 6, 8, 10])
        var generator = SeededGenerator(seed: 3)
        for _ in 0..<50 {
            let question = NameTheNoteQuestion.make(options: none, asked: [], using: &generator)
            XCTAssertTrue(asked.contains(question.spot))
            XCTAssertTrue(question.choices.contains(question.pitchClass), "always one of its answers")
        }
        XCTAssertEqual(none.light(on: .guitar), QuizNeckLight(strings: [3], frets: Set(0...12)),
                       "the neck lights the whole D string")
        XCTAssertEqual(none.fretsShown(on: .guitar), 0...12)
    }

    /// ADR 0404 D1: a round only ever leaves the settings where they hold no note at all, and that's one choice of
    /// every one there is: *Only sharps and flats*, on *The dots*, along the D string alone.
    func testOnlyOneChoiceOfEveryOneThereIsHasNoNoteToAsk() {
        var empty: [String] = []
        for neck in [QuizNeck.guitar, .bass] {
            for strings in 1..<64 {
                let chosen = Set((0..<6).filter { strings & (1 << $0) != 0 })
                for notes in NoteOptions.Notes.allCases {
                    for key in notes == .key ? Array(0...11) : [7] {
                        for frets in NoteOptions.Frets.allCases where frets != .own {
                            let options = NoteOptions(notes: notes, key: key, frets: frets, strings: chosen)
                            if options.places(on: neck).isEmpty { empty.append("\(notes) \(frets) \(chosen.sorted())") }
                        }
                        // Any own range holds one of three frets in a row, so the shortest are enough.
                        for low in 0...10 {
                            var options = NoteOptions(notes: notes, key: key, frets: .own, strings: chosen)
                            options.setOwn(low: low, high: low + 2)
                            if options.places(on: neck).isEmpty { empty.append("\(notes) \(low) \(chosen.sorted())") }
                        }
                    }
                }
            }
        }
        // On a bass, which has none of a guitar's top two, the D string with either of those is the D string alone.
        XCTAssertEqual(Set(empty), ["sharpsAndFlats dots [2]", "sharpsAndFlats dots [2, 4]",
                                    "sharpsAndFlats dots [2, 5]", "sharpsAndFlats dots [2, 4, 5]"])
    }

    /// ADR 0404 D2: the neck shows the frets set, and any between them.
    func testTheNeckShowsTheFretsSet() {
        XCTAssertEqual(NoteOptions.openPosition.fretsShown(on: .guitar), 0...5)
        XCTAssertEqual(NoteOptions(frets: .upTheNeck).fretsShown(on: .guitar), 5...12)
        XCTAssertEqual(NoteOptions.theDots.fretsShown(on: .guitar), 3...12)
        XCTAssertEqual(NoteOptions.theDots.light(on: .guitar).frets, [3, 5, 7, 9, 12], "and lights the dots alone")
        XCTAssertEqual(NoteOptions.everything.fretsShown(on: .bass), 0...12)
        var own = NoteOptions(frets: .own)
        own.setOwn(low: 4, high: 7)
        XCTAssertEqual(own.fretsShown(on: .guitar), 4...7)
    }

    func testThePresetsAreTheMockupsFour() {
        let neck = QuizNeck.guitar
        XCTAssertEqual(NoteOptions.openPosition.pitchClasses, [0, 2, 4, 5, 7, 9, 11])
        XCTAssertEqual(NoteOptions.openPosition.fretList, Array(0...5))
        XCTAssertEqual(NoteOptions.openPosition.strings(on: neck), Array(0...5))
        XCTAssertEqual(NoteOptions.theDots.fretList, [3, 5, 7, 9, 12])
        XCTAssertEqual(NoteOptions.theDots.strings(on: neck), [4, 5], "the A and the low E")
        XCTAssertEqual(NoteOptions.rootStrings.fretList, Array(0...12))
        XCTAssertEqual(NoteOptions.rootStrings.strings(on: neck), [4, 5])
        XCTAssertEqual(NoteOptions.everything.pitchClasses, Array(0...11))
        XCTAssertEqual(NoteOptions.everything.places(on: neck).count, 78, "six strings, thirteen frets")
        XCTAssertEqual(QuizSettings().nameTheNote, .openPosition, "where Name the note starts")
        XCTAssertEqual(QuizSettings().findTheNote, .openPosition, "and Find the note")
    }

    func testTheNotesAreTheirPitchClassesAKeysFromItsTonic() {
        XCTAssertEqual(NoteOptions(notes: .sharpsAndFlats).pitchClasses, [1, 3, 6, 8, 10])
        XCTAssertEqual(NoteOptions(notes: .key, key: 7).pitchClasses, [7, 9, 11, 0, 2, 4, 6], "G major from G")
        XCTAssertEqual(NoteOptions(notes: .key, key: 3).pitchClasses, [3, 5, 7, 8, 10, 0, 2], "E♭ major")
    }

    func testTheOwnRangeKeepsThreeFretsOnTheNeck() {
        var options = NoteOptions(frets: .own)
        XCTAssertEqual(options.fretList, Array(3...8), "3 to 8 to start")
        options.setOwn(low: 7, high: 8)
        XCTAssertEqual(options.fretList, Array(3...8), "two frets is too few: it stays")
        options.setOwn(low: 6, high: 8)
        XCTAssertEqual(options.fretList, [6, 7, 8], "three is enough")
        options.setOwn(low: -1, high: 8)
        options.setOwn(low: 6, high: 13)
        XCTAssertEqual(options.fretList, [6, 7, 8], "off the neck stays")
        options.setOwn(low: 0, high: 12)
        XCTAssertEqual(options.fretList, Array(0...12))
    }

    func testTheStringsAreCountedFromTheLowestAndNeverNone() {
        var options = NoteOptions(strings: [0, 1])
        XCTAssertEqual(options.strings(on: .guitar), [4, 5], "the low E and the A on a guitar")
        XCTAssertEqual(options.strings(on: .bass), [2, 3], "and on a bass")
        options.setStrings([])
        XCTAssertEqual(options.strings(on: .guitar), [4, 5], "none leaves them as they were")
        options.setStrings([4, 5])
        XCTAssertEqual(options.strings(on: .guitar), [0, 1], "the B and the high e")
        XCTAssertEqual(options.strings(on: .bass), [0, 1, 2, 3], "a bass has neither, so it asks all four")
        XCTAssertTrue(options.asksEveryString(on: .bass))
        XCTAssertFalse(options.asksEveryString(on: .guitar))
    }

    func testItDoesntAskASpotTheRoundHasAskedWhileOneIsLeft() {
        var generator = SeededGenerator(seed: 2)
        var asked: [NeckSpot] = []
        // The naturals to the 5th fret are four on each string: 24 spots.
        for _ in 0..<24 {
            let question = NameTheNoteQuestion.make(options: .openPosition, asked: asked, using: &generator)
            XCTAssertFalse(asked.contains(question.spot), "\(question.spot) again with spots left")
            asked.append(question.spot)
        }
        let again = NameTheNoteQuestion.make(options: .openPosition, asked: asked, using: &generator)
        XCTAssertTrue(asked.contains(again.spot), "with every spot asked, one is asked again")
    }

    func testTheAnswerIsTheDotsNoteAndHearItPlaysItWhereItIs() {
        let spot = NeckSpot(string: 4, fret: 3)
        let question = NameTheNoteQuestion(spot: spot, options: .openPosition)
        XCTAssertEqual(question.pitchClass, 0, "the A string's 3rd fret is C")
        XCTAssertTrue(question.isRight(0))
        XCTAssertFalse(question.isRight(2))
        XCTAssertEqual(question.sound, .note(spot))
        XCTAssertEqual(NameTheNoteQuestion(spot: NeckSpot(string: 0, fret: 12), options: .everything).pitchClass, 4)
    }

    /// The phone has questions kept by slice 3 of ADR 0378, which wrote the range, not options.
    func testAQuestionKeptBeforeTheOptionsReadsBackAsTheSameNotes() throws {
        let kept = #"{"quiz":"nameTheNote","question":{"spot":{"string":4,"fret":3},"range":"gMajor","#
            + #""instrument":"guitar"}}"#
        let read = try JSONDecoder().decode(QuizQuestion.self, from: Data(kept.utf8))
        guard case .nameTheNote(let question) = read else { return XCTFail("\(read)") }
        XCTAssertEqual(question.spot, NeckSpot(string: 4, fret: 3))
        XCTAssertEqual(question.options.notes, .key)
        XCTAssertEqual(question.options.key, 7)
        XCTAssertEqual(question.choices, [7, 9, 11, 0, 2, 4, 6], "G major's notes, as the range asked")
        for range in NoteRange.allCases {
            let old = #"{"spot":{"string":5,"fret":0},"range":"\#(range.rawValue)","instrument":"bass"}"#
            let question = try JSONDecoder().decode(NameTheNoteQuestion.self, from: Data(old.utf8))
            XCTAssertEqual(question.options, range.options)
            XCTAssertEqual(question.instrument, .bass)
        }
        let again = try JSONDecoder().decode(QuizQuestion.self, from: JSONEncoder().encode(read))
        XCTAssertEqual(again, read, "and it's kept with its options from now on")
    }

    func testTheEarlierRangesAreTheSameOptions() {
        XCTAssertEqual(NoteRange.naturalsToFifth.options, .openPosition)
        XCTAssertEqual(NoteRange.naturalsFifthToTwelfth.options.fretList, Array(5...12))
        XCTAssertEqual(NoteRange.naturalsFifthToTwelfth.options.pitchClasses, [0, 2, 4, 5, 7, 9, 11])
        XCTAssertEqual(NoteRange.allTwelve.options, .everything)
        XCTAssertEqual(NoteRange.gMajor.options.pitchClasses, [7, 9, 11, 0, 2, 4, 6])
        XCTAssertEqual(NoteRange.gMajor.options.fretList, Array(0...12))
    }
}
