import XCTest
@testable import Pocket

/// What **Restore** says under its row (ADR 0188 S3): the receipt, once a restore is done.
final class RestoreSectionTests: XCTestCase {

    @MainActor
    private func receipt(rows: Int, recordings: Int) -> String {
        RestoreSection.footer(for: .done(RestoreOutcome(rowsAdded: rows, takeFilesWritten: recordings)))
    }

    @MainActor
    func testTheReceiptSaysWhatCameBack() {
        XCTAssertEqual(receipt(rows: 1, recordings: 0), "Added 1 item.")
        XCTAssertEqual(receipt(rows: 58, recordings: 0), "Added 58 items.")
        XCTAssertEqual(receipt(rows: 2, recordings: 1), "Added 2 items, and 1 recording.")
        XCTAssertEqual(receipt(rows: 59, recordings: 12), "Added 59 items, and 12 recordings.")
    }

    @MainActor
    func testTheReceiptSaysWhenItWasAllHere() {
        XCTAssertEqual(receipt(rows: 0, recordings: 0),
                       "Everything in that archive was already here, so nothing changed.")
    }

    /// The page measures its sizes again when this changes: once a restore is done, not on the way there.
    @MainActor
    func testOnlyAFinishedRestoreHasAnOutcome() {
        XCTAssertNil(RestorePhase.idle.outcome)
        XCTAssertNil(RestorePhase.reading.outcome)
        XCTAssertNil(RestorePhase.restoring.outcome)
        let outcome = RestoreOutcome(rowsAdded: 3, takeFilesWritten: 1)
        XCTAssertEqual(RestorePhase.done(outcome).outcome, outcome)
    }
}
