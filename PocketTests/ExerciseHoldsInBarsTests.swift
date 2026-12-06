import XCTest
@testable import Pocket

/// An exercise's holds are counted in bars, one at a time (ADR 0344). A drill saved before stores them
/// in four-bar intervals; `runShape` multiplies them out on read and `applyRunShape` retires the
/// multiplier, so nothing a player already has changes length. This is the plateau arithmetic that
/// breaks silently (AGENTS.md): every assertion is on bars **played**, not on what's stored.
final class ExerciseHoldsInBarsTests: XCTestCase {

    /// 70 → 100 with one warm-up stop, reach and back off on: a drill as every one was stored before
    /// ADR 0344, its holds in intervals of `rampIntervalCount` bars.
    private func oldDrill(intervalBars: Int = 4, dwell: Int = 4, rungHold: Int = 1) -> Exercise {
        let drill = Exercise(currentTempo: 70, commandTempo: 100, rampIntervalCount: intervalBars,
                             dwellIntervals: dwell)
        drill.rampWarmupSteps = 1
        drill.rampWarmupHold = rungHold
        drill.rampReachHold = rungHold
        drill.rampBackoffHold = rungHold
        return drill
    }

    /// Each plateau as (tempo, bars it plays for).
    private func barsPlayed(_ ramp: CommandRamp) -> [[Int]] {
        ramp.plateaus.map { [$0.bpm, $0.intervals * ramp.intervalCount] }
    }

    /// What the drill played before ADR 0344: the stored holds as intervals of `rampIntervalCount`.
    private func playedBefore(_ drill: Exercise) -> [[Int]] {
        let stored = RunShape(warmupSteps: drill.warmupSteps, warmupHold: drill.rampWarmupHold,
                              dwell: drill.dwellIntervals, reachHold: drill.rampReachHold,
                              backoffHold: drill.rampBackoffHold)
        let tempos = RampTempos(working: drill.rampFloor, command: drill.command,
                                reach: drill.reachTempo, backoff: drill.backoffTempo)
        return barsPlayed(CommandRamp(tempos: tempos, shape: stored, backoffOverride: nil,
                                      intervalCount: drill.rampIntervalCount, unit: .bars))
    }

    // MARK: - D2: an old drill is unchanged

    func testAnOldDrillPlaysExactlyWhatItPlayedBefore() {
        for (dwell, rungHold) in [(4, 1), (6, 2), (1, 3), (250, 1)] {
            let drill = oldDrill(dwell: dwell, rungHold: rungHold)
            XCTAssertEqual(barsPlayed(drill.ramp), playedBefore(drill),
                           "dwell \(dwell), rungs \(rungHold) intervals of four bars")
        }
    }

    func testAnOldDrillReadsItsHoldsInBars() {
        let shape = oldDrill(dwell: 6, rungHold: 2).runShape
        XCTAssertEqual([shape.warmupHold, shape.dwell, shape.reachHold, shape.backoffHold],
                       [8, 24, 8, 8])
    }

    /// The fold happens once. Saving what was read writes bars and a multiplier of one, and a second
    /// save doesn't multiply them again.
    func testTheFirstSaveFoldsOnceAndPlaysTheSame() {
        let drill = oldDrill(dwell: 6, rungHold: 2)
        let before = barsPlayed(drill.ramp)

        drill.applyRunShape(drill.runShape)
        XCTAssertEqual(drill.rampIntervalCount, 1)
        XCTAssertEqual(drill.dwellIntervals, 24)
        XCTAssertEqual(drill.rampWarmupHold, 8)

        drill.applyRunShape(drill.runShape)
        XCTAssertEqual(drill.dwellIntervals, 24, "a second save doesn't fold twice")
        XCTAssertEqual(barsPlayed(drill.ramp), before)
    }

    // MARK: - D1: a hold is any number of bars

    /// The −/+ on a hold move it by one bar, and the run plays the odd count it shows.
    func testAHoldStepsByOneBarAndPlaysOddCounts() {
        let drill = oldDrill()
        var shape = drill.runShape
        shape.setHold(.warmup, shape.hold(.warmup) - 1)    // 4 → 3
        shape.setHold(.command, shape.hold(.command) + 1)  // 16 → 17
        shape.setHold(.reach, 1)
        shape.setHold(.backoff, 5)
        drill.applyRunShape(shape)

        XCTAssertEqual(drill.runShape, shape)
        XCTAssertEqual(barsPlayed(drill.ramp).map { $0[1] }, [3, 3, 17, 1, 5],
                       "two warm-up rungs of 3, command 17, reach 1, back off 5")
    }

    func testAHoldRunsFromOneBarToAThousand() {
        var shape = oldDrill().runShape
        shape.setHold(.command, 0)
        XCTAssertEqual(shape.dwell, 1, "one bar is the floor")
        shape.setHold(.command, 1001)
        XCTAssertEqual(shape.dwell, 1000, "1,000 bars is the ceiling")
        shape.setHold(.command, 999)
        XCTAssertEqual(shape.dwell, 999)
    }

    /// An old drill at 0270's ceiling of 250 intervals reads as 1,000 bars — at the new ceiling, not
    /// over it — so a step up does nothing and a step down moves one bar.
    func testAnOldDrillAtTheOldCeilingIsAtTheNewOne() {
        var shape = oldDrill(dwell: 250).runShape
        XCTAssertEqual(shape.dwell, 1000)
        shape.setHold(.command, shape.dwell + 1)
        XCTAssertEqual(shape.dwell, 1000)
        shape.setHold(.command, shape.dwell - 1)
        XCTAssertEqual(shape.dwell, 999)
    }

    // MARK: - What reads the ramp

    /// A routine's length, and the length line under the staircase, read the ramp: an old drill's are
    /// unchanged by the fold.
    func testTheLengthOfAnOldDrillIsUnchangedBySaving() {
        let drill = oldDrill(dwell: 5, rungHold: 2)
        let before = SessionEstimate.seconds(forRamp: drill.ramp, beatsPerBar: 4)
        drill.applyRunShape(drill.runShape)
        XCTAssertEqual(SessionEstimate.seconds(forRamp: drill.ramp, beatsPerBar: 4), before,
                       accuracy: 0.001)
    }
}
