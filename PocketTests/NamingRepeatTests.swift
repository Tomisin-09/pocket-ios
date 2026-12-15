import XCTest
@testable import Pocket

/// **Repeat** in Name the notes (ADR 0373 D1–D4): when the cycle plays, waits and rests, and how long the gap
/// after a phrase is. The sheet's task runs these rules; nothing here plays.
final class NamingRepeatTests: XCTestCase {

    // MARK: - Playing, following, resting

    func testOpeningTheSheetPlaysNothingUntilAChipOrAMove() {
        let cue = NamingRepeat(note: 0)
        XCTAssertFalse(cue.isRunning, "opening the sheet with Repeat on is silent")
    }

    func testAChipTapPlaysAtOnce() {
        var cue = NamingRepeat(note: 0)
        cue.play(3)
        XCTAssertTrue(cue.isRunning)
        XCTAssertEqual(cue.note, 3)
        XCTAssertEqual(cue.start, .now)
    }

    func testTappingTheSameChipAgainStartsTheCycleOver() {
        var cue = NamingRepeat(note: 0)
        cue.play(2)
        let first = cue.serial
        cue.play(2)
        XCTAssertNotEqual(cue.serial, first, "a second tap on the chip must play it again, not be lost")
    }

    func testAMoveIsFollowedAfterThePause() {
        var cue = NamingRepeat(note: 0)
        cue.play(2)
        cue.moved(to: 3, unnamedLeft: true)
        XCTAssertEqual(cue.note, 3, "Repeat follows the note being named (D3)")
        XCTAssertEqual(cue.start, .afterAPause, "the finger is off the screen before the next note sounds")
        XCTAssertTrue(cue.isRunning)
    }

    func testAMoveWakesItWhileANoteIsUnnamed() {
        var cue = NamingRepeat(note: 0)
        cue.moved(to: 1, unnamedLeft: true)
        XCTAssertTrue(cue.isRunning, "placing a note with Repeat on brings the next note's phrase (D3)")
        XCTAssertEqual(cue.start, .afterAPause)
    }

    func testTheMoveAChipTapCausesDoesNotUndoItsPlayingAtOnce() {
        var cue = NamingRepeat(note: 0)
        cue.play(4)
        let tapped = cue
        cue.moved(to: 4, unnamedLeft: true)
        XCTAssertEqual(cue, tapped, "the chip's own move is not a second move")
    }

    func testOnceEveryNoteIsNamedItRestsAndOnlyAChipWakesIt() {
        var cue = NamingRepeat(note: 0)
        cue.play(5)
        cue.rest()
        XCTAssertFalse(cue.isRunning, "the cycle stops when the last note is named (D5)")
        cue.moved(to: 2, unnamedLeft: false)
        XCTAssertFalse(cue.isRunning, "a move with nothing left to name doesn't wake it")
        XCTAssertEqual(cue.note, 2, "but it still knows which note it's on")
        cue.play(2)
        XCTAssertTrue(cue.isRunning, "a chip tap starts it again")
        XCTAssertEqual(cue.start, .now)
    }

    func testRunningItFollowsAMoveEvenWithNothingLeftToName() {
        var cue = NamingRepeat(note: 0)
        cue.play(1)
        cue.moved(to: 2, unnamedLeft: false)
        XCTAssertTrue(cue.isRunning, "a chip tapped after everything was named keeps following the note")
        XCTAssertEqual(cue.note, 2)
    }

    func testGivingWayToTheLoopMakesThePickupWaitForThePause() {
        var cue = NamingRepeat(note: 0)
        cue.play(1)
        cue.giveWay()
        XCTAssertTrue(cue.isRunning, "it picks up when the loop stops (D4)")
        XCTAssertEqual(cue.start, .afterAPause, "and comes back after the pause, not at once")
    }

    // MARK: - The gap (D2)

    func testOneNotesGapIsTheShortest() {
        let played = NamingRepeat.playedLength(from: 10, to: 10, duration: 100, rate: 1)
        XCTAssertEqual(played, AudioSlice.length, accuracy: 1e-9, "a note alone plays its slice")
        XCTAssertEqual(NamingRepeat.gap(afterPlaying: played), 1.4, accuracy: 1e-9)
    }

    func testALongerPhraseLeavesAsLongAGap() {
        // From just before 10 s to where 12 s's slice ends: 2.35 s of the song.
        let played = NamingRepeat.playedLength(from: 10, to: 12, duration: 100, rate: 1)
        XCTAssertEqual(played, 2.35, accuracy: 1e-9)
        XCTAssertEqual(NamingRepeat.gap(afterPlaying: played), 2.35, accuracy: 1e-9)
    }

    func testSlowedDownThePhraseAndItsGapGrow() {
        let full = NamingRepeat.playedLength(from: 10, to: 12, duration: 100, rate: 1)
        let half = NamingRepeat.playedLength(from: 10, to: 12, duration: 100, rate: 0.5)
        XCTAssertEqual(half, full * 2, accuracy: 1e-9, "at half speed it lasts twice as long in the room")
        XCTAssertEqual(NamingRepeat.gap(afterPlaying: half), 4.7, accuracy: 1e-9)
    }

    func testUpToTheNoteIsNeverCapped() {
        // Thirty seconds of a pass at half speed (ADR 0300 D2): the gap is a minute, not cut short.
        let played = NamingRepeat.playedLength(from: 0, to: 30, duration: 100, rate: 0.5)
        XCTAssertGreaterThan(NamingRepeat.gap(afterPlaying: played), 60)
    }

    func testAPhraseAtTheSongsEndIsCutWhereTheSongIs() {
        let played = NamingRepeat.playedLength(from: 98, to: 99.9, duration: 100, rate: 1)
        XCTAssertEqual(played, 100 - (98 - AudioSlice.preroll), accuracy: 1e-9)
    }
}
