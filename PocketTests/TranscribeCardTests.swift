import XCTest
@testable import Pocket

/// Active listening's **Transcribe** card (ADR 0374): the steps *Count · Name · Tab* and where each is, and
/// the card's words by the loop's type. The steps say what you've done, never whether it's right (ADR 0070).
final class TranscribeCardTests: XCTestCase {

    private let neckA = PieceLabel.fretted(string: 3, fret: 2)
    private let neckB = PieceLabel.fretted(string: 2, fret: 5)

    private func states(_ labels: [PieceLabel?]?, chords: Bool = false) -> [TranscribeCard.StepState] {
        TranscribeCard.steps(labels: labels, chords: chords).map(\.state)
    }

    // MARK: - The steps (D1)

    func testWithNoPieceCountingIsNextAndTheRestWait() {
        XCTAssertEqual(TranscribeCard.steps(labels: nil, chords: false).map(\.title), ["Count", "Name", "Tab"])
        XCTAssertEqual(states(nil), [.next, .later, .later])
        XCTAssertEqual(states([]), [.next, .later, .later], "a piece with no notes is no piece")
    }

    func testASavedPieceWithNamesToGoHasNamingNext() {
        XCTAssertEqual(states([nil, nil, nil]), [.done, .next, .later], "nothing named yet")
        XCTAssertEqual(states([neckA, nil, neckB]), [.done, .next, .later], "one still to name")
    }

    func testEveryNoteNamedButNotAllOnTheNeckHasTheTabNext() {
        XCTAssertEqual(states([neckA, .pitchClass(9), neckB]), [.done, .done, .next], "one named by ear")
        XCTAssertEqual(states([neckA, .muted]), [.done, .done, .next], "Muted by ear isn't on the neck")
    }

    func testEveryNoteOnTheNeckFinishesTheTab() {
        XCTAssertEqual(states([neckA, neckB]), [.done, .done, .done])
    }

    func testAChordsLoopHasNoTab() {
        XCTAssertEqual(TranscribeCard.steps(labels: nil, chords: true).map(\.title), ["Count", "Name"])
        XCTAssertEqual(states(nil, chords: true), [.next, .later])
        XCTAssertEqual(states([.chord(root: 7, suffix: ""), nil], chords: true), [.done, .next])
        XCTAssertEqual(states([.chord(root: 7, suffix: ""), .chord(root: 0, suffix: "m")], chords: true),
                       [.done, .done], "a progression named by ear is finished")
    }

    func testTheRowIsReadAsOneLine() {
        let steps = TranscribeCard.steps(labels: [neckA, nil], chords: false)
        XCTAssertEqual(TranscribeCard.spoken(steps), "Count, done. Name, next. Tab, later.")
    }

    // MARK: - The words (D1, D2)

    func testTheTitleSaysWhatTheLoopHolds() {
        XCTAssertEqual(TranscribeCard.title(for: .lick), "Transcribe this lick")
        XCTAssertEqual(TranscribeCard.title(for: .riff), "Transcribe this riff")
        XCTAssertEqual(TranscribeCard.title(for: .passage), "Transcribe this passage")
        XCTAssertEqual(TranscribeCard.title(for: .unset), "Transcribe this loop")
        XCTAssertEqual(TranscribeCard.title(for: .chords), "Transcribe these chords")
    }

    func testTheOpeningLinePointsAtTheCard() {
        XCTAssertEqual(TranscribeCard.intro(for: .riff), "Listen it into your ear, then hum or sing it back, or "
                       + "work out its tab below. No score, no right answer.")
        XCTAssertTrue(TranscribeCard.intro(for: .chords).contains("work out its chords below"))
    }

    func testTheLineBeforeAPieceSaysWhatItBecomes() {
        XCTAssertEqual(TranscribeCard.before(for: .lick), "Count the notes in the lick, then name each one on "
                       + "the neck. It becomes tab, on the song map and in the Journal.")
        XCTAssertTrue(TranscribeCard.before(for: .unset).hasPrefix("Count the notes in the loop,"))
        XCTAssertEqual(TranscribeCard.before(for: .chords), "Count the chords, then name each one by ear. They "
                       + "go on the song map and in the Journal.")
    }

    // MARK: - The visit (D2, D4, D5)

    func testThePassesLineShowsOnlyOnceAPassIsCounted() {
        XCTAssertNil(TranscribeCard.passesSoFar(0))
        XCTAssertEqual(TranscribeCard.passesSoFar(1),
                       "1 pass counted this visit. They're still there when you open it.")
        XCTAssertEqual(TranscribeCard.passesSoFar(3)?.hasPrefix("3 passes counted this visit."), true)
    }

    func testSaveSaysWhichPassItKeeps() {
        XCTAssertNil(TranscribeCard.saveKeeps(pass: nil))
        XCTAssertEqual(TranscribeCard.saveKeeps(pass: 4), "Save keeps pass 4")
    }

    func testVoiceOverHearsWhatTheToastWouldHaveSaid() {
        XCTAssertEqual(TranscribeCard.saved(count: 6, chords: false), "Saved, 6 notes. Next, name them.")
        XCTAssertEqual(TranscribeCard.saved(count: 1, chords: false), "Saved, 1 note. Next, name it.")
        XCTAssertEqual(TranscribeCard.saved(count: 4, chords: true), "Saved, 4 chords. Next, name them.")
    }
}
