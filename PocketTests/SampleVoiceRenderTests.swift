import AVFoundation
import XCTest
@testable import Pocket

/// A recording lands on the sample its click does (ADR 0327), rendered offline so the answer is exact.
///
/// The pool's nodes are started later than the click's, so their sample timelines differ from it. A
/// hit handed over on the click's timeline must still land where the click's grid puts it: this is the
/// conversion through node time that a groove switched on mid-play depends on.
@MainActor
final class SampleVoiceRenderTests: XCTestCase {

    private let rate = 44_100.0
    private let threshold: Float = 0.05

    private func render(_ engine: AVAudioEngine, frames: Int, into output: inout [Float]) throws {
        let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: engine.manualRenderingFormat,
                                                    frameCapacity: engine.manualRenderingMaximumFrameCount))
        var remaining = frames
        while remaining > 0 {
            let chunk = AVAudioFrameCount(min(remaining, Int(buffer.frameCapacity)))
            XCTAssertEqual(try engine.renderOffline(chunk, to: buffer), .success)
            let channel = try XCTUnwrap(buffer.floatChannelData?[0])
            output += Array(UnsafeBufferPointer(start: channel, count: Int(buffer.frameLength)))
            remaining -= Int(buffer.frameLength)
        }
    }

    private func firstLoud(_ samples: [Float], from start: Int = 0) -> Int? {
        samples.indices.dropFirst(start).first { abs(samples[$0]) >= threshold }
    }

    func testARecordingLandsOnTheSampleItsClickDoesWhicheverNodePlaysIt() throws {
        let engine = AVAudioEngine()
        let format = try XCTUnwrap(AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1))
        try engine.enableManualRenderingMode(.offline, format: format, maximumFrameCount: 512)
        let click = ClickVoice()
        let voice = SampleVoice(voices: 4)
        click.attach(to: engine)
        click.loadTimbre(.click)
        voice.attach(to: engine)
        try engine.start()
        defer { engine.stop() }

        var output: [Float] = []
        click.start()
        try render(engine, frames: 1_000, into: &output)
        voice.start()                                   // the pool's timelines start later than the click's
        try render(engine, frames: 777, into: &output)

        // A quiet held note first, under the threshold and after the click has died away, so the hit we
        // watch takes a second node without the held note moving where either crosses the threshold.
        let held = [Float](repeating: 0.01, count: Int(rate))
        // A loop with typed parts: as one `map` closure, Xcode 16's compiler timed out type-checking it.
        var hitSamples = [Float](repeating: 0, count: 2_000)
        for index in hitSamples.indices {
            let decay = Float(exp(-Double(index) / 200))
            let sign: Float = index % 2 == 0 ? 1 : -1
            hitSamples[index] = 0.8 * decay * sign
        }
        let buffers = try ["held": XCTUnwrap(SampleVoice.buffer(from: held, sampleRate: rate)),
                           "hit": XCTUnwrap(SampleVoice.buffer(from: hitSamples, sampleRate: rate))]
        let clock = click.handle
        let pool = voice.pool(buffers: buffers, clock: clock)
        let now = try XCTUnwrap(clock.renderSampleTime())
        let clickAt = now + 2_646
        let hitAt = clickAt + 11_025
        clock.schedule(atSampleTime: clickAt, level: .beat)
        XCTAssertTrue(pool.schedule("held", atClockSample: clickAt + 4_410))
        XCTAssertTrue(pool.schedule("hit", atClockSample: hitAt))
        // A node takes a scheduled buffer on asynchronously, at a render cycle's start. Rendered offline, the
        // click's 60 ms lead passes in well under a millisecond, so on a loaded runner the render could pass
        // the click before its node took it on: it played whole cycles late (10600 for 11025, on CI) or not at
        // all. The app queues that far ahead in real time (`MetronomeScheduler.lead`, `horizon`); the pause
        // gives the offline render the same room. Where the conversion puts the hit is the subject here, not
        // how soon a node takes a buffer on.
        Thread.sleep(forTimeInterval: 0.5)
        try render(engine, frames: Int(rate), into: &output)

        let clickSamples = ClickTimbre.click.samples(for: .beat, sampleRate: rate)
        let clickLead = try XCTUnwrap(firstLoud(clickSamples))
        let heardClick = try XCTUnwrap(firstLoud(output))
        let heardHit = try XCTUnwrap(firstLoud(output, from: heardClick + 4_410))
        XCTAssertEqual(heardHit - (heardClick - clickLead), Int(hitAt - clickAt),
                       "the hit sounds exactly one eighth note after the click's own first sample")
    }

    func testAnUnknownFileIsNotPlaced() throws {
        let engine = AVAudioEngine()
        let click = ClickVoice()
        let voice = SampleVoice(voices: 1)
        click.attach(to: engine)
        voice.attach(to: engine)
        let pool = voice.pool(buffers: [:], clock: click.handle)
        XCTAssertFalse(pool.schedule("missing.wav", atClockSample: 0))
    }
}
