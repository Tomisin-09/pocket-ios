import SwiftData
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

    /// A session built for you is one to ask about once it's been named, described, or its blocks changed (ADR 0400 D1).
    @MainActor
    func testASessionsFieldsAreItsWordsAndItsBlocks() throws {
        let container = try ModelContainer(for: Schema(PocketStore.models),
                                           configurations: .init(isStoredInMemoryOnly: true))
        let context = ModelContext(container)
        let session = Routine(name: "Today")
        context.insert(session)
        for order in 0..<2 {
            let rest = RoutineItem.rest(order: order)
            context.insert(rest)
            rest.routine = session
        }
        let opened = RoutineDetailView.fields(of: session)
        XCTAssertEqual(session.orderedItems.count, 2)
        XCTAssertEqual(opened, RoutineDetailView.fields(of: session))

        session.name = "Tuesday"
        XCTAssertNotEqual(opened, RoutineDetailView.fields(of: session), "a new name")
        session.name = "Today"
        XCTAssertEqual(opened, RoutineDetailView.fields(of: session), "put back as it was")
        session.notes = "Slowly"
        XCTAssertNotEqual(opened, RoutineDetailView.fields(of: session), "a description")
        session.notes = ""
        let blocks = session.orderedItems
        (blocks[0].order, blocks[1].order) = (1, 0)
        XCTAssertNotEqual(opened, RoutineDetailView.fields(of: session), "its blocks the other way round")
    }

    /// Spaces and empty lines aren't words to lose (ADR 0400).
    func testOnlyWordsAreWords() {
        XCTAssertTrue(" a".hasWords)
        for nothing in ["", "  ", "\n \n"] { XCTAssertFalse(nothing.hasWords) }
    }
}
