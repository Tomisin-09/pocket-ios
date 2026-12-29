import XCTest
@testable import Pocket

/// **Edit puzzles** (ADR 0380 D3): a saved round is changed only where this build reads all of it. A newer Red
/// Moon can save a puzzle, a setting or a field this one doesn't know. The round still runs on what this build
/// does know, but writing it back would drop the rest, so it reads as *in part* and nothing writes over it.
final class QuizExerciseEditTests: XCTestCase {

    private func content(_ quizzes: Set<Quiz>, settings: QuizSettings = QuizSettings(),
                         length: Int = 15) -> QuizExerciseContent {
        guard let content = QuizExerciseContent(quizzes: quizzes, settings: settings, length: length) else {
            preconditionFailure("a content with puzzles")
        }
        return content
    }

    private func exercise(payload json: String) -> Exercise {
        let exercise = Exercise(name: "From later", template: .quiz)
        exercise.templatePayload = Data(json.utf8)
        return exercise
    }

    /// Every setting moved off where it starts, so a setting that didn't come back as it went would show.
    private var movedSettings: QuizSettings {
        var settings = QuizSettings()
        settings.nameTheNote = .theDots
        settings.findTheNote = .everything
        settings.twoNotesIntervals = .thirdsFourthsAndFifths
        settings.triadKinds = TriadKinds.allCases.last ?? settings.triadKinds
        settings.gapPlays = .together
        settings.chordToneKinds = .suspended
        settings.twoNotesSameNote = false
        settings.whichScales = .toHear
        settings.modeStart = .major
        settings.modesToMake = ScaleSet([.naturalMinor, .lydian]) ?? settings.modesToMake
        settings.modeShapes = .allFive
        settings.modeLabels = .interval
        settings.scalesToFinish = ScaleSet([.minorPentatonic, .major]) ?? settings.scalesToFinish
        settings.finishShapes = .allFive
        settings.finishLabels = .interval
        settings.fillChords = FillChords.allCases.last ?? settings.fillChords
        settings.hide = .one
        return settings
    }

    func testARoundThisBuildSavedIsReadWhole() {
        let saved = Exercise(name: "Mixed puzzles", template: .quiz)
        saved.setQuizContent(content(Set(Quiz.allCases), settings: movedSettings, length: 20))
        XCTAssertFalse(saved.quizContentIsReadInPart)

        let plain = Exercise(name: "Name the note", template: .quiz)
        plain.setQuizContent(content([.nameTheNote]))
        XCTAssertFalse(plain.quizContentIsReadInPart)
    }

    /// Two rounds just as the build before ADR 0404 saved them, written by its own code: every setting this one
    /// has added is missing. Nothing in them is lost, so each still opens in Edit puzzles.
    func testARoundTheBuildBeforeSavedCanStillBeEdited() throws {
        let plain = exercise(payload: """
        {"length":15,"quizzes":["nameTheNote"],"settings":{"chordToneKinds":"allFive",
        "chordTonesByEarKinds":"allFive","fillChords":"common","findTheNote":{"everyPlace":false,"frets":"open",
        "high":8,"key":7,"low":3,"notes":"naturals","slowComesBack":false,"strings":[0,1,2,3,4,5]},
        "gapIntervals":[3,4,7,12],"gapPlays":"both","hide":3,"nameTheNote":{"everyPlace":false,"frets":"open",
        "high":8,"key":7,"low":3,"notes":"naturals","slowComesBack":false,"strings":[0,1,2,3,4,5]},
        "numberKeys":"common","numbers":"addTheSix","numbersAsk":"both","triadKinds":"majorAndMinor",
        "twoNotesIntervals":[1,2,3,4,5,6,7,8,9,10,11,12],"whichChordKinds":"majorAndMinor",
        "whichChordPlays":"both"},"version":1}
        """)
        let moved = exercise(payload: """
        {"length":20,"quizzes":["nameTheNote","findTheNote","twoNotes","triads","hearTheGap","chordTones",
        "chordTonesByEar","whichChord","numbersInAKey","fillTheGaps","whichProgression"],
        "settings":{"chordToneKinds":"majorAndMinor","chordTonesByEarKinds":"sevenths","fillChords":"allSix",
        "findTheNote":{"everyPlace":true,"frets":"whole","high":8,"key":7,"low":3,"notes":"all",
        "slowComesBack":false,"strings":[0,1]},"gapIntervals":[1,2,6],"gapPlays":"together","hide":1,
        "nameTheNote":{"everyPlace":false,"frets":"dots","high":8,"key":7,"low":3,"notes":"all",
        "slowComesBack":true,"strings":[0,1]},"numberKeys":"common","numbers":"addTheSix","numbersAsk":"both",
        "triadKinds":"majorOnly","twoNotesIntervals":[3,4,5,7],"whichChordKinds":"allFive",
        "whichChordPlays":"picked"},"version":1}
        """)
        for saved in [plain, moved] {
            XCTAssertFalse(saved.quizContentIsReadInPart)
            let content = try XCTUnwrap(saved.quizContent)
            saved.setQuizContent(self.content(content.quizzes.union([.whichScale]), settings: content.settings))
            XCTAssertEqual(saved.quizContent?.quizzes, content.quizzes.union([.whichScale]), "and an edit is kept")
            XCTAssertEqual(saved.quizContent?.settings, content.settings)
        }
        let settings = try XCTUnwrap(moved.quizContent?.settings)
        XCTAssertEqual(settings.findTheNote.asksFor, .everyPlace, "what it asked, it still asks")
        XCTAssertEqual(settings.chordTonesByEarKinds, .sevenths)
        XCTAssertFalse(settings.twoNotesSameNote, "some intervals were picked, and the same note wasn't one")
    }

