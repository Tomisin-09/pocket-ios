import XCTest
@testable import Pocket

/// *Mix sharps and flats* in Find the note (ADR 0433 D4): a note with two names is asked by one and then the other. In a
/// key the key names it, a natural has one name, and off, it's the player's own way, as it always was.
final class QuizMixedNamesTests: XCTestCase {

    private func spot(_ string: Int, _ fret: Int) -> NeckSpot { NeckSpot(string: string, fret: fret) }

    private func mixed(_ options: NoteOptions = .everything,
                       _ asksFor: NoteOptions.AskFor = .oneString) -> NoteOptions {
        var options = options
        options.mixesNames = true
        options.asksFor = asksFor
        return options
    }

    private func round(_ options: NoteOptions, of count: Int, seed: UInt64) -> [FindTheNoteQuestion] {
        var generator = SeededGenerator(seed: seed)
        var asked: [FindTheNoteQuestion] = []
        for _ in 0..<count { asked.append(.make(options: options, asked: asked, using: &generator)) }
        return asked
    }

    /// Every note asked twice comes by its other name, and a round's sharps and flats are never more than a few apart.
    func testANoteIsAskedByOneNameAndThenTheOther() {
        var firsts = Set<NoteSpelling>()
        for asksFor in NoteOptions.AskFor.allCases {
            for seed in 1...25 as ClosedRange<UInt64> {
                let options = mixed(NoteOptions(notes: .sharpsAndFlats, frets: .whole), asksFor)
                let asked = round(options, of: 20, seed: seed)
                XCTAssertTrue(asked.allSatisfy { $0.spelling != nil })
                for note in Set(asked.map(\.pitchClass)) {
                    let names = asked.filter { $0.pitchClass == note }.compactMap(\.spelling)
                    for (name, next) in zip(names, names.dropFirst()) {
                        XCTAssertEqual(next, name.other, "\(note) came by the same name twice running")
                    }
                }
                let newOnes = asked.enumerated().filter { index, question in
                    !asked[..<index].contains { $0.pitchClass == question.pitchClass }
                }.map(\.element)
                let flats = newOnes.filter { $0.spelling == .flats }.count
                XCTAssertTrue((1...4).contains(flats), "\(flats) of the five notes' first names are flats")
                firsts.insert(asked[0].spelling ?? .sharps)
            }
        }
        XCTAssertEqual(firsts, [.sharps, .flats], "a round can start with either")
    }

    /// With one note to ask, F♯, its name takes turns.
    func testOneNoteTakesTurns() {
        var options = mixed(NoteOptions(notes: .sharpsAndFlats, frets: .own, strings: [0]))
        options.setOwn(low: 0, high: 2)
        XCTAssertEqual(options.askedPlaces(on: .guitar), [spot(5, 2)])
        let names = round(options, of: 8, seed: 3).compactMap(\.spelling)
        XCTAssertEqual(names.count, 8)
        for (name, next) in zip(names, names.dropFirst()) { XCTAssertEqual(next, name.other) }
    }

    func testANaturalAKeysNoteAndTheSwitchOffLeaveTheNameAsItWas() {
        for question in round(mixed(), of: 40, seed: 5) {
            XCTAssertEqual(question.spelling != nil, NoteSpelling.hasTwoNames(question.pitchClass),
                           "\(question.pitchClass)")
        }
        for options in [mixed(NoteOptions(notes: .key, key: 5, frets: .whole)), mixed(.openPosition), .everything] {
            XCTAssertFalse(options.asksByBothNames)
            XCTAssertTrue(round(options, of: 40, seed: 6).allSatisfy { $0.spelling == nil })
        }
        XCTAssertEqual((0..<12).filter(NoteSpelling.hasTwoNames), [1, 3, 6, 8, 10])
    }

    // MARK: - What it says

    func testItSaysTheNameItsAskedByWhateverThePlayersOwnIs() {
        var question = FindTheNoteQuestion(pitchClass: 1, spot: spot(4, 4), options: mixed())
        question.spelling = .flats
        for preference in NoteSpelling.allCases {
            XCTAssertEqual(QuizCopy.findTitle(question, preference: preference), "Find D♭")
            XCTAssertEqual(QuizCopy.findHeadline(question, right: false, preference: preference), "Here's D♭")
            XCTAssertEqual(QuizCopy.others(3, question, onEveryFret: true, preference: preference),
                           "Every other D♭ is circled.")
            XCTAssertEqual(QuizCopy.strayName(spot(4, 6), question, preference: preference), "E♭",
                           "a wrong one, the same way")
            XCTAssertEqual(QuizCopy.missed(.findTheNote(question), preference: preference).name, "D♭")
        }
        XCTAssertEqual(QuizCopy.otherName(question), "D♭ and C♯ are the same note.")
        question.spelling = .sharps
        XCTAssertEqual(QuizCopy.findTitle(question, preference: .flats), "Find C♯")
        XCTAssertEqual(QuizCopy.otherName(question), "C♯ and D♭ are the same note.")
        question.spelling = nil
        XCTAssertEqual(QuizCopy.findTitle(question, preference: .flats), "Find D♭", "the player's own way")
        XCTAssertEqual(QuizCopy.strayName(spot(4, 6), question, preference: .sharps), "D♯")
        XCTAssertNil(QuizCopy.otherName(question))
    }

