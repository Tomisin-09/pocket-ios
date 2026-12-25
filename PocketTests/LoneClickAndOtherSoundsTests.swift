import AVFoundation
import SwiftData
import XCTest
@testable import Pocket

/// The click with no screen and every other sound (ADR 0405 D4, D7, D8): a pause, a call, a take played over it, a take being
/// recorded, and whatever opens the microphone.
@MainActor
final class LoneClickAndOtherSoundsTests: LoneClickTestCase {

    /// A pause ends it, whatever paused it, and the lock screen keeps a ▶ that starts another (ADR 0405 D7).
    func testAPauseEndsItAndTheLockScreenCanStartAnother() async throws {
        let click = makeClick()
        click.turn(on: true)
        let first = try XCTUnwrap(StandaloneMetronomeEngine.lastMade)
        XCTAssertTrue(NowPlayingHub.shared.perform(.pause))
        await until { said?.isOn == nil }
        XCTAssertEqual(first.transport, .stopped, "its engine would run on in silence, and keep Red Moon awake")
        XCTAssertEqual(logged.count, 1, "iOS can end the app before anybody's back, and the time would go with it")
        XCTAssertNil(said?.isOn, "the widgets were never told")
        XCTAssertNil(click.handOver(), "it's gone")
        XCTAssertEqual(NowPlayingHub.shared.shownTitle, "Metronome", "with nothing there, headphones start another app")

        XCTAssertTrue(NowPlayingHub.shared.perform(.play))
        XCTAssertTrue(click.isGoingAlone)
        XCTAssertEqual(said?.isOn, true)
        XCTAssertTrue(NowPlayingHub.shared.perform(.toggle))    // headphones have the one button
        await until { logged.count == 2 }
        XCTAssertFalse(click.isGoing)
        XCTAssertTrue(NowPlayingHub.shared.perform(.toggle))
        XCTAssertTrue(click.isGoingAlone)
        click.end()
    }

    /// Before the pause has been seen to.
    func testAPressStraightAfterAPauseStartsAnother() {
        let click = makeClick()
        click.turn(on: true)
        XCTAssertTrue(NowPlayingHub.shared.perform(.pause))
        click.turn(on: true)
        XCTAssertTrue(click.isGoingAlone)
        XCTAssertEqual(logged.count, 1)
        click.end()
    }

    /// The ▶ a pause left is for as long as nothing else plays, or it would come back once a song had been and gone.
    func testTheLockScreensPlayGoesOnceSomethingElsePlaysOrItsStopped() async {
        let click = makeClick(), song = NowPlayingController()
        song.activate(onPlay: {}, onPause: {}, onToggle: {})
        song.update(state("Binta", isPlaying: false))
        for ending in ["played", "stopped"] {
            click.turn(on: true)
            XCTAssertTrue(NowPlayingHub.shared.perform(.pause))
            await until { !click.isGoingAlone && said?.isOn == nil }
            XCTAssertEqual(NowPlayingHub.shared.shownTitle, "Metronome")
            if ending == "played" { song.update(state("Binta", isPlaying: true)) } else { click.turn(on: false) }
            XCTAssertEqual(NowPlayingHub.shared.shownTitle, "Binta", ending)
        }
        song.teardown()
    }

    /// A song only opened and closed again was never played, so the ▶ is there again after it.
    func testASongOpenedAndClosedLeavesTheLockScreensPlay() async {
        let click = makeClick(), song = NowPlayingController()
        click.turn(on: true)
        XCTAssertTrue(NowPlayingHub.shared.perform(.pause))
        await until { !click.isGoingAlone && said?.isOn == nil }
        song.activate(onPlay: {}, onPause: {}, onToggle: {})
        song.update(state("Binta", isPlaying: false))
        XCTAssertEqual(NowPlayingHub.shared.shownTitle, "Binta")
        song.teardown()
        XCTAssertEqual(NowPlayingHub.shared.shownTitle, "Metronome", "a blank lock screen, with a ▶ that still works")
        XCTAssertTrue(NowPlayingHub.shared.perform(.play))
        XCTAssertTrue(click.isGoingAlone)
        click.end()
    }

