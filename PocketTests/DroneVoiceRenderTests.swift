import AVFoundation
import XCTest
@testable import Pocket

/// The drone, rendered on the audio thread (ADR 0352 D5), lands on the click's clock: offline, so the
/// answer is exact.
///
/// The drone's node renders from the moment the engine runs; the click's node starts later, so their
/// timelines differ by an offset the driver reads off the click node. These tests hold that the drone
/// node's render times and the click node's are on one timeline, so that offset puts the drone on the
/// click's samples, at the engine's own rate and through the mixer's converter at a phone's 48 kHz.
@MainActor
final class DroneVoiceRenderTests: XCTestCase {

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

    /// What the drone plays: `values` once, frame `i` at click sample `start + i`.
    private struct Shot {
        let loop: DroneLoop
        let start: Int64
        var values: [Float] { loop.samples }

        init(_ values: [Float], at start: Int64) {
            self.start = start
            loop = DroneLoop(samples: values, sampleRate: 44_100, rootCycles: 2, targetFrequency: 44.1)
        }

        /// The in-fade takes the frame before `start`, so the first frame plays whole; the out-fade's
        /// one frame is the last, which still sounds.
        var voice: DroneRenderer.Voice? {
            let fades = DroneSchedule.Fades(anchor: start, inStart: start - 1, inFrames: 1, inCurve: .swell,
                                            outStart: start + Int64(values.count) - 1, outFrames: 1,
                                            outCurve: .swell)
            return DroneFeed.voice(DroneSchedule.Layer(loop: loop, fades: fades))
        }
    }

    /// A rising line, so a frame out of place shows as a wrong value.
    private let line = (0..<2_000).map { 0.1 + 0.4 * Float($0) / 2_000 }

    private struct Heard {
        let output: [Float]
        let clickAt: Int64
        let shot: Shot
        let offset: Int64
    }

    /// Run the engine at `engineRate` for a while before the click's node starts, run on for `warmUp`
    /// frames, then hand the drone `values` to play an eighth note (11 025 frames) after a click 60 ms
    /// ahead of the click node's render head, and render a second.
    ///
    /// The click is queued before its node starts, at the sample it will have reached by then, not
    /// while it runs. Queued while it runs, offline, it was now and then picked up a render late (up to
    /// 700 frames, 31 runs in 40, on 2026-12-09), so the click moved and the test failed though the
    /// drone hadn't.
    private func playClick(thenDrone values: [Float], engineRate: Double, after warmUp: Int = 777) throws -> Heard {
        let engine = AVAudioEngine()
        let format = try XCTUnwrap(AVAudioFormat(standardFormatWithSampleRate: engineRate, channels: 1))
        try engine.enableManualRenderingMode(.offline, format: format, maximumFrameCount: 512)
        let click = ClickVoice()
        let drone = DroneVoice()
        click.attach(to: engine)
        click.loadTimbre(.click)
        drone.attach(to: engine)
        try engine.start()
        defer { engine.stop() }

        var output: [Float] = []
        try render(engine, frames: 1_000, into: &output)
        let clock = click.handle
        let clickAt = Int64(Double(warmUp) * rate / engineRate) + 2_646
        clock.schedule(atSampleTime: clickAt, level: .beat)
        click.start()                                    // the click's timeline starts later than the drone's
        try render(engine, frames: warmUp, into: &output)

        let offset = try XCTUnwrap(DroneFeed.offset(of: clock))
        let head = try XCTUnwrap(clock.renderSampleTime())
        XCTAssertGreaterThan(clickAt, head + 512, "the click is still ahead when the drone is handed over")
        let shot = Shot(values, at: clickAt + 11_025)
        let voice = try XCTUnwrap(shot.voice)
        drone.renderer.withShared { shared in
            shared.offset = offset
            shared.setVoices([voice])
            shared.version += 1
        }
        try withExtendedLifetime(shot.loop) {
            try render(engine, frames: Int(engineRate), into: &output)
        }
        return Heard(output: output, clickAt: clickAt, shot: shot, offset: offset)
    }

