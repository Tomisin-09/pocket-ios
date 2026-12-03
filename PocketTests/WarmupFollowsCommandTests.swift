import XCTest
@testable import Pocket

/// The warm-up follows command in proportion (ADR 0332 D1): the pure rule, the anchor that keeps
/// step-by-step edits from drifting, and the model setters that apply them.
///
/// Models are built **uninserted**: inserting an object graph SIGTRAPs in the XCTest host
/// (`docs/swiftdata-gotchas.md`).
final class WarmupFollowsCommandTests: XCTestCase {

    private let lowest = StandaloneMetronomeEngine.bpmRange.lowerBound

    private func follow(_ working: Int, from old: Int, to new: Int) -> Int {
        TempoStretch.followingFloorBPM(working: working, from: old, to: new, lowest: lowest)
    }

    // MARK: - The pure rule

    func testTheFloorRisesInProportionWithCommand() {
        // 68 is 85% of 80; 85% of 100 is 85.
        XCTAssertEqual(follow(68, from: 80, to: 100), 85)
    }

    func testTheFloorFallsInProportionWithCommand() {
        // 85% of 70 is 59.5, rounded to 60.
        XCTAssertEqual(follow(68, from: 80, to: 70), 60)
    }

    func testAnUnmovedCommandLeavesTheFloorWhereItWas() {
        XCTAssertEqual(follow(68, from: 80, to: 80), 68)
    }

    /// With no gap to keep, the floor takes the default one below the new command, so a ramp still
    /// warms up (the case ADR 0134 §6 guarded on a settle).
    func testWithNoGapToKeepTheFloorTakesTheDefault() {
        XCTAssertEqual(follow(80, from: 80, to: 90), TempoStretch.warmupFloorBPM(forCommand: 90))
        XCTAssertEqual(follow(95, from: 80, to: 60), TempoStretch.warmupFloorBPM(forCommand: 60))
        XCTAssertLessThan(follow(80, from: 80, to: 90), 90)
    }

    /// A gap that rounding would close is held open at 1 BPM.
    func testRoundingNeverClosesTheGap() {
        // 79/80 of 40 is 39.5, which rounds to 40, onto command.
        XCTAssertEqual(follow(79, from: 80, to: 40), 39)
    }

    func testTheFloorNeverDropsBelowTheInstrument() {
        // 85% of 33 is 28, below the 30 BPM floor.
        XCTAssertEqual(follow(68, from: 80, to: 33), lowest)
    }

    /// At the very bottom of the range there is no room for a warm-up, so the floor sits on command
    /// rather than above it.
    func testAtTheBottomOfTheRangeTheFloorIsNeverAboveCommand() {
        XCTAssertEqual(follow(68, from: 80, to: lowest), lowest)
    }

    func testTheFloorStaysBelowCommandAcrossTheRange() {
        for working in [30, 50, 68, 79] {
            for command in (lowest + 1)...StandaloneMetronomeEngine.bpmRange.upperBound {
                let floor = follow(working, from: 80, to: command)
                XCTAssertLessThan(floor, command, "\(working) under 80, moved to \(command)")
                XCTAssertGreaterThanOrEqual(floor, lowest)
            }
        }
    }

    // MARK: - The anchor

    /// Stepping one BPM at a time from the anchor lands where one move would. Re-rounding from the
    /// previous step instead would have reached 88, a fixed 12 BPM gap.
    func testSteppingFromTheAnchorLandsWhereOneMoveWould() {
        let anchor = WarmupAnchor(working: 68, command: 80)
        var floor = 68
        for command in 81...100 { floor = anchor.floor(forCommand: command, lowest: lowest) }
        XCTAssertEqual(floor, 85)

        var drifting = (working: 68, command: 80)
        for command in 81...100 {
            drifting = (follow(drifting.working, from: drifting.command, to: command), command)
        }
        XCTAssertEqual(drifting.working, 88, "the drift the anchor exists to prevent")
    }

    func testSteppingUpAndBackFromTheAnchorReturnsToTheStart() {
        let anchor = WarmupAnchor(working: 68, command: 80)
        XCTAssertEqual(anchor.floor(forCommand: 100, lowest: lowest), 85)
        XCTAssertEqual(anchor.floor(forCommand: 80, lowest: lowest), 68)
    }

    // MARK: - The model

    private func measured(working: Int, command: Int) -> Exercise {
        let exercise = Exercise(name: "Gm7 formation", currentTempo: working)
        exercise.promoteCommand(to: command)
        exercise.workingTempo = working      // promoteCommand leaves working alone; pin it explicitly
        return exercise
    }

    func testARaiseCarriesTheWarmUpUp() {
        let exercise = measured(working: 68, command: 80)
        exercise.promoteCommandCarryingWarmup(to: 100)
        XCTAssertEqual(exercise.command, 100)
        XCTAssertEqual(exercise.workingTempo, 85)
        XCTAssertEqual(exercise.ramp.plateaus.first?.bpm, 85, "the run climbs from the carried floor")
    }

    /// An un-measured drill's stored working *is* its command; the floor it carries is the one its run
    /// climbs from (`rampFloor`, 68 under 80), not a gap of nothing.
    func testAnUnmeasuredDrillCarriesTheFloorItsRunPlays() {
        let exercise = Exercise(currentTempo: 80)
        XCTAssertEqual(exercise.rampFloor, 68)
        exercise.promoteCommandCarryingWarmup(to: 100)
        XCTAssertTrue(exercise.hasMeasuredCommand)
        XCTAssertEqual(exercise.command, 100)
        XCTAssertEqual(exercise.workingTempo, 85)
    }

    /// The block preview saves every step; with the anchor held across them, the floor lands where one
    /// move would.
    func testStepsSavedOneAtATimeFollowTheAnchor() {
        let exercise = measured(working: 68, command: 80)
        let anchor = exercise.warmupAnchor
        for command in 81...100 { exercise.promoteCommandCarryingWarmup(to: command, from: anchor) }
        XCTAssertEqual(exercise.workingTempo, 85)
    }

    func testASettleCarriesTheWarmUpDown() {
        let exercise = measured(working: 80, command: 100)
        exercise.settleCommand(to: 90)
        XCTAssertEqual(exercise.command, 90)
        XCTAssertEqual(exercise.workingTempo, 72)
    }

    /// The reach rises with the drill's own rhythm, and `autoReach(forCommand:)` agrees with it.
    func testTheReachIsSizedByTheDrillsRhythm() {
        let quarters = Exercise(currentTempo: 50, commandTempo: 60, notesPerBeat: 1)
        let sixteenths = Exercise(currentTempo: 50, commandTempo: 60, notesPerBeat: 4)
        XCTAssertEqual(quarters.reachTempo, 66)
        XCTAssertEqual(sixteenths.reachTempo, 64)
        XCTAssertEqual(quarters.autoReach(forCommand: 60), quarters.derivedTarget)
    }

    /// A drill that states no rhythm counts one note a beat, as `notesPerMinute(atBPM:)` does.
    func testADrillWithNoRhythmIsSizedAsQuarters() {
        let exercise = Exercise(currentTempo: 50, commandTempo: 60)
        XCTAssertNil(exercise.noteRate)
        XCTAssertEqual(exercise.reachTempo, 66)
    }
}
