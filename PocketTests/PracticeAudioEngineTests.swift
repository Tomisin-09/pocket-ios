import AVFoundation
import XCTest
@testable import Pocket

/// **A transport that lights up over silence** (backlog, re-diagnosed 2026-08-12).
///
/// The defect this pins: `primeSchedule` set `scheduled = true` unconditionally, including on the
/// branch that queued nothing. With the playhead parked at the file's end and no loop running,
/// `scheduleSegment` got `count == 0` and returned early — so `play()` started a player with an
/// empty queue, lit the transport, ran the playhead timer, and made no sound. Nothing detected it,
/// because no completion callback had been scheduled either.
///
/// Two ordinary gestures reach it: scrubbing the waveform to its far-right edge
/// (`seekToFraction(1.0)`), and skipping forward inside the last increment (`TransportSkip.target`
/// clamps to the end of whatever is playing). The repair is that `primeSchedule` claims `scheduled` only when something
/// was really queued, and a `play()` that finds nothing left rewinds to the top — the same reset
/// `handleReachedEnd` makes when playback reaches the end on its own.
///
/// **Isolation note.** `@MainActor` sits on the test methods and the engine helper, *not* on the
/// class. `XCTestCase.setUp`/`tearDown` are nonisolated and an override cannot add isolation its
/// superclass method lacks — so annotating the class would leave `setUp` nonisolated while making
/// `scratch` main-actor-isolated, which local Xcode compiles and CI's Xcode 16 rejects. The scratch
/// directory is plain file I/O and needs no isolation; only `PracticeAudioEngine` does.
final class PracticeAudioEngineTests: XCTestCase {

    private var scratch: URL!

