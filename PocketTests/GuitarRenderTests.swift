import XCTest
@testable import Pocket

/// The guitar as it ships (ADR 0362 D6): the 26 notes load from the app at the length they were cut to,
/// none outlasting the time the chords' schedule lets a note ring; strumming, it is about as loud as the
/// keys; and a change of sound loads its notes beside the other's, the next play keeping only its own.
final class GuitarRenderTests: XCTestCase {

    private let rate = 44_100.0

    /// Play `loop` at `bpm` for `seconds` through the whole path, before the Chords fader: the timeline
    /// filled every 441 frames with a 100 ms look-ahead, as the scheduler does, and the renderer asked for
    /// 441 at a time.
    private func play(_ loop: ChordLoop, bank: ChordsBank, bpm: Int, seconds: Double,
                      grid: ClickGrid = .standard) -> [Float] {
        let frames = Int(seconds * rate)
        var timeline = MetronomeTimeline(sampleRate: rate, bpm: bpm, grid: grid)
        let renderer = NoteRenderer()
        var feed = ChordsFeed()
        feed.begin(ChordSchedule(sampleRate: rate, loop: loop, chordsOn: true, ready: true), bank: bank,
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
        return out
    }

    // MARK: - The shipped notes

    /// The 13 notes, each with the medium and the hard pick, and G5, B♭5 and C6 with the medium alone
    /// (ADR 0381), load from the app, mono, each the length its provenance says it was cut to. Played a semitone down, the longest still ends before the chords'
    /// schedule lets a note go, as the keys' longest does.
    func testTheShippedNotesLoadAtTheirCutLengthAndRingOut() throws {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "guitar-provenance", withExtension: "json"))
        let provenance = try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any]
        let files = try XCTUnwrap(provenance?["files"] as? [[String: Any]])
        XCTAssertEqual(files.count, 29)
        let bank = try XCTUnwrap(GuitarBank.load())
        let picks = [("medium", bank.medium, GuitarBank.recorded + GuitarBank.mediumOnly),
                     ("hard", bank.hard, GuitarBank.recorded)]
        for (pick, samples, notes) in picks {
            XCTAssertEqual(samples.map(\.midi), notes, pick)
            for sample in samples {
                let entry = files.first { $0["midi"] as? Int == sample.midi && $0["pick"] as? String == pick }
                XCTAssertEqual(sample.frames, entry?["frames"] as? Int, "\(pick) MIDI \(sample.midi)")
                XCTAssertEqual(sample.sampleRate, 44_100)
                let peak = (0..<sample.frames).reduce(Float(0)) { max($0, abs(sample.samples[$1])) }
                XCTAssertGreaterThan(peak, 0.05, "\(pick) MIDI \(sample.midi) has sound")
            }
        }
        let keys = try XCTUnwrap(KeysBank.load())
        let longest = (bank.medium + bank.hard).map { Double($0.frames) / $0.sampleRate }.max() ?? 0
        let keysLongest = keys.samples.map { Double($0.frames) / $0.sampleRate }.max() ?? 0
        XCTAssertEqual(longest, 8, accuracy: 0.01, "a guitar note rings 8 s")
        let semitoneDown = pow(2, -1.0 / 12)
        XCTAssertLessThan(longest / semitoneDown, ChordSchedule.ringSeconds, "and is let go once it has rung out")
        XCTAssertLessThan(keysLongest / semitoneDown, ChordSchedule.ringSeconds, "as a key is")
    }

    // MARK: - How loud

    /// Eight bars of I–V–vi–IV in G at 90 BPM from the shipped notes: every rhythm either sound offers is near the keys'
    /// Two-feel, and the guitar strumming Folk, the rhythm it starts in, is within a decibel of it, so a change of sound or of
    /// rhythm keeps the band's balance (ADR 0431 D7 has the numbers).
    func testEveryRhythmIsAboutAsLoudOnBothSounds() throws {
        let keys = ChordsBank(keys: try XCTUnwrap(KeysBank.load()), guitar: nil)
        let guitar = ChordsBank(keys: nil, guitar: try XCTUnwrap(GuitarBank.load()))
        var loop = ChordLoop.standard(key: 7)
        XCTAssertEqual(loop.rhythm, .twoFeel)
        let twoFeel = DrumRenderTests.loudness(play(loop, bank: keys, bpm: 90, seconds: 22), rate: rate)
        for sound in ChordSound.allCases {
            loop.sound = sound
            let louder = { () -> Double in
                let heard = self.play(loop, bank: sound == .keys ? keys : guitar, bpm: 90, seconds: 22)
                return DrumRenderTests.loudness(heard, rate: self.rate) - twoFeel
            }
            for rhythm in ChordRhythm.shelves(for: sound).flatMap(\.rhythms) {
                loop.picked = rhythm
                XCTAssertEqual(louder(), 0, accuracy: rhythm == .folk ? 1 : 2.3, "\(rhythm.label) on \(sound.label)")
            }
            loop.picked = .own
            for start in OwnRhythm.Start.allCases {
                loop.own.set(start.slots, beatsPerBar: 4)
                XCTAssertEqual(louder(), 0, accuracy: 2.3, "Yours, \(start.label), on \(sound.label)")
            }
            loop.own = OwnRhythm()
        }
    }

    // MARK: - Changing sound, with the shipped notes

    /// With Chords on, picking the guitar loads its notes; going back to the keys loads theirs beside
    /// them, so the change can land at a downbeat with the guitar still sounding; and the next play keeps
    /// only the keys'. Turning Chords off lets them go.
    @MainActor
    func testAChangeOfSoundLoadsItsNotesAndTheNextPlayKeepsOnlyThem() async throws {
        let suite = "GuitarRenderTests.sound"
        UserDefaults().removePersistentDomain(forName: suite)
        defer { UserDefaults().removePersistentDomain(forName: suite) }
        let scheduler = MetronomeScheduler(sampleRate: rate, bpm: 90, grid: .standard)
        let chords = MetronomeChords(sampleRate: rate, scheduler: scheduler, droneKey: 7,
                                     defaults: try XCTUnwrap(UserDefaults(suiteName: suite)))
        XCTAssertEqual(chords.loaded, [], "nothing loads while Chords is off")
        chords.change {
            $0.isOn = true
            $0.loop.sound = .guitar
        }
        try await waitUntil("the guitar's notes load") { chords.loaded == [.guitar] }
        XCTAssertTrue(chords.isLoaded)

        chords.change { $0.loop.sound = .keys }
        XCTAssertFalse(chords.isLoaded, "the keys' notes are on their way")
        try await waitUntil("the keys' load beside the guitar's") { chords.loaded == [.keys, .guitar] }
        let next = chords.stretchSchedule()
        XCTAssertNotNil(next.bank?.keys)
        XCTAssertNil(next.bank?.guitar, "the next play keeps only the keys'")
        XCTAssertEqual(chords.loaded, [.keys])

        chords.change { $0.isOn = false }
        XCTAssertEqual(chords.loaded, [])
        XCTAssertNil(chords.stretchSchedule().bank, "and nothing is held once Chords is off")
    }

    @MainActor
    private func waitUntil(_ what: String, _ condition: () -> Bool) async throws {
        for _ in 0..<200 where !condition() {
            try await Task.sleep(for: .milliseconds(50))
        }
        XCTAssertTrue(condition(), what)
    }
}
