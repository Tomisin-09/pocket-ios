import XCTest
@testable import Pocket

/// The keys on the audio thread (ADR 0358 D6, D7): a note plays from its sample, is damped over 0.1 s,
/// reads its recording faster for a note above it, and a strike placed by the real timeline, feed and
/// schedule reaches the output on its sample. Then the shipped notes themselves.
final class KeysRenderTests: XCTestCase {

    // MARK: - The renderer alone

    /// Render `frames` frames in slices of `slice`, from engine sample 0.
    private func render(_ renderer: NoteRenderer, frames: Int, slice: Int = 64) -> [Float] {
        var out = [Float](repeating: 0, count: frames)
        var done = 0
        while done < frames {
            let count = min(slice, frames - done)
            out.withUnsafeMutableBufferPointer { buffer in
                guard let base = buffer.baseAddress else { return }
                _ = renderer.render(nodeSample: Int64(done), count: count, into: base + done)
            }
            done += count
        }
        return out
    }

    private func hand(_ notes: NoteRenderer.Notes, to renderer: NoteRenderer) {
        renderer.withShared { shared in
            shared.notes = UnsafePointer(notes.pointer)
            shared.count = notes.count
            shared.offset = 0
            shared.version += 1
        }
    }

    func testANotePlaysFromItsSampleAndIsDampedOverATenthOfASecond() throws {
        let bank = KeysBank.make([60: Array(repeating: 1, count: 2_000)], sampleRate: 1_000)
        let sample = try XCTUnwrap(bank.samples.first)
        let renderer = NoteRenderer(sampleRate: 1_000, dampSeconds: ChordSchedule.dampSeconds)
        let notes = NoteRenderer.Notes([NoteRenderer.Note(samples: sample.samples, frames: sample.frames, rate: 1,
                                                          start: 100, end: 300, gain: 1)])
        hand(notes, to: renderer)
        let out = render(renderer, frames: 600)
        XCTAssertEqual(out[99], 0)
        XCTAssertEqual(out[100], 1, accuracy: 1e-6, "on its sample")
        XCTAssertEqual(out[299], 1, accuracy: 1e-6)
        XCTAssertEqual(out[300], 1, accuracy: 1e-6, "the damping starts at full")
        XCTAssertEqual(out[350], 0.5, accuracy: 1e-3)
        XCTAssertEqual(out[399], 0.01, accuracy: 1e-3)
        XCTAssertEqual(out[400], 0, "gone after 0.1 s")
        XCTAssertEqual(out[599], 0)
    }

    func testANoteAboveItsRecordingReadsItFaster() throws {
        let bank = KeysBank.make([60: (0..<20_000).map { Float($0) / 10_000 }], sampleRate: 1_000)
        let sample = try XCTUnwrap(bank.samples.first)
        let (_, rate) = try XCTUnwrap(bank.sample(for: 61, engineRate: 1_000))
        XCTAssertEqual(rate, pow(2, 1.0 / 12), accuracy: 1e-12)
        let renderer = NoteRenderer(sampleRate: 1_000, dampSeconds: ChordSchedule.dampSeconds)
        let notes = NoteRenderer.Notes([NoteRenderer.Note(samples: sample.samples, frames: sample.frames, rate: rate,
                                                          start: 0, end: .max, gain: 1)])
        hand(notes, to: renderer)
        let out = render(renderer, frames: 5_000, slice: 512)
        for frame in [1, 777, 1_024, 2_500, 4_999] {
            XCTAssertEqual(Double(out[frame]), Double(frame) * rate / 10_000, accuracy: 2e-5, "frame \(frame)")
        }
    }

    func testANoteStopsBeforeItsRecordingRunsOut() throws {
        let bank = KeysBank.make([60: Array(repeating: 1, count: 100)], sampleRate: 1_000)
        let sample = try XCTUnwrap(bank.samples.first)
        let renderer = NoteRenderer(sampleRate: 1_000, dampSeconds: ChordSchedule.dampSeconds)
        let notes = NoteRenderer.Notes([NoteRenderer.Note(samples: sample.samples, frames: sample.frames, rate: 1.5,
                                                          start: 0, end: .max, gain: 1)])
        hand(notes, to: renderer)
        let out = render(renderer, frames: 200)
        XCTAssertEqual(out[64], 1, accuracy: 1e-6)
        XCTAssertEqual(out[65], 0, "98 recorded frames at 1.5 a frame last 65 frames")
    }

