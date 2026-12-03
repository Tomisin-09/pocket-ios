import XCTest
@testable import Pocket

/// The Done screen's warm-up and reach rows (ADR 0333 D3): how each follows command until the player
/// touches it, the bounds a hand-set value stays inside, what Continue commits, and the exercise
/// model landing it.
final class CompanionTemposTests: XCTestCase {

    /// An eighth-note drill at command 100, warming up from 85 and reaching 106 (6% at 3⅓ notes a
    /// second).
    private let anchors = CommandOffer.Anchors(command: 100, floor: 30, ceiling: 300,
                                               raiseTarget: 106, settleTarget: 94)
    private let drill = CompanionTempos(warmup: 85, reach: 106, reachPin: nil,
                                        reachRule: .notesPerBeat(2), warmupGap: 0)

    // MARK: - Following command

    func testTheWarmUpStaysWhileCommandDoes() {
        XCTAssertEqual(drill.followingWarmup(atCommand: 100, anchors: anchors), 85)
    }

    func testTheWarmUpFollowsCommandInProportion() {
        XCTAssertEqual(drill.followingWarmup(atCommand: 110, anchors: anchors), 94)   // 93.5
        XCTAssertEqual(drill.followingWarmup(atCommand: 90, anchors: anchors), 77)    // 76.5
    }

    /// An exercise's warm-up may meet command on the run screen. Left where it is, it must stay there,
    /// not take the default floor the no-gap rule would give it.
    func testAWarmUpAtCommandIsLeftAloneWhileCommandIs() {
        let met = CompanionTempos(warmup: 100, reach: 106, reachPin: nil,
                                  reachRule: .notesPerBeat(2), warmupGap: 0)
        XCTAssertEqual(met.followingWarmup(atCommand: 100, anchors: anchors), 100)
        XCTAssertNil(met.change(command: 100, warmupByHand: nil, reachByHand: nil, anchors: anchors))
    }

    /// A loop's row holds the 5 points its model plays anyway.
    func testALoopsWarmUpKeepsItsGap() {
        let loopAnchors = CommandOffer.Anchors(command: 90, floor: 25, ceiling: 150,
                                               raiseTarget: 95, settleTarget: 85)
        let loop = CompanionTempos(warmup: 85, reach: 95, reachPin: nil,
                                   reachRule: .songBeat(songBPM: nil), warmupGap: 5)
        XCTAssertEqual(loop.followingWarmup(atCommand: 60, anchors: loopAnchors), 55)  // not 57
        XCTAssertEqual(loop.warmupBounds(atCommand: 90, anchors: loopAnchors), 25...85)
    }

    func testTheReachFollowsCommand() {
        XCTAssertEqual(drill.followingReach(atCommand: 100), 106)
        XCTAssertEqual(drill.followingReach(atCommand: 110), 117)   // 116.6
    }

    /// A pin above the new command survives the move; one the command has caught up to drops, as
    /// `promoteCommand` drops it.
    func testAPinnedReachSurvivesUntilCommandCatchesIt() {
        let pinned = CompanionTempos(warmup: 85, reach: 120, reachPin: 120,
                                     reachRule: .notesPerBeat(2), warmupGap: 0)
        XCTAssertEqual(pinned.followingReach(atCommand: 110), 120)
        XCTAssertEqual(pinned.followingReach(atCommand: 130), 138)  // 137.8, auto again
    }

    // MARK: - Set by hand

    /// A hand-set warm-up stays put while command moves, inside what the new command allows.
    func testAHandSetWarmUpStaysInsideTheNewCommand() {
        XCTAssertEqual(drill.shownWarmup(atCommand: 110, byHand: 95, anchors: anchors), 95)
        XCTAssertEqual(drill.shownWarmup(atCommand: 90, byHand: 95, anchors: anchors), 90)
    }

    func testAHandSetReachStaysAboveTheNewCommand() {
        XCTAssertEqual(drill.shownReach(atCommand: 100, byHand: 104, anchors: anchors), 104)
        XCTAssertEqual(drill.shownReach(atCommand: 105, byHand: 104, anchors: anchors), 106)
    }

    /// A phase the run didn't play has no row and nothing to show.
    func testAHiddenRowShowsNothing() {
        let bare = CompanionTempos(warmup: nil, reach: nil, reachPin: nil,
                                   reachRule: .notesPerBeat(2), warmupGap: 0)
        XCTAssertNil(bare.shownWarmup(atCommand: 110, byHand: 95, anchors: anchors))
        XCTAssertNil(bare.shownReach(atCommand: 110, byHand: 120, anchors: anchors))
    }

    // MARK: - What Continue commits

