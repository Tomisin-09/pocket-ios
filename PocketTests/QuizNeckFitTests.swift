import XCTest
@testable import Pocket

/// ADR 0404 D2, measured: how wide a fret is on the neck a round draws, at the widths its phones give it.
final class QuizNeckFitTests: XCTestCase {

    /// The narrowest a finger is given, on a page as wide as the phone less its margins. The strings' names are the lowest
    /// fret's too (`QuizNeckGrid.spot`), so with the nut showing an open string has both its columns.
    private func narrowest(_ frets: ClosedRange<Int>, onAPhone width: CGFloat) -> CGFloat {
        let metrics = QuizNeckView.Metrics.fitted(frets)
        let grid = QuizNeckGrid(strings: 6, frets: frets, labelWidth: metrics.labelWidth, openWidth: metrics.openWidth,
                                size: CGSize(width: width - 32, height: metrics.rowHeight * 6))
        return frets.map { fret in
            grid.frame(of: NeckSpot(string: 0, fret: fret)).width + (fret == frets.lowerBound ? metrics.labelWidth : 0)
        }.min() ?? 0
    }

    /// Apple asks for 44 points for a tap. A hand's span of frets has it on every phone, and eight frets nearly.
    func testAFittedNecksFretsAreAsWideAsAFinger() {
        for phone in [375, 393, 402, 430, 440] as [CGFloat] {
            for frets in [0...5, 1...6, 3...8, 7...12] {
                XCTAssertGreaterThanOrEqual(narrowest(frets, onAPhone: phone), 44, "\(frets) on \(phone)")
            }
            XCTAssertGreaterThan(narrowest(0...7, onAPhone: phone), 39, "\(phone)")
            XCTAssertGreaterThan(narrowest(5...12, onAPhone: phone), 40, "\(phone)")
        }
        XCTAssertEqual(QuizNeckView.Metrics.fitted(0...5).rowHeight, 48, "and the strings are as high")
        XCTAssertLessThan(narrowest(0...12, onAPhone: 402), 27, "the whole neck's are why Full screen is offered")
        XCTAssertGreaterThan(narrowest(0...12, onAPhone: 874 - 118), 44, "and on its side they're wide enough")
    }
}
