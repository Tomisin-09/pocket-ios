import XCTest
@testable import Pocket

/// A saved round of puzzles (ADR 0378 D8, ADR 0380): its content as a Puzzles exercise keeps it, the name it
/// starts with, and what it works on.
final class QuizExerciseTests: XCTestCase {

    private func content(_ quizzes: Set<Quiz>, length: Int = 15) -> QuizExerciseContent {
        guard let content = QuizExerciseContent(quizzes: quizzes, settings: QuizSettings(), length: length) else {
            preconditionFailure("a content with puzzles")
        }
        return content
    }

    private func decode(_ json: String) throws -> QuizExerciseContent {
        try JSONDecoder().decode(QuizExerciseContent.self, from: Data(json.utf8))
    }

    // MARK: - The content

    func testNoPuzzlesIsNoContent() {
        XCTAssertNil(QuizExerciseContent(quizzes: [], settings: QuizSettings(), length: 15))
    }

    func testALengthOffTheListStartsAtFifteen() {
        XCTAssertEqual(content([.twoNotes], length: 20).length, 20)
        XCTAssertEqual(content([.twoNotes], length: 12).length, 15)
    }

    func testItComesBackAsItWasSaved() throws {
        var settings = QuizSettings()
        settings.gapPlays = .together
        settings.hide = .three
        guard let saved = QuizExerciseContent(quizzes: [.hearTheGap, .fillTheGaps], settings: settings,
                                              length: 10) else { return XCTFail("no content") }
        let data = try JSONEncoder().encode(saved)
        XCTAssertEqual(try JSONDecoder().decode(QuizExerciseContent.self, from: data), saved)
    }

    func testItsPuzzlesAreWrittenInTheListsOrderWithItsVersion() throws {
        let data = try JSONEncoder().encode(content([.whichProgression, .nameTheNote, .hearTheGap]))
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual(object["version"] as? Int, QuizExerciseContent.currentVersion)
        XCTAssertEqual(object["quizzes"] as? [String], ["nameTheNote", "hearTheGap", "whichProgression"])
        XCTAssertEqual(object["length"] as? Int, 15)
    }

