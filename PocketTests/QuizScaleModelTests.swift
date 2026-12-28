import SwiftData
import XCTest
@testable import Pocket

/// The scale puzzles on the round screen's own model (ADR 0404 D6): the chip that answers Which scale?, the note
/// tapped in Make the mode, and the places found in Finish the scale. Nothing plays here but in the last test, which
/// opens the round's guitar.
@MainActor
final class QuizScaleModelTests: XCTestCase {

    private func spot(_ string: Int, _ fret: Int) -> NeckSpot { NeckSpot(string: string, fret: fret) }

    private func round(_ question: QuizQuestion) -> QuizRoundModel {
        QuizRoundModel(items: [QuizRound.Item(question: question, isBack: false)], quizzes: [question.quiz],
                       settings: QuizSettings(), spelling: .sharps, instrument: .guitar, tapPause: .none)
    }

    /// A natural minor at the 5th fret, to be made Dorian: its 6th, F, is on the A string at 8 and the B at 6.
    private var dorian: MakeTheModeQuestion {
        MakeTheModeQuestion(root: 9, mode: .dorian, position: ScaleShape.mostCommon(.naturalMinor, root: 9).position)
    }

    /// A minor pentatonic at the 5th fret, without its D, C and G.
    private var pentatonic: FinishTheScaleQuestion {
        FinishTheScaleQuestion(root: 9, scale: .minorPentatonic,
                               position: ScaleShape.mostCommon(.minorPentatonic, root: 9).position,
                               missing: [spot(4, 5), spot(2, 5), spot(1, 8)])
    }

    func testWhichScaleAnswersWithAScalesChipOnce() {
        let model = round(.whichScale(.init(root: 9, scale: .dorian, scales: .firstToHear)))
        model.choose(ChordGrip.Quality.minor)
        XCTAssertFalse(model.isAnswered, "a chord's chip doesn't answer a scale")
        model.choose(GuitarScale.naturalMinor)
        XCTAssertTrue(model.isAnswered)
        XCTAssertFalse(model.wasRight)
        XCTAssertEqual(model.pickedScale, .naturalMinor)
        XCTAssertTrue(model.hasYours, "natural minor, on the same root")
        model.choose(GuitarScale.dorian)
        XCTAssertEqual(model.pickedScale, .naturalMinor, "answered once")
        let right = round(.whichScale(.init(root: 9, scale: .dorian, scales: .firstToHear)))
        right.choose(GuitarScale.dorian)
        XCTAssertTrue(right.wasRight)
        XCTAssertFalse(right.hasYours)
    }

    func testMakeTheModeIsRightAnywhereTheNoteIsAndWaitsForANoteOfTheShape() {
        for place in dorian.places {
            let model = round(.makeTheMode(dorian))
            model.tap(spot(1, 7))
            XCTAssertFalse(model.isAnswered, "F♯ isn't in the shape yet: it plays, and the question waits")
            model.tap(place)
            XCTAssertTrue(model.isAnswered)
            XCTAssertTrue(model.wasRight, "\(place)")
            XCTAssertEqual(model.tapped, place)
        }
        let wrong = round(.makeTheMode(dorian))
        wrong.tap(spot(5, 5))
        XCTAssertTrue(wrong.isAnswered)
        XCTAssertFalse(wrong.wasRight, "the root never moves")
        XCTAssertFalse(wrong.hasYours, "a note has no sound of its own to compare")
        wrong.tap(spot(4, 8))
        XCTAssertEqual(wrong.tapped, spot(5, 5), "answered once")
    }

