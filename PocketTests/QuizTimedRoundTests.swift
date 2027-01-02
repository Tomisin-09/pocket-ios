import XCTest
@testable import Pocket

/// What makes two timed rounds the same (ADR 0435 D3): everything that changes what's asked, and nothing a player can't see.
final class QuizTimedRoundTests: XCTestCase {

    private func round(_ quizzes: Set<Quiz> = [.nameTheNote], _ settings: QuizSettings = QuizSettings(),
                       length: Int = 15, on instrument: Instrument = .guitar) throws -> QuizTimedRound {
        try XCTUnwrap(QuizTimedRound(quizzes: quizzes, settings: settings, length: length, instrument: instrument))
    }

    private var timed: [Quiz] { Quiz.allCases.filter(\.canBeTimed) }

    func testOnlyThePuzzlesOnTheNeckCanBeTimed() {
        XCTAssertEqual(timed, [.nameTheNote, .findTheNote, .twoNotes, .triads, .stayInPosition, .chordTones,
                               .makeTheMode, .finishTheScale, .chordsInTheScale])
        XCTAssertFalse(timed.contains(where: \.playsWhenAsked), "a round of sounds would be timed")
        for quiz in Quiz.allCases where !quiz.canBeTimed {
            XCTAssertNil(QuizTimedRound(quizzes: [quiz, .nameTheNote], settings: QuizSettings(), length: 15,
                                        instrument: .guitar), "\(quiz) in a mix")
        }
        XCTAssertNil(QuizTimedRound(quizzes: Set<Quiz>(), settings: QuizSettings(), length: 15, instrument: .guitar))
    }

    func testThePuzzlesTheLengthAndTheNeckMakeAnotherRound() throws {
        let one = try round()
        XCTAssertEqual(one, try round())
        XCTAssertNotEqual(one, try round([.nameTheNote, .triads]))
        XCTAssertNotEqual(one, try round(length: 10))
        XCTAssertNotEqual(one, try round(on: .bass))
    }

    /// A change to each setting the puzzles that can be timed have, and whose it is.
    private var changes: [(quiz: Quiz, change: (inout QuizSettings) -> Void)] {
        [(.nameTheNote, { $0.nameTheNote.notes = .all }), (.nameTheNote, { $0.nameTheNote.frets = .dots }),
         (.nameTheNote, { $0.nameTheNote.setStrings([0, 1]) }),
         (.findTheNote, { $0.findTheNote.notes = .sharpsAndFlats }), (.findTheNote, { $0.findTheNote.frets = .whole }),
         (.findTheNote, { $0.findTheNote.asksFor = .both }),
         (.twoNotes, { $0.twoNotesIntervals = .thirdsFourthsAndFifths }), (.twoNotes, { $0.twoNotesSameNote = false }),
         (.triads, { $0.triadKinds = .majorOnly }), (.triads, { $0.triadKinds = .minorOnly }),
         (.triads, { $0.triadsAsk = .find }),
         (.triads, { $0.triadStrings = TriadStringSets([.dgb]) ?? .all }),
         (.stayInPosition, { $0.stayChords = .oneFourFive }), (.stayInPosition, { $0.stayKeys = .all }),
         (.stayInPosition, { $0.stayStrings = .dgb }), (.stayInPosition, { $0.stayFrom = 3 }),
         (.chordTones, { $0.chordToneKinds = .sevenths }),
         (.makeTheMode, { $0.modeStart = .major }), (.makeTheMode, { $0.modesToMake = ScaleSet([.lydian]) ?? .toMake }),
         (.makeTheMode, { $0.modeShapes = .allFive }), (.makeTheMode, { $0.modeLabels = .interval }),
         (.finishTheScale, { $0.scalesToFinish = .toFinish }), (.finishTheScale, { $0.finishShapes = .allFive }),
         (.finishTheScale, { $0.finishLabels = .interval }),
         (.chordsInTheScale, { $0.scaleChordsAsk = ScaleChordAsks([.chord]) ?? .all }),
         (.chordsInTheScale, { $0.scaleChordNumbers = .oneFourFive }),
         (.chordsInTheScale, { $0.scaleChordShapes = .allFive }), (.chordsInTheScale, { $0.scaleChordLabels = .off }),
         (.nameTheNote, { $0.looks[.nameTheNote] = .oneSecond }), (.twoNotes, { $0.looks[.twoNotes] = .halfSecond }),
         (.triads, { $0.looks[.triads] = .twoSeconds }), (.chordTones, { $0.looks[.chordTones] = .oneSecond })]
    }

    /// The settings that are only ever a puzzle's that can't be timed.
    private let neverTimed: Set<String> = [
        "gapIntervals", "gapPlays", "chordTonesByEarKinds", "whichChordKinds", "whichChordPlays", "whichScales",
        "numbers", "numberKeys", "numbersAsk", "fillChords", "hide"
    ]

