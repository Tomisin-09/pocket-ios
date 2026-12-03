import XCTest
@testable import Pocket

/// Pure stretch math (ADR 0045): the reach tempo derived from a command tempo,
/// proportional with absolute clamps, plus the backoff tail. Exercised as plain
/// values — no engine/UI — because this is exactly the tempo math that breaks
/// silently (AGENTS.md).
final class TempoStretchTests: XCTestCase {

    // MARK: - Proportional BPM target
    //
    // These pick a rhythm fast enough for the standard 6% (two notes a second or more), so they pin
    // the clamps and the rounding; the note-speed step itself is pinned in the section after.

    func testProportionalInTheUnclampedMiddle() {
        // 100 BPM in eighths is 3.3 notes a second → 6%: 106; a 6 BPM increase is within [3, 15].
        XCTAssertEqual(TempoStretch.targetBPM(forCommand: 100, notesPerBeat: 2), 106)
    }

    func testMidRangeRoundsToWholeBPM() {
        // 90 in eighths → 6%: 90 × 0.06 = 5.4 → 95.4 → 95.
        XCTAssertEqual(TempoStretch.targetBPM(forCommand: 90, notesPerBeat: 2), 95)
    }

    func testClampsUpToMinimumIncreaseAtSlowTempos() {
        // 40 in sixteenths is 2.7 notes a second → 6%: 2.4 BPM, below the +3 floor → 43.
        XCTAssertEqual(TempoStretch.targetBPM(forCommand: 40, notesPerBeat: 4), 43)
    }

    func testClampsDownToMaximumIncreaseAtFastTempos() {
        // 300 × 0.06 = 18 BPM, above the +15 ceiling → 315.
        XCTAssertEqual(TempoStretch.targetBPM(forCommand: 300, notesPerBeat: 1), 315)
    }

    func testTargetAlwaysExceedsCommand() {
        for perBeat in 1...4 {
            for command in stride(from: 30, through: 320, by: 1) {
                XCTAssertGreaterThan(TempoStretch.targetBPM(forCommand: command, notesPerBeat: perBeat),
                                     command, "target must reach past command at \(command) × \(perBeat)")
            }
        }
    }

    func testNonPositiveCommandReturnedUnchanged() {
        XCTAssertEqual(TempoStretch.targetBPM(forCommand: 0, notesPerBeat: 1), 0)
    }

    // MARK: - The step follows note speed (ADR 0332 D2)

    func testTheSlowStepAppliesAtOneNoteASecondOrSlower() {
        XCTAssertEqual(TempoStretch.reachProportion(notesPerSecond: 0.5), 0.10, accuracy: 1e-12)
        XCTAssertEqual(TempoStretch.reachProportion(notesPerSecond: 1.0), 0.10, accuracy: 1e-12)
    }

    func testTheStandardStepAppliesFromTwoNotesASecond() {
        XCTAssertEqual(TempoStretch.reachProportion(notesPerSecond: 2.0), 0.06, accuracy: 1e-12)
        XCTAssertEqual(TempoStretch.reachProportion(notesPerSecond: 8.0), 0.06, accuracy: 1e-12)
    }

    func testTheStepEasesInAStraightLineBetween() {
        XCTAssertEqual(TempoStretch.reachProportion(notesPerSecond: 1.5), 0.08, accuracy: 1e-12)
        XCTAssertEqual(TempoStretch.reachProportion(notesPerSecond: 1.25), 0.09, accuracy: 1e-12)
    }

    /// The table the rule was chosen from (2026-12-03), in quarters: 40 → 44, 60 → 66, 80 → 87, and unchanged
    /// from 120 up.
    func testASlowQuarterNoteDrillGetsTheBiggerStep() {
        XCTAssertEqual(TempoStretch.targetBPM(forCommand: 40, notesPerBeat: 1), 44)   // 10% of 40
        XCTAssertEqual(TempoStretch.targetBPM(forCommand: 60, notesPerBeat: 1), 66)   // 10% of 60
        XCTAssertEqual(TempoStretch.targetBPM(forCommand: 80, notesPerBeat: 1), 87)   // 8.67% → 6.9
        XCTAssertEqual(TempoStretch.targetBPM(forCommand: 120, notesPerBeat: 1), 127) // 6%, as before
    }

    /// The point of measuring notes rather than beats: 60 BPM in sixteenths is four notes a second,
    /// not slow, so it keeps the step it had.
    func testTheSameBPMInSixteenthsKeepsTheStandardStep() {
        XCTAssertEqual(TempoStretch.targetBPM(forCommand: 60, notesPerBeat: 4), 64)
        XCTAssertEqual(TempoStretch.targetBPM(forCommand: 80, notesPerBeat: 2), 85)
    }

    func testARhythmBelowOneNoteABeatCountsAsOne() {
        XCTAssertEqual(TempoStretch.targetBPM(forCommand: 60, notesPerBeat: 0),
                       TempoStretch.targetBPM(forCommand: 60, notesPerBeat: 1))
    }

    // MARK: - Unit-generic core (the loop-fraction reuse path, ADR 0046)

    func testGenericTargetWorksInFractionUnits() {
        // 0.80× × 1.06 = 0.848; +0.048 within [0.02, 0.10] → 0.848.
        let reach = TempoStretch.target(forCommand: 0.80, minIncrease: 0.02, maxIncrease: 0.10)
        XCTAssertEqual(reach, 0.848, accuracy: 1e-9)
    }