    /// A later build's puzzle is dropped and the rest still run, as the list's own ticks are read.
    func testAPuzzleThisBuildDoesntKnowIsLeftOut() throws {
        let read = try decode(#"{"version":2,"quizzes":["nameTheNote","sightReading"],"length":20}"#)
        XCTAssertEqual(read.quizzes, [.nameTheNote])
        XCTAssertEqual(read.length, 20)
        XCTAssertEqual(read.settings, QuizSettings())
    }

    func testMissingOrUnknownPartsFallBack() throws {
        XCTAssertEqual(try decode(#"{"quizzes":["triads"]}"#).length, 15)
        XCTAssertEqual(try decode(#"{"quizzes":["triads"],"length":25}"#).length, 15)
        XCTAssertEqual(try decode(#"{"quizzes":["triads"],"settings":"loud"}"#).settings, QuizSettings())
    }

    /// With nothing this build can ask, it doesn't read at all, so the exercise says it was made by a newer
    /// version instead of running an empty round.
    func testNoPuzzleThisBuildKnowsDoesntRead() {
        XCTAssertThrowsError(try decode(#"{"version":2,"quizzes":["sightReading"]}"#))
        XCTAssertThrowsError(try decode(#"{"version":1,"quizzes":[]}"#))
        XCTAssertThrowsError(try decode(#"{"version":1}"#))
    }

    // MARK: - Timed (ADR 0435 D1)

    private func timed(_ quizzes: Set<Quiz>) throws -> QuizExerciseContent {
        try XCTUnwrap(QuizExerciseContent(quizzes: quizzes, settings: QuizSettings(), length: 15, isTimed: true))
    }

    func testATimedRoundSaysSoAndOneThatIsntSaysNothing() throws {
        let saved = try timed([.nameTheNote])
        let data = try JSONEncoder().encode(saved)
        XCTAssertEqual(try JSONDecoder().decode(QuizExerciseContent.self, from: data), saved)
        XCTAssertTrue(saved.isTimed)
        XCTAssertEqual(saved.timed(on: .bass)?.instrument, .bass)
        XCTAssertEqual(saved.timed(on: .bass)?.quizzes, [.nameTheNote])

        let plain = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(content([.nameTheNote])))
            as? [String: Any])
        XCTAssertEqual(Set(plain.keys), ["version", "quizzes", "settings", "length"],
                       "a build from before it reads the whole of a round that isn't timed, and can still edit it")
        XCTAssertNil(content([.nameTheNote]).timed(on: .guitar))
        XCTAssertFalse(try decode(#"{"quizzes":["triads"],"length":15}"#).isTimed, "one saved before it")
    }

    /// Hear the gap's time would be the sound's, so a mix with it isn't timed, however it came to say it was.
    func testOnlyARoundThatCanBeTimedIs() throws {
        XCTAssertFalse(try timed([.nameTheNote, .hearTheGap]).isTimed)
        XCTAssertFalse(try decode(#"{"quizzes":["nameTheNote","hearTheGap"],"timed":true}"#).isTimed)
        XCTAssertTrue(try decode(#"{"quizzes":["nameTheNote","triads"],"timed":true}"#).isTimed)
        XCTAssertFalse(try decode(#"{"quizzes":["nameTheNote"],"timed":"yes"}"#).isTimed)
    }

    // MARK: - What it works on

    func testEverySkillAPuzzleNamesIsInTheCatalogue() {
        let catalogue = Set(TechniqueTaxonomy.all.map(\.id))
        for quiz in Quiz.allCases {
            XCTAssertFalse(quiz.skills.isEmpty, "\(quiz) works on nothing")
            for skill in quiz.skills {
                XCTAssertTrue(catalogue.contains(skill), "\(quiz): \(skill) isn't a skill")
            }
        }
    }

    /// 0378 D8's list, the three ADR 0380 D4 adds for 0379's puzzles, and the scales' (ADR 0404 D6).
    func testEachPuzzleWorksOnWhatItAsks() {
        XCTAssertEqual(Quiz.nameTheNote.skills, ["know.notes"])
        XCTAssertEqual(Quiz.findTheNote.skills, ["know.notes"])
        XCTAssertEqual(Quiz.twoNotes.skills, ["know.intervals"])
        XCTAssertEqual(Quiz.triads.skills, ["know.chord-construction"])
        XCTAssertEqual(Quiz.chordTones.skills, ["know.chord-construction"])
        XCTAssertEqual(Set(Quiz.hearTheGap.skills), ["ear.relative-pitch", "know.intervals"])
        XCTAssertEqual(Set(Quiz.chordTonesByEar.skills), ["ear.relative-pitch", "know.chord-construction"])
        XCTAssertEqual(Set(Quiz.whichChord.skills), ["ear.relative-pitch", "know.chord-construction"])
        XCTAssertEqual(Set(Quiz.whichScale.skills), ["ear.relative-pitch", "scale.modes"])
        XCTAssertEqual(Quiz.makeTheMode.skills, ["scale.modes"])
        XCTAssertEqual(Set(Quiz.finishTheScale.skills), ["scale.major-minor", "scale.pentatonic"])
        XCTAssertEqual(Quiz.numbersInAKey.skills, ["scale.major-minor"])
        XCTAssertEqual(Quiz.fillTheGaps.skills, ["ear.relative-pitch"])
        XCTAssertEqual(Quiz.whichProgression.skills, ["ear.relative-pitch"])
    }

    func testASavedRoundWorksOnEachSkillOnceInCatalogueOrder() {
        XCTAssertEqual(content([.nameTheNote, .findTheNote]).skills, ["know.notes"])
        let mixed = content([.whichProgression, .hearTheGap, .nameTheNote]).skills
        XCTAssertEqual(mixed, SkillAssociation.catalogueOrdered(["know.notes", "know.intervals",
                                                                 "ear.relative-pitch"]))
        XCTAssertEqual(mixed.count, 3)
    }

    // MARK: - The name it starts with

    func testOnePuzzleIsItsOwnName() {
        XCTAssertEqual(QuizExerciseName.suggested(for: [.nameTheNote], among: []), "Name the note")
        XCTAssertEqual(QuizExerciseName.suggested(for: [.whichChord], among: []), "Which chord?")
    }

    func testPuzzlesFromOneGroupAreThatGroups() {
        XCTAssertEqual(QuizExerciseName.suggested(for: [.nameTheNote, .findTheNote], among: []),
                       "Fretboard puzzles")
        XCTAssertEqual(QuizExerciseName.suggested(for: [.hearTheGap, .whichChord], among: []), "Interval puzzles")
        XCTAssertEqual(QuizExerciseName.suggested(for: [.fillTheGaps, .numbersInAKey], among: []),
                       "Progression puzzles")
        XCTAssertEqual(QuizExerciseName.suggested(for: [.whichScale, .finishTheScale], among: []), "Scale puzzles")
    }

    func testPuzzlesFromMoreThanOneGroupAreMixed() {
        XCTAssertEqual(QuizExerciseName.suggested(for: [.nameTheNote, .hearTheGap], among: []), "Mixed puzzles")
        XCTAssertEqual(QuizExerciseName.suggested(for: Set(Quiz.allCases), among: []), "Mixed puzzles")
    }

    func testATakenNameGetsTheFirstFreeNumber() {
        let fretboard: Set<Quiz> = [.nameTheNote, .triads]
        XCTAssertEqual(QuizExerciseName.suggested(for: fretboard, among: ["Spider", "Fretboard puzzles"]),
                       "Fretboard puzzles 2")
        XCTAssertEqual(QuizExerciseName.suggested(for: fretboard,
                                                  among: ["Fretboard puzzles", "Fretboard puzzles 2"]),
                       "Fretboard puzzles 3")
        XCTAssertEqual(QuizExerciseName.suggested(for: fretboard, among: ["Fretboard puzzles 2"]),
                       "Fretboard puzzles")
    }

    func testANameDifferentOnlyInCaseOrSpacesIsTaken() {
        XCTAssertEqual(QuizExerciseName.suggested(for: [.twoNotes], among: ["two notes "]), "Two notes 2")
    }

    // MARK: - On the exercise

    func testAPuzzlesExerciseKeepsItsRoundAndWorksOnItsPuzzles() throws {
        let exercise = Exercise(name: "Fretboard puzzles", template: .quiz)
        XCTAssertEqual(exercise.kind, .flashcard)
        let saved = content([.nameTheNote, .twoNotes], length: 20)
        exercise.setQuizContent(saved)
        XCTAssertEqual(exercise.quizContent, saved)
        XCTAssertEqual(exercise.skillIDs, ["know.notes", "know.intervals"])
        XCTAssertFalse(exercise.hasUnreadableContent)
    }

    func testChangingItsPuzzlesChangesWhatItWorksOn() {
        let exercise = Exercise(name: "Fretboard puzzles", template: .quiz)
        exercise.setQuizContent(content([.nameTheNote]))
        exercise.setQuizContent(content([.whichProgression]))
        XCTAssertEqual(exercise.skillIDs, ["ear.relative-pitch"])
        XCTAssertEqual(exercise.name, "Fretboard puzzles", "the name never changes by itself")
    }

    func testANewerBuildsRoundIsLeftAsItIs() {
        let exercise = Exercise(name: "From later", template: .quiz)
        let later = Data(#"{"version":2,"quizzes":["sightReading"]}"#.utf8)
        exercise.templatePayload = later
        XCTAssertTrue(exercise.hasUnreadableContent)
        XCTAssertNil(exercise.quizContent)
        exercise.setQuizContent(content([.nameTheNote]))
        XCTAssertEqual(exercise.templatePayload, later)
        XCTAssertEqual(exercise.skillIDs, [])
    }

    /// Its rating is the player's, at no tempo (ADR 0380 D5): a drill's is stamped with the tempo it was given
    /// at, and a Puzzles exercise has none, so it reads with no conditions.
    func testAPuzzlesExercisesRatingIsStampedWithNoTempo() {
        let exercise = Exercise(name: "Fretboard puzzles", template: .quiz)
        exercise.setQuizContent(content([.nameTheNote]))
        exercise.rateMastery(3)
        XCTAssertEqual(exercise.mastery, 3)
        XCTAssertNil(exercise.masteryTempo)
        XCTAssertNil(exercise.masteryNotesPerBeat)
        XCTAssertNil(exercise.masteryReading, "no \"Rated at 100 BPM\" for a round")
        XCTAssertFalse(exercise.masteryIsStale)

        let drill = Exercise(name: "Spider", template: .picking)
        drill.rateMastery(3)
        XCTAssertEqual(drill.masteryTempo, drill.command, "a drill's still is")
    }

    /// Where a drill's rows say its tempo, a Puzzles exercise's say its round (ADR 0380 D5).
    func testAPuzzlesExercisesRowSaysItsRound() {
        let exercise = Exercise(name: "Mixed puzzles", template: .quiz)
        exercise.setQuizContent(content([.nameTheNote, .hearTheGap], length: 20))
        XCTAssertEqual(exercise.commandProgressLabel, "20 questions, mixed")
        exercise.setQuizContent(content([.findTheNote], length: 10))
        XCTAssertEqual(exercise.commandProgressLabel, "10 questions")
        if let timed = try? timed([.findTheNote, .triads]) { exercise.setQuizContent(timed) }
        XCTAssertEqual(exercise.commandProgressLabel, "15 questions, mixed and timed")
        exercise.templatePayload = Data(#"{"version":2,"quizzes":["sightReading"]}"#.utf8)
        XCTAssertEqual(exercise.commandProgressLabel, "", "nothing it can't read")
    }

    func testOnlyAPuzzlesExerciseTakesARound() {
        let drill = Exercise(name: "Spider", template: .picking)
        drill.skillIDs = ["technique.alternate-picking"]
        let before = drill.templatePayload
        drill.setQuizContent(content([.nameTheNote]))
        XCTAssertEqual(drill.templatePayload, before)
        XCTAssertEqual(drill.skillIDs, ["technique.alternate-picking"])
        XCTAssertNil(drill.quizContent)
    }
}
