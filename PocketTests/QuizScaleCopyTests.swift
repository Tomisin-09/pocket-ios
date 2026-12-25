import XCTest
@testable import Pocket

/// What the scale puzzles say (ADR 0404 D6), on the round, in their settings and on the end screen. The expected
/// words are the ones on the page Tomisin tried on 2026-12-24.
final class QuizScaleCopyTests: XCTestCase {

    private func spot(_ string: Int, _ fret: Int) -> NeckSpot { NeckSpot(string: string, fret: fret) }

    private func make(_ mode: GuitarScale, on root: Int) -> MakeTheModeQuestion {
        let start = MakeTheModeQuestion.start(of: mode)
        return MakeTheModeQuestion(root: root, mode: mode, position: ScaleShape.mostCommon(start, root: root).position)
    }

    private func finish(_ scale: GuitarScale, on root: Int, missing: [NeckSpot]) -> FinishTheScaleQuestion {
        FinishTheScaleQuestion(root: root, scale: scale, position: ScaleShape.mostCommon(scale, root: root).position,
                               missing: missing)
    }

    func testWhichScaleSaysWhatEachScaleIsAndWhatSetsItApart() {
        XCTAssertEqual(QuizCopy.headline(GuitarScale.dorian, right: true), "Dorian")
        XCTAssertEqual(QuizCopy.headline(GuitarScale.dorian, right: false), "It's Dorian")
        XCTAssertEqual(QuizCopy.degreesLine(.major), "R 2 3 4 5 6 7.")
        XCTAssertEqual(QuizCopy.degreesLine(.naturalMinor), "R 2 ♭3 4 5 ♭6 ♭7.")
        XCTAssertEqual(QuizCopy.degreesLine(.dorian), "R 2 ♭3 4 5 6 ♭7. Natural Minor with the 6th a fret higher.")
        XCTAssertEqual(QuizCopy.degreesLine(.phrygian), "R ♭2 ♭3 4 5 ♭6 ♭7. Natural Minor with the 2nd a fret lower.")
        XCTAssertEqual(QuizCopy.degreesLine(.lydian), "R 2 3 ♯4 5 6 7. Major with the 4th a fret higher.")
        XCTAssertEqual(QuizCopy.degreesLine(.mixolydian), "R 2 3 4 5 6 ♭7. Major with the 7th a fret lower.")
        XCTAssertEqual(QuizCopy.degreesLine(.locrian),
                       "R ♭2 ♭3 4 ♭5 ♭6 ♭7. Natural Minor with the 2nd and the 5th a fret lower.")
        XCTAssertNil(QuizCopy.differsLine(.minorPentatonic), "a pentatonic isn't a scale with notes moved")
        let onA = WhichScaleQuestion(root: 9, scale: .dorian, scales: .toHear)
        XCTAssertEqual(QuizCopy.tapAScale(onA, preference: .sharps), "Tap a scale to hear it on A.")
        XCTAssertEqual(QuizCopy.degreesLine(onA, preference: .sharps), "On A: \(QuizCopy.degreesLine(onA.scale))",
                       "on its side, where there's no room for the line about the chips")
        let onBFlat = WhichScaleQuestion(root: 10, scale: .major, scales: .toHear)
        XCTAssertEqual(QuizCopy.tapAScale(onBFlat, preference: .sharps), "Tap a scale to hear it on B♭.")
    }

    func testMakeTheModeNamesWhatChangesInItsKey() {
        let dorian = make(.dorian, on: 9)
        XCTAssertEqual(QuizCopy.title(dorian, preference: .sharps), "Make it A Dorian")
        XCTAssertEqual(QuizCopy.sub(dorian, preference: .sharps), "This is A Natural Minor. Tap the note that changes.")
        XCTAssertEqual(QuizCopy.headline(dorian, right: true), "The 6th")
        XCTAssertEqual(QuizCopy.headline(dorian, right: false), "It's the 6th")
        XCTAssertEqual(QuizCopy.changeLine(dorian, preference: .flats),
                       "F goes up a fret to F♯, and Natural Minor becomes Dorian.", "never G♭ in A")
        XCTAssertEqual(QuizCopy.hearsBoth(dorian, preference: .sharps), "Hear it plays A Natural Minor, then A Dorian.")
        XCTAssertEqual(QuizCopy.changeLine(make(.lydian, on: 0), preference: .flats),
                       "F goes up a fret to F♯, and Major becomes Lydian.")
        XCTAssertEqual(QuizCopy.changeLine(make(.mixolydian, on: 7), preference: .sharps),
                       "F♯ goes down a fret to F, and Major becomes Mixolydian.")
        XCTAssertEqual(QuizCopy.changeLine(make(.phrygian, on: 4), preference: .sharps),
                       "F♯ goes down a fret to F, and Natural Minor becomes Phrygian.")
    }

