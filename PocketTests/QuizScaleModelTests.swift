import XCTest
@testable import Pocket

/// The scale puzzles on the round screen's own model (ADR 0404 D6): the chip that answers Which scale?, the note
/// tapped in Make the mode, and the places found in Finish the scale. Nothing plays here: the guitar is never
/// opened.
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
}