    /// Opening a song plays nothing, so the click goes on, and its ⏸ stays on the lock screen: it's the one way to stop it from
    /// there (ADR 0405 D7).
    func testASongOnlyOpenedLeavesTheLockScreenToTheClick() async {
        let click = makeClick(), song = NowPlayingController()
        click.turn(on: true)
        song.activate(onPlay: {}, onPause: {}, onToggle: {})
        song.update(state("Binta", isPlaying: false))
        XCTAssertTrue(click.isGoingAlone)
        XCTAssertEqual(NowPlayingHub.shared.shownTitle, "Metronome")
        XCTAssertTrue(NowPlayingHub.shared.perform(.pause))
        await until { !click.isGoing && said?.isOn == nil }
        XCTAssertFalse(click.isGoing, "⏸ went to a song that isn't playing")
        XCTAssertEqual(logged.count, 1)
        XCTAssertEqual(NowPlayingHub.shared.shownTitle, "Metronome", "with a ▶ for another")
        click.turn(on: false)
        XCTAssertEqual(NowPlayingHub.shared.shownTitle, "Binta")
        song.teardown()
    }

    /// Played from its page's own model, with no view to notice: behind another app, a view can wait (ADR 0405 D4).
    func testASongEndsItAsItStartsToPlay() async throws {
        let container = try ModelContainer(for: Schema(PocketStore.models),
                                           configurations: .init(isStoredInMemoryOnly: true))
        let song = Song(title: "Binta", duration: 5, ref: SongRef(id: "binta", source: .localFile, bookmark: nil))
        container.mainContext.insert(song)
        let model = WaveformPracticeModel(song: song, context: container.mainContext), sound = try silentTake()
        defer { sound.stop() }
        try await model.engine.load(url: RecordingStore.url(for: sound.name))
        model.beginPlaybackSession()
        let click = makeClick()
        click.turn(on: true)
        XCTAssertEqual(NowPlayingHub.shared.shownTitle, "Metronome")
        model.engine.play()
        XCTAssertTrue(model.engine.isPlaying)
        XCTAssertFalse(click.isGoing, "a song and a click with no screen, both sounding")
        XCTAssertEqual(NowPlayingHub.shared.shownTitle, "Binta")
        model.endPlaybackSession()
    }

    /// A take that has run out is still on top of the lock screen, with a block's click going under it.
    func testAPressPausesWhatsPlayingUnderATakeToo() {
        let click = makeClick(), run = StandaloneMetronomeEngine(band: .exercise), take = NowPlayingController()
        run.start()
        take.activate(onPlay: {}, onPause: {}, onToggle: {})
        take.update(state("Take 1", isPlaying: false))
        click.turn(on: true)
        XCTAssertEqual(run.transport, .paused, "two clicks at once")
        XCTAssertTrue(click.isGoingAlone)
        click.end()
        run.stop()
        take.teardown()
    }

    /// Once it has a screen it's a Metronome like any other, and a take played over that has the lock screen.
    func testATakeOverAClickThatFoundItsScreenHasTheLockScreen() throws {
        let click = makeClick(), take = NowPlayingController()
        click.turn(on: true)
        let engine = try XCTUnwrap(click.handOver())
        click.opened(engine)
        take.activate(onPlay: {}, onPause: {}, onToggle: {})
        take.update(state("Take 1", isPlaying: true))
        XCTAssertEqual(NowPlayingHub.shared.shownTitle, "Take 1")
        XCTAssertTrue(engine.isPlaying, "an open Metronome gives way to nothing")
        take.teardown()
        engine.stop()
        click.closed(engine)
    }

    func testRefusedASoundTheButtonGoesBack() {
        let click = makeClick()
        AudioPlumbing.refusesSound = true
        click.turn(on: true)
        XCTAssertFalse(click.isGoing)
        XCTAssertNotNil(said, "the button waits to be told")
        XCTAssertNil(said?.isOn, "■ over silence")
        AudioPlumbing.refusesSound = false
        click.turn(on: true)
        XCTAssertTrue(click.isGoingAlone)
        click.end()
    }