    func testFinishTheScaleNamesItsScaleAndItsNotes() {
        let minor = finish(.naturalMinor, on: 9, missing: [spot(4, 5), spot(3, 7), spot(1, 5)])
        XCTAssertEqual(QuizCopy.finishTitle, "Finish the scale")
        XCTAssertEqual(QuizCopy.sub(minor, preference: .sharps), "A Natural Minor. Three notes are missing.")
        XCTAssertEqual(QuizCopy.finishHeadline(right: true), "All 3 found")
        XCTAssertEqual(QuizCopy.finishHeadline(right: false), "Here are all 3")
        XCTAssertEqual(QuizCopy.noteName(spot(1, 6), minor, preference: .sharps), "F")
        XCTAssertEqual(QuizCopy.noteName(spot(1, 7), minor, preference: .sharps), "F♯", "a stray")
        XCTAssertEqual(QuizCopy.noteName(spot(1, 7), minor, preference: .flats), "G♭", "A minor has neither: their way")
        let flats = finish(.major, on: 3, missing: [])
        XCTAssertEqual(QuizCopy.noteName(spot(1, 7), flats, preference: .sharps), "G♭", "E♭ major has flats")
        let sharps = finish(.major, on: 4, missing: [])
        XCTAssertEqual(QuizCopy.noteName(spot(1, 6), sharps, preference: .flats), "F", "a natural is itself")
        XCTAssertEqual(QuizCopy.noteName(spot(1, 11), sharps, preference: .flats), "A♯", "E major has sharps")
    }

    func testTheRowsSayWhichScalesAndWhichShapes() throws {
        XCTAssertEqual(QuizCopy.whichScalesValue(.firstToHear), "Major, minor, Dorian and Mixolydian")
        XCTAssertEqual(QuizCopy.whichScalesValue(.toHear), "Major and all its modes")
        XCTAssertEqual(QuizCopy.whichScalesValue(try XCTUnwrap(ScaleSet.toHear.flipping(.locrian))), "6 scales")
        let two = try XCTUnwrap(ScaleSet([.dorian, .lydian]))
        XCTAssertEqual(QuizCopy.value(two, among: .toMake, "modes", .allFive), "Dorian and Lydian, all five shapes")
        XCTAssertEqual(QuizCopy.value(.toMake, among: .toMake, "modes", .mostCommon), "Four modes, most common shape")
        XCTAssertEqual(QuizCopy.value(try XCTUnwrap(ScaleSet([.minorPentatonic])), among: .toFinish, "scales",
                                      .mostCommon), "Minor pentatonic, most common shape")
        XCTAssertEqual(QuizCopy.value(try XCTUnwrap(ScaleSet.toFinish.flipping(.major)), among: .toFinish, "scales",
                                      .mostCommon), "3 scales, most common shape")
        XCTAssertEqual(QuizCopy.value(try XCTUnwrap(ScaleSet([.minorPentatonic, .majorPentatonic])), among: .toFinish,
                                      "scales", .mostCommon), "Both pentatonics, most common shape")
        XCTAssertEqual(ScaleShapes.allCases.map { QuizCopy.segment($0).text }, ["Most common", "All five"])
    }

    func testTheEndScreenNamesAMissedScale() {
        let which = QuizQuestion.whichScale(.init(root: 9, scale: .dorian, scales: .toHear))
        XCTAssertEqual(QuizCopy.missed(which, preference: .sharps).name, "A Dorian")
        XCTAssertEqual(QuizCopy.missed(which, preference: .sharps).detail, "Scales · by ear")
        let made = QuizQuestion.makeTheMode(make(.dorian, on: 9))
        XCTAssertEqual(QuizCopy.missed(made, preference: .sharps).name, "A Dorian · the 6th")
        XCTAssertEqual(QuizCopy.missed(made, preference: .sharps).detail, "Scales · from Natural Minor")
        let finished = QuizQuestion.finishTheScale(finish(.naturalMinor, on: 9,
                                                          missing: [spot(4, 7), spot(3, 7), spot(2, 4)]))
        XCTAssertEqual(QuizCopy.missed(finished, preference: .sharps).name, "A Natural Minor")
        XCTAssertEqual(QuizCopy.missed(finished, preference: .sharps).detail, "Scales · E, A and B were missing")
        let twice = QuizQuestion.finishTheScale(finish(.naturalMinor, on: 9,
                                                       missing: [spot(4, 7), spot(2, 9), spot(1, 5)]))
        XCTAssertEqual(QuizCopy.missed(twice, preference: .sharps).detail, "Scales · E was missing", "each name once")
    }
}
