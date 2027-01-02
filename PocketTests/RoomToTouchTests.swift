import SwiftUI
import XCTest
@testable import Pocket

/// Where a small button is touched (ADR 0440 D8).
final class RoomToTouchTests: XCTestCase {
    private func touched(_ rect: CGRect) -> CGRect { RoomToTouch().path(in: rect).boundingRect }

    func testAGlyphIsTouchedInFortyFourPointsRoundItsMiddle() {
        XCTAssertEqual(touched(CGRect(x: 100, y: 50, width: 16, height: 18)),
                       CGRect(x: 86, y: 37, width: 44, height: 44))
    }

    func testOnlyTheSideThatIsTooSmallGrows() {
        XCTAssertEqual(touched(CGRect(x: 0, y: 0, width: 120, height: 20)),
                       CGRect(x: 0, y: -12, width: 120, height: 44))
    }

    /// Five dots 28 points apart: each is touched up to its neighbour, and as tall as a finger.
    func testAButtonWithANeighbourIsTouchedUpToIt() {
        let dot = RoomToTouch(least: CGSize(width: 28, height: 44))
            .path(in: CGRect(x: 30, y: 30, width: 18, height: 18))
        XCTAssertEqual(dot.boundingRect, CGRect(x: 25, y: 17, width: 28, height: 44))
    }

    func testWhatIsLargeEnoughIsTouchedWhereItIsDrawn() {
        let card = CGRect(x: 8, y: 8, width: 160, height: 90)
        XCTAssertEqual(touched(card), card)
    }

    /// Two arrows over one another: each is 44 across and has the room on its own side, and neither reaches into the other.
    func testEachOfTwoArrowsHasItsOwnHalf() {
        let drawn = CGRect(x: 0, y: 0, width: 26, height: 18)
        let upper = HalfARow(isUpper: true).path(in: drawn).boundingRect
        let lower = HalfARow(isUpper: false).path(in: drawn).boundingRect
        for half in [upper, lower] {
            XCTAssertEqual(half.width, 44)
            XCTAssertEqual(half.midX, drawn.midX)
            XCTAssertEqual(half.height, 28)
        }
        XCTAssertEqual(upper.maxY, drawn.maxY + 1)
        XCTAssertEqual(lower.minY, drawn.minY - 1)
        // Drawn 2 points apart, so the two places meet and don't overlap.
        XCTAssertLessThanOrEqual(upper.maxY, lower.offsetBy(dx: 0, dy: drawn.height + 2).minY)
    }

    /// A loop's eight colours stay inside a form's row: one row on an iPhone SE, where the last was cut by the card's edge, and two
    /// with its display zoomed.
    @MainActor func testALoopsColoursFitTheirRow() {
        func size(in width: CGFloat) -> CGSize {
            UIHostingController(rootView: LoopColorPicker(autoColor: .blue, choice: .constant(.auto)))
                .sizeThatFits(in: CGSize(width: width, height: 400))
        }
        for (width, rows) in [(303.0, 1), (330, 1), (248, 2)] {
            XCTAssertLessThanOrEqual(size(in: width).width, width + 0.5, "in \(width)")      // it's rounded to a pixel
            XCTAssertEqual(size(in: width).height < 60, rows == 1, "in \(width): \(size(in: width).height) tall")
        }
        XCTAssertEqual(LoopColorPicker.names.count, PocketColor.loopPalette.count)
        XCTAssertEqual(PocketColor.loopPalette.count, 6, "the last place is for a colour of your own")
    }
}
