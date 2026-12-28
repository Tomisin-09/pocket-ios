import XCTest
@testable import Pocket

/// The modes in Finish the scale (ADR 0422 D3), the organ under it (D4), and what the notes on both scale puzzles' necks are
/// marked with (D5).
final class QuizModesToFinishTests: XCTestCase {

    private func spot(_ string: Int, _ fret: Int) -> NeckSpot { NeckSpot(string: string, fret: fret) }

    // MARK: - Modes

    func testItFinishesEightAndStartsOnTheFourItHad() {
        XCTAssertEqual(QuizSettings().scalesToFinish.scales,
                       [.minorPentatonic, .majorPentatonic, .major, .naturalMinor])
        XCTAssertEqual(ScaleSet.toFinish.scales, QuizSettings().scalesToFinish.scales
                        + [.dorian, .phrygian, .lydian, .mixolydian])
        let kept = QuizChoices.settings(from: #"{"scalesToFinish":["major","lydian"],"finishLabels":"interval"}"#)
        XCTAssertEqual(kept.scalesToFinish.scales, [.major, .lydian])
        XCTAssertEqual(kept.finishLabels, .interval)
    }

    func testAModesOwnNoteIsTheOneThatSetsItApart() {
        func own(_ scale: GuitarScale) -> [String] { FinishTheScaleQuestion.own(scale).map(\.mark) }
        XCTAssertEqual(own(.dorian), ["6"])
        XCTAssertEqual(own(.phrygian), ["♭2"])
        XCTAssertEqual(own(.lydian), ["♯4"])
        XCTAssertEqual(own(.mixolydian), ["♭7"])
        for scale in ScaleSet.firstToFinish.scales { XCTAssertEqual(own(scale), [], "\(scale)") }
    }

    /// With one of them still on the neck, the answer would be there to read.
    func testAModesOwnNoteIsMissingEverywhereItIs() throws {
        var generator = SeededGenerator(seed: 87)
        for instrument in [Instrument.guitar, .bass] {
            for mode in ScaleSet.toMake.scales {
                var asked: [FinishTheScaleQuestion] = [], others = Set<ScaleDegree>()
                for _ in 0..<60 {
                    let made = FinishTheScaleQuestion.make(scales: try XCTUnwrap(ScaleSet([mode])), shapes: .allFive,
                                                           on: instrument, asked: asked, using: &generator)
                    XCTAssertEqual(made.missing.count, 3, "\(made)")
                    let degree = { (spot: NeckSpot) in made.shape.degree(of: spot, on: made.neck) }
                    let own = FinishTheScaleQuestion.own(mode)
                    XCTAssertFalse(made.given.compactMap(degree).contains(where: own.contains), "\(made)")
                    XCTAssertTrue(made.missing.compactMap(degree).contains(where: own.contains), "\(made)")
                    others.formUnion(made.missing.compactMap(degree).filter { !own.contains($0) })
                    asked = asked.suffix(19) + [made]
                }
                XCTAssertEqual(others.count, 5, "\(mode) on \(instrument): any of the rest but the root can go with it")
            }
        }
    }

    func testAnExerciseWithAModeToFinishWorksOnModesToo() throws {
        var settings = QuizSettings()
        XCTAssertEqual(QuizExerciseContent.skills(for: [.finishTheScale], settings: settings),
                       ["scale.major-minor", "scale.pentatonic"])
        settings.scalesToFinish = try XCTUnwrap(ScaleSet([.major, .dorian]))
        XCTAssertEqual(QuizExerciseContent.skills(for: [.finishTheScale], settings: settings),
                       ["scale.major-minor", "scale.pentatonic", "scale.modes"])
        XCTAssertEqual(QuizExerciseContent.skills(for: [.triads], settings: settings), Quiz.triads.skills,
                       "only where it's one of the puzzles ticked")
        let content = try XCTUnwrap(QuizExerciseContent(quizzes: [.finishTheScale], settings: settings, length: 10))
        XCTAssertTrue(content.skills.contains("scale.modes"))
    }

    // MARK: - The organ

    /// Every scale it finishes, on both necks: from the bottom to the top, over an organ that holds the root from before the
    /// first note until the last has rung. Its guide plays the same.
    func testAFinishedShapeIsHeardOverAnOrganThatHoldsItsRoot() throws {
        for instrument in [Instrument.guitar, .bass] {
            for scale in ScaleSet.toFinish.scales {
                let shape = ScaleShape.mostCommon(scale, root: 9), name = "\(scale) on \(instrument)"
                let question = FinishTheScaleQuestion(root: 9, scale: scale, position: shape.position, missing: [],
                                                      instrument: instrument)
                let sound = question.sound
                XCTAssertEqual(sound.picks.map(\.spot), question.notes.map(question.neck.played), name)
                for (place, pick) in sound.picks.enumerated() {
                    XCTAssertEqual(pick.time, 0.5 + 0.22 * Double(place), accuracy: 1e-9, name)
                }
                let organ = try XCTUnwrap(sound.drone, "\(name) has nothing under it")
                XCTAssertEqual(organ.pitchClass, 9, name)
                let last = try XCTUnwrap(sound.picks.last.flatMap { GuitarPhrase.midi($0.spot) })
                XCTAssertEqual(organ.seconds, sound.lastPick + QuizGuitarScore.ringSeconds(midi: last), accuracy: 1e-9,
                               name)
                XCTAssertEqual(QuizSound.shape(QuizGuideShapes.shape(scale).notes(on: question.neck),
                                               root: QuizGuideShapes.root, on: question.neck), sound, name)
            }
        }
    }

    // MARK: - Labels

    func testAFretIsMarkedAsTheScaleHasIt() {
        let lydian = ScaleShape.mostCommon(.lydian, root: 9), minor = ScaleShape.mostCommon(.naturalMinor, root: 9)
        func mark(_ string: Int, _ fret: Int, _ shape: ScaleShape) -> String {
            QuizCopy.mark(spot(string, fret), in: shape, on: .guitar)
        }
        XCTAssertEqual(mark(5, 5, lydian), "R")
        XCTAssertEqual(mark(4, 6, lydian), "♯4", "the D♯ is a sharp 4th in Lydian")
        XCTAssertEqual(mark(4, 6, minor), "♭5", "and in natural minor, which hasn't one, what any neck here says")
        XCTAssertEqual(mark(4, 5, lydian), "4")
        XCTAssertEqual([mark(4, 3, minor), mark(1, 6, minor), mark(5, 3, minor)], ["♭3", "♭6", "♭7"])
        XCTAssertEqual(QuizCopy.noteName(spot(4, 6), in: lydian, on: .guitar, preference: .flats), "D♯",
                       "A Lydian's letters are its own, whatever the player's way")
        XCTAssertEqual(["R", "♭3", "♯4", "5"].map(QuizCopy.spoken), ["root", "♭3rd", "♯4th", "5th"])
    }

    func testLabelsAreInTheExercisesWords() {
        XCTAssertEqual([QuizSettings().modeLabels, QuizSettings().finishLabels], [.note, .note], "names, as they were")
        XCTAssertEqual(NeckLabels.allCases.map { QuizCopy.segment($0).text },
                       [FretLabelMode.note, .interval].map(\.pickerLabel))
    }
}