    /// Which of the settings differ, by name.
    private func differing(_ one: some Any, _ other: some Any) -> Set<String> {
        func same<Value: Equatable>(_ value: Value, _ against: Any) -> Bool { value == against as? Value }
        let pairs = zip(Mirror(reflecting: one).children, Mirror(reflecting: other).children)
        return Set(pairs.compactMap { mine, theirs in
            guard let value = mine.value as? any Equatable else { return mine.label }
            return same(value, theirs.value) ? nil : mine.label
        })
    }

    /// Every setting changes its own puzzle's round and no other's.
    func testASettingChangesItsOwnPuzzlesRoundAndNoOther() throws {
        let start = QuizSettings()
        for (place, (owner, change)) in changes.enumerated() {
            var settings = start
            change(&settings)
            XCTAssertEqual(differing(settings, start).count, 1, "change \(place) to \(owner) changes one setting")
            for quiz in timed where quiz != owner {
                XCTAssertEqual(try round([quiz], settings), try round([quiz]), "\(quiz), by \(owner)'s \(place)")
            }
            XCTAssertNotEqual(try round([owner], settings), try round([owner]), "change \(place) to \(owner)")
            XCTAssertNotEqual(try round(Set(timed), settings), try round(Set(timed)), "change \(place), in a mix")
        }
    }

    /// And none has been left out: a setting added later has to be a timed puzzle's here, or one that's never timed.
    func testEverySettingIsPartOfTheRoundOrNeverTimed() {
        let start = QuizSettings()
        var changed: Set<String> = []
        for (_, change) in changes {
            var settings = start
            change(&settings)
            changed.formUnion(differing(settings, start))
        }
        XCTAssertTrue(changed.isDisjoint(with: neverTimed), "\(changed.intersection(neverTimed))")
        XCTAssertEqual(changed.union(neverTimed), Set(Mirror(reflecting: start).children.compactMap(\.label)))
    }

    /// The same for what's inside the notes' own settings, on either puzzle that has them: each part changes the round, or is one
    /// that never does, and one added later fails until it's put here.
    func testEveryPartOfTheNotesSettingsIsAccountedFor() throws {
        let changes = [
            NotesChange(of: .nameTheNote) { $0.notes = .all },
            NotesChange(of: .nameTheNote) { $0.frets = .dots },
            NotesChange(of: .nameTheNote) { $0.setStrings([0, 1]) },
            NotesChange(of: .findTheNote) { $0.asksFor = .both },
            NotesChange(of: .nameTheNote, with: { $0.notes = .key }, { $0.key = 0 }),
            NotesChange(of: .nameTheNote, with: { $0.frets = .own }, { $0.setOwn(low: 2, high: 8) }),
            NotesChange(of: .nameTheNote, with: { $0.frets = .own }, { $0.setOwn(low: 3, high: 9) }),
            NotesChange(of: .findTheNote, with: { $0.notes = .all }, { $0.mixesNames = true })
        ]
        let neverCounts: Set<String> = ["slowComesBack"]
        var counted: Set<String> = []
        for each in changes {
            var before = NoteOptions()
            each.first(&before)
            var after = before
            each.change(&after)
            XCTAssertEqual(differing(after, before).count, 1)
            counted.formUnion(differing(after, before))
            let rounds = try [before, after].map { options in
                var settings = QuizSettings()
                if each.quiz == .nameTheNote { settings.nameTheNote = options } else { settings.findTheNote = options }
                return try round([each.quiz], settings)
            }
            XCTAssertNotEqual(rounds[0], rounds[1], "\(differing(after, before)) of \(each.quiz)")
        }
        XCTAssertEqual(counted.union(neverCounts), Set(Mirror(reflecting: NoteOptions()).children.compactMap(\.label)))
    }

    /// A mix asks from each of its puzzles, however short, so a round without one of them isn't that mix.
    func testAMixAsksFromEachOfItsPuzzles() throws {
        var generator = SeededGenerator(seed: 11)
        let length = try XCTUnwrap(QuizRound.lengths.min())
        for instrument in [Instrument.guitar, .bass] {
            for _ in 0..<20 {
                let items = QuizRound.make(quizzes: timed, settings: QuizSettings(), length: length, missed: [],
                                           on: instrument, using: &generator)
                XCTAssertEqual(Set(items.map(\.question.quiz)), Set(timed))
            }
        }
    }

    func testWhatAPlayerCantSeeMakesNoDifference() throws {
        var settings = QuizSettings()
        settings.nameTheNote.key = 4                   // picked, and then left for Naturals
        settings.nameTheNote.setOwn(low: 6, high: 9)   // and its own frets for Open position
        settings.nameTheNote.asksFor = .everyPlace     // only Find the note asks for places
        settings.nameTheNote.slowComesBack = true      // what comes back, not what's asked
        settings.findTheNote.mixesNames = true         // naturals have one name each
        settings.gapIntervals = .all                   // another puzzle's
        XCTAssertEqual(try round([.nameTheNote, .findTheNote], settings), try round([.nameTheNote, .findTheNote]))

        settings.nameTheNote.notes = .key
        settings.nameTheNote.frets = .own
        settings.findTheNote.notes = .all
        for change in [\QuizSettings.nameTheNote, \.findTheNote] {
            var one = QuizSettings()
            one[keyPath: change] = settings[keyPath: change]
            XCTAssertNotEqual(try round([.nameTheNote, .findTheNote], one), try round([.nameTheNote, .findTheNote]))
        }
    }

