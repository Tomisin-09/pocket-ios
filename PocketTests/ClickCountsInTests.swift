import AVFoundation
import XCTest
@testable import Pocket

/// **A click that's turned off still counts you in** (ADR 0423): what's queued for it, how loud it is, what the Mix page
/// says, and what a real engine plays.
@MainActor
final class ClickCountsInTests: XCTestCase {

    private var kept: [(key: String, value: Any?)] = []

    override func setUp() async throws {
        kept = [AppSettings.Key.countInEnabled, AppSettings.Key.countInBars]
            .map { ($0, UserDefaults.standard.object(forKey: $0)) }
        UserDefaults.standard.set(true, forKey: AppSettings.Key.countInEnabled)
        UserDefaults.standard.set(1, forKey: AppSettings.Key.countInBars)
    }

    override func tearDown() async throws {
        for (key, value) in kept { UserDefaults.standard.set(value, forKey: key) }
    }

    /// An exercise's engine with its drone on and its click off, at a level of its own.
    private func underTheDrone() throws -> StandaloneMetronomeEngine {
        let engine = StandaloneMetronomeEngine(band: .exercise)
        try XCTUnwrap(engine.drone).change { $0.isOn = true }
        engine.setClickLevel(0.4)
        engine.setClickMuted(true)
        XCTAssertTrue(engine.clickMuted)
        return engine
    }

    // MARK: - What's queued

    /// The count-in's beats and none before or after (D2). Every bar is still reported, or the band wouldn't come in.
    func testTurnedOffOnlyTheCountInIsQueued() {
        let first: Int64 = 2_880, eighth: Int64 = 12_000        // 120 BPM at 48 kHz, from 60 ms ahead
        let grid = ClickGrid(ticksPerBeat: 2, beatLevels: [.accent, .beat, .beat, .beat])
        var timeline = MetronomeTimeline(sampleRate: 48_000, bpm: 120, grid: grid)
        timeline.clickIsOff = true
        timeline.countInBeats = 4..<8                           // a ramp asked for while the metronome plays
        var clicks: [Int64] = [], bars: [Int64] = []
        func play(from start: Int64, to end: Int64) {
            for render in stride(from: start, through: end, by: 480) {
                let fill = timeline.fillBars(renderSample: render, horizonFrames: 4_800, leadFrames: first)
                clicks += fill.clicks.map(\.sampleTime)
                bars += fill.downbeats
            }
        }
        play(from: 0, to: 300_000)
        XCTAssertEqual(clicks, (8..<16).map { first + $0 * eighth }, "the count-in's eighths, and nothing either side")
        XCTAssertEqual(bars, (0..<4).map { first + $0 * 8 * eighth })

        timeline.countInBeats = nil
        clicks = []
        play(from: 300_480, to: 400_000)
        XCTAssertEqual(clicks, [], "off is off once the count-in is over")
        timeline.clickIsOff = false
        play(from: 400_480, to: 480_000)
        XCTAssertEqual(clicks.first, first + 34 * eighth, "back on, the next one still to be filled is heard")
    }

    /// A ramp asked for mid-play counts in from the first beat still to be filled.
    func testTheNextBeatIsTheFirstNotFilled() {
        var timeline = MetronomeTimeline(sampleRate: 48_000, bpm: 120,
                                         grid: ClickGrid(ticksPerBeat: 2, beatLevels: [.accent, .beat, .beat, .beat]))
        XCTAssertEqual(timeline.nextBeat, 0, "nothing filled")
        var next: [Int] = []
        for tick in 0..<5 {                     // an eighth is 12,000 samples, so each pass fills one more of them
            _ = timeline.fillBars(renderSample: Int64(tick) * 12_000, horizonFrames: 4_800, leadFrames: 2_880)
            next.append(timeline.nextBeat)
        }
        XCTAssertEqual(next, [1, 1, 2, 2, 3])
    }

