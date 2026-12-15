import XCTest
@testable import Pocket

/// The line under a run's tempo while it plays (ADR 0371): the phase, the next step and *to* the top of the
/// run, or *ends in* on the last plateau, at each point of a run, on an exercise in bars and a loop in passes.
final class RunRampWordsTests: XCTestCase {

    /// Warm-up 80 for 2 bars, command 90 for 4, reach 100 for 2, back off 85 for 3: 11 bars.
    private let exercise = CommandRamp(working: 80, command: 90, target: 100, warmupSteps: 0, intervalCount: 1,
                                       unit: .bars, dwellIntervals: 4, includeBackoff: true,
                                       backoffOverride: 85, warmupHold: 2, reachHold: 2, backoffHold: 3)

    private func line(_ ramp: CommandRamp, at elapsed: Double, passes: Bool = false) -> String? {
        RunRampWords.of(ramp, elapsedBars: elapsed, passes: passes)?.text
    }

    func testTheLineNamesThePhaseTheStepAndTheTopOfTheRun() {
        XCTAssertEqual(exercise.plateaus.map(\.bpm), [80, 90, 100, 85], "the ramp under test")
        XCTAssertEqual(line(exercise, at: 0), "Warm-up · +10 in 2 bars, to 100")
        XCTAssertEqual(line(exercise, at: 1.5), "Warm-up · +10 in 1 bar, to 100", "rounded up: the step is to come")
        XCTAssertEqual(line(exercise, at: 2), "Command · +10 in 4 bars, to 100")
        XCTAssertEqual(line(exercise, at: 5.9), "Command · +10 in 1 bar, to 100")
    }

    func testTheBackOffSaysItsStepAloneAndTheLastPlateauSaysWhenItEnds() {
        XCTAssertEqual(line(exercise, at: 6), "Reach · −15 in 2 bars", "the top is behind a back off")
        XCTAssertEqual(line(exercise, at: 8), "Back off · ends in 3 bars")
        XCTAssertEqual(line(exercise, at: 10.5), "Back off · ends in 1 bar")
        XCTAssertNil(line(exercise, at: 11), "the ramp has run out")
    }

    func testTheWordsCarryThePhaseApartForItsColour() {
        let words = RunRampWords.of(exercise, elapsedBars: 3)
        XCTAssertEqual(words?.phase, .command)
        XCTAssertEqual(words?.words, "+10 in 3 bars, to 100")
    }

    func testWithReachOffTheTopIsCommand() {
        var ramp = exercise
        ramp.includeReach = false
        XCTAssertEqual(line(ramp, at: 0), "Warm-up · +10 in 2 bars, to 90")
        XCTAssertEqual(line(ramp, at: 2), "Command · −5 in 4 bars")
    }

    func testARunOfOnePlateauSaysWhenItEnds() {
        var ramp = exercise
        ramp.includeWarmup = false
        ramp.includeReach = false
        ramp.includeBackoff = false
        ramp.dwellIntervals = 16
        XCTAssertEqual(line(ramp, at: 0), "Command · ends in 16 bars")
    }

    func testALoopCountsPassesInPercent() {
        let loop = CommandRamp(working: 70, command: 85, target: 90, warmupSteps: 0, intervalCount: 1,
                               unit: .bars, dwellIntervals: 3, includeBackoff: true, backoffOverride: 80)
        XCTAssertEqual(loop.plateaus.map(\.bpm), [70, 85, 90, 80], "the ramp under test")
        XCTAssertEqual(line(loop, at: 1, passes: true), "Command · +5% in 3 passes, to 90%")
        XCTAssertEqual(line(loop, at: 3, passes: true), "Command · +5% in 1 pass, to 90%")
        XCTAssertEqual(line(loop, at: 5, passes: true), "Back off · ends in 1 pass")
    }

    func testTheMetronomeAndARunWordAStepAlike() {
        let change = PendingTempoChange(from: 104, to: 106, unitsRemaining: 2.25, plateauUnits: 4, unit: .bars)
        XCTAssertEqual(RampStepWords.step(change, goal: 120), "+2 in 3 bars, to 120")
        XCTAssertEqual(MetronomeStageWords.rampLine(countdown: nil, change: change, ceiling: 120, reached: nil),
                       RampStepWords.step(change, goal: 120))
    }
}