    func testTheRowSaysTheNamesAreMixedOnlyWhereTheyAre() {
        func words(_ options: NoteOptions) -> String { QuizCopy.notesWords(options, preference: .sharps) }
        XCTAssertEqual(words(mixed()), "All twelve, ♯ and ♭ mixed")
        XCTAssertEqual(words(mixed(NoteOptions(notes: .sharpsAndFlats))), "Sharps and flats, mixed")
        XCTAssertEqual(words(.everything), "All twelve")
        XCTAssertEqual(words(NoteOptions(notes: .sharpsAndFlats)), "Sharps and flats")
        XCTAssertEqual(words(mixed(.openPosition)), "Naturals")
        XCTAssertEqual(words(mixed(NoteOptions(notes: .key, key: 3))), "In E♭ major")
    }

    // MARK: - Missed questions

    /// It comes back by the name it was missed by. With the names no longer mixed it's asked the player's own way.
    func testAMissedNameComesBackAsItWasAsked() throws {
        for place in [spot(4, 4), nil] {
            let options = mixed(.everything, place == nil ? .everyPlace : .oneString)
            var missed = FindTheNoteQuestion(pitchClass: 1, spot: place, options: options)
            missed.spelling = .flats
            XCTAssertEqual(try XCTUnwrap(missed.within(options)).spelling, .flats)
            var off = options
            off.mixesNames = false
            XCTAssertNil(try XCTUnwrap(missed.within(off)).spelling)
        }
    }

    /// Finding C♯ doesn't say you know D♭, so the two are kept apart; asked the player's own way, it answers for both.
    func testTheTwoNamesAreTwoQuestionsWhileTheyreMixed() {
        func asked(_ spelling: NoteSpelling?, fret: Int = 4) -> QuizQuestion {
            .findTheNote(FindTheNoteQuestion(pitchClass: 1, spot: spot(4, fret), options: mixed(), spelling: spelling))
        }
        XCTAssertFalse(asked(.sharps).isTheSame(as: asked(.flats)))
        XCTAssertTrue(asked(.flats).isTheSame(as: asked(.flats)))
        XCTAssertTrue(asked(nil).isTheSame(as: asked(.flats)))
        XCTAssertTrue(asked(.sharps).isTheSame(as: asked(nil)))
        XCTAssertEqual(asked(.sharps).likeness(to: asked(.flats)), 1, "one note, so never straight after the other")

        let kept = [asked(.sharps), asked(.flats)].map { MissedQuestion(question: $0, missed: .distantPast) }
        let after = { (question: QuizQuestion) in
            MissedQuestions.after([.init(question: question, wasRight: true)], at: .now, kept: kept).map(\.question)
        }
        XCTAssertEqual(after(asked(.sharps)), [asked(.flats)], "D♭ still comes back")
        XCTAssertEqual(after(asked(nil)), [], "asked the player's own way, once is enough")

        var settings = QuizSettings()
        settings.findTheNote = .everything
        var generator = SeededGenerator(seed: 7)
        let back = MissedQuestions.comingBack(from: kept, within: [.findTheNote: 5], settings: settings,
                                              using: &generator)
        XCTAssertEqual(back, [.findTheNote(FindTheNoteQuestion(pitchClass: 1, spot: spot(4, 4), options: .everything))],
                       "with the names no longer mixed they're one question, asked once")
    }

    // MARK: - Kept and read back

    func testTheSwitchAndTheNameAreKeptAndAnEarlierBuildsAreReadAsTheyWere() throws {
        var settings = QuizSettings()
        settings.findTheNote = mixed()
        XCTAssertEqual(QuizChoices.settings(from: QuizChoices.stored(settings)), settings)
        let earlier = #"{"findTheNote":{"notes":"all","frets":"whole","asksFor":"oneString"}}"#
        XCTAssertFalse(QuizChoices.settings(from: earlier).findTheNote.mixesNames, "off until it's turned on")

        let asked = QuizQuestion.findTheNote(FindTheNoteQuestion(pitchClass: 1, spot: spot(4, 4), options: mixed(),
                                                                 spelling: .flats))
        XCTAssertEqual(try JSONDecoder().decode(QuizQuestion.self, from: JSONEncoder().encode(asked)), asked)
        let before = #"{"quiz":"findTheNote","question":{"pitchClass":1,"instrument":"guitar","#
            + #""spot":{"string":4,"fret":4},"options":{"notes":"all","frets":"whole"}}}"#
        guard case .findTheNote(let read) = try JSONDecoder().decode(QuizQuestion.self, from: Data(before.utf8)) else {
            return XCTFail("it isn't Find the note")
        }
        XCTAssertNil(read.spelling)
        XCTAssertEqual(QuizCopy.findTitle(read, preference: .sharps), "Find C♯")
    }

    /// A build from before the switch can't edit a saved round with a key it doesn't know (`quizContentIsReadInPart`), so the
    /// key is there only while the switch is on.
    func testTheSwitchIsWrittenOnlyWhileItsOn() throws {
        var options = mixed()
        let turnedOn = try JSONSerialization.jsonObject(with: JSONEncoder().encode(options)) as? [String: Any]
        XCTAssertEqual(turnedOn?["mixesNames"] as? Bool, true)
        options.mixesNames = false
        let written = try JSONSerialization.jsonObject(with: JSONEncoder().encode(options))
        let turnedOff = try XCTUnwrap(written as? [String: Any])
        XCTAssertNil(turnedOff["mixesNames"])
        XCTAssertEqual(turnedOff["notes"] as? String, "all", "and the rest is as it was")
    }

    func testAPresetKeepsTheSwitch() {
        var options = mixed()
        options.apply(.theDots)
        XCTAssertTrue(options.mixesNames)
        XCTAssertTrue(options.matches(.theDots), "and it doesn't count towards which preset is on")
    }
}
