import SwiftData
import XCTest
@testable import Pocket

/// *Set N% as command* (ADR 0359 D3, D4, D6): what the song player's command line says, which way a
/// tap moves the command, that Undo puts every tempo back, and the steps a finished ramp offers.
///
/// Models are built **uninserted**: inserting an object graph SIGTRAPs in the XCTest host
/// (`docs/swiftdata-gotchas.md`).
final class SetAsCommandTests: XCTestCase {

    private func loop(command: Double?, warmup: Double = 0.8) -> Loop {
        let loop = Loop(name: "Verse riff", start: 0.1, end: 0.3, speed: warmup, repeats: 4)
        loop.commandTempo = command
        return loop
    }

    // MARK: - D3: the line

    func testTheLineSaysTheCommandAndOffersThePlayingSpeed() {
        let line = LoopCommandLine(commandTempo: 0.85, playingSpeed: 0.92)
        XCTAssertEqual(line.commandValue, "85%")
        XCTAssertEqual(line.setLabel, "Set 92% as command")
        XCTAssertFalse(line.isAtCommand)
    }

    /// The line rounds as the badge does, so a speed that shows as the command is at it: 0.917×
    /// is 92%, and so is a command written as 92 / 100.
    func testASpeedThatRoundsOntoTheCommandIsAtCommand() {
        let line = LoopCommandLine(commandTempo: Double(92) / 100, playingSpeed: 0.917)
        XCTAssertEqual(line.playingPercent, 92)
        XCTAssertTrue(line.isAtCommand)
        XCTAssertEqual(line.move, .none)
    }

    func testALoopWithNoCommandSaysSoAndRaises() {
        let line = LoopCommandLine(commandTempo: nil, playingSpeed: 0.7)
        XCTAssertEqual(line.commandValue, "—")
        XCTAssertFalse(line.isAtCommand)
        XCTAssertEqual(line.move, .raise)
        XCTAssertEqual(line.setDetail(loopName: "Verse riff"), "Verse riff · first command")
    }

    /// Any armed loop has the line, a backing track too (D14), and its tap sets the command there. The song's own
    /// speed still leaves a backing track out (D1).
    @MainActor
    func testABackingTrackHasTheLineAndTheSongsSpeedLeavesItOut() throws {
        let song = Song.sample()
        song.loops.forEach { $0.commandTempo = nil }
        let bed = try XCTUnwrap(song.loopsByStart.first)
        bed.isBackingTrack = true
        // The model's signature needs a context. Nothing is inserted into it.
        let container = try ModelContainer(for: Song.self, Loop.self, Marker.self, JournalEntry.self,
                                           configurations: .init(isStoredInMemoryOnly: true))
        let model = WaveformPracticeModel(song: song, context: container.mainContext)
        XCTAssertNil(model.commandLine, "a line with no loop armed")

        model.activeLoopID = bed.uid
        model.speed = 0.9
        XCTAssertEqual(model.commandLine?.setLabel, "Set 90% as command", "no line on a backing track")
        model.setCommandToPlayingSpeed()
        XCTAssertEqual(bed.commandTempo ?? 0, 0.9, accuracy: 1e-9, "the tap didn't set a backing track's command")
        XCTAssertNil(song.speedReading, "a backing track's command became the song's speed")
    }

    func testTheMoveFollowsTheDirection() {
        XCTAssertEqual(LoopCommandLine.move(from: 85, to: 92), .raise)
        XCTAssertEqual(LoopCommandLine.move(from: 85, to: 80), .settle)
        XCTAssertEqual(LoopCommandLine.move(from: 85, to: 85), .none)
        XCTAssertEqual(LoopCommandLine.move(from: nil, to: 50), .raise)
    }

    func testTheToastSaysWhatItWas() {
        let line = LoopCommandLine(commandTempo: 0.85, playingSpeed: 0.92)
        XCTAssertEqual(line.setMessage, "Command set to 92%")
        XCTAssertEqual(line.setDetail(loopName: "Verse riff"), "Verse riff · was 85%")
        XCTAssertEqual(line.setDetail(loopName: "  "), "was 85%", "a loop with no name says only what it was")
    }

    // MARK: - D4: the write, and its undo

