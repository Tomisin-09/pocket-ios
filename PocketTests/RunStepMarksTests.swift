import XCTest
@testable import Pocket

/// The marks under a run's line while it plays (ADR 0371 D7): one per step, filled to the step playing, read
/// from the counter that steps the tempo, so a mark fills on the bar the line names the next phase.
final class RunStepMarksTests: XCTestCase {

    /// Warm-up 80 for 2 bars, command 90 for 4, reach 100 for 2, back off 85 for 3: 11 bars, 4 steps.
    private let exercise = CommandRamp(working: 80, command: 90, target: 100, warmupSteps: 0, intervalCount: 1,
                                       unit: .bars, dwellIntervals: 4, includeBackoff: true,
                                       backoffOverride: 85, warmupHold: 2, reachHold: 2, backoffHold: 3)

    /// The marks at `elapsed` bars into `ramp`, read as the engine reads them.
    private func marks(_ ramp: CommandRamp, at elapsed: Int) -> RunStepMarks? {
        RunStepMarks(steps: ramp.plateaus.count,
                     current: ramp.currentPlateauIndex(elapsedBars: elapsed, elapsedSeconds: 0))
    }

    func testAMarkPerStepFillingAsTheRunGoesThrough() {
        XCTAssertEqual(exercise.plateaus.count, 4, "the ramp under test")
        XCTAssertEqual((0...10).map { marks(exercise, at: $0)?.filled },
                       [1, 1, 2, 2, 2, 2, 3, 3, 4, 4, 4])
        XCTAssertEqual(marks(exercise, at: 0)?.count, 4)
    }

    func testAMarkFillsOnTheBarTheLineNamesTheNextPhase() {
        for bar in 0...10 {
            let filled = marks(exercise, at: bar)?.filled
            let phase = RunRampWords.of(exercise, elapsedBars: Double(bar))?.phase
            let expected: RampPhase? = switch filled {
            case 1: .warmup
            case 2: .command
            case 3: .reach
            default: .backoff
            }
            XCTAssertEqual(phase, expected, "bar \(bar): \(String(describing: filled)) filled")
        }
    }

    func testWhichMarksAreFilledAndWhatVoiceOverReads() {
        let second = RunStepMarks(steps: 4, current: 1)
        XCTAssertEqual((0..<4).map { second?.isFilled($0) }, [true, true, false, false])
        XCTAssertEqual(second?.spoken, "Step 2 of 4")
        XCTAssertEqual(RunStepMarks(steps: 4, current: 3)?.spoken, "Step 4 of 4")
    }

    func testBeforeTheFirstBarNoneAreFilledAndPastTheEndAllAre() {
        XCTAssertEqual(RunStepMarks(steps: 4, current: nil)?.filled, 0)
        XCTAssertEqual(RunStepMarks(steps: 4, current: 9)?.filled, 4, "kept inside the run")
    }

    func testARunOfOneStepHasNoMarks() {
        XCTAssertNil(RunStepMarks(steps: 1, current: 0), "one step has nowhere to go through")
        XCTAssertNil(RunStepMarks(steps: 0, current: nil))
        var ramp = exercise
        ramp.includeWarmup = false
        ramp.includeReach = false
        ramp.includeBackoff = false
        XCTAssertNil(marks(ramp, at: 0))
    }

    /// The row is sized for this: 22 marks share an SE's width at 8 pt or more each.
    func testTheLongestRunHasTwentyTwoSteps() {
        let longest = CommandRamp(working: 40, command: 120, target: 200, warmupSteps: 99, intervalCount: 1,
                                  unit: .bars, dwellIntervals: 4, includeBackoff: true, reachSteps: 99,
                                  backoffSteps: 99, backoffOverride: 41)
        XCTAssertEqual(longest.plateaus.count, 3 * CommandRamp.maxRungs + 1)
        XCTAssertEqual(marks(longest, at: 0)?.count, 22)
    }

    /// A loop's run counts passes, as its line does (D4).
    func testALoopsMarksCountItsPasses() {
        let loop = CommandRamp(working: 70, command: 85, target: 90, warmupSteps: 0, intervalCount: 1,
                               unit: .bars, dwellIntervals: 3, includeBackoff: true, backoffOverride: 80)
        XCTAssertEqual((0...5).map { marks(loop, at: $0)?.filled }, [1, 2, 2, 2, 3, 4])
    }
}