    func testGenericTargetClampsInFractionUnits() {
        // 0.30× × 0.06 = 0.018, below the 0.02 floor → 0.32.
        let reach = TempoStretch.target(forCommand: 0.30, minIncrease: 0.02, maxIncrease: 0.10)
        XCTAssertEqual(reach, 0.32, accuracy: 1e-9)
    }

    // MARK: - Loop ×-unit convenience (ADR 0046, Phase B)

    func testTargetSpeedProportionalInTheUnclampedMiddle() {
        // 0.80× × 1.06 = 0.848; +0.048 within [0.02, 0.10].
        XCTAssertEqual(TempoStretch.targetSpeed(forCommand: 0.80), 0.848, accuracy: 1e-9)
    }

    func testTargetSpeedClampsUpToMinimumIncreaseOnSlowLoops() {
        // 0.30× × 0.06 = 0.018, below the +0.02 floor → 0.32.
        XCTAssertEqual(TempoStretch.targetSpeed(forCommand: 0.30), 0.32, accuracy: 1e-9)
    }

    func testTargetSpeedClampsDownToMaximumIncreaseNearFullTempo() {
        // 2.0× × 0.06 = 0.12, above the +0.10 ceiling → 2.10.
        XCTAssertEqual(TempoStretch.targetSpeed(forCommand: 2.0), 2.10, accuracy: 1e-9)
    }

    func testTargetSpeedAlwaysExceedsCommand() {
        for percent in stride(from: 25, through: 150, by: 1) {
            let command = Double(percent) / 100
            XCTAssertGreaterThan(TempoStretch.targetSpeed(forCommand: command), command,
                                 "reach must exceed command at \(command)×")
        }
    }

    func testTargetSpeedNonPositiveCommandReturnedUnchanged() {
        XCTAssertEqual(TempoStretch.targetSpeed(forCommand: 0), 0, accuracy: 1e-9)
    }

    // MARK: - 100% milestone cap then overspeed (ADR 0059)

    func testTargetSpeedCapsAtFullTempoBelowIt() {
        // 0.96× × 1.06 = 1.0176 would overshoot the song; capped to the 1.0 milestone.
        XCTAssertEqual(TempoStretch.targetSpeed(forCommand: 0.96), 1.0, accuracy: 1e-9)
    }

    func testTargetSpeedStaysAMilestoneJustUnderFullTempo() {
        // 0.99× reach (1.049) is capped to full tempo, not past it.
        XCTAssertEqual(TempoStretch.targetSpeed(forCommand: 0.99), 1.0, accuracy: 1e-9)
    }

    func testTargetSpeedUnlocksOverspeedAtFullTempo() {
        // At command == 100% the ceiling lifts: 1.0 + 0.06 = 1.06 (overspeed).
        XCTAssertEqual(TempoStretch.targetSpeed(forCommand: 1.0), 1.06, accuracy: 1e-9)
    }

    func testTargetSpeedProportionalOnceIntoOverspeed() {
        // Already past full tempo: proportional reach, uncapped. 1.20 + clamp(0.072) = 1.272.
        XCTAssertEqual(TempoStretch.targetSpeed(forCommand: 1.20), 1.272, accuracy: 1e-9)
    }

    func testTargetSpeedBelowFullTempoUnaffectedWhenReachStaysUnderIt() {
        // 0.80× reach (0.848) is comfortably under 1.0 — the cap doesn't touch it.
        XCTAssertEqual(TempoStretch.targetSpeed(forCommand: 0.80), 0.848, accuracy: 1e-9)
    }

    // MARK: - Warm-up floor (first-open default working tempo)

    func testWarmupFloorDropsProportionallyInTheUnclampedMiddle() {
        // 96 × 0.15 = 14.4 → drop 14 → 82.
        XCTAssertEqual(TempoStretch.warmupFloorBPM(forCommand: 96), 82)
    }

    func testWarmupFloorClampsToMinimumDropAtSlowTempos() {
        // 20 × 0.15 = 3 BPM, below the 5 floor → drop 5 → 15.
        XCTAssertEqual(TempoStretch.warmupFloorBPM(forCommand: 20), 15)
    }

    func testWarmupFloorClampsToMaximumDropAtFastTempos() {
        // 200 × 0.15 = 30 BPM, above the 20 ceiling → drop 20 → 180.
        XCTAssertEqual(TempoStretch.warmupFloorBPM(forCommand: 200), 180)
    }

    func testWarmupFloorAlwaysBelowCommand() {
        for command in stride(from: 30, through: 320, by: 1) {
            XCTAssertLessThan(TempoStretch.warmupFloorBPM(forCommand: command), command,
                              "working floor must sit below command at \(command) BPM")
        }
    }

    func testWarmupFloorNonPositiveCommandReturnedUnchanged() {
        XCTAssertEqual(TempoStretch.warmupFloorBPM(forCommand: 0), 0)
    }

    // MARK: - Backoff tail

    func testBackoffMirrorsTheStretchBelowCommand() {
        // command 100, target 106 → reach is +6, so backoff is −6 → 94.
        XCTAssertEqual(TempoStretch.backoffBPM(command: 100, target: 106, floor: 60), 94)
    }

    func testBackoffNeverUndershootsTheWorkingFloor() {
        // command 70, target 76 → would be 64, but floor is 68.
        XCTAssertEqual(TempoStretch.backoffBPM(command: 70, target: 76, floor: 68), 68)
    }
}
