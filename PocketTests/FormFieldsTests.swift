import XCTest
@testable import Pocket

/// `FormFields` (ADR 0343 D2): a form's fields as it opened, against the same fields now. Every *Leave without
/// saving?* asks on its answer, so a wrong *equal* drops work silently and a wrong *unequal* asks for nothing.
final class FormFieldsTests: XCTestCase {

    func testTheSameFieldsAreEqual() {
        XCTAssertEqual(FormFields("Verse", 120, [1, 2], Optional<Int>.none),
                       FormFields("Verse", 120, [1, 2], Optional<Int>.none))
    }

    func testAnyOneFieldChangedIsADifference() {
        let opened = FormFields("Verse", 120, [1, 2], Optional<Int>.none)
        XCTAssertNotEqual(opened, FormFields("Chorus", 120, [1, 2], Optional<Int>.none))
        XCTAssertNotEqual(opened, FormFields("Verse", 121, [1, 2], Optional<Int>.none))
        XCTAssertNotEqual(opened, FormFields("Verse", 120, [1, 2, 3], Optional<Int>.none))
        XCTAssertNotEqual(opened, FormFields("Verse", 120, [1, 2], Optional(4)))
    }

    /// A field that changes type, or a list of fields that changes length, is never read as unchanged.
    func testADifferentTypeOrCountIsADifference() {
        XCTAssertNotEqual(FormFields(1), FormFields("1"))
        XCTAssertNotEqual(FormFields(1, 2), FormFields(1))
    }

    /// Changed and changed back is the same as never changed: there's nothing to lose.
    func testChangedBackIsEqual() {
        var title = "Verse"
        let opened = FormFields(title)
        title = "Chorus"
        XCTAssertNotEqual(opened, FormFields(title))
        title = "Verse"
        XCTAssertEqual(opened, FormFields(title))
    }
}
