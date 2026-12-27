import XCTest
@testable import Pocket

/// A drill's notes from the guitar as it ships, through the whole path (ADR 0416): how loud they come in beside the
/// chords they play with, both faders level, whatever the drill and the tempo.
final class DrillNotesRenderTests: XCTestCase {

    private let rate = 44_100.0

    /// Play `schedule` at `bpm` for `seconds`, before its fader: the timeline filled every 441 frames with a 100 ms
    /// look-ahead, as the scheduler does, and the renderer asked for 441 at a time.
    private func play<Schedule: PlayedNotes>(_ schedule: Schedule, bank: Schedule.Bank, bpm: Int,
                                             seconds: Double) -> [Float] {
        var timeline = MetronomeTimeline(sampleRate: rate, bpm: bpm, grid: .standard)
        let renderer = NoteRenderer()
        var feed = NotesFeed<Schedule>()
        feed.begin(schedule, bank: bank, renderer: renderer)
        var out = [Float](repeating: 0, count: Int(seconds * rate) / 441 * 441)
        for from in stride(from: 0, to: out.count, by: 441) {
            let fill = timeline.fillBars(renderSample: Int64(from), horizonFrames: 4_410, leadFrames: 2_646)
            feed.fill(renderer: renderer, render: Int64(from), offset: 0, beats: fill.beats)
            out.withUnsafeMutableBufferPointer { buffer in
                guard let base = buffer.baseAddress else { return }
                _ = renderer.render(nodeSample: Int64(from), count: 441, into: base + from)
            }
        }
        return out
    }

    /// The part being practised is heard over its chords, and doesn't drown them: 1 to 6 dB up as measured, least for a scale at
    /// 60 and most for triads at 160, where the notes come closest together.
    func testADrillsNotesComeInOverItsChordsWithTheFadersLevel() throws {
        let guitar = try XCTUnwrap(GuitarBank.load())
        var loop = ChordLoop.standard(key: 7)
        loop.sound = .guitar
        let chords = DrumRenderTests.loudness(
            play(ChordSchedule(sampleRate: rate, loop: loop, chordsOn: true, ready: true),
                 bank: ChordsBank(keys: nil, guitar: guitar), bpm: 90, seconds: 22), rate: rate)
        XCTAssertEqual(NotesSettings.defaultLevel, ChordsSettings.defaultLevel, "the faders don't start level")

        for (name, drill) in [
            ("a scale", ScaleRun.aMinorPentatonic.expanded(instrument: .guitar, beatsPerBar: 4)),
            ("triads one note at a time", TriadRun(tonic: 0, playAs: .broken).expanded(beatsPerBar: 4)),
            ("triads together", TriadRun(tonic: 0, playAs: .together).expanded(beatsPerBar: 4))
        ] {
            for bpm in [60, 90, 160] {
                let schedule = DrillNotesSchedule(sampleRate: rate, line: DrillLine(drill), isOn: true, ready: true)
                let notes = DrumRenderTests.loudness(play(schedule, bank: guitar, bpm: bpm, seconds: 16), rate: rate)
                let over = notes - chords
                XCTAssertTrue((0...7).contains(over), "\(name) at \(bpm) BPM is \(over) dB from the chords")
            }
        }
    }
}
