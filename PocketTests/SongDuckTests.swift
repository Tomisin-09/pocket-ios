import AVFoundation
import SwiftData
import SwiftUI
import XCTest
@testable import Pocket

/// **A take over a loop turns the song down** (ADR 0414 D1), heard: the engine every loop screen plays through, rendered
/// offline, so what's measured is what comes out. The rule for when is `BandDuckTests`.
///
/// **Isolation note** (as `PracticeAudioEngineTests`): `@MainActor` on the methods, not the class, so the nonisolated
/// `setUp` can make the scratch directory.
final class SongDuckTests: XCTestCase {

    private var scratch: URL!
    private let rate = 44_100.0

    override func setUpWithError() throws {
        scratch = URL.temporaryDirectory.appending(path: "SongDuckTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: scratch, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: scratch)
    }

    /// Ten seconds of a 440 Hz tone at half of full scale, loaded in an engine that renders offline.
    @MainActor
    private func loaded(channels: AVAudioChannelCount = 1) async throws -> PracticeAudioEngine {
        let url = scratch.appending(path: "tone-\(UUID().uuidString).caf")
        let format = try XCTUnwrap(AVAudioFormat(standardFormatWithSampleRate: rate, channels: channels))
        let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(rate * 10)))
        buffer.frameLength = buffer.frameCapacity
        for channel in 0..<Int(channels) {
            let samples = try XCTUnwrap(buffer.floatChannelData?[channel])
            for frame in 0..<Int(buffer.frameLength) {
                samples[frame] = 0.5 * sinf(2 * .pi * 440 * Float(frame) / Float(rate))
            }
        }
        // Closed by the time it's opened for reading.
        try { try AVAudioFile(forWriting: url, settings: format.settings).write(from: buffer) }()