    func testTheTimelineIsToldTheClickIsOff() {
        let engine = StandaloneMetronomeEngine()
        engine.setClickMuted(true)
        engine.syncTimeline()
        XCTAssertTrue(engine.scheduler.withTimeline { $0.clickIsOff })
        engine.setClickMuted(false)
        engine.syncTimeline()
        XCTAssertFalse(engine.scheduler.withTimeline { $0.clickIsOff })
    }

    // MARK: - How loud it is

    /// At its fader's level, on or off, so that's what the count-in is at. Turned down to nothing instead, it let one more
    /// click through (D2).
    func testItsVolumeIsItsFaders() throws {
        let engine = try underTheDrone()
        XCTAssertEqual(engine.clickVoice.volume, 0.4)
        engine.setClickLevel(0.25)
        XCTAssertEqual(engine.clickVoice.volume, 0.25)
        engine.setClickMuted(false)
        XCTAssertEqual(engine.clickVoice.volume, 0.25)
    }

    // MARK: - What the Mix page says

    /// Said while the click is off and there's a count-in to come (D3).
    func testTheMixPageSaysIt() throws {
        let line = "The click still counts you in."
        let exercise = try underTheDrone()
        XCTAssertEqual(exercise.clickLine, line)
        exercise.setClickMuted(false)
        XCTAssertNil(exercise.clickLine, "it's on, and its button works")
        exercise.drone?.change { $0.isOn = false }
        XCTAssertEqual(exercise.clickLine, "The click turns off while another part plays.")

        // The metronome counts in to a ramp and nothing else.
        let metronome = StandaloneMetronomeEngine()
        metronome.setClickMuted(true)
        XCTAssertNil(metronome.clickLine)
        metronome.setAutomatorMode(.bars)
        XCTAssertEqual(metronome.clickLine, line)
        UserDefaults.standard.set(false, forKey: AppSettings.Key.countInEnabled)
        XCTAssertNil(metronome.clickLine, "the count-in is turned off in Settings")
    }

    /// Each line has a place kept for it before it's there (D3), or turning a part off would move the faders under the finger.
    func testTheMixPageKeepsAPlaceForWhatItMaySay() throws {
        let exercise = try underTheDrone()
        let rests = try XCTUnwrap(TimeSignature.presets.first { $0.name == "3/4" })
        var said: Set<String> = []
        func hear(_ what: String) throws {
            guard let line = exercise.clickLine else { return }
            said.insert(line)
            XCTAssertTrue(exercise.clickLines.contains(line), "no place for \u{201C}\(line)\u{201D}, \(what)")
        }
        try hear("the click off under the drone")
        exercise.setClickMuted(false)
        XCTAssertNil(exercise.clickLine)
        XCTAssertEqual(exercise.clickLines.count, 3, "nothing to say now, and no place kept for when there is")
        exercise.drone?.change { $0.isOn = false }
        try hear("nothing else playing")
        exercise.groove?.change { $0.isOn = true }
        exercise.setTimeSignature(rests)
        try hear("the drums resting")
        XCTAssertEqual(said, Set(exercise.clickLines), "a line it keeps a place for is never said")

        // The metronome says something only with a ramp to count in to.
        let metronome = StandaloneMetronomeEngine()
        XCTAssertEqual(metronome.clickLines, [])
        metronome.setAutomatorMode(.bars)
        XCTAssertEqual(metronome.clickLines, ["The click still counts you in."])
    }

    // MARK: - What's heard