    func testFinishTheScaleIsRightWhenAllThreeAreFoundWithNoneStruck() {
        let clean = round(.finishTheScale(pentatonic))
        clean.tap(spot(5, 5))
        XCTAssertEqual(clean.found, [], "a note that's there already only plays")
        clean.tap(spot(3, 10))
        XCTAssertEqual(clean.strays, [], "a C the shape has on the next string only plays")
        clean.tap(spot(4, 5))
        clean.tap(spot(4, 5))
        clean.tap(spot(1, 8))
        XCTAssertEqual(clean.found, [spot(4, 5), spot(1, 8)])
        XCTAssertFalse(clean.isAnswered)
        clean.tap(spot(2, 5))
        XCTAssertTrue(clean.isAnswered)
        XCTAssertTrue(clean.wasRight)

        let struck = round(.finishTheScale(pentatonic))
        struck.tap(spot(4, 6))
        XCTAssertEqual(struck.strays, [spot(4, 6)], "D♯ isn't in the scale")
        for place in pentatonic.missing { struck.tap(place) }
        XCTAssertTrue(struck.isAnswered)
        XCTAssertFalse(struck.wasRight, "all found, but one struck")
    }

    func testShowTheRestGivesUpFinishTheScale() {
        let model = round(.finishTheScale(pentatonic))
        model.tap(spot(2, 5))
        model.showTheRest()
        XCTAssertTrue(model.isAnswered)
        XCTAssertFalse(model.wasRight)
        XCTAssertEqual(model.found, [spot(2, 5)], "what was found stays found")
        let mode = round(.makeTheMode(dorian))
        mode.showTheRest()
        XCTAssertFalse(mode.isAnswered, "Make the mode has one answer, so nothing to give up")
    }

    /// A round of Which scale?, heard (ADR 0418 D4). A question's organ holds its own root, and goes on as the answer plays
    /// over it. The next question is on another root, and so is its organ.
    func testEachQuestionsOrganHoldsItsOwnRoot() async throws {
        let container = try ModelContainer(for: PracticeRun.self, MissedQuizQuestion.self,
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let asked = [9, 3].map { WhichScaleQuestion(root: $0, scale: .dorian, scales: .firstToHear) }
        let model = QuizRoundModel(items: asked.map { QuizRound.Item(question: .whichScale($0), isBack: false) },
                                   quizzes: [.whichScale], settings: QuizSettings(), spelling: .sharps,
                                   instrument: .guitar, tapPause: .none)
        addTeardownBlock { @MainActor in
            model.guitar.close()
            try await Task.sleep(for: .seconds(QuizGuitar.closeDelay * 2))
        }
        for _ in 0..<5 where model.guitar.state != .ready { await model.guitar.open() }
        try XCTSkipUnless(model.guitar.state == .ready, "this machine starts no sound")
        func layers() -> [DroneSchedule.Layer] { model.guitar.organFeed.schedule?.layers ?? [] }
        func root() -> Double? { layers().last?.loop.targetFrequency }
        func waits(for condition: () -> Bool) async throws -> Bool {
            for _ in 0..<2_000 where !condition() { try await Task.sleep(for: .milliseconds(5)) }
            return condition()
        }

        model.begin()
        let first = try await waits { root() != nil }
        XCTAssertTrue(first, "the question has no organ under it")
        XCTAssertEqual(root() ?? 0, 220, accuracy: 0.01, "A3")
        let asking = try XCTUnwrap(layers().last).fades
        // Answered before any of it had sounded, the answer would start on the same sample as the question, and end on it.
        let sounds = try await waits {
            model.guitar.organ.renderer.withShared { $0.renderedThrough ?? 0 } > asking.inStart
        }
        XCTAssertTrue(sounds, "the question's organ never starts")
        model.choose(GuitarScale.naturalMinor)
        let goesOn = try await waits { (layers().last?.fades.outStart ?? 0) > asking.outStart }
        XCTAssertTrue(goesOn, "it lets go under the answer")
        XCTAssertEqual(layers().count, 1, "it came in again under the answer")

        model.next(in: ModelContext(container))
        let second = try await waits { (root() ?? 220) < 219 }
        XCTAssertTrue(second, "the second question kept the first one's root")
        XCTAssertEqual(root() ?? 0, 155.56, accuracy: 0.01, "D♯3")
        let taken = try XCTUnwrap(layers().last).fades.inStart
        XCTAssertTrue(layers().dropLast().allSatisfy { $0.fades.outStart <= taken }, "two roots at once")
    }
}
