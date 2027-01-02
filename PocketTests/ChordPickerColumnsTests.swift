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

    /// In large text, as many as leave a chip's words whole, and never more than usual (ADR 0440 D7).
    func testFewerWhereTheWordsNeedTheRoom() {
        for width in [375, 402, 440, 700, 834, 1032] as [CGFloat] {
            let usual = ChordPicker.columnCount(in: width)
            XCTAssertEqual(ChordPicker.columnCount(in: width, widestWord: 10), usual, "\(width) pt")
            for word in stride(from: 60.0, through: 300, by: 20) {
                let count = ChordPicker.columnCount(in: width, widestWord: word)
                // The page's margins are 16, the chips are 9 apart, and a chip's own are 8.
                func room(_ chips: Int) -> CGFloat { (width - 32 - 9 * CGFloat(chips - 1)) / CGFloat(chips) - 16 }
                if count > 1 { XCTAssertGreaterThanOrEqual(room(count), word, "\(width) pt, \(word)") }
                if count < usual { XCTAssertLessThan(room(count + 1), word, "\(width) pt, \(word)") }
            }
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
