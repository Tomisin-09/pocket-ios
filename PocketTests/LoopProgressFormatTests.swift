import XCTest
@testable import Pocket

/// `LoopProgressFormat` turns a loop's command tempo (a fraction of original) into a
/// whole-number percent and owns the `nil → "—"` unset fallback (ADR 0039). Pure tempo
/// math — the rounding boundaries break silently otherwise, so they're tested per AGENTS.md.
final class LoopProgressFormatTests: XCTestCase {

    func testPercentRoundsToWholeNumber() {
        XCTAssertEqual(LoopProgressFormat.percent(0.85), 85)
        XCTAssertEqual(LoopProgressFormat.percent(1.0), 100)
        XCTAssertEqual(LoopProgressFormat.percent(0.25), 25)
    }

    func testPercentRoundsHalvesAwayFromZero() {
        // 0.855 * 100 = 85.5 → 86; ordinary float rounding boundary.
        XCTAssertEqual(LoopProgressFormat.percent(0.855), 86)
        XCTAssertEqual(LoopProgressFormat.percent(0.824), 82)
    }

    func testPercentIsNilWhenUnset() {
        XCTAssertNil(LoopProgressFormat.percent(nil))
    }

    func testPercentLabelFormatsSetValue() {
        XCTAssertEqual(LoopProgressFormat.percentLabel(0.85), "85%")
        XCTAssertEqual(LoopProgressFormat.percentLabel(1.0), "100%")
    }

    func testPercentLabelIsEmDashWhenUnset() {
        XCTAssertEqual(LoopProgressFormat.percentLabel(nil), "—")
    }

    // MARK: - A note's command move (ADR 0348)

    func testALoopMoveReadsFromAndTo() {
        XCTAssertEqual(LoopProgressFormat.percentLabel(0.9, movedTo: 0.85), "90% → 85%")
        XCTAssertEqual(LoopProgressFormat.percentLabel(nil, movedTo: 0.85), "— → 85%")
    }

    func testALoopNoteWithNoMoveReadsAsBefore() {
        XCTAssertEqual(LoopProgressFormat.percentLabel(0.9, movedTo: nil), "90%")
        XCTAssertEqual(LoopProgressFormat.percentLabel(nil, movedTo: nil), "—")
    }

    func testAnExerciseMoveReadsFromAndToInOneRhythm() {
        XCTAssertEqual(LoopProgressFormat.bpmLabel(96, movedTo: 102, notesPerBeat: 4), "96 → 102 BPM · 16ths")
        XCTAssertEqual(LoopProgressFormat.bpmLabel(96, movedTo: 90), "96 → 90 BPM")
        XCTAssertEqual(LoopProgressFormat.bpmLabel(nil, movedTo: 90), "— → 90 BPM")
    }

    func testAnExerciseNoteWithNoMoveReadsAsBefore() {
        XCTAssertEqual(LoopProgressFormat.bpmLabel(96, movedTo: nil, notesPerBeat: 4),
                       LoopProgressFormat.bpmLabel(96, notesPerBeat: 4))
        XCTAssertEqual(LoopProgressFormat.bpmLabel(nil, movedTo: nil), "not yet measured")
    }

    /// VoiceOver says *right arrow* for one and nothing at all for the other.
    func testAMoveAndADashAreSaidInWords() {
        XCTAssertEqual(LoopProgressFormat.spoken("85% → 90%"), "85% to 90%")
        XCTAssertEqual(LoopProgressFormat.spoken("96 → 102 BPM · 16ths"), "96 to 102 BPM · 16ths")
        XCTAssertEqual(LoopProgressFormat.spoken(LoopProgressFormat.percentLabel(nil)), "not yet measured")
        XCTAssertEqual(LoopProgressFormat.spoken("75%"), "75%")
    }
}
