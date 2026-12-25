import AVFoundation
import XCTest
@testable import Pocket

/// **iOS can refuse to start a sound**, and does while there's a call on (ADR 0405 D8). Playing a player node on an engine that
/// isn't running raises an exception Swift can't catch, so before this ▶ during a call closed Red Moon. Nothing here can make a
/// call: `AudioPlumbing.refusesSound` stands in for one, and what a real one does is the phone pass's.
@MainActor
final class RefusedSoundTests: XCTestCase {

    override func tearDown() async throws { AudioPlumbing.refusesSound = false }

    /// The net under everything that plays one.
    func testAVoiceOnAnEngineThatIsntRunningStaysSilent() {
        let engine = AVAudioEngine(), click = ClickVoice(), recordings = SampleVoice(voices: 2)
        click.attach(to: engine)
        recordings.attach(to: engine)
        click.start()
        recordings.start()
        XCTAssertFalse(engine.isRunning)
    }

    func testAStartThatsRefusedLeavesTheClickStoppedAndTheNextOneWorks() {
        let engine = StandaloneMetronomeEngine(), holders = AudioPlumbing.sessionHolders
        AudioPlumbing.refusesSound = true
        engine.start()
        XCTAssertEqual(engine.transport, .stopped, "■ lit over silence")
        XCTAssertEqual(AudioPlumbing.sessionHolders, holders, "it kept its claim on a session it isn't using")

        AudioPlumbing.refusesSound = false
        engine.start()
        XCTAssertEqual(engine.transport, .playing)
        engine.stop()
        XCTAssertEqual(AudioPlumbing.sessionHolders, holders)
    }

    func testARunThatsRefusedLeavesNothingCountingInBehindIt() {
        let engine = StandaloneMetronomeEngine()
        AudioPlumbing.refusesSound = true
        engine.run(ramp: CommandRamp(working: 60, command: 90, target: 96, warmupSteps: 2, intervalCount: 4,
                                     unit: .bars, dwellIntervals: 4, includeBackoff: true))
        XCTAssertEqual(engine.transport, .stopped)
        XCTAssertNil(engine.trainingRamp, "the setup screen would light a step of a run that isn't on")
        XCTAssertFalse(engine.automatorCountingIn)
    }

    /// An output at another sample rate stops the engine, with no interruption to say so. Until this, ▶ then played the click on
    /// an engine that wasn't running.
    func testAResumeStartsAnEngineThatStoppedByItselfAndWaitsWhileItCant() {
        let engine = StandaloneMetronomeEngine()
        defer { engine.stop() }
        engine.start()
        engine.pause()
        engine.engine.stop()

        AudioPlumbing.refusesSound = true
        engine.resume()
        XCTAssertEqual(engine.transport, .paused, "there to be resumed once the call's over")
        XCTAssertTrue(engine.sessionNeedsReassert, "the call has taken the session as well")

        AudioPlumbing.refusesSound = false
        engine.resume()
        XCTAssertEqual(engine.transport, .playing)
        XCTAssertTrue(engine.engine.isRunning)
        XCTAssertFalse(engine.sessionNeedsReassert)
    }
}
