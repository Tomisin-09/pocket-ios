import XCTest
@testable import Pocket

/// Loops join ADR 0332 (ADR 0333 D1, D2): the reach step sized by the song's beat, and the warm-up
/// following command in proportion, held at least `Loop.measuredWarmupGap` below it.
///
/// Models are built **uninserted**: inserting an object graph SIGTRAPs in the XCTest host
/// (`docs/swiftdata-gotchas.md`).
final class LoopFollowsCommandTests: XCTestCase {

    private func measuredLoop(speed: Double = 0.8, command: Double = 0.9, songBPM: Double? = nil) -> Loop {
        let loop = Loop(name: "Chorus", start: 0.1, end: 0.3, speed: speed, repeats: 4)
        if let songBPM {
            loop.song = Song(title: "Slow Bend", preciseBPM: songBPM, duration: 200,
                             ref: SongRef(id: "s1", source: .localFile, bookmark: nil))
        }
        loop.promoteCommand(to: command)
        return loop
    }

    // MARK: - D2: the reach goes by the song's beat

    /// A 120 BPM song at 50% plays one beat a second: the slow step, 10%.
    func testOneBeatASecondReachesTenPercent() {
        XCTAssertEqual(TempoStretch.loopTargetSpeed(forCommand: 0.5, songBPM: 120), 0.55, accuracy: 1e-9)
    }

    /// Two beats a second or faster keeps the old 6%, so a fast song's step doesn't move.
    func testTwoBeatsASecondKeepsSixPercent() {
        XCTAssertEqual(TempoStretch.loopTargetSpeed(forCommand: 0.5, songBPM: 240), 0.53, accuracy: 1e-9)
        XCTAssertEqual(TempoStretch.loopTargetSpeed(forCommand: 1.0, songBPM: 120), 1.06, accuracy: 1e-9)
    }

    /// Between the two, a straight line: 1.5 beats a second is 8%.
    func testBetweenTheTwoTheStepEases() {
        XCTAssertEqual(TempoStretch.loopTargetSpeed(forCommand: 0.75, songBPM: 120), 0.81, accuracy: 1e-9)
    }

    /// A song whose tempo isn't known keeps 6%, exactly the reach it had before.
    func testAnUnknownTempoKeepsSixPercent() {
        for command in [0.3, 0.5, 0.8, 1.0, 1.2] {
            XCTAssertEqual(TempoStretch.loopTargetSpeed(forCommand: command, songBPM: nil),
                           TempoStretch.targetSpeed(forCommand: command), accuracy: 1e-9)
            XCTAssertEqual(TempoStretch.loopTargetSpeed(forCommand: command, songBPM: 0),
                           TempoStretch.targetSpeed(forCommand: command), accuracy: 1e-9)
        }
    }

    /// The bigger step still stops at the song's own tempo until it's owned (ADR 0059).
    func testTheBiggerStepStillStopsAtFullTempo() {
        XCTAssertEqual(TempoStretch.loopTargetSpeed(forCommand: 0.95, songBPM: 60), 1.0, accuracy: 1e-9)
    }

    /// The model reads the song: the same loop reaches further on a slow song.
    func testTheLoopsReachReadsItsSong() {
        let slow = measuredLoop(speed: 0.4, command: 0.5, songBPM: 120)
        let unknown = measuredLoop(speed: 0.4, command: 0.5)
        XCTAssertEqual(slow.rampTempos.reach, 55)
        XCTAssertEqual(unknown.rampTempos.reach, 53)
        XCTAssertEqual(slow.ramp.plateaus.map(\.bpm).max(), 55, "the run summits at the new reach")
    }

    // MARK: - D1: the warm-up follows command

    func testARaiseCarriesTheWarmUpUp() {
        let loop = measuredLoop(speed: 0.8, command: 0.9)
        loop.promoteCommandCarryingWarmup(to: 1.0)
        XCTAssertEqual(loop.command, 1.0, accuracy: 1e-9)
        // 80 is 8/9 of 90; 8/9 of 100 is 88.9, rounded to 89. Before, the floor stayed at 80.
        XCTAssertEqual(loop.rampTempos.working, 89)
        XCTAssertEqual(loop.ramp.plateaus.first?.bpm, 89, "the run climbs from the carried floor")
    }