    /// The engine's own output, listened to: the count, and nothing of the bar it counts in to. Skipped, not failed, on a
    /// host whose audio output never renders, or drops some of it.
    func testTheCountInIsHeardAndTheBarAfterItIsnt() async throws {
        let engine = StandaloneMetronomeEngine()
        defer { engine.stop() }
        engine.setClickMuted(true)
        let recording = Recording()
        let mixer = engine.engine.mainMixerNode
        mixer.installTap(onBus: 0, bufferSize: 1024, format: nil) { @Sendable buffer, time in
            recording.add(buffer, at: time)
        }
        defer { mixer.removeTap(onBus: 0) }
        engine.run(ramp: CommandRamp(working: 200, command: 210, target: 220, warmupSteps: 2, intervalCount: 4,
                                     unit: .bars, dwellIntervals: 4, includeBackoff: true))
        guard engine.transport == .playing else { throw XCTSkip("no audio on this host") }

        let beat = Int(60 / 200 * mixer.outputFormat(forBus: 0).sampleRate)
        for _ in 0..<200 where !recording.reaches(beats: 8, of: beat) { try await Task.sleep(for: .milliseconds(50)) }
        guard engine.scheduler.withTimeline({ $0.scheduledThrough }) >= 0 else {
            throw XCTSkip("the click node never rendered on this host, so nothing can be heard")
        }
        if recording.hasHoles { throw XCTSkip("this host dropped some of the audio, so a count can't be told") }
        XCTAssertEqual(recording.clicks(beats: 8, of: beat), [true, true, true, true, false, false, false, false],
                       "four to count in, and then silence")
    }

    /// Asked for while the click is going, a ramp's count-in starts on a beat that can still sound. At 300 a beat is filled
    /// before it's heard half of the time.
    func testARampAskedForMidPlayCountsInFromABeatStillToCome() async throws {
        let engine = StandaloneMetronomeEngine()
        defer { engine.stop() }
        engine.setClickMuted(true)
        engine.setBPM(300)
        engine.setAutomatorMode(.bars)
        engine.start()
        for _ in 0..<150 where engine.currentBeat < 1 { try await Task.sleep(for: .milliseconds(20)) }
        guard engine.currentBeat >= 1 else { throw XCTSkip("the click node never rendered on this host") }
        for _ in 0..<12 {
            let next = engine.scheduler.withTimeline { $0.nextBeat }
            engine.startAutomatorRun()
            XCTAssertGreaterThanOrEqual(engine.countInStartBeat, next, "its first beat had gone by without a click")
            XCTAssertEqual(engine.scheduler.withTimeline { $0.countInBeats }, engine.countInBeats, "told late")
            engine.stopAutomatorRun()
            try await Task.sleep(for: .milliseconds(37))
        }
    }

    /// The engine's output as it was played, written on the audio thread.
    private final class Recording: @unchecked Sendable {
        private let lock = NSLock()
        private var samples: [Float] = []
        /// Where in `samples` a buffer didn't carry on from the one before it, and where the next one should start.
        private var holes: [Int] = []
        private var next: AVAudioFramePosition?

        func add(_ buffer: AVAudioPCMBuffer, at time: AVAudioTime) {
            guard let channel = buffer.floatChannelData?[0] else { return }
            let new = UnsafeBufferPointer(start: channel, count: Int(buffer.frameLength))
            lock.withLock {
                if let next, time.sampleTime != next { holes.append(samples.count) }
                next = time.sampleTime + AVAudioFramePosition(buffer.frameLength)
                samples.append(contentsOf: new)
            }
        }

        /// Whether any was dropped since the first click.
        var hasHoles: Bool {
            lock.withLock { samples.firstIndex(where: isLoud).map { first in holes.contains { $0 > first } } ?? false }
        }

        private func isLoud(_ sample: Float) -> Bool { abs(sample) > 0.01 }

        /// Whether it runs to `beats` beats after the first click.
        func reaches(beats: Int, of beat: Int) -> Bool {
            lock.withLock { samples.firstIndex(where: isLoud).map { samples.count > $0 + beats * beat } ?? false }
        }

        /// Whether each beat is heard, counted from the first click there is. Empty with none.
        func clicks(beats: Int, of beat: Int) -> [Bool] {
            lock.withLock {
                guard let first = samples.firstIndex(where: isLoud) else { return [] }
                return (0..<beats).map {
                    let place = first + $0 * beat, reach = beat / 4
                    return samples[max(0, place - reach)..<min(samples.count, place + reach)].contains(where: isLoud)
                }
            }
        }
    }
}