        let song = PracticeAudioEngine()
        let output = try XCTUnwrap(AVAudioFormat(standardFormatWithSampleRate: rate, channels: 2))
        try song.engine.enableManualRenderingMode(.offline, format: output, maximumFrameCount: 512)
        try await song.load(url: url)
        return song
    }

    /// The next fifth of a second's level, in dB, once the stretcher's own start is past.
    @MainActor
    private func level(of song: PracticeAudioEngine, after skip: Double = 0.2) throws -> Double {
        let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: song.engine.manualRenderingFormat,
                                                    frameCapacity: song.engine.manualRenderingMaximumFrameCount))
        var heard: [Float] = []
        while heard.count < Int(rate * (skip + 0.2)) {
            XCTAssertEqual(try song.engine.renderOffline(buffer.frameCapacity, to: buffer), .success)
            let samples = try XCTUnwrap(buffer.floatChannelData?[0])
            heard += UnsafeBufferPointer(start: samples, count: Int(buffer.frameLength))
        }
        let measured = heard.dropFirst(Int(rate * skip))
        let power = measured.reduce(0.0) { $0 + Double($1) * Double($1) } / Double(measured.count)
        return 10 * log10(max(power, 1e-12))
    }

    /// With no take, the song's own level changes nothing: it's as loud as with the stretch wired straight into the
    /// main mixer, in mono and in stereo, at full speed and slowed down.
    @MainActor
    func testWithNoTakeTheSongIsAsLoudAsItWas() async throws {
        for channels in [AVAudioChannelCount(1), 2] {
            for rate in [1, 0.7] {
                var levels: [Double] = []
                for hasItsOwnLevel in [true, false] {
                    let song = try await loaded(channels: channels)
                    defer { song.stop() }
                    if !hasItsOwnLevel {
                        song.engine.connect(song.stretcher.node, to: song.engine.mainMixerNode,
                                            format: song.player.outputFormat(forBus: 0))
                    }
                    song.setRate(rate)
                    song.play()
                    levels.append(try level(of: song, after: 0.5))
                }
                print("SONG LEVEL \(channels) ch at \(rate): \(levels)")
                XCTAssertGreaterThan(levels[1], -20, "nothing was heard, so nothing was compared")
                XCTAssertEqual(levels[0], levels[1], accuracy: 0.05, "\(channels) channels at \(rate)")
            }
        }
    }

    /// Set before Start, it's down from the first sound. Lifted while the song plays on, it comes back up.
    @MainActor
    func testATakeTurnsTheSongDownFromTheFirstSoundAndItComesBackUp() async throws {
        let plain = try await loaded()
        plain.play()
        let full = try level(of: plain)
        plain.stop()

        let song = try await loaded()
        defer { song.stop() }
        song.setSongDuck(BandDuck.gain)
        song.play()
        XCTAssertEqual(try level(of: song), full - 10, accuracy: 0.1, "not 10 dB down")

        song.setSongDuck(1)
        for _ in 0..<200 where song.songLevel.outputVolume < 1 { try await Task.sleep(for: .milliseconds(10)) }
        XCTAssertEqual(try level(of: song), full, accuracy: 0.1, "it didn't come back up")
    }

    /// Slowed down, it's the same 10 dB.
    @MainActor
    func testASlowedSongTurnsDownTheSame() async throws {
        var levels: [Double] = []
        for gain in [Float(1), BandDuck.gain] {
            let song = try await loaded()
            defer { song.stop() }
            song.setRate(0.7)
            song.setSongDuck(gain)
            song.play()
            levels.append(try level(of: song, after: 0.5))
        }
        XCTAssertEqual(levels[1], levels[0] - 10, accuracy: 0.3)
    }

    /// A take ending as the song stops leaves nothing turned down for the next play.
    @MainActor
    func testStoppedItIsBackAtOnce() async throws {
        let song = try await loaded()
        defer { song.stop() }
        song.setSongDuck(BandDuck.gain)
        XCTAssertEqual(song.songLevel.outputVolume, BandDuck.gain)
        song.setSongDuck(1)
        XCTAssertEqual(song.songLevel.outputVolume, 1)
    }

    private var verse: Loop { Loop(name: "Verse", start: 0, end: 0.5, speed: 1, repeats: 4) }

    /// A loop's run hands it on, and stopping puts the song back for the next play, however the take ended.
    @MainActor
    func testStoppingALoopsRunPutsTheSongBack() {
        let run = LoopRunModel(loop: verse)
        run.setSongDuck(BandDuck.gain)
        XCTAssertEqual(run.engine.songLevel.outputVolume, BandDuck.gain)
        run.stop()
        XCTAssertEqual(run.engine.songLevel.outputVolume, 1)
    }

    /// The two loop screens' play button and the loop trainer's Start each turn it down, before it sounds.
    @MainActor
    func testStartingUnderATakeTurnsTheSongDown() {
        let recorder = RecordingController(state: .recording, readRoute: { .speakerBleed })
        recorder.followRoute()

        let player = ContinuousLoopPlayer(loop: verse)
        LoopTransport.toggle(player, recorder: recorder, onStopped: {})
        XCTAssertEqual(player.model.engine.songLevel.outputVolume, BandDuck.gain, "the play button")
        player.stop()

        let run = LoopRunModel(loop: verse)
        let ramp = CommandRamp(working: 70, command: 80, target: 90, warmupSteps: 1, intervalCount: 1, unit: .bars,
                               dwellIntervals: 1, includeBackoff: false)
        LoopTransport.start(run, ramp: ramp, recorder: recorder)
        XCTAssertEqual(run.engine.songLevel.outputVolume, BandDuck.gain, "the loop trainer")
        run.stop()
    }

    /// Both screens that play a loop round go on following the take: headphones out turn the song down, and in again
    /// bring it back up. The screens are the app's own, on a window.
    @MainActor
    func testALoopsScreenFollowsTheTake() async throws {
        let container = try ModelContainer(for: Schema(PocketStore.models),
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let loop = verse
        container.mainContext.insert(loop)
        let screens: [(name: String, make: (ContinuousLoopPlayer, RecordingController) -> AnyView)] = [
            ("Active listening", { AnyView(EarTrainingView(loop: loop, player: $0, recorder: $1, routineContext: nil,
                                                           note: .constant(""))) }),
            ("Improvise", { AnyView(ImproviseView(loop: loop, player: $0, recorder: $1, routineContext: nil,
                                                  note: .constant(""))) })
        ]
        for screen in screens {
            var route = RecordingRoute.cleanIsolated
            let recorder = RecordingController(state: .recording, readRoute: { route })
            recorder.followRoute()
            let player = ContinuousLoopPlayer(loop: loop)
            let level = player.model.engine.songLevel
            let window = try window(over: screen.make(player, recorder).modelContainer(container)
                .environment(PlanStore(preview: .payOnce)))
            defer { window.isHidden = true }
            try await Task.sleep(for: .milliseconds(500))
            XCTAssertEqual(level.outputVolume, 1, screen.name)

            route = .speakerBleed
            recorder.followRoute()
            try await settle { level.outputVolume == BandDuck.gain }
            XCTAssertEqual(level.outputVolume, BandDuck.gain, "\(screen.name): headphones out")
            route = .cleanIsolated
            recorder.followRoute()
            try await settle { level.outputVolume == 1 }
            XCTAssertEqual(level.outputVolume, 1, "\(screen.name): headphones in")
        }
    }

    @MainActor
    private func window(over screen: some View) throws -> UIWindow {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: screen)
        window.isHidden = false
        return window
    }

    @MainActor
    private func settle(_ done: () -> Bool) async throws {
        for _ in 0..<60 where !done() { try await Task.sleep(for: .milliseconds(50)) }
    }

    /// The click isn't behind the song's level: it's what the playing is heard against (ADR 0360 D2).
    @MainActor
    func testOnlyTheSongIsBehindItsLevel() async throws {
        let song = try await loaded()
        defer { song.stop() }
        let intoLevel = song.engine.inputConnectionPoint(for: song.songLevel, inputBus: 0)
        XCTAssertIdentical(intoLevel?.node, song.stretcher.node)
        XCTAssertEqual(song.engine.outputConnectionPoints(for: song.stretcher.node, outputBus: 0).count, 1)
        XCTAssertNil(song.engine.inputConnectionPoint(for: song.songLevel, inputBus: 1))
    }
}
