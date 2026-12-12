import XCTest
@testable import Pocket

/// `PracticeStats.summarize` — the derived home-hub measures (counts + the mastered threshold).
final class PracticeStatsTests: XCTestCase {

    /// A loop whose **measured** command is `command` (`×` of original), `nil` when it has none.
    private func loop(_ command: Double?) -> PracticeStats.LoopFacts {
        .init(command: command)
    }

    func testCountsLoopsAndExercisesAndNotes() {
        let summary = PracticeStats.summarize(loops: [loop(0.7), loop(nil), loop(1.0)],
                                              exerciseCount: 4, totalNotes: 7)
        XCTAssertEqual(summary.loops, 3)
        XCTAssertEqual(summary.exercises, 4)
        XCTAssertEqual(summary.notes, 7)
    }

    func testTheTileCountsMeasuredCommandsAtFullSpeed() {
        // ADR 0359 D12: at or above the record's own speed counts; below it is the cue to raise.
        let summary = PracticeStats.summarize(loops: [loop(1.0), loop(1.25), loop(0.6), loop(0.9)],
                                              exerciseCount: 0, totalNotes: 0)
        XCTAssertEqual(summary.fullSpeedCount, 2)
    }

    func testAnUnmeasuredLoopIsNotCounted() {
        // The trap D12 closes: the effective command falls back to the practice speed, 1.0 by
        // default, so reading it would count every untouched loop as mastered.
        let summary = PracticeStats.summarize(loops: [loop(nil), loop(nil), loop(1.0)],
                                              exerciseCount: 0, totalNotes: 0)
        XCTAssertEqual(summary.fullSpeedCount, 1)
        XCTAssertFalse(PracticeStats.isAtFullSpeed(loop(nil)))
    }

    func testFullSpeedIsJudgedOnTheBadgesRoundedPercent() {
        // The badge shows whole percent, so the tile agrees with it: 99.6% reads 100%, 99.4% reads 99%.
        XCTAssertTrue(PracticeStats.isAtFullSpeed(loop(0.996)))
        XCTAssertFalse(PracticeStats.isAtFullSpeed(loop(0.994)))
    }

    func testEmptyWhenNoLoopsOrExercises() {
        XCTAssertTrue(PracticeStats.summarize(loops: [], exerciseCount: 0, totalNotes: 0).isEmpty)
    }

    func testNotEmptyWithOnlyExercises() {
        XCTAssertFalse(PracticeStats.summarize(loops: [], exerciseCount: 2, totalNotes: 0).isEmpty)
    }

    func testNotEmptyWithOnlyLoops() {
        XCTAssertFalse(PracticeStats.summarize(loops: [loop(nil)], exerciseCount: 0, totalNotes: 0)
            .isEmpty)
    }
}
