import AVFoundation
import XCTest
@testable import Pocket

/// The band turning down while a take records through a speaker (ADR 0360 D2): the rule, and the
/// engine holding the change for the next play while nothing is playing.
final class BandDuckTests: XCTestCase {

    func testOnlyATakeThroughASpeakerTurnsTheBandDown() {
        XCTAssertEqual(BandDuck.gain(recording: true, route: .speakerBleed), BandDuck.gain)
        XCTAssertEqual(BandDuck.gain(recording: true, route: .cleanIsolated), 1, "headphones: the mic can't hear it")
        XCTAssertEqual(BandDuck.gain(recording: false, route: .speakerBleed), 1, "no take, no change")
    }

    /// A song under a take on a loop reads the same rule (ADR 0414 D1), through the controller that records it.
    @MainActor
    func testNothingIsTurnedDownUntilATakeRecords() {
        for (state, gain) in [(RecordingController.State.idle, Float(1)), (.armed, 1), (.recording, BandDuck.gain)] {
            let recorder = RecordingController(state: state, readRoute: { .speakerBleed })
            recorder.followRoute()
            XCTAssertEqual(recorder.backingGain, gain, "\(state)")
        }
    }

    /// Headphones come out and go in while a take rolls: what plays under it follows. *Clean take* is said of the whole
    /// take, so one that was ever through a speaker isn't called that again.
    @MainActor
    func testHeadphonesInOrOutMidTakeAreFollowed() async {
        var route = RecordingRoute.cleanIsolated
        let recorder = RecordingController(state: .recording, readRoute: { route })
        recorder.followRoute()
        XCTAssertEqual(recorder.backingGain, 1)
        XCTAssertTrue(recorder.isCleanTake)

        route = .speakerBleed
        await changesRoute { recorder.backingGain == BandDuck.gain }
        XCTAssertEqual(recorder.backingGain, BandDuck.gain, "headphones out, and nothing turned down")
        XCTAssertFalse(recorder.isCleanTake)

        route = .cleanIsolated
        await changesRoute { recorder.backingGain == 1 }
        XCTAssertEqual(recorder.backingGain, 1, "headphones in, and it stayed down")
        XCTAssertFalse(recorder.isCleanTake, "the room was in it before")
    }

    /// Posts what the system posts when the output changes, then waits for it to be heard: it's heard on the main queue,
    /// which may be after the post returns.
    @MainActor
    private func changesRoute(until done: () -> Bool) async {
        let reason = AVAudioSession.RouteChangeReason.newDeviceAvailable.rawValue
        NotificationCenter.default.post(name: AVAudioSession.routeChangeNotification,
                                        object: AVAudioSession.sharedInstance(),
                                        userInfo: [AVAudioSessionRouteChangeReasonKey: reason])
        for _ in 0..<100 where !done() { try? await Task.sleep(for: .milliseconds(10)) }
    }

    func testItTurnsDownTenDecibels() {
        XCTAssertEqual(20 * log10(Double(BandDuck.gain)), -10, accuracy: 1e-6)
    }

    /// Stopped, the duck waits for the next play: a take begins before anything sounds, and one ending
    /// at Stop mustn't lift the drone's fade-out.
    @MainActor
    func testStoppedTheDuckWaitsForTheNextPlay() throws {
        let engine = StandaloneMetronomeEngine(band: .metronome)
        let drone = try XCTUnwrap(engine.drone)
        let chords = try XCTUnwrap(engine.chords)
        let droneLevel = drone.settings.level
        let chordsLevel = chords.settings.level

        engine.setBandDuck(BandDuck.gain)
        XCTAssertEqual(drone.voice.volume, droneLevel, "nothing changes while stopped")
        engine.applyBandDuck()                       // as the next play stretch begins
        XCTAssertEqual(drone.voice.volume, droneLevel * BandDuck.gain, accuracy: 1e-6)
        XCTAssertEqual(chords.voice.volume, chordsLevel * BandDuck.gain, accuracy: 1e-6)

        drone.change { $0.level = 0.5 }
        defer { drone.change { $0.level = droneLevel } }     // the level is kept in the defaults
        XCTAssertEqual(drone.voice.volume, 0.5 * BandDuck.gain, accuracy: 1e-6, "a new level is turned down too")

        engine.setBandDuck(1)
        XCTAssertEqual(drone.voice.volume, 0.5 * BandDuck.gain, accuracy: 1e-6, "the take ended at Stop: held")
        engine.applyBandDuck()
        XCTAssertEqual(drone.voice.volume, 0.5, accuracy: 1e-6)
        XCTAssertEqual(chords.voice.volume, chordsLevel, accuracy: 1e-6)
    }
}