    func testTheNearestRecordedNoteIsPlayed() throws {
        let bank = KeysBank.make(Dictionary(uniqueKeysWithValues: KeysBank.recorded.map { ($0, [Float(0)]) }),
                                 sampleRate: 44_100)
        for midi in 36...84 {
            let (sample, rate) = try XCTUnwrap(bank.sample(for: midi, engineRate: 44_100))
            XCTAssertLessThanOrEqual(abs(sample.midi - midi), 1, "\(midi)")
            XCTAssertEqual(rate, pow(2, Double(midi - sample.midi) / 12), accuracy: 1e-12)
        }
    }

    // MARK: - The whole path: timeline, feed, schedule, renderer

    /// At 120 BPM a strike on beat 1 and another on beat 3 (Two-feel), each a chord of four notes held
    /// at 0.5 in every recording: the output rises from silence on the first downbeat's sample, doubles
    /// on beat 3's as the old chord starts to die, and is back to one chord 0.1 s later.
    func testStrikesLandOnTheirSamples() throws {
        let rate = 44_100.0
        let held = Array(repeating: Float(0.5), count: 88_200)
        let bank = KeysBank.make(Dictionary(uniqueKeysWithValues: KeysBank.recorded.map { ($0, held) }),
                                 sampleRate: rate)
        var timeline = MetronomeTimeline(sampleRate: rate, bpm: 120, grid: .standard)
        let renderer = NoteRenderer(sampleRate: rate, dampSeconds: ChordSchedule.dampSeconds)
        var feed = KeysFeed()
        let loop = ChordLoop(bars: [LoopChord(letter: 5)], key: 9, rhythm: .twoFeel)
        feed.begin(ChordSchedule(sampleRate: rate, loop: loop, chordsOn: true, ready: true), bank: bank,
                   renderer: renderer)
        var out = [Float](repeating: 0, count: 60_000)
        var rendered = 0
        for fillAt in stride(from: 0, to: 59_976, by: 441) {
            while rendered < fillAt {
                out.withUnsafeMutableBufferPointer { buffer in
                    guard let base = buffer.baseAddress else { return }
                    _ = renderer.render(nodeSample: Int64(rendered), count: 441, into: base + rendered)
                }
                rendered += 441
            }
            let fill = timeline.fillBars(renderSample: Int64(fillAt), horizonFrames: 4_410, leadFrames: 2_646)
            feed.fill(renderer: renderer, render: Int64(fillAt), offset: 0, beats: fill.beats)
        }
        let one = 4 * 0.5 * ChordSchedule.noteGain
        XCTAssertEqual(out[2_645], 0, "silent before the first downbeat")
        XCTAssertEqual(out[2_646], one, accuracy: 1e-5, "the chord on its sample")
        XCTAssertEqual(out[46_745], one, accuracy: 1e-5)
        XCTAssertEqual(out[46_746], 2 * one, accuracy: 1e-5, "beat 3 on its sample, the old chord damping")
        XCTAssertEqual(out[46_746 + 4_410], one, accuracy: 1e-5, "the old chord gone after 0.1 s")
        XCTAssertLessThan(feed.keptStates, 10, "old note sets are let go")
    }

    // MARK: - The shipped notes

    /// The 17 medium notes load from the app, mono, each the length its provenance says it was cut to:
    /// the AAC priming is taken out, so every chord stays on the beat (ADR 0358 D6).
    func testTheShippedNotesLoadAtTheirCutLength() throws {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "keys-provenance", withExtension: "json"))
        let provenance = try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any]
        let files = try XCTUnwrap(provenance?["files"] as? [[String: Any]])
        XCTAssertEqual(files.count, 17)
        let bank = try XCTUnwrap(KeysBank.load())
        XCTAssertEqual(bank.samples.map(\.midi), KeysBank.recorded)
        for sample in bank.samples {
            let entry = files.first { $0["midi"] as? Int == sample.midi }
            XCTAssertEqual(sample.frames, entry?["frames"] as? Int, "MIDI \(sample.midi)")
            XCTAssertEqual(sample.sampleRate, 44_100)
            let peak = (0..<sample.frames).reduce(Float(0)) { max($0, abs(sample.samples[$1])) }
            XCTAssertGreaterThan(peak, 0.05, "MIDI \(sample.midi) has sound")
        }
    }
}
