import XCTest
@testable import Pocket

/// The derived **warm-up floor** on an un-promoted exercise (ADR 0129 sub-decision 1).
///
/// `workingTempo` is a straight alias over `currentTempo`, so before a command is promoted the two are
/// the same number — and `CommandRamp` then emits neither a warm-up (`command > working` is false) nor a
/// backoff (the derived backoff lands *on* command, not below it).
///
/// Note what was **not** broken: `ExerciseRunView.seedIfNeeded` has always seeded its editor from
/// `TempoStretch.warmupFloorBPM`, so a run climbed correctly. It was this model-level ramp — the one
/// `SessionEstimate` prices for the planner — that collapsed, so the estimate described a flat hold the
/// screen never played. These tests pin the two back into agreement. Exercised as plain uninserted
/// `@Model` objects, like `TargetOverrideTests` — pure accessors, no context, no container.
final class RampFloorTests: XCTestCase {

    // MARK: - The floor itself

    func testUnmeasuredExerciseDerivesAFloorBelowCommand() {
        let exercise = Exercise(currentTempo: 80)
        XCTAssertFalse(exercise.hasMeasuredCommand)
        // 15% of 80 = 12, inside the 5…20 clamp ⇒ 80 − 12 = 68.
        XCTAssertEqual(exercise.rampFloor, 68)
        XCTAssertLessThan(exercise.rampFloor, exercise.command)
    }

    func testMeasuredExerciseUsesItsStoredWorkingFloor() {
        let exercise = Exercise(currentTempo: 70, commandTempo: 100)
        XCTAssertTrue(exercise.hasMeasuredCommand)
        XCTAssertEqual(exercise.rampFloor, 70)
        XCTAssertEqual(exercise.rampFloor, exercise.workingTempo)
    }

    func testTheFloorIsDerivedNeverStored() {
        let exercise = Exercise(currentTempo: 80)
        _ = exercise.rampFloor
        // Reading it must not write anything — there are no users, but a stored floor would be a
        // migration we don't owe and a silent rewrite of an authored recipe.
        XCTAssertEqual(exercise.currentTempo, 80)
        XCTAssertEqual(exercise.workingTempo, 80)
        // And it disappears the moment a real command exists.
        exercise.promoteCommand(to: 96)
        XCTAssertEqual(exercise.rampFloor, exercise.workingTempo)
    }

    // MARK: - What the ramp now plays (the regression this fixes)

    func testUnmeasuredExerciseNowClimbsAndBacksOff() {
        let exercise = Exercise(currentTempo: 80)
        // Floor 68; the default 5-BPM stride seeds one intermediate stop (ADR 0221 D4) ⇒ warm-up
        // 68 · 74 — the "1" the run screen always showed, where the stride walk used to play three
        // rungs (68 · 73 · 78). Dwell at 80. No rhythm stated counts as quarters, 1.33 notes a second,
        // so the reach step is 8.67% (ADR 0332 D2): 80 + 6.9 ⇒ 87; backoff = max(68, 80 − 7) = 73,
        // which sits below command so the tail survives.
        XCTAssertEqual(exercise.ramp.plateaus.map(\.bpm), [68, 74, 80, 87, 73])
        // In bars (ADR 0344): one four-bar interval a rung, four for the dwell.
        XCTAssertEqual(exercise.ramp.plateaus.map(\.intervals), [4, 4, 16, 4, 4])
    }

    func testUnmeasuredExerciseUsedToHaveNeitherWarmUpNorBackoff() {
        // Pin the old behaviour to the cause, so a future change that re-aliases the floor is caught:
        // with working == command the staircase collapses to dwell + summit.
        let collapsed = CommandRamp(working: 80, command: 80, target: 85, warmupSteps: 1,
                                    intervalCount: 4, unit: .bars, dwellIntervals: 4,
                                    includeBackoff: true)
        XCTAssertEqual(collapsed.plateaus.map(\.bpm), [80, 85])
    }

    func testDerivedBackoffAgreesWithTheRampItPlays() {
        let exercise = Exercise(currentTempo: 80)
        // The displayed backoff and the played one must not disagree — both take `rampFloor`.
        // 80 − (87 − 80) = 73: the reach step for a quarter-note drill at 80 (ADR 0332 D2).
        XCTAssertEqual(exercise.derivedBackoff, 73)
        XCTAssertEqual(exercise.ramp.plateaus.last?.bpm, exercise.derivedBackoff)
    }

    // MARK: - What it does to the planner's estimate

    func testTheFloorLiftsTheEstimateOffItsOneMinuteFloor() {
        let exercise = Exercise(currentTempo: 80)
        // Was 20 bars ≈ 59s, which `SessionEstimate` floors to 1 minute — the input that let
        // `SessionBuilder` pack 15 items into a "Quick 15". Now 36 bars ≈ 112s ⇒ 2.
        // Called on the pure estimator rather than `PracticePlanner.estimatedMinutes(for:)`, which is
        // `@MainActor`; this test has no reason to hop actors for arithmetic it can do directly.
        XCTAssertEqual(SessionEstimate.minutes(forRamp: exercise.ramp,
                                               beatsPerBar: exercise.beatsPerBar), 2)
    }
}
