import XCTest
@testable import Pocket

/// The puzzles' neck as a grid, and the part of it that's lit (ADR 0404 D2): which fret a finger is on, where each
/// fret is, and the rectangles the light is drawn in.
final class QuizNeckGridTests: XCTestCase {

    private func grid(_ frets: ClosedRange<Int>, strings: Int = 6) -> QuizNeckGrid {
        QuizNeckGrid(strings: strings, frets: frets, labelWidth: 20, openWidth: 44,
                     size: CGSize(width: 362, height: 48 * CGFloat(strings)))
    }

    private func spot(_ string: Int, _ fret: Int) -> NeckSpot { NeckSpot(string: string, fret: fret) }

    func testAFingerInTheMiddleOfAFretIsOnThatFretOnEveryNeckShown() {
        for strings in [4, 6] {
            for frets in [0...5, 0...12, 3...8, 5...12, 10...12, 4...4] {
                let grid = grid(frets, strings: strings)
                var right = grid.frame(of: spot(0, frets.lowerBound)).minX
                XCTAssertEqual(right, 20, "\(frets): the frets start past the names")
                for fret in frets {
                    let cell = grid.frame(of: spot(0, fret))
                    XCTAssertEqual(cell.minX, right, accuracy: 0.001, "\(frets): \(fret) starts where the last ended")
                    right = cell.maxX
                    for string in 0..<strings {
                        let cell = grid.frame(of: spot(string, fret))
                        XCTAssertEqual(cell.height, 48, accuracy: 0.001)
                        XCTAssertEqual(grid.spot(at: CGPoint(x: cell.midX, y: cell.midY)), spot(string, fret))
                    }
                }
                XCTAssertEqual(right, 362, accuracy: 0.001, "\(frets): and they fill the width")
            }
        }
    }

    /// ADR 0404 D2's own measure: a fret at least as wide as Apple's 44 points for a tap, up to eight frets.
    func testAFittedNecksFretsAreAsWideAsAFinger() {
        for frets in [0...5, 3...8, 4...9, 0...7, 6...8] {
            XCTAssertGreaterThanOrEqual(grid(frets).frame(of: spot(0, frets.upperBound)).width, 42, "\(frets)")
        }
        let whole = QuizNeckGrid(strings: 6, frets: 0...12, labelWidth: 20, openWidth: 28,
                                 size: CGSize(width: 362, height: 288))
        XCTAssertLessThan(whole.frame(of: spot(0, 7)).width, 27, "the whole neck's are why Full screen is offered")
    }

    func testATapJustOffTheNeckIsStillTheFretBesideItAndFartherOffIsNone() {
        let grid = grid(3...8)
        let top = grid.frame(of: spot(0, 5)), bottom = grid.frame(of: spot(5, 5)), last = grid.frame(of: spot(2, 8))
        XCTAssertEqual(QuizNeckGrid.slack, 16)
        XCTAssertEqual(grid.spot(at: CGPoint(x: top.midX, y: -15)), spot(0, 5))
        XCTAssertNil(grid.spot(at: CGPoint(x: top.midX, y: -17)))
        XCTAssertEqual(grid.spot(at: CGPoint(x: bottom.midX, y: bottom.maxY + 15)), spot(5, 5))
        XCTAssertNil(grid.spot(at: CGPoint(x: bottom.midX, y: bottom.maxY + 17)))
        XCTAssertEqual(grid.spot(at: CGPoint(x: last.maxX + 15, y: last.midY)), spot(2, 8))
        XCTAssertNil(grid.spot(at: CGPoint(x: last.maxX + 17, y: last.midY)))
        XCTAssertEqual(grid.spot(at: CGPoint(x: 5, y: last.midY)), spot(2, 3), "the names are the lowest fret's")
    }