    /// A take's player counts on the audio session and holds no claim on it. Ended by it, the click leaves the session on.
    func testATakePlayedOverItIsHeard() throws {
        XCTAssertEqual(AudioPlumbing.sessionHolders, 0, "something before this kept the session, and this can't tell")
        let click = makeClick(), take = try silentTake()
        defer { take.stop() }
        click.turn(on: true)
        let off = AudioPlumbing.timesSwitchedOff
        XCTAssertTrue(take.player.play(take.name, label: NowPlayingLabel(title: "Take 1", subtitle: "")))
        XCTAssertFalse(click.isGoing)
        XCTAssertEqual(AudioPlumbing.timesSwitchedOff, off, "the session went off under the take")

        click.turn(on: true)
        XCTAssertFalse(take.player.isPlaying(take.name), "a press pauses it")
        click.turn(on: false)
        XCTAssertEqual(AudioPlumbing.timesSwitchedOff, off + 1, "nothing's playing, and other apps' music is waiting")
    }

    /// The same a second later, which is when a click with a drone lets go.
    func testATakePlayedOverItsDroneIsHeard() async throws {
        let click = makeClick(), take = try silentTake()
        defer { take.stop() }
        click.turn(on: true)
        let engine = try XCTUnwrap(StandaloneMetronomeEngine.lastMade), off = AudioPlumbing.timesSwitchedOff
        engine.drone?.change { $0.isOn = true }
        defer { engine.drone?.change { $0.isOn = false } }
        XCTAssertTrue(take.player.play(take.name, label: NowPlayingLabel(title: "Take 1", subtitle: "")))
        XCTAssertEqual(AudioPlumbing.sessionHolders, 1, "the drone is fading")
        await until { AudioPlumbing.sessionHolders == 0 }
        XCTAssertEqual(AudioPlumbing.sessionHolders, 0)
        XCTAssertEqual(AudioPlumbing.timesSwitchedOff, off, "the session went off under the take")
    }

    /// So does a bass chord somebody sent (ADR 0394). A pause ends the click a moment later, and the session was switched off then.
    func testHearOnAChordIsHeard() async throws {
        let click = LoneClick.shared
        click.turn(on: true)
        XCTAssertTrue(click.isGoingAlone)
        let off = AudioPlumbing.timesSwitchedOff
        quietenWhatsPlaying()
        XCTAssertFalse(click.isGoing)
        try await Task.sleep(for: .milliseconds(200))
        XCTAssertEqual(AudioPlumbing.timesSwitchedOff, off, "the session went off under the chord")
    }

    /// A take and the tuner both open the microphone through here, and either would hear it.
    func testWhateverListensEndsIt() {
        let click = LoneClick.shared
        click.turn(on: true)
        XCTAssertTrue(click.isGoingAlone)
        AudioPlumbing.ensureRecordSession(label: "test")
        AudioPlumbing.configurePlaybackSession(label: "test")
        XCTAssertFalse(click.isGoing)
    }

    /// The other way round. Nothing is paused for it either: the take may be of somebody playing along.
    func testAPressDuringATakeDoesNothing() {
        let microphone = Microphone(), click = makeClick(isRecording: { microphone.isRecording })
        let song = NowPlayingController()
        var pauses = 0
        song.activate(onPlay: {}, onPause: { pauses += 1 }, onToggle: {})
        song.update(state("Binta", isPlaying: true))
        click.turn(on: true)
        XCTAssertFalse(click.isGoing, "it would be in the take")
        XCTAssertEqual(pauses, 0)
        song.teardown()

        let engine = StandaloneMetronomeEngine(band: .metronome)
        click.opened(engine)
        click.turn(on: true)
        XCTAssertTrue(engine.isPlaying, "an open Metronome's click is what its take is of")
        engine.stop()
        click.closed(engine)

        microphone.isRecording = false
        click.turn(on: true)
        XCTAssertTrue(click.isGoingAlone)
        click.end()
    }

    // MARK: - Helpers

    @MainActor private final class Microphone { var isRecording = true }

    /// Five seconds of nothing in the takes' folder, and what plays it.
    @MainActor private struct Take {
        let name: String
        let player = RecordingPlayer()

        func stop() {
            player.stop()
            try? RecordingStore.delete(fileName: name)
        }
    }

    private func silentTake() throws -> Take {
        let take = Take(name: "\(UUID().uuidString).caf")
        let format = try XCTUnwrap(AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1))
        let file = try AVAudioFile(forWriting: RecordingStore.url(for: take.name), settings: format.settings)
        let silence = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 44_100 * 5))
        silence.frameLength = silence.frameCapacity
        try file.write(from: silence)
        return take
    }
}
