import XCTest
@testable import Pocket

/// How many shapes stand in a row in the chord picker (ADR 0382 D4). `IPadSheetUITests` has the screen.
final class ChordPickerColumnsTests: XCTestCase {

    func testThreeOnAPhoneAndSixOnAnIPadsPage() {
        for width in [320, 375, 402, 440, 580] as [CGFloat] {
            XCTAssertEqual(ChordPicker.columnCount(in: width), 3, "\(width) pt")
        }
        for width in [700, 834, 1032] as [CGFloat] {
            XCTAssertEqual(ChordPicker.columnCount(in: width), 6, "\(width) pt")
        }
        for width in [667, 750, 832] as [CGFloat] {
            XCTAssertEqual(ChordPicker.columnCount(in: width, turnedPhone: true), 3, "a phone on its side, \(width) pt")
        }
    }

    /// Why six: a family of movable shapes is six of them, so each is one row on a page, and two on a phone.
    func testAFamilyOfMovableShapesIsAWholeNumberOfRows() {
        let families = Dictionary(grouping: ChordPicker.insertMovableGrips, by: \.name)
        XCTAssertFalse(families.isEmpty)
        for (name, grips) in families {
            XCTAssertEqual(grips.count % ChordPicker.columnCount(in: 834), 0, name)
            XCTAssertEqual(grips.count % ChordPicker.columnCount(in: 402), 0, name)
        }
    }
}