    /// ADR 0404 D1 and D2: where the answer can be, a finger answers as it lifts, wherever it pressed. Anywhere else a
    /// tap plays its fret, and a slide lets go.
    func testAFingerAnswersWhereItLiftsAndATapThatCannotAnswerPlaysItsFret() {
        let grid = grid(3...8)
        func point(_ string: Int, _ fret: Int) -> CGPoint {
            let cell = grid.frame(of: spot(string, fret))
            return CGPoint(x: cell.midX, y: cell.midY)
        }
        // The D string at its dots, and a finger on any string means the D's fret, as Find the note has it.
        let aim = { (touched: NeckSpot) -> NeckSpot? in
            [3, 5, 7].contains(touched.fret) ? NeckSpot(string: 3, fret: touched.fret) : nil
        }
        XCTAssertEqual(grid.lift(from: point(3, 5), at: point(3, 5), aim: aim), .answers(spot(3, 5)))
        XCTAssertEqual(grid.lift(from: point(2, 5), at: point(2, 5), aim: aim), .answers(spot(3, 5)), "the next string")
        XCTAssertEqual(grid.lift(from: point(3, 4), at: point(3, 5), aim: aim), .answers(spot(3, 5)), "slid onto it")
        XCTAssertEqual(grid.lift(from: point(3, 4), at: point(3, 4), aim: aim), .plays(spot(3, 4)), "between the dots")
        XCTAssertEqual(grid.lift(from: point(1, 6), at: point(1, 6), aim: aim), .plays(spot(1, 6)), "where it's tapped")
        XCTAssertEqual(grid.lift(from: point(3, 5), at: point(3, 6), aim: aim), .nothing, "slid off the answer")
        XCTAssertEqual(grid.lift(from: point(3, 5), at: CGPoint(x: 180, y: -40), aim: aim), .nothing, "off the neck")
    }

    func testTheLightIsDrawnInAsFewRectanglesAsItsStringsAndFretsMake() {
        func light(_ strings: Set<Int>, _ frets: Set<Int>) -> [QuizNeckLight.Block] {
            QuizNeckLight(strings: strings, frets: frets).blocks
        }
        XCTAssertEqual(light([3], Set(0...12)), [.init(strings: 3...3, frets: 0...12)], "one string")
        XCTAssertEqual(light(Set(0...5), Set(3...8)), [.init(strings: 0...5, frets: 3...8)])
        XCTAssertEqual(light([4, 5], [3, 5, 7, 9, 12]),
                       [3, 5, 7, 9, 12].map { .init(strings: 4...5, frets: $0...$0) }, "the dots, apart")
        XCTAssertEqual(light([0, 2, 3], [0, 1, 4]),
                       [.init(strings: 0...0, frets: 0...1), .init(strings: 0...0, frets: 4...4),
                        .init(strings: 2...3, frets: 0...1), .init(strings: 2...3, frets: 4...4)])
        XCTAssertEqual(light([], [3]), [])
    }

    func testARectangleCoversItsCellsAndNoMore() {
        let grid = grid(0...5)
        let block = grid.frame(of: QuizNeckLight.Block(strings: 1...3, frets: 0...2))
        XCTAssertEqual(block, grid.frame(of: spot(1, 0)).union(grid.frame(of: spot(3, 2))))
        XCTAssertFalse(block.insetBy(dx: 1, dy: 1).intersects(grid.frame(of: spot(1, 3))))
        XCTAssertFalse(block.insetBy(dx: 1, dy: 1).intersects(grid.frame(of: spot(0, 1))))
    }

    /// The answer opens the neck out to a landmark near the frets set, and never to one far off.
    func testTheAnswerWidensToALandmarkWithinFourFrets() throws {
        XCTAssertEqual(NeckRoute.widensBy, 4)
        func widened(_ string: Int, _ fret: Int, _ shown: ClosedRange<Int>) throws -> ClosedRange<Int> {
            try XCTUnwrap(NeckRoute(to: spot(string, fret), on: .guitar)).frets(widening: shown)
        }
        XCTAssertEqual(try widened(3, 4, 0...5), 0...9, "F♯ from the A string's dot at 9")
        XCTAssertEqual(try widened(2, 4, 3...8), 0...8, "the open B, the same note four frets on")
        XCTAssertEqual(try widened(3, 12, 5...12), 5...12, "the open D is five frets off, so it's in the words alone")
        XCTAssertEqual(try widened(4, 7, 5...8), 5...8, "on a dot there's nothing to reach for")
        for string in 0..<6 {
            for shown in [0...5, 3...8, 5...12, 9...11] {
                for fret in shown {
                    let frets = try widened(string, fret, shown)
                    XCTAssertTrue(frets.lowerBound <= shown.lowerBound && frets.upperBound >= shown.upperBound)
                    XCTAssertLessThanOrEqual(shown.lowerBound - frets.lowerBound, 4)
                    XCTAssertLessThanOrEqual(frets.upperBound - shown.upperBound, 4)
                }
            }
        }
    }

    func testTheBubbleOverAPressedFretNamesIt() {
        XCTAssertEqual(QuizCopy.pressed(7), "Fret 7")
        XCTAssertEqual(QuizCopy.pressed(0), "Open")
    }
}