    override func setUpWithError() throws {
        scratch = URL.temporaryDirectory.appending(path: "PracticeAudioEngineTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: scratch, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: scratch)
    }

    /// A real file of known length — silence is fine, nothing here listens to it, and the scheduler
    /// only ever reads frame counts.
    private func makeSilentFile(seconds: Double, sampleRate: Double = 44_100) throws -> URL {
        let url = scratch.appending(path: "tone-\(UUID().uuidString).caf")
        let format = try XCTUnwrap(AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1))
        let file = try AVAudioFile(forWriting: url, settings: format.settings)
        let frames = AVAudioFrameCount(sampleRate * seconds)
        let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames))
        buffer.frameLength = frames
        try file.write(from: buffer)
        return url
    }

    @MainActor
    private func loadedEngine(seconds: Double = 2) async throws -> PracticeAudioEngine {
        let engine = PracticeAudioEngine()
        try await engine.load(url: try makeSilentFile(seconds: seconds))
        return engine
    }

    /// The load-bearing case. Park the playhead exactly at the end, press play: it must rewind and
    /// actually play, not sit lit and silent at `duration`.
    @MainActor
    func testPlayingFromTheVeryEndRewindsInsteadOfPlayingSilence() async throws {
        let engine = try await loadedEngine()
        defer { engine.stop() }

        engine.seek(toSeconds: engine.duration)
        XCTAssertEqual(engine.currentTime, engine.duration, accuracy: 0.001, "parked at the end")

        engine.play()
        XCTAssertEqual(engine.currentTime, 0, accuracy: 0.001,
                       "a play with nothing left to schedule must rewind to the top")
        XCTAssertTrue(engine.isPlaying)
    }

    /// A seek past the end clamps to `duration`, so it lands on the same branch — worth pinning
    /// separately, because this is the shape `TransportSkip` produces near the end of a song.
    @MainActor
    func testPlayingAfterASeekPastTheEndRewinds() async throws {
        let engine = try await loadedEngine()
        defer { engine.stop() }

        engine.seek(toSeconds: engine.duration + 30)
        engine.play()
        XCTAssertEqual(engine.currentTime, 0, accuracy: 0.001)
        XCTAssertTrue(engine.isPlaying)
    }

    /// The control: an ordinary play from mid-file must **not** rewind. Without this the fix above
    /// would be satisfied by a `play()` that always jumped to the top.
    @MainActor
    func testPlayingFromTheMiddleKeepsItsPosition() async throws {
        let engine = try await loadedEngine()
        defer { engine.stop() }

        engine.seek(toSeconds: 1)
        engine.play()
        XCTAssertGreaterThanOrEqual(engine.currentTime, 1,
                                    "a play with audio left ahead of it starts where it was")
        XCTAssertTrue(engine.isPlaying)
    }

    /// **Playing to the end must not crash** (CI on `0dea63f`, 2026-10-04: *Test crashed with signal
    /// trap*). AVFoundation reports the end of a segment from its own queue, not the main thread. The
    /// completion closure was written inside this `@MainActor` engine and not marked `@Sendable`, so it
    /// took main-actor isolation, and Swift 6's check at its entry trapped. The tests above stop the
    /// player first, which usually reports on the main thread, so they crashed only when the timing
    /// went the other way. This one lets the file play out, so the report comes from AVFoundation's
    /// queue every time.
    @MainActor
    func testPlayingToTheEndRewindsAndSaysSo() async throws {
        let engine = try await loadedEngine(seconds: 0.3)
        defer { engine.stop() }
        let reachedEnd = expectation(description: "the natural end is reported")
        engine.onReachedEnd = { reachedEnd.fulfill() }

        engine.play()
        await fulfillment(of: [reachedEnd], timeout: 10)
        XCTAssertFalse(engine.isPlaying)
        XCTAssertEqual(engine.currentTime, 0, accuracy: 0.001, "the natural end rewinds to the top")
    }

    /// A loop is scheduled by its own branch and doesn't care where the playhead was parked, so
    /// arming one at the end plays the region rather than rewinding to zero.
    @MainActor
    func testALoopStillPlaysWithThePlayheadParkedAtTheEnd() async throws {
        let engine = try await loadedEngine()
        defer { engine.stop() }

        engine.seek(toSeconds: engine.duration)
        engine.setLoop(start: 0.5, end: 1.5)
        engine.play()
        XCTAssertTrue(engine.isPlaying)
    }

    /// ADR 0192's other half, at engine level: a skip **inside** an armed loop is an ordinary seek
    /// and must leave the loop armed. The pure clamp (`TransportSkipTests`) is what keeps the target
    /// inside the region; this pins that landing there costs nothing — the region survives, so the
    /// player does not silently fall out of the loop they are working.
    @MainActor
    func testSeekingInsideAnArmedLoopKeepsItArmed() async throws {
        let engine = try await loadedEngine()
        defer { engine.stop() }

        engine.setLoop(start: 0.5, end: 1.5)
        engine.play()
        engine.seek(toSeconds: TransportSkip.target(from: 1.4, by: 0.5,
                                                    within: TransportSkip.bounds(
                                                        loopRegion: engine.loopRegion,
                                                        duration: engine.duration)))

        XCTAssertEqual(engine.currentTime, 1.5, accuracy: 0.001, "clamped to the loop end, not 1.9")
        XCTAssertNotNil(engine.loopRegion, "a skip is a seek, never a disarm")
        XCTAssertTrue(engine.isPlaying)
    }

    // MARK: - A loop changed while paused (device report 2026-12-05)
    //
    // Set an A/B span, pause, drag B in, press the transport's ▶: the song played on past the new
    // B, to the old one. `pause()` leaves the old loop buffer queued on the player, and `play()`
    // only primes when nothing is queued — so a `setLoop` made while paused, which wrote the new
    // region and returned, never reached the player. `loopAnchorFrame` / `loopBufferFrames` are
    // written only when a buffer is built, so after `play()` they say which region the player has.

    /// The reported gesture: narrow while paused, then resume. The player must get the new span.
    @MainActor
    func testNarrowingALoopWhilePausedPlaysTheNewBoundsOnResume() async throws {
        let engine = try await loadedEngine(seconds: 4)
        defer { engine.stop() }

        engine.setLoop(start: 1, end: 3)
        engine.play()
        engine.pause()
        engine.setLoop(start: 1, end: 2, keepingPlayhead: true)   // B dragged in, released
        engine.play()

        let builtSeconds = Double(engine.loopBufferFrames) / engine.sampleRate
        XCTAssertEqual(builtSeconds, 1 - engine.crossfadeSeconds, accuracy: 0.01,
                       "resuming must loop the 1–2 s span, not the 1–3 s one it was paused on")
        XCTAssertEqual(engine.loopAnchorFrame, Int(engine.sampleRate), "anchored at A")
    }

    /// Paused past the new B (the screenshot: paused at 1:59, B pulled in to 1:58). There is no
    /// place inside the span to resume from, so the playhead goes to A and says so before ▶.
    @MainActor
    func testNarrowingPastAPausedPlayheadMovesItToTheLoopStart() async throws {
        let engine = try await loadedEngine(seconds: 4)
        defer { engine.stop() }

        engine.setLoop(start: 1, end: 3)
        engine.seek(toSeconds: 2.5)
        engine.setLoop(start: 1, end: 2, keepingPlayhead: true)

        XCTAssertEqual(engine.currentTime, 1, accuracy: 0.001, "outside the new span → back to A")
        XCTAssertFalse(engine.isPlaying, "a resize while paused stays paused")
    }

    /// The control for the one above: a paused playhead still inside the new span stays put, so
    /// the fix can't be satisfied by a `setLoop` that always rewinds to A.
    @MainActor
    func testResizingAroundAPausedPlayheadKeepsItsPosition() async throws {
        let engine = try await loadedEngine(seconds: 4)
        defer { engine.stop() }

        engine.setLoop(start: 1, end: 3)
        engine.seek(toSeconds: 1.5)
        engine.setLoop(start: 1, end: 2, keepingPlayhead: true)

        XCTAssertEqual(engine.currentTime, 1.5, accuracy: 0.001)
        XCTAssertFalse(engine.isPlaying)
    }

    /// ✕ on the A/B strip while paused takes the same road through `clearLoop`: the old `.loops`
    /// buffer stayed queued, so ▶ went on looping a span that was no longer shown. Played through
    /// instead, a short file reaches its natural end — a loop never does.
    @MainActor
    func testClearingALoopWhilePausedPlaysStraightThroughOnResume() async throws {
        let engine = try await loadedEngine(seconds: 0.6)
        defer { engine.stop() }
        let reachedEnd = expectation(description: "played through to the end, not looping")
        engine.onReachedEnd = { reachedEnd.fulfill() }

        engine.setLoop(start: 0.1, end: 0.5)
        engine.play()
        engine.pause()
        engine.clearLoop()
        engine.play()

        await fulfillment(of: [reachedEnd], timeout: 10)
    }
}
