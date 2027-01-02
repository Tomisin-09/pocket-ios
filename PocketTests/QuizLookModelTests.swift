import SwiftData
import XCTest
@testable import Pocket

/// Quick look as a round plays it (ADR 0439), through the round screen's own model.
@MainActor
final class QuizLookModelTests: XCTestCase {

    private let start = Date(timeIntervalSinceReferenceDate: 800_000_000)
    private func at(_ seconds: TimeInterval) -> Date { start.addingTimeInterval(seconds) }

    private func note(_ fret: Int) -> NameTheNoteQuestion {
        NameTheNoteQuestion(spot: NeckSpot(string: 4, fret: fret), options: .everything)
    }

    private func round(_ look: QuizLook = .halfSecond, frets: [Int] = [3, 5], voiceOver: Bool = false,
                       seen: Bool = false, slow: Bool = false) -> QuizRoundModel {
        var settings = QuizSettings()
        settings.looks[.nameTheNote] = look
        settings.nameTheNote.slowComesBack = slow
        return QuizRoundModel(items: frets.map { .init(question: .nameTheNote(note($0)), isBack: false) },
                              quizzes: [.nameTheNote], settings: settings, spelling: .sharps, instrument: .guitar,
                              timed: QuizTimedRound(quizzes: [.nameTheNote], settings: settings, length: 15,
                                                    instrument: .guitar),
                              startedAt: start, tapPause: .none, firstWasSeen: seen, isVoiceOverOn: voiceOver)
    }

    private func makeStore() throws -> ModelContext {
        ModelContext(try ModelContainer(for: Schema(PocketStore.models),
                                        configurations: ModelConfiguration(isStoredInMemoryOnly: true)))
    }

    func testNothingCanBeAnsweredOrTimedBeforeTheFirstLook() throws {
        let context = try makeStore(), model = round()
        XCTAssertEqual(model.neckShows, .nothing)
        model.choose(note(3).pitchClass, at: at(5))
        XCTAssertFalse(model.isAnswered)
        model.comesBack(at: at(6))
        XCTAssertEqual(model.clock?.seconds(at: at(20)), 0)
        model.showIt(at: at(20))
        XCTAssertEqual(model.neckShows, .notes)
        model.choose(note(3).pitchClass, at: at(23))
        XCTAssertTrue(model.wasRight)
        XCTAssertEqual(model.neckShows, .notes, "the answer's on the neck")
        XCTAssertEqual(model.clock?.seconds(at: at(60)), 3)
        model.next(in: context, at: at(60))
        XCTAssertTrue(model.waitsForALook)
        XCTAssertEqual(model.clock?.seconds(at: at(90)), 3, "the next waits too")
    }

    func testALookLastsAsLongAsItSays() async throws {
        let model = round(.halfSecond), clock = ContinuousClock()
        model.showIt(at: at(0))
        let shown = clock.now
        model.lookHasShown()
        while model.neckShows == .notes { try await Task.sleep(for: .milliseconds(2)) }
        XCTAssertGreaterThanOrEqual(clock.now - shown, .milliseconds(500))
        XCTAssertEqual(model.neckShows, .covered)
        while model.neckShows == .covered { try await Task.sleep(for: .milliseconds(2)) }
        XCTAssertGreaterThanOrEqual(clock.now - shown, .milliseconds(750))
        XCTAssertEqual(model.neckShows, .nothing)
        XCTAssertFalse(model.waitsForALook, "it can be answered from memory")
        model.showIt(at: at(2))
        model.choose(note(3).pitchClass, at: at(3))
        XCTAssertTrue(model.lookedAgain)
    }

    func testLeavingDuringALookGivesItBack() throws {
        let model = round()
        model.showIt(at: at(1))
        model.goesAway(at: at(2))
        XCTAssertTrue(model.waitsForALook)
        model.comesBack(at: at(50))
        XCTAssertEqual(model.clock?.seconds(at: at(80)), 1)
        model.showIt(at: at(80))
        model.choose(note(3).pitchClass, at: at(81))
        XCTAssertFalse(model.lookedAgain)
    }

    func testASlowAnswerIsCountedFromTheLook() throws {
        let model = round(slow: true)
        model.showIt(at: at(30))
        model.choose(note(3).pitchClass, at: at(33))
        XCTAssertFalse(model.wasSlow)
    }

    func testWithVoiceOverOnNothingIsTakenAway() throws {
        let model = round(voiceOver: true)
        XCTAssertNil(model.looking)
        XCTAssertEqual(model.neckShows, .notes)
        XCTAssertEqual(model.clock?.seconds(at: at(4)), 4)
        XCTAssertEqual(model.timed?.settings.looks.isEmpty, true, "its time is one with Quick look off")
        let midway = round()
        midway.stopLooking(at: at(10))
        XCTAssertFalse(midway.waitsForALook)
        XCTAssertEqual(midway.clock?.seconds(at: at(12)), 2)
    }

    func testTheWidgetsOwnQuestionIsntHidden() throws {
        let context = try makeStore(), model = round(seen: true)
        XCTAssertNil(model.looking)
        model.choose(note(3).pitchClass, at: at(1))
        model.next(in: context, at: at(2))
        XCTAssertTrue(model.waitsForALook)
    }

    func testABareNeckPlaysNothing() throws {
        var settings = QuizSettings()
        settings.looks[.chordTones] = .oneSecond
        var generator = SeededGenerator(seed: 3)
        let items = QuizRound.make(quizzes: [.chordTones], settings: settings, length: 10, missed: [],
                                   using: &generator)
        let model = QuizRoundModel(items: items, quizzes: [.chordTones], settings: settings, spelling: .sharps,
                                   instrument: .guitar, startedAt: start, tapPause: .none, isVoiceOverOn: false)
        guard case .chordTones(let asked) = try XCTUnwrap(model.question) else { return XCTFail("not a chord tone") }
        model.choose(asked.tone)
        XCTAssertFalse(model.isAnswered)
        model.showIt()
        model.choose(asked.tone)
        XCTAssertTrue(model.wasRight)
    }
}
