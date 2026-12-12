import XCTest
@testable import Pocket

/// The drums on the audio thread (ADR 0361): hits placed by the real timeline, feed and schedule reach the
/// output on their samples; the shipped hits load as they were cut, each sounding from its start; and the
/// two grooves, played from them, are about as loud as each other, as D7's trims mean them to be.
final class DrumRenderTests: XCTestCase {

    private let rate = 44_100.0

    /// Play `groove` at `bpm` for `frames` frames through the whole path: the timeline filled every
    /// 441 frames with a 100 ms look-ahead, as the scheduler does, and the renderer asked for 441 at a time.
    private func play(_ groove: DrumGroove, bank: DrumBank, bpm: Int, frames: Int) -> (out: [Float], feed: DrumsFeed) {
        var timeline = MetronomeTimeline(sampleRate: rate, bpm: bpm, grid: .standard)
        let renderer = NoteRenderer(sampleRate: rate, dampSeconds: DrumSchedule.chokeSeconds)
        var feed = DrumsFeed()
        feed.begin(DrumSchedule(sampleRate: rate, groove: groove, isOn: true, ready: true), bank: bank,
                   renderer: renderer)
        var out = [Float](repeating: 0, count: frames)
        var rendered = 0
        func render(to end: Int) {
            while rendered < end {
                let count = min(441, end - rendered)
                out.withUnsafeMutableBufferPointer { buffer in
                    guard let base = buffer.baseAddress else { return }
                    _ = renderer.render(nodeSample: Int64(rendered), count: count, into: base + rendered)
                }
                rendered += count
            }
        }
        for fillAt in stride(from: 0, to: frames, by: 441) {
            render(to: fillAt)
            let fill = timeline.fillBars(renderSample: Int64(fillAt), horizonFrames: 4_410, leadFrames: 2_646)
            feed.fill(renderer: renderer, render: Int64(fillAt), offset: 0, beats: fill.beats)
        }
        render(to: frames)
        return (out, feed)
    }

    // MARK: - The whole path

    /// Rock at 120 BPM, every sound a recording held at 0.5 for 1 000 frames: the first downbeat's hi-hat
    /// and kick land on its sample, the *and*'s hi-hat on its own, and beat 2's hi-hat and snare on theirs.
    func testHitsLandOnTheirSamples() {
        let held = Array(repeating: Float(0.5), count: 1_000)
        let bank = DrumBank.make(Dictionary(uniqueKeysWithValues: DrumGroove.rock.sounds.map { ($0, [held]) }),
                                 sampleRate: rate)
        let (out, feed) = play(.rock, bank: bank, bpm: 120, frames: 30_000)
        let one = 0.5 * DrumGroove.rock.gain
        XCTAssertEqual(out[2_645], 0, "silent before the first downbeat")
        XCTAssertEqual(out[2_646], 2 * one, accuracy: 1e-6, "the hi-hat and the kick on their sample")
        XCTAssertEqual(out[2_646 + 997], 2 * one, accuracy: 1e-6)
        XCTAssertEqual(out[2_646 + 998], 0, "each recording played to its end")
        XCTAssertEqual(out[13_670], 0)
        XCTAssertEqual(out[13_671], one, accuracy: 1e-6, "the *and*'s hi-hat, halfway")
        XCTAssertEqual(out[24_695], 0)
        XCTAssertEqual(out[24_696], 2 * one, accuracy: 1e-6, "beat 2: the hi-hat and the snare")
        XCTAssertEqual(feed.schedule?.missedHits, 0)
        XCTAssertLessThan(feed.keptStates, 10, "old sets of hits are let go")
    }

    // MARK: - The shipped hits