    func testARaiseCarriesTheWarmupUp() throws {
        let loop = loop(command: 0.85, warmup: 0.75)
        let before = try XCTUnwrap(loop.setCommand(percent: 92))
        XCTAssertEqual(loop.commandTempo ?? 0, 0.92, accuracy: 1e-9)
        XCTAssertGreaterThan(loop.speed, 0.75, "the warm-up follows command up (ADR 0333 D1)")
        XCTAssertEqual(before.commandTempo ?? 0, 0.85, accuracy: 1e-9)
    }

    func testASettleBringsTheWarmupDownAndClearsACaughtUpPin() throws {
        let loop = loop(command: 0.9, warmup: 0.8)
        loop.backoffSpeedOverride = 0.85
        _ = try XCTUnwrap(loop.setCommand(percent: 80))
        XCTAssertEqual(loop.commandTempo ?? 0, 0.8, accuracy: 1e-9)
        XCTAssertLessThan(loop.speed, 0.8, "the warm-up comes down in proportion")
        XCTAssertNil(loop.backoffSpeedOverride, "a pin the settled command has caught up with goes (ADR 0134)")
    }

    func testAFirstCommandIsARaise() throws {
        let loop = loop(command: nil)
        let before = try XCTUnwrap(loop.setCommand(percent: 70))
        XCTAssertEqual(loop.commandTempo ?? 0, 0.7, accuracy: 1e-9)
        XCTAssertNil(before.commandTempo)
    }

    func testSettingTheCommandItAlreadyHasWritesNothing() {
        let loop = loop(command: 0.85)
        let untouched = LoopTempoSnapshot(loop)
        XCTAssertNil(loop.setCommand(percent: 85))
        XCTAssertEqual(LoopTempoSnapshot(loop), untouched)
    }

    /// Undo puts back every tempo a move can write: the command, the warm-up and both pins, not only
    /// the number on the badge. (A rating the move set aside went with ADR 0359 D5: a loop keeps none.)
    func testUndoPutsEveryTempoBack() throws {
        let loop = loop(command: 0.85, warmup: 0.7)
        loop.targetSpeedOverride = 0.9
        loop.backoffSpeedOverride = 0.8
        let original = LoopTempoSnapshot(loop)

        let before = try XCTUnwrap(loop.setCommand(percent: 95))
        XCTAssertNotEqual(LoopTempoSnapshot(loop), original, "the raise moved something")
        XCTAssertNil(loop.targetSpeedOverride, "a pinned reach the command caught up with is cleared")

        before.restore(to: loop)
        XCTAssertEqual(LoopTempoSnapshot(loop), original)
    }

    // MARK: - D6: the steps a finished ramp offers

    func testARampOffersEachStepInTheOrderItPlayed() {
        let ramp = AutomatorConfig(startSpeed: 0.75, targetSpeed: 1.0, stepCount: 6, loopsPerStep: 2,
                                   enabled: true)
        XCTAssertEqual(ramp.cleanSteps.map(\.percent), [75, 79, 83, 88, 92, 96, 100])
        XCTAssertEqual(ramp.cleanSteps.map(\.plateau), Array(0...6))
    }

    func testARampDownOffersItsStepsFastestFirst() {
        let ramp = AutomatorConfig(startSpeed: 1.0, targetSpeed: 0.75, stepCount: 5, loopsPerStep: 1,
                                   enabled: true)
        XCTAssertEqual(ramp.cleanSteps.map(\.percent), [100, 95, 90, 85, 80, 75])
    }

    /// Steps finer than a percent round onto each other; each number is offered once, by the first
    /// plateau to reach it.
    func testAFineRampOffersEachPercentOnce() {
        let ramp = AutomatorConfig(startSpeed: 0.70, targetSpeed: 0.72, stepCount: 5, loopsPerStep: 3,
                                   enabled: true)
        XCTAssertEqual(ramp.cleanSteps, [.init(plateau: 0, percent: 70), .init(plateau: 2, percent: 71),
                                         .init(plateau: 4, percent: 72)])
    }

    func testALevelRampOffersOneStep() {
        let ramp = AutomatorConfig(startSpeed: 0.85, targetSpeed: 0.85, stepCount: 4, loopsPerStep: 2,
                                   enabled: true)
        XCTAssertEqual(ramp.cleanSteps, [.init(plateau: 0, percent: 85)])
    }
}
