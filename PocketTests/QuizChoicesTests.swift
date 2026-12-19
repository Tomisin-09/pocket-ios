import XCTest
@testable import Pocket

/// What the Quizzes list remembers (ADR 0378 D3), read back forgivingly: a value from a later build costs
/// that one setting, never the rest.
final class QuizChoicesTests: XCTestCase {

    func testTicksAreKeptInTheListsOrderAndReadBack() {
        let ticked: Set<Quiz> = [.whichProgression, .nameTheNote, .chordTones]
        XCTAssertEqual(QuizChoices.stored(ticked), "nameTheNote,chordTones,whichProgression")
        XCTAssertEqual(QuizChoices.ticks(from: QuizChoices.stored(ticked)), ticked)
        XCTAssertEqual(QuizChoices.ticks(from: ""), [], "an empty value is nothing ticked")
        XCTAssertEqual(QuizChoices.ticks(from: "nameTheNote,someLaterQuiz"), [.nameTheNote])
        XCTAssertEqual(QuizChoices.ticks(from: QuizChoices.startingTicksStored), [.nameTheNote])
    }

    func testEverySettingIsKeptAndReadBack() throws {
        var settings = QuizSettings()
        settings.noteRange = .gMajor
        settings.twoNotesIntervals = try XCTUnwrap(IntervalSet([1, 6, 12]))
        settings.triadKinds = .majorOnly
        settings.gapIntervals = .all
        settings.gapPlays = .together
        settings.chordToneKinds = .sevenths
        settings.chordTonesByEarKinds = .majorAndMinor
        settings.fillChords = .addTheSix
        settings.hide = .all
        XCTAssertEqual(QuizChoices.settings(from: QuizChoices.stored(settings)), settings)
    }

    func testASettingThisBuildCantReadStartsWhereTheListStartsAndKeepsTheRest() {
        let stored = #"{"noteRange":"aLaterRange","triadKinds":"majorOnly","hide":9,"gapIntervals":[0,13]}"#
        let read = QuizChoices.settings(from: stored)
        XCTAssertEqual(read.noteRange, QuizSettings().noteRange)
        XCTAssertEqual(read.triadKinds, .majorOnly, "the setting it can read is kept")
        XCTAssertEqual(read.hide, QuizSettings().hide)
        XCTAssertEqual(read.gapIntervals, QuizSettings().gapIntervals, "no interval a quiz asks about")
        XCTAssertEqual(read.fillChords, QuizSettings().fillChords, "a missing key starts where it starts")
        XCTAssertEqual(QuizChoices.settings(from: "not json"), QuizSettings())
        XCTAssertEqual(QuizChoices.settings(from: ""), QuizSettings())
    }

    func testTheLengthIsOneOfTheThree() {
        XCTAssertEqual(QuizChoices.length(from: 20), 20)
        XCTAssertEqual(QuizChoices.length(from: 12), 15)
        XCTAssertEqual(QuizChoices.length(from: 0), 15)
    }
}
