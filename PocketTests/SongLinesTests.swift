import XCTest
@testable import Pocket

/// What the two haptics that follow a song go over (ADR 0441): the bars as it plays, and its markers, loops and bars under a finger.
final class SongLinesTests: XCTestCase {
    private let bars = [0.1, 0.3, 0.5, 0.7]

    // MARK: Crossing a line

    func testALineIsCrossedOnTheWayOverItInEitherDirection() {
        XCTAssertEqual(SongLines.crossed(bars, from: 0.28, to: 0.32), 0.3)
        XCTAssertEqual(SongLines.crossed(bars, from: 0.32, to: 0.28), 0.3)
    }

    func testBetweenTwoLinesThereIsNothing() {
        XCTAssertNil(SongLines.crossed(bars, from: 0.31, to: 0.49))
        XCTAssertNil(SongLines.crossed(bars, from: 0.49, to: 0.31))
        XCTAssertNil(SongLines.crossed(bars, from: 0.8, to: 0.9), "past the last")
        XCTAssertNil(SongLines.crossed(bars, from: 0.05, to: 0.01), "before the first")
        XCTAssertNil(SongLines.crossed([], from: 0, to: 1))
    }

    /// Once for each line: on the step that reaches it, and not again on the one that leaves it.
    func testReachingALineCountsAndLeavingItDoesNot() {
        XCTAssertEqual(SongLines.crossed(bars, from: 0.28, to: 0.3), 0.3)
        XCTAssertNil(SongLines.crossed(bars, from: 0.3, to: 0.32))
        XCTAssertEqual(SongLines.crossed(bars, from: 0.32, to: 0.3), 0.3)
        XCTAssertNil(SongLines.crossed(bars, from: 0.3, to: 0.28))
        XCTAssertNil(SongLines.crossed(bars, from: 0.3, to: 0.3))
    }

    func testAStepOverSeveralLinesIsTheLastOfThem() {
        XCTAssertEqual(SongLines.crossed(bars, from: 0.05, to: 0.6), 0.5)
        XCTAssertEqual(SongLines.crossed(bars, from: 0.6, to: 0.05), 0.1)
    }

    // MARK: A bar as the song plays

    private func reaches(_ old: Double, _ new: Double, loopStart: Double? = nil) -> Bool {
        SongLines.reachesBar(bars, from: old, to: new, loopStart: loopStart, aSecond: 0.08)
    }

    func testPlayingOnReachesABar() {
        XCTAssertTrue(reaches(0.295, 0.305))
        XCTAssertFalse(reaches(0.305, 0.315))
    }

    func testASeekIsNotPlayingOn() {
        XCTAssertFalse(reaches(0.2, 0.4), "forwards over a bar")
        XCTAssertFalse(reaches(0.6, 0.305), "back to just after one")
    }

    /// A loop that starts on the 1 is felt there each time round, and one that starts anywhere else isn't.
    func testALoopGoingRoundIsFeltWhereItStartsOnABar() {
        XCTAssertTrue(reaches(0.69, 0.301, loopStart: 0.3))
        XCTAssertFalse(reaches(0.69, 0.321, loopStart: 0.32))
        XCTAssertTrue(reaches(0.69, 0.305, loopStart: 0.295), "the bar is just inside")
        XCTAssertFalse(reaches(0.69, 0.5, loopStart: 0.3), "a seek back within the loop")
    }

    /// Put on a bar, the song plays from the audio frame before it. Pressing play there was felt about half the time.
    func testPressingPlayOnABarIsNotFeltAndComingRoundToItIs() {
        for loopStart in [nil, 0.3] {
            XCTAssertFalse(reaches(0.3, 0.299_995, loopStart: loopStart), "back to the frame it plays from")
            XCTAssertFalse(reaches(0.299_995, 0.305, loopStart: loopStart), "and on over the bar")
        }
        XCTAssertTrue(reaches(0.69, 0.299_995, loopStart: 0.3))
        XCTAssertTrue(reaches(0.299_985, 0.305), "further before it than that, it's come to")
    }

    // MARK: Under a finger

    private func beats(_ count: Int, inABar: Int = 4) -> [BeatGrid.Beat] {
        (0..<count).map { BeatGrid.Beat(fraction: Double($0) / Double(count), isDownbeat: $0 % inABar == 0) }
    }

    func testALandmarkIsFeltBeforeTheBarItStandsOn() {
        let drag = DragDetents(landmarks: [0.5, 0.2], beats: beats(8, inABar: 4))
        XCTAssertEqual(drag.felt(from: 0.49, to: 0.51), .landmark)
        XCTAssertEqual(drag.felt(from: 0.19, to: 0.21), .landmark, "they needn't come in order")
        XCTAssertEqual(drag.felt(from: 0.24, to: 0.26), .line)
        XCTAssertNil(drag.felt(from: 0.26, to: 0.27))
    }

    /// Every beat while there are few enough on the screen to count, then only the bars, then neither.
    func testTheLinesAreTheOnesAFingerCanTellApart() {
        let song = beats(400)
        XCTAssertEqual(DragDetents(landmarks: [], beats: song, visible: 0.05).lines.count, 400)
        XCTAssertEqual(DragDetents(landmarks: [], beats: song, visible: 0.2).lines.count, 100)
        XCTAssertEqual(DragDetents(landmarks: [], beats: song, visible: 1).lines, [])
    }

    func testASongWithNoBarsStillHasItsLandmarks() {
        let drag = DragDetents(landmarks: [0.4])
        XCTAssertEqual(drag.felt(from: 0.39, to: 0.41), .landmark)
        XCTAssertNil(drag.felt(from: 0.5, to: 0.6))
    }
}