    func testAPuzzleThisBuildDoesntKnowIsReadInPart() {
        let later = exercise(payload: #"{"version":1,"quizzes":["nameTheNote","sightReading"],"length":15}"#)
        XCTAssertNotNil(later.quizContent, "it still runs on the puzzle this build knows")
        XCTAssertFalse(later.hasUnreadableContent)
        XCTAssertTrue(later.quizContentIsReadInPart)
    }

    func testALaterVersionOrAFieldThisBuildDoesntKnowIsReadInPart() throws {
        let saved = Exercise(name: "Name the note", template: .quiz)
        saved.setQuizContent(content([.nameTheNote]))
        let data = try XCTUnwrap(saved.templatePayload)
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])

        object["version"] = QuizExerciseContent.currentVersion + 1
        saved.templatePayload = try JSONSerialization.data(withJSONObject: object)
        XCTAssertTrue(saved.quizContentIsReadInPart, "a later version")

        object["version"] = QuizExerciseContent.currentVersion
        object["timeLimit"] = 8
        saved.templatePayload = try JSONSerialization.data(withJSONObject: object)
        XCTAssertTrue(saved.quizContentIsReadInPart, "a field it doesn't know")

        object["timeLimit"] = nil
        var settings = try XCTUnwrap(object["settings"] as? [String: Any])
        settings["sightReadingClefs"] = ["treble"]
        object["settings"] = settings
        saved.templatePayload = try JSONSerialization.data(withJSONObject: object)
        XCTAssertTrue(saved.quizContentIsReadInPart, "a setting it doesn't know")
    }

    /// Nothing writes over a round read in part: Done would keep the puzzles it knows and lose the rest.
    func testARoundReadInPartIsLeftAsItIs() {
        let json = #"{"version":1,"quizzes":["nameTheNote","sightReading"],"length":15}"#
        let later = exercise(payload: json)
        later.setQuizContent(content([.nameTheNote, .twoNotes], length: 20))
        XCTAssertEqual(later.templatePayload, Data(json.utf8))
        XCTAssertEqual(later.skillIDs, [])
    }

    func testNoRoundIsNotReadInPart() {
        XCTAssertFalse(Exercise(name: "Empty", template: .quiz).quizContentIsReadInPart, "nothing to lose")
        let unreadable = exercise(payload: #"{"version":2,"quizzes":["sightReading"]}"#)
        XCTAssertFalse(unreadable.quizContentIsReadInPart, "unreadable, which says so on its own")
        XCTAssertFalse(Exercise(name: "Spider", template: .picking).quizContentIsReadInPart)
    }

    /// Editing a saved round changes its puzzles, settings, length and Works on, and never its name (D3).
    func testAnEditKeepsTheNameAndMovesWhatItWorksOn() {
        let saved = Exercise(name: "Fretboard puzzles", template: .quiz)
        saved.setQuizContent(content([.nameTheNote, .findTheNote]))
        saved.setQuizContent(content([.nameTheNote, .findTheNote, .hearTheGap], settings: movedSettings,
                                     length: 20))
        XCTAssertEqual(saved.name, "Fretboard puzzles")
        XCTAssertEqual(saved.quizContent?.length, 20)
        XCTAssertEqual(saved.quizContent?.settings, movedSettings)
        XCTAssertEqual(saved.skillIDs, SkillAssociation.catalogueOrdered(["know.notes", "know.intervals",
                                                                         "ear.relative-pitch"]))
        XCTAssertEqual(saved.skillIDs.count, 3)
        XCTAssertFalse(saved.quizContentIsReadInPart)
    }
}
