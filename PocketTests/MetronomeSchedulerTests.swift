import XCTest
@testable import Pocket

/// The click is queued **off the main thread** (ADR 0325). Until 0325 a 20 ms main-thread `Timer`
/// queued it, so a main thread busy for longer than the look-ahead (300 ms then) left a gap in the
/// click, and a scroll stopped the timer outright. Runs the real engine: skipped, not failed, on a
/// host whose audio output never renders.
@MainActor
final class MetronomeSchedulerTests: XCTestCase {

    private func queuedThrough(_ engine: StandaloneMetronomeEngine) -> Int {
        engine.scheduler.withTimeline { $0.scheduledThrough }
    }

    /// Start the engine and wait for its first click to be queued, or skip.
    private func startedEngine() async throws -> StandaloneMetronomeEngine {
        let engine = StandaloneMetronomeEngine()
        engine.start()
        for _ in 0..<40 where queuedThrough(engine) < 0 {
            try await Task.sleep(for: .milliseconds(50))
        }
        if queuedThrough(engine) < 0 {
            engine.stop()
            throw XCTSkip("the click node never rendered on this host, so nothing can be queued")
        }
        return engine
    }

    func testTheClickIsStillQueuedWhileTheMainThreadIsBusy() async throws {
        let engine = try await startedEngine()       // 90 BPM: a beat every 0.67 s
        defer { engine.stop() }
        let before = queuedThrough(engine)

        blockTheMainThread(for: 1.5)

        let after = queuedThrough(engine)
        XCTAssertGreaterThanOrEqual(after - before, 2,
                                    "beats kept being queued while the main thread was blocked")
    }

    /// Hold the main thread with nothing else allowed to run on it: a stand-in for a long layout pass
    /// or a sheet opening. Synchronous on purpose, so no other main-actor work can interleave.
    private func blockTheMainThread(for seconds: TimeInterval) {
        Thread.sleep(forTimeInterval: seconds)
    }

    func testPausingStopsTheQueue() async throws {
        let engine = try await startedEngine()
        defer { engine.stop() }

        engine.pause()
        let paused = queuedThrough(engine)
        try await Task.sleep(for: .milliseconds(800))
        XCTAssertEqual(queuedThrough(engine), paused, "nothing is queued on a paused click")
    }

    func testAResumeStartsAFreshGrid() async throws {
        let engine = try await startedEngine()
        defer { engine.stop() }
        try await Task.sleep(for: .milliseconds(800))

        engine.pause()
        engine.resume()
        XCTAssertLessThanOrEqual(queuedThrough(engine), 0, "beat 0 of the new stretch, or not yet queued")
        XCTAssertEqual(engine.currentBeat, -1)
    }
}
