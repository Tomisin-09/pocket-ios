import XCTest
@testable import Pocket

/// **A drill's notes when the tempo changes part-way through a beat** (ADR 0416 D7). The trainer steps just after it hears a
/// downbeat, with that beat's notes already placed, so they move with the clicks they fall on.
final class DrillNotesTempoTests: XCTestCase {

    private let rate = 44_100.0

    /// Eight sixteenths.
    private func sixteenths() throws -> DrillLine {
        try XCTUnwrap(DrillLine(FretboardDrill(notesPerBeat: 4, notes: (0..<8).map { FretNote(string: 5, fret: $0) })))
    }

    private func click(_ ticks: Int, swing: Double) -> ClickGrid {
        ClickGrid(ticksPerBeat: ticks, beatLevels: [.accent, .beat, .beat, .beat], swing: swing)
    }

    // MARK: - What the click says

    /// Whatever the click plays, swung or not, what the timeline says moved is where its ticks land, and nothing it had
    /// queued moves.
    func testTheTimelineSaysWhereItsClicksWent() throws {
        for ticks in 1...4 {
            for swing in [0.5, 0.66] {
                for bpm in [60, 171] {
                    let name = "\(ticks) to a beat, swung \(swing), to \(bpm)"
                    var timeline = MetronomeTimeline(sampleRate: rate, bpm: 100, grid: click(ticks, swing: swing))
                    let queued = timeline.fill(renderSample: 0, horizonFrames: 45_000, leadFrames: 1_000)
                    var asItWas = timeline
                    let before = asItWas.fill(renderSample: 0, horizonFrames: 300_000, leadFrames: 1_000)
                    let change = try XCTUnwrap(timeline.setTempo(bpm), name)
                    let after = timeline.fill(renderSample: 0, horizonFrames: 300_000, leadFrames: 1_000)
                    XCTAssertGreaterThan(min(before.count, after.count), 4, name)
                    for (old, new) in zip(before, after) {
                        XCTAssertEqual(change.moved(old.sampleTime), new.sampleTime, accuracy: 2, name)
                    }
                    XCTAssertEqual(queued.map { change.moved($0.sampleTime) }, queued.map(\.sampleTime), name)
                }
            }
        }
        var untouched = MetronomeTimeline(sampleRate: rate, bpm: 100, grid: .standard)
        XCTAssertNil(untouched.setTempo(120), "nothing is queued, so nothing moved")
    }

    // MARK: - Through a trainer's steps

    /// Sixteenths over a click in sixteenths, stepped as the engine steps them: a bar at 85, four at 100, one at 106, then
    /// 94, each once its downbeat is heard. Every note sounds on its click, straight and swung.
    func testEveryNoteSoundsOnItsClickThroughATrainersSteps() throws {
        let steps = [4: 100, 20: 106, 24: 94]
        for swing in [0.5, 0.66] {
            var timeline = MetronomeTimeline(sampleRate: rate, bpm: 85, grid: click(4, swing: swing))
            let renderer = NoteRenderer(), bank = GuitarBank.make([], sampleRate: rate)
            var feed = DrillNotesFeed()
            feed.begin(DrillNotesSchedule(sampleRate: rate, line: try sixteenths(), isOn: true, ready: true),
                       bank: bank, renderer: renderer)
            var clicks: [Int64] = [], sounded: [Int64] = [], beat = -1, stepped = 0
            var slice = [Float](repeating: 0, count: 441)
            for from in stride(from: Int64(0), to: Int64(18 * rate), by: 441) {
                let fill = timeline.fillBars(renderSample: from, horizonFrames: 4_410, leadFrames: 2_646)
                clicks += fill.clicks.map(\.sampleTime)
                feed.fill(renderer: renderer, render: from, offset: 0, beats: fill.beats)
                if let heard = timeline.heard(renderSample: from, latencyFrames: 529), heard.beat != beat {
                    beat = heard.beat
                    if let change = steps[beat].flatMap({ timeline.setTempo($0) }) {
                        feed.update(renderer: renderer, render: from) { $0.retime(change, reach: $1) }
                        stepped += 1
                    }
                }
                slice.withUnsafeMutableBufferPointer { buffer in
                    guard let base = buffer.baseAddress else { return }
                    _ = renderer.render(nodeSample: from, count: 441, into: base)
                }
                sounded += (feed.schedule?.notes ?? []).map(\.start).filter { $0 >= from && $0 < from + 441 }
            }
            XCTAssertEqual(stepped, 3)
            XCTAssertGreaterThan(sounded.count, 100)
            for (index, (note, tick)) in zip(sounded.sorted(), clicks).enumerated() {
                XCTAssertEqual(note, tick, accuracy: 2, "sixteenth \(index), swung \(swing)")
            }
            XCTAssertEqual(feed.schedule?.missedNotes, 0)
        }
    }

    // MARK: - A beat already under way

    /// A beat of sixteenths from sample 1 000, 120 frames long, as each note's start, and where it's let go.
    private func aBeat() throws -> DrillNotesSchedule {
        var schedule = DrillNotesSchedule(sampleRate: 1_000, line: try sixteenths(), isOn: true, ready: true)
        schedule.pass(beats: [MetronomeTimeline.Beat(sample: 1_000, indexInBar: 0, beatsPerBar: 4, andSample: 1_060,
                                                     framesPerBeat: 120)],
                      reach: DrumSchedule.Reach(rendered: 0, margin: 0))
        XCTAssertEqual(spans(schedule), [[1_000, 1_030], [1_030, 1_060], [1_060, 1_090], [1_090, .max]])
        return schedule
    }

    private func spans(_ schedule: DrillNotesSchedule) -> [[Int64]] { schedule.notes.map { [$0.start, $0.end] } }

    /// Slower, the notes to come move out and the one sounding is held on to meet them. What's level with a queued click
    /// stays with it.
    func testNotesStillToComeMoveAndTheOneSoundingMeetsThem() throws {
        let reach = DrumSchedule.Reach(rendered: 1_005, margin: 5)
        var slower = try aBeat()
        let version = slower.version
        slower.retime(MetronomeTimeline.Retiming(anchor: 1_000, queuedThrough: 1_000, ratio: 2), reach: reach)
        XCTAssertEqual(spans(slower), [[1_000, 1_060], [1_060, 1_120], [1_120, 1_180], [1_180, .max]])
        XCTAssertNotEqual(slower.version, version, "the audio thread wasn't told")

        var second = try aBeat()
        second.retime(MetronomeTimeline.Retiming(anchor: 1_030, queuedThrough: 1_030, ratio: 2), reach: reach)
        XCTAssertEqual(spans(second), [[1_000, 1_030], [1_030, 1_090], [1_090, 1_150], [1_150, .max]])
    }

    /// Much faster, late in the beat: the note that should be sounding begins at once, and one that would be over is left out.
    func testWhatWouldBeOverIsLeftOut() throws {
        var schedule = try aBeat()
        schedule.retime(MetronomeTimeline.Retiming(anchor: 1_000, queuedThrough: 1_000, ratio: 0.25),
                        reach: DrumSchedule.Reach(rendered: 1_010, margin: 8))
        XCTAssertEqual(spans(schedule), [[1_000, 1_018], [1_018, 1_023], [1_023, .max]])
        XCTAssertEqual(schedule.missedNotes, 1)
        XCTAssertEqual(schedule.placedNotes, 3)
    }
}
