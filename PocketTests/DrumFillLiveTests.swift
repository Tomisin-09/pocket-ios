import XCTest
@testable import Pocket

/// **A fill over chords, on a click that's really playing** (ADR 0426 D3): the scheduler tells the drums which bar of the
/// chords each downbeat begins, so the fill waits for their last. A real engine: skipped, not failed, on a host whose
/// audio output never renders, or stops.
@MainActor
final class DrumFillLiveTests: XCTestCase {

    /// The kick on 1, and in its fill the high tom.
    private let inTwo = DrumGroove(id: DrumGroove.Name("in_two"), title: "In two", detail: "", beatsPerBar: 2,
                                   hits: [DrumGroove.Hit(0, .onBeat, .kick, .hard)], trimDecibels: 0,
                                   fill: [DrumGroove.Hit(0, .onBeat, .tomHigh, .hard)])

    /// Three bars of chords, so their last is the ninth bar and not the eighth, which a fill has when nothing else plays.
    /// Nine bars of 2/4 at 300 are under four seconds. Fills is turned on once it's playing.
    func testAFillWaitsForTheLastBarOfTheChordsThatArePlaying() async throws {
        let engine = StandaloneMetronomeEngine(band: .exercise)
        defer { engine.stop() }
        let chords = try XCTUnwrap(engine.chords), drums = try XCTUnwrap(engine.groove)
        chords.change {
            $0.isOn = true
            $0.loop = ChordLoop(chords: [1, 4, 5].map { LoopChord(letter: $0) }, key: 0, rhythm: .onOne)
        }
        drums.change { $0.isOn = true }
        for _ in 0..<200 where !(chords.isLoaded && drums.isLoaded) { try await Task.sleep(for: .milliseconds(50)) }
        XCTAssertTrue(chords.isLoaded && drums.isLoaded, "the recordings never loaded")
        engine.setTimeSignature(TimeSignature.forStored(beats: 2, noteValue: 4, accentBeats: [0]))
        engine.setBPM(300)
        engine.start()
        engine.scheduler.updateDrums { schedule, _ in schedule.change(to: inTwo) }
        drums.change { $0.fills = true }

        var bars: [Int64: Int?] = [:]
        var fill: Int64?
        for _ in 0..<300 where fill == nil {
            try await Task.sleep(for: .milliseconds(50))
            // The drums first: once a fill is in them, the chords already have the bar it's in.
            engine.scheduler.updateDrums { schedule, _ in
                fill = schedule.hits.first { $0.sound.piece == .tomHigh }?.start
            }
            engine.scheduler.updateChords { schedule, _ in
                for passed in schedule.downbeats { bars.updateValue(passed.bar, forKey: passed.sample) }
            }
        }
        // A simulator just booted can lose its sound device, and the click with it. Only with no fill, though: one that comes
        // too soon ends the watching early, and that's a failure.
        if fill == nil, bars.count < 9 { throw XCTSkip("the click stopped after \(bars.count) bars on this host") }
        let start = try XCTUnwrap(fill, "\(bars.count) bars passed, and no fill")
        XCTAssertEqual(bars[start], 2, "it begins on the chords' last bar")
        XCTAssertEqual(bars.keys.sorted().firstIndex(of: start), 8, "the ninth bar")
    }
}
