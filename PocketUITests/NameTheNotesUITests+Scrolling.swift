import XCTest

/// **A scroll never presses** (ADR 0432), on the page with the most to press by mistake: the neck. In a file of its own for
/// the other's length.
extension NameTheNotesUITests {

    /// A scroll that begins on the neck moves the page and places nothing, begun at once or after a rest. A tap still places.
    @MainActor
    func testAScrollThatBeginsOnTheNeckPlacesNothing() {
        let app = openNameTheNotes()
        let first = app.descendants(matching: .any)["naming.chip.0"]
        XCTAssertTrue(first.waitForExistence(timeout: Self.uiTimeout))
        let spot = neckSpot("G string, fret 2,", in: app)
        XCTAssertTrue(settled(spot))
        for (rest, distance) in [(0.05, CGFloat(30)), (0.4, 60)] {
            let before = spot.frame.minY
            scroll(from: spot, resting: rest, up: distance)
            XCTAssertTrue(settled(spot))
            XCTAssertLessThan(spot.frame.minY, before, "the drag didn't scroll the page")
            XCTAssertEqual(first.label, "Note 1, not named", "resting \(rest) s and scrolling placed a note")
        }
        spot.tap()
        XCTAssertTrue(waitForLabel("Note 1, G2", on: first), "a tap didn't place it: \(first.label)")
    }
}
