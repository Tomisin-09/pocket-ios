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
        settings.chordToneKinds = ChordKinds.allCases.first ?? settings.chordToneKinds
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