    /// Switched on and left alone, the card writes nothing.
    func testALeftAloneCardCommitsNothing() {
        XCTAssertNil(drill.change(command: 100, warmupByHand: nil, reachByHand: nil, anchors: anchors))
        // A reach stepped away and back to where it follows is no change either.
        XCTAssertNil(drill.change(command: 100, warmupByHand: nil, reachByHand: 106, anchors: anchors))
    }

    func testARaiseCarriesTheFollowedWarmUpAndLeavesTheReachDerived() {
        XCTAssertEqual(drill.change(command: 110, warmupByHand: nil, reachByHand: nil, anchors: anchors),
                       TempoChange(revision: .raise(110), warmup: 94, reach: nil))
    }

    func testASettleCarriesTheFollowedWarmUp() {
        XCTAssertEqual(drill.change(command: 90, warmupByHand: nil, reachByHand: nil, anchors: anchors),
                       TempoChange(revision: .settle(90), warmup: 77, reach: nil))
    }

    /// The warm-up alone, command where it is — the case the card adds.
    func testTheWarmUpAloneIsAChange() {
        XCTAssertEqual(drill.change(command: 100, warmupByHand: 80, reachByHand: nil, anchors: anchors),
                       TempoChange(revision: nil, warmup: 80, reach: nil))
    }

    func testTheReachAloneIsAChange() {
        XCTAssertEqual(drill.change(command: 100, warmupByHand: nil, reachByHand: 112, anchors: anchors),
                       TempoChange(revision: nil, warmup: 85, reach: 112))
    }

    /// With the rows hidden, only command moves, and the model's own carry applies.
    func testHiddenRowsCommitCommandAlone() {
        let bare = CompanionTempos(warmup: nil, reach: nil, reachPin: nil,
                                   reachRule: .notesPerBeat(2), warmupGap: 0)
        XCTAssertEqual(bare.change(command: 110, warmupByHand: nil, reachByHand: nil, anchors: anchors),
                       TempoChange(revision: .raise(110), warmup: nil, reach: nil))
    }

    // MARK: - The exercise lands it

    private func drillModel() -> Exercise {
        Exercise(currentTempo: 85, commandTempo: 100, notesPerBeat: 2)
    }

    /// The card's starting rows are the ramp the run played.
    func testTheCardStartsFromTheRampTheRunPlayed() {
        let exercise = drillModel()
        XCTAssertEqual(exercise.doneCompanions, drill)
        XCTAssertEqual(exercise.ramp.plateaus.first?.bpm, drill.warmup)
    }

    /// What the card shows is what the next run plays: command, the hand-set warm-up and reach.
    func testApplyLandsWhatTheCardShowed() throws {
        let exercise = drillModel()
        let change = drill.change(command: 110, warmupByHand: 90, reachByHand: 120, anchors: anchors)
        exercise.apply(try XCTUnwrap(change))
        XCTAssertEqual(exercise.command, 110)
        XCTAssertEqual(exercise.workingTempo, 90)
        XCTAssertEqual(exercise.reachTempo, 120)
        XCTAssertEqual(exercise.ramp.plateaus.first?.bpm, 90)
        XCTAssertEqual(exercise.ramp.plateaus.map(\.bpm).max(), 120)
    }

    /// Untouched rows land exactly where the model's own carry would have put them.
    func testUntouchedRowsLandWhereTheCarryWould() throws {
        let viaCard = drillModel()
        viaCard.apply(try XCTUnwrap(drill.change(command: 110, warmupByHand: nil, reachByHand: nil,
                                                 anchors: anchors)))
        let viaCarry = drillModel()
        viaCarry.promoteCommandCarryingWarmup(to: 110)
        XCTAssertEqual(viaCard.workingTempo, viaCarry.workingTempo)
        XCTAssertEqual(viaCard.reachTempo, viaCarry.reachTempo)
        XCTAssertNil(viaCard.targetTempoOverride)
    }

    /// A reach set on the auto value is no pin; one below command is kept above it.
    func testSetReachClearsOnAutoAndStaysAboveCommand() {
        let exercise = drillModel()
        exercise.targetTempoOverride = 120
        exercise.setReach(exercise.derivedTarget)
        XCTAssertNil(exercise.targetTempoOverride)
        exercise.setReach(90)
        XCTAssertEqual(exercise.targetTempoOverride, 101)
    }

    /// Setting the warm-up on an un-measured drill pins command first, or the write would drag it.
    func testSetWarmUpOnAnUnmeasuredDrillKeepsCommand() {
        let exercise = Exercise(currentTempo: 80)
        exercise.setWarmup(70)
        XCTAssertEqual(exercise.command, 80)
        XCTAssertEqual(exercise.workingTempo, 70)
    }
}
