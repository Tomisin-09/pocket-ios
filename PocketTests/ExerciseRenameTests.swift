import XCTest
@testable import Pocket

/// The Name row on an exercise's details sheet (ADR 0339 D2): Done keeps a new name, trimmed, and an
/// empty field keeps the old one.
final class ExerciseRenameTests: XCTestCase {

    func testANewNameIsKeptTrimmed() {
        XCTAssertEqual(ExerciseRename.committed(typed: "  Pivoting Exercise 2 \n", stored: "Pivoting Exercise 1b"),
                       "Pivoting Exercise 2")
    }

    /// Opening and closing the sheet never writes: the name it opened with is no change.
    func testTheSameNameIsNoChange() {
        XCTAssertNil(ExerciseRename.committed(typed: "Spider Walk", stored: "Spider Walk"))
        XCTAssertNil(ExerciseRename.committed(typed: " Spider Walk ", stored: "Spider Walk"),
                     "spaces at the ends aren't a rename")
    }

    /// A drill is always called something: clearing the field and closing keeps what it was.
    func testAnEmptyFieldKeepsTheOldName() {
        XCTAssertNil(ExerciseRename.committed(typed: "", stored: "Spider Walk"))
        XCTAssertNil(ExerciseRename.committed(typed: "   \n", stored: "Spider Walk"))
    }

    /// Case is the player's to change: *legato* → *Legato* is a rename.
    func testACaseChangeIsARename() {
        XCTAssertEqual(ExerciseRename.committed(typed: "Legato", stored: "legato"), "Legato")
    }

    /// While the sheet is open the drill goes by what the field says, or by its stored name while the
    /// field is empty, which is what Done would keep. The share control titles the file with this.
    func testOnScreenNameFollowsTheField() {
        XCTAssertEqual(ExerciseRename.onScreen(typed: " Pivots ", stored: "Pivoting Exercise 1b"), "Pivots")
        XCTAssertEqual(ExerciseRename.onScreen(typed: "", stored: "Pivoting Exercise 1b"), "Pivoting Exercise 1b")
    }
}