    func testASettleCarriesTheWarmUpDown() {
        let loop = measuredLoop(speed: 0.8, command: 0.9)
        loop.settleCommand(to: 0.72)
        // 8/9 of 72 is 64. Before, the floor stayed at 80 and the run climbed from 67.
        XCTAssertEqual(loop.rampTempos.working, 64)
    }

    /// The floor is never carried closer than the 5 points `rampFloor` keeps below command anyway, so
    /// what's stored is what plays.
    func testTheCarriedFloorKeepsTheLoopsGap() {
        let loop = measuredLoop(speed: 0.85, command: 0.9)
        loop.settleCommand(to: 0.6)
        // 85 × 60/90 is 56.7, which would sit 3 under command; the gap holds it at 55.
        XCTAssertEqual(LoopCommandRamp.percent(loop.speed), 55)
        XCTAssertEqual(loop.rampTempos.working, 55)
    }

    /// An un-measured loop carries the floor its run climbs from, 15 points under command.
    func testAnUnmeasuredLoopCarriesTheFloorItsRunPlays() {
        let loop = Loop(name: "Chorus", start: 0.1, end: 0.3, speed: 0.8, repeats: 4)
        XCTAssertEqual(loop.rampTempos.working, 65)
        loop.promoteCommandCarryingWarmup(to: 0.9)
        XCTAssertTrue(loop.hasMeasuredCommand)
        XCTAssertEqual(LoopCommandRamp.percent(loop.command), 90)
        // 65 × 90/80 is 73.1.
        XCTAssertEqual(LoopCommandRamp.percent(loop.speed), 73)
    }

    /// The block preview saves every step; with the anchor held across them, the floor lands where one
    /// move would, not a whole percent higher per step.
    func testStepsSavedOneAtATimeFollowTheAnchor() {
        let loop = measuredLoop(speed: 0.8, command: 0.9)
        let anchor = loop.warmupAnchor
        for percent in 91...100 { loop.promoteCommandCarryingWarmup(to: Double(percent) / 100, from: anchor) }
        XCTAssertEqual(loop.rampTempos.working, 89)
    }

    /// The floor stays below command across the whole range, so a ramp never inverts.
    func testTheFloorStaysBelowCommandAcrossTheRange() {
        for percent in stride(from: 30, through: 150, by: 7) {
            let loop = measuredLoop(speed: 0.8, command: 0.9)
            loop.promoteCommandCarryingWarmup(to: Double(percent) / 100)
            XCTAssertLessThan(loop.rampTempos.working, loop.rampTempos.command, "at \(percent)%")
        }
    }

    // MARK: - The Done card lands through `apply`

    func testApplyLandsCommandWarmUpAndReach() {
        let loop = measuredLoop(speed: 0.8, command: 0.9)
        loop.apply(TempoChange(revision: .raise(100), warmup: 85, reach: 110))
        XCTAssertEqual(loop.rampTempos.command, 100)
        XCTAssertEqual(loop.rampTempos.working, 85)
        XCTAssertEqual(loop.rampTempos.reach, 110)
        XCTAssertEqual(loop.targetSpeedOverride ?? 0, 1.1, accuracy: 1e-9)
    }

    /// A reach set by hand that lands on the auto reach is no pin, as on the run screen.
    func testAReachOnTheAutoValueIsNoPin() {
        let loop = measuredLoop(speed: 0.8, command: 0.9)
        loop.targetSpeedOverride = 1.2
        loop.apply(TempoChange(revision: nil, warmup: nil,
                               reach: LoopCommandRamp.percent(loop.derivedTargetSpeed)))
        XCTAssertNil(loop.targetSpeedOverride)
    }

    /// The warm-up alone, with command where it is: command doesn't move.
    func testAWarmUpAloneLeavesCommand() {
        let loop = measuredLoop(speed: 0.8, command: 0.9)
        loop.apply(TempoChange(revision: nil, warmup: 70, reach: nil))
        XCTAssertEqual(loop.rampTempos.command, 90)
        XCTAssertEqual(loop.rampTempos.working, 70)
    }

    /// The card's rows read what the ramp plays.
    func testTheCardStartsFromTheRampTheRunPlayed() {
        let loop = measuredLoop(speed: 0.8, command: 0.9, songBPM: 120)
        let companions = loop.doneCompanions
        XCTAssertEqual(companions.warmup, loop.rampTempos.working)
        XCTAssertEqual(companions.reach, loop.rampTempos.reach)
        XCTAssertEqual(companions.reachRule.reach(forCommand: 90), loop.rampTempos.reach)
    }
}