    /// The 26 hits load from the app, each the length its provenance says it was cut to and sounding from
    /// within 4 ms of its first sample, as the cut trimmed it: lossless, so nothing comes before (D8).
    func testTheShippedHitsLoadAsTheyWereCut() throws {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "drums-provenance", withExtension: "json"))
        let provenance = try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any]
        let files = try XCTUnwrap(provenance?["files"] as? [[String: Any]])
        XCTAssertEqual(files.count, 26)
        let bank = try XCTUnwrap(DrumBank.load())
        XCTAssertEqual(Set(bank.takes.keys), DrumGroove.allSounds)
        for (sound, takes) in bank.takes {
            let shipped = files.filter { ($0["file"] as? String)?.hasPrefix(sound.fileStem + "_") == true }
            XCTAssertEqual(takes.count, shipped.count, sound.fileStem)
            XCTAssertGreaterThanOrEqual(takes.count, 2, "\(sound.fileStem) has takes to alternate")
            for (index, take) in takes.enumerated() {
                let name = "\(DrumBank.resourceName(sound, take: index + 1)).\(DrumBank.fileExtension)"
                let entry = files.first { $0["file"] as? String == name }
                XCTAssertEqual(take.frames, entry?["frames"] as? Int, name)
                XCTAssertEqual(take.sampleRate, 44_100, name)
                let samples = UnsafeBufferPointer(start: take.samples, count: take.frames)
                let peak = samples.reduce(Float(0)) { max($0, abs($1)) }
                XCTAssertGreaterThan(peak, 0.01, "\(name) has sound")
                let onset = samples.firstIndex { abs($0) >= peak * Float(pow(10.0, -24.0 / 20)) } ?? .max
                XCTAssertLessThanOrEqual(onset, 176, "\(name) sounds within 4 ms of its start")
            }
        }
    }

    /// Eight bars of each groove at 120 BPM, played from the shipped hits: about −30.5 LUFS each, within a
    /// decibel of each other, the drums alone peaking under −4 dBFS (D7), and no hit left out.
    func testTheTwoGroovesAreAboutAsLoudAsEachOther() throws {
        let bank = try XCTUnwrap(DrumBank.load())
        var loudness: [DrumGroove.Name: Double] = [:]
        for groove in DrumGroove.all {
            let (out, feed) = play(groove, bank: bank, bpm: 120, frames: Int(17 * rate))
            loudness[groove.id] = Self.loudness(out, rate: rate)
            let peak = out.reduce(Float(0)) { max($0, abs($1)) }
            XCTAssertLessThan(20 * log10(peak), -4, "\(groove.title) peaks under −4 dBFS")
            XCTAssertEqual(feed.schedule?.missedHits, 0, groove.title)
            XCTAssertGreaterThanOrEqual(feed.schedule?.placedHits ?? 0, 8 * groove.hits.count,
                                        "\(groove.title): eight bars")
        }
        let rock = try XCTUnwrap(loudness[.rock])
        let jazz = try XCTUnwrap(loudness[.jazz])
        XCTAssertEqual(rock, -30.5, accuracy: 1, "rock")
        XCTAssertEqual(jazz, -30.5, accuracy: 1, "jazz")
        XCTAssertEqual(rock, jazz, accuracy: 1, "within a decibel of each other")
    }

    // MARK: - BS.1770 loudness

    /// Gated loudness in LUFS, as ITU-R BS.1770 measures it: K-weighted, in 400 ms blocks a quarter
    /// apart, leaving out blocks under −70 LUFS and then those 10 LU under the rest.
    static func loudness(_ samples: [Float], rate: Double) -> Double {
        let weighted = kWeighted(samples, rate: rate)
        var squares = [Double](repeating: 0, count: weighted.count + 1)
        for index in weighted.indices { squares[index + 1] = squares[index] + weighted[index] * weighted[index] }
        let block = Int(0.4 * rate)
        let hop = Int(0.1 * rate)
        let blocks = stride(from: 0, to: weighted.count - block, by: hop).map { start in
            (squares[start + block] - squares[start]) / Double(block)
        }
        func lufs(_ power: Double) -> Double { -0.691 + 10 * log10(power + 1e-20) }
        func mean(_ powers: [Double]) -> Double { powers.reduce(0, +) / Double(max(1, powers.count)) }
        let audible = blocks.filter { lufs($0) > -70 }
        let relative = lufs(mean(audible)) - 10
        return lufs(mean(audible.filter { lufs($0) > relative }))
    }

    /// BS.1770's two pre-filter stages, a high shelf and a high pass, worked out for `rate`.
    private static func kWeighted(_ samples: [Float], rate: Double) -> [Double] {
        typealias Biquad = (b: [Double], a: [Double])
        func shelf(centre: Double, quality: Double, gain: Double) -> Biquad {
            let level = pow(10, gain / 40)
            let omega = 2 * Double.pi * centre / rate
            let alpha = sin(omega) / (2 * quality)
            let cosine = cos(omega)
            let root = 2 * level.squareRoot() * alpha
            return ([level * ((level + 1) + (level - 1) * cosine + root),
                     -2 * level * ((level - 1) + (level + 1) * cosine),
                     level * ((level + 1) + (level - 1) * cosine - root)],
                    [(level + 1) - (level - 1) * cosine + root, 2 * ((level - 1) - (level + 1) * cosine),
                     (level + 1) - (level - 1) * cosine - root])
        }
        func highPass(centre: Double, quality: Double) -> Biquad {
            let omega = 2 * Double.pi * centre / rate
            let alpha = sin(omega) / (2 * quality)
            let cosine = cos(omega)
            return ([(1 + cosine) / 2, -(1 + cosine), (1 + cosine) / 2], [1 + alpha, -2 * cosine, 1 - alpha])
        }
        var signal = samples.map(Double.init)
        for (b, a) in [shelf(centre: 1_681.974_450_955_531_9, quality: 0.707_175_236_955_419_3, gain: 3.999_843_853_97),
                       highPass(centre: 38.135_470_876_139_82, quality: 0.500_327_037_325_395_3)] {
            var previous = (x1: 0.0, x2: 0.0, y1: 0.0, y2: 0.0)
            for index in signal.indices {
                let input = signal[index]
                let output = (b[0] * input + b[1] * previous.x1 + b[2] * previous.x2
                              - a[1] * previous.y1 - a[2] * previous.y2) / a[0]
                previous = (input, previous.x1, output, previous.y1)
                signal[index] = output
            }
        }
        return signal
    }
}