    func testABasssRoundIsWhatABassIsAsked() throws {
        var settings = QuizSettings()
        settings.nameTheNote.setStrings([0, 1, 2, 3])   // All four, where a guitar's list has all six
        settings.triadStrings = TriadStringSets([.gbe]) ?? .all
        settings.stayStrings = .dgb
        let quizzes: Set<Quiz> = [.nameTheNote, .triads, .stayInPosition]
        XCTAssertEqual(try round(quizzes, settings, on: .bass), try round(quizzes, on: .bass))
        XCTAssertNotEqual(try round(quizzes, settings), try round(quizzes))
    }

    /// A spot too far up for A-D-G is asked from the highest it has, so that's the round.
    func testASpotIsTheOneItsAskedIn() throws {
        var far = QuizSettings(), top = QuizSettings()
        far.stayStrings = .adg
        far.stayFrom = 8
        top.stayStrings = .adg
        top.stayFrom = 7
        XCTAssertEqual(try round([.stayInPosition], far), try round([.stayInPosition], top))
        top.stayFrom = 6
        XCTAssertNotEqual(try round([.stayInPosition], far), try round([.stayInPosition], top))
    }

    // MARK: - Kept

    func testItsReadBackAsItWas() throws {
        for settings in QuizSettingsKeptTests.farApart {
            for instrument in [Instrument.guitar, .bass] {
                let kept = try round(Set(timed), settings, length: 20, on: instrument)
                XCTAssertEqual(try JSONDecoder().decode(QuizTimedRound.self, from: JSONEncoder().encode(kept)), kept)
            }
        }
        XCTAssertEqual(try round([.nameTheNote, .findTheNote]).key, "findTheNote,nameTheNote",
                       "not the list's order, which a later build can change")
    }

    /// Read round what it doesn't know, a later build's round would pass for this one's, and its time would be the one to beat.
    /// An earlier build's, which lacks a setting this one has, is read.
    func testOneWithAnythingInItThisBuildDoesntKnowIsntRead() throws {
        let mine = try round()
        for later in LaterRound.allCases {
            let json = try later.json(of: mine)
            XCTAssertThrowsError(try JSONDecoder().decode(QuizTimedRound.self, from: json), later.rawValue)
        }
        for key in ["quizzes", "settings", "length", "instrument"] {
            let without = try LaterRound.changing(mine) { $0.removeValue(forKey: key) }
            XCTAssertThrowsError(try JSONDecoder().decode(QuizTimedRound.self, from: without), "with no \(key)")
        }
        let earlier = try LaterRound.changing(mine) { $0["settings"] = ["triadsAsk": "both"] }
        XCTAssertEqual(try JSONDecoder().decode(QuizTimedRound.self, from: earlier), mine)
    }
}

/// One part of the notes' own settings changed, with whatever has to be picked first for it to count: its key, the player's own
/// frets, notes with two names to mix.
private struct NotesChange {
    let quiz: Quiz
    let first: (inout NoteOptions) -> Void
    let change: (inout NoteOptions) -> Void

    init(of quiz: Quiz, with first: @escaping (inout NoteOptions) -> Void = { _ in },
         _ change: @escaping (inout NoteOptions) -> Void) {
        self.quiz = quiz
        self.first = first
        self.change = change
    }
}

/// A round as a later build might have kept it, with one thing in it this build doesn't know.
enum LaterRound: String, CaseIterable {
    case puzzle, neck, length, field, setting, settingsValue, notesPart, notesValue

    func json(of round: QuizTimedRound) throws -> Data {
        try Self.changing(round) { object in
            var settings = object["settings"] as? [String: Any] ?? [:]
            var notes = settings["nameTheNote"] as? [String: Any] ?? [:]
            switch self {
            case .puzzle: object["quizzes"] = ["nameTheNote", "aLaterOne"]
            case .neck: object["instrument"] = "ukulele"
            case .length: object["length"] = 5
            case .field: object["aLaterOne"] = true
            case .setting: settings["aLaterOne"] = 3
            case .settingsValue: settings["triadsAsk"] = "aLaterOne"
            case .notesPart: notes["aLaterOne"] = false
            case .notesValue: notes["notes"] = "aLaterOne"
            }
            settings["nameTheNote"] = notes
            object["settings"] = settings
        }
    }

    static func changing(_ round: QuizTimedRound, _ change: (inout [String: Any]) -> Void) throws -> Data {
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(round)) as? [String: Any])
        change(&object)
        return try JSONSerialization.data(withJSONObject: object)
    }
}