    func testTheDroneLandsOnTheClicksSamples() throws {
        let heard = try playClick(thenDrone: line, engineRate: rate, after: 2_000)
        XCTAssertLessThan(heard.offset, 0, "the click's timeline began after the engine's")
        let clickSamples = ClickTimbre.click.samples(for: .beat, sampleRate: rate)
        let clickLead = try XCTUnwrap(firstLoud(clickSamples))
        let heardClick = try XCTUnwrap(firstLoud(heard.output))
        let clickZero = heardClick - clickLead            // where the click's first sample was rendered
        let start = clickZero + Int(heard.shot.start - heard.clickAt)

        // The mixer pans a mono source to the centre (on this graph, 1/√2), so the line is compared by
        // its ratio: one gain from its first sounding frame to its last means it is on the click's
        // samples, whole, with nothing doubled or dropped.
        let gain = heard.output[start] / line[0]
        XCTAssertGreaterThan(gain, 0.5)
        for frame in [0, 1, 511, 512, 1_000, 1_999] {
            XCTAssertEqual(heard.output[start + frame], line[frame] * gain, accuracy: 1e-5,
                           "frame \(frame) of the line")
        }
        XCTAssertEqual(heard.output[start - 1], 0, accuracy: 1e-6, "nothing before it")
        XCTAssertEqual(heard.output[start + 2_000], 0, accuracy: 1e-6, "nor after it")
    }

    /// A phone's hardware runs at 48 kHz: the mixer converts both nodes. Here the drone plays the
    /// click's own sound, so the two go through the same conversion and should come out an eighth note
    /// apart, 12 000 frames at 48 kHz. They come out 12 009: the drone's node is converted with a few
    /// samples more latency than the click's (0.2 ms, which a drone's 0.4 s swell can't show). What must
    /// hold is that it stays that, early in a play and three seconds in: two clocks that disagreed would
    /// drift apart by 8.8% of the time since the engine started, thousands of frames by then.
    func testTheDroneKeepsToTheClickThroughTheMixersConverter() throws {
        let engineRate = 48_000.0
        let click = ClickTimbre.click.samples(for: .beat, sampleRate: rate)
        var gaps: [Int] = []
        for warmUp in [2_000, 3 * 48_000] {
            let heard = try playClick(thenDrone: click, engineRate: engineRate, after: warmUp)
            let heardClick = try XCTUnwrap(firstLoud(heard.output))
            let heardDrone = try XCTUnwrap(firstLoud(heard.output, from: heardClick + 4_800))
            gaps.append(heardDrone - heardClick)
        }
        let expected = Int(11_025 * engineRate / rate)
        XCTAssertEqual(gaps.first ?? 0, gaps.last ?? 0, accuracy: 1, "no drift: \(gaps)")
        for gap in gaps {
            XCTAssertEqual(gap, expected, accuracy: 16, "within 0.3 ms of the click's grid: \(gaps)")
        }
    }

    func testTheRendererIsSilentUntilItHasTheClicksClock() {
        let renderer = DroneRenderer()
        let shot = Shot(line, at: 0)
        guard let voice = shot.voice else { return XCTFail("no voice") }
        renderer.withShared { shared in
            shared.setVoices([voice])
            shared.version += 1
        }
        var output = [Float](repeating: 1, count: 256)
        let silent = withExtendedLifetime(shot.loop) {
            output.withUnsafeMutableBufferPointer { buffer in
                buffer.baseAddress.map { renderer.render(nodeSample: 0, count: 256, into: $0) } ?? false
            }
        }
        XCTAssertTrue(silent)
        XCTAssertTrue(output.allSatisfy { $0 == 0 }, "written as silence, not left as it was")
        XCTAssertNil(renderer.withShared { $0.renderedThrough })
    }
}
