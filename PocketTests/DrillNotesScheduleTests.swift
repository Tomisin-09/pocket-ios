import XCTest
@testable import Pocket

/// When a drill's notes sound under its run (ADR 0416): from the first beat after the count-in, each until the next, coming
/// in where the drill has got to, damped when they stop, and never late; the same notes Hear plays; and on the audio
/// thread, on their samples. The toy clock runs at 1 000 frames a second, a beat every 120 frames from frame 1 000.
final class DrillNotesScheduleTests: XCTestCase {

    private let rate = 1_000.0
    private let open = DrumSchedule.Reach(rendered: 0, margin: 0)
    private var letGo: Int64 { Int64(GuitarStrumming.restrikeSeconds * rate) }

    private func note(_ string: Int, _ fret: Int) -> FretNote { FretNote(string: string, fret: fret) }

    /// Four quarters: two on the low E, two on the A.
    private func quarters() throws -> DrillLine {
        let notes = [note(5, 0), note(5, 2), note(4, 0), note(4, 2)]
        return try XCTUnwrap(DrillLine(FretboardDrill(notesPerBeat: 1, notes: notes)))
    }

    private func schedule(_ line: DrillLine?, isOn: Bool = true, ready: Bool = true) -> DrillNotesSchedule {
        DrillNotesSchedule(sampleRate: rate, line: line, isOn: isOn, ready: ready)
    }

    /// The beats numbered `range`, four to a bar, the first `countIn` of them a count-in's.
    private func beats(_ range: Range<Int>, countIn: Int = 0) -> [MetronomeTimeline.Beat] {
        range.map { beat in
            let sample = Int64(1_000 + beat * 120)
            return MetronomeTimeline.Beat(sample: sample, indexInBar: beat % 4, beatsPerBar: 4, andSample: sample + 60,
                                          countsIn: beat < countIn, framesPerBeat: 120)
        }
    }

    /// Each note as when it starts, its MIDI and when it's let go.
    private func played(_ schedule: DrillNotesSchedule) -> [[Int64]] {
        schedule.notes.sorted { $0.start < $1.start }.map { [$0.start, Int64($0.midi), $0.end] }
    }

    // MARK: - From the first beat after the count-in (D2)

    func testTheDrillBeginsOnTheFirstBeatAfterTheCountIn() throws {
        var notes = schedule(try quarters())
        notes.pass(beats: beats(0..<4, countIn: 4), reach: open)
        XCTAssertTrue(notes.notes.isEmpty, "it played the count-in")
        notes.pass(beats: beats(4..<9, countIn: 4), reach: open)
        XCTAssertEqual(played(notes), [[1_480, 40, 1_600], [1_600, 42, 1_720], [1_720, 45, 1_840], [1_840, 47, 1_960],
                                       [1_960, 40, .max]], "each until the next, then round again")
        XCTAssertEqual(Set(notes.notes.dropLast().map(\.damp)), [letGo])
    }

    func testATieHoldsTheNoteOnAndARestLetsItGo() throws {
        var tie = note(3, 2)
        tie.tied = true
        let line = try XCTUnwrap(DrillLine(FretboardDrill(notesPerBeat: 1, notes: [note(3, 2), tie, nil, note(2, 4)])))
        var notes = schedule(line)
        notes.pass(beats: beats(0..<4), reach: open)
        XCTAssertEqual(played(notes), [[1_000, 52, 1_240], [1_360, 59, .max]])
    }

    /// Strings picked together share one note's level, each a few milliseconds after the last, and a string struck again
    /// sounds until its own turn.
    func testAChordIsStrummedAndSharesOneNotesLevel() throws {
        var together = FretboardDrill(notesPerBeat: 1, notes: [note(2, 0), note(2, 2)])
        together.companions = [[note(0, 0), note(1, 0)], []]
        var notes = schedule(try XCTUnwrap(DrillLine(together)))
        notes.pass(beats: beats(0..<3), reach: open)
        XCTAssertEqual(played(notes), [[1_000, 55, 1_120], [1_011, 59, 1_120], [1_022, 64, 1_120], [1_120, 57, 1_240],
                                       [1_240, 55, .max], [1_251, 59, .max], [1_262, 64, .max]])
        XCTAssertEqual(notes.notes[0].share, Float((1.0 / 3).squareRoot()), accuracy: 1e-6)
        XCTAssertEqual(notes.notes[3].share, 1)
    }

    // MARK: - Coming in, and going

    /// Turned on part-way through, or with their recordings late, they come in at a downbeat, on the note the board is on.
    func testNotesTurnedOnComeInAtTheNextDownbeatWhereTheDrillHasGotTo() throws {
        let five = try XCTUnwrap(DrillLine(FretboardDrill(notesPerBeat: 1, notes: (0..<5).map { note(5, $0) })))
        for late in [false, true] {
            var notes = schedule(five, isOn: late, ready: !late)
            notes.pass(beats: beats(0..<6), reach: open)
            XCTAssertTrue(notes.notes.isEmpty)
            if late {
                notes.becomeReady(with: GuitarBank.make([], sampleRate: rate))
            } else {
                notes.setOn(true, reach: open)
            }
            notes.pass(beats: beats(6..<10), reach: open)
            // Beat 8 is the next downbeat, and five notes a pass puts the board on its fourth.
            XCTAssertEqual(played(notes).map { $0[1] }, [43, 44], late ? "loaded late" : "turned on")
            XCTAssertEqual(notes.notes.first?.start, 1_960)
        }
    }

    func testTurnedOffTheNotesAreDampedAndNoneAreLeftToCome() throws {
        let line = try XCTUnwrap(DrillLine(FretboardDrill(notesPerBeat: 4, notes: (0..<8).map { note(5, $0) })))
        for stopped in [false, true] {
            var notes = schedule(line)
            notes.pass(beats: beats(0..<2), reach: open)
            let version = notes.version
            let reach = DrumSchedule.Reach(rendered: 1_100, margin: 10)
            if stopped { notes.finish(reach: reach) } else { notes.setOn(false, reach: reach) }
            XCTAssertNotEqual(notes.version, version, "the audio thread wasn't told")
            XCTAssertEqual(notes.notes.map(\.start).max(), 1_090, "a note was left to come")
            XCTAssertEqual(notes.notes.last?.end, 1_110)
            XCTAssertEqual(notes.notes.last?.damp, Int64(GuitarStrumming.handStopSeconds * rate))
            notes.pass(beats: beats(2..<6), reach: DrumSchedule.Reach(rendered: 1_400, margin: 10))
            XCTAssertTrue(notes.notes.isEmpty, "it played on")
            XCTAssertEqual(notes.finished, stopped)
        }
    }

    /// *Edit shape*, or a change of instrument: the next downbeat takes it, in the place the board has got to.
    func testAChangedDrillWaitsForTheNextDownbeat() throws {
        var notes = schedule(try quarters())
        notes.pass(beats: beats(0..<2), reach: open)
        let highE = FretboardDrill(notesPerBeat: 1, notes: (0..<8).map { note(0, $0) })
        notes.change(to: try XCTUnwrap(DrillLine(highE)))
        notes.pass(beats: beats(2..<5), reach: open)
        XCTAssertEqual(played(notes).map { $0[1] }, [40, 42, 45, 47, 68], "the old drill to the bar's end, then this")
        notes.change(to: nil)
        notes.pass(beats: beats(5..<9), reach: open)
        XCTAssertEqual(notes.notes.last?.start, 1_840, "a drill with nothing to play was played")
    }

    /// Late, a note would land on the one after it. It's left out, and what was sounding is still let go.
    func testANoteTheAudioThreadHasPassedIsLeftOutAndCounted() throws {
        var notes = schedule(try quarters())
        notes.pass(beats: beats(0..<1), reach: open)
        notes.pass(beats: beats(1..<2), reach: DrumSchedule.Reach(rendered: 1_120, margin: 5))
        XCTAssertEqual(played(notes), [[1_000, 40, 1_125]])
        XCTAssertEqual(notes.missedNotes, 1)
        XCTAssertEqual(notes.placedNotes, 1)
    }

    /// Notes that have died away are let go, so a long run holds no more of them than are sounding.
    func testNotesThatHaveDiedAwayAreLetGo() throws {
        var notes = schedule(try quarters())
        for beat in 0..<200 {
            notes.pass(beats: beats(beat..<(beat + 1)),
                       reach: DrumSchedule.Reach(rendered: Int64(1_000 + beat * 120 - 50), margin: 10))
        }
        XCTAssertLessThanOrEqual(notes.notes.count, 3)
        XCTAssertEqual(notes.placedNotes, 200)
    }

    // MARK: - What Hear plays

    /// One pass of a run plays the notes Hear plays, for as long: the same drill, read by both. The pass ends in Hear with
    /// every string let go together. A run goes round, and picks some of them again, a few milliseconds apart.
    func testARunPlaysTheNotesHearDoes() throws {
        let rate = 44_100.0
        for (name, drill) in [
            ("a scale", ScaleRun.aMinorPentatonic.expanded(instrument: .guitar, beatsPerBar: 4)),
            ("triads", TriadRun(tonic: 0, playAs: .broken).expanded(beatsPerBar: 4)),
            ("triads together", TriadRun(tonic: 0, playAs: .together).expanded(beatsPerBar: 4)),
            ("a drawn drill", FretboardDrill(notesPerBeat: 2, notes: [note(5, 3), nil, note(4, 3), note(4, 5)],
                                             lengths: [12, 6, 3, 15]))
        ] {
            var timeline = MetronomeTimeline(sampleRate: rate, bpm: 100, grid: .standard)
            let fill = timeline.fillBars(renderSample: 0, horizonFrames: Int64(60 * rate), leadFrames: 0)
            var run = DrillNotesSchedule(sampleRate: rate, line: DrillLine(drill), isOn: true, ready: true)
            run.pass(beats: fill.beats, reach: open)
            var hear = QuizGuitarScore(sampleRate: rate)
            hear.place(GuitarPhrase.drill(drill, bpm: 100), at: 0)
            // Hear comes home on a last note; a run goes round instead.
            let pass = Int64(drill.lengthInBeats * 0.6 * rate) - 10
            let once = hear.notes.filter { $0.start < pass }
            XCTAssertGreaterThan(once.count, 2, name)
            for (played, heard) in zip(run.notes, once) {
                XCTAssertEqual([played.string, played.midi], [heard.string, heard.midi], name)
                XCTAssertEqual(played.start, heard.start, accuracy: 2, name)
                if heard.end < pass { XCTAssertEqual(played.end, heard.end, accuracy: 2, name) }
                XCTAssertEqual(played.damp, heard.damp, name)
                XCTAssertEqual(played.share, heard.share, name)
            }
        }
    }

    // MARK: - The whole path

    /// Through the timeline, the feed and the renderer, at 120 BPM: silence before the first beat, a note on its sample,
    /// damped as the next is picked, and nothing missed over a minute with the tempo changing under it.
    func testNotesReachTheOutputOnTheirSamples() throws {
        let rate = 44_100.0, held = [Float](repeating: 0.5, count: 60_000)
        let given = GuitarBank.recorded.map { GuitarBank.Given(midi: $0, values: held) }
        let bank = GuitarBank.make(given, sampleRate: rate)
        var timeline = MetronomeTimeline(sampleRate: rate, bpm: 120, grid: .standard)
        let renderer = NoteRenderer()
        var feed = DrillNotesFeed()
        feed.begin(DrillNotesSchedule(sampleRate: rate, line: try quarters(), isOn: true, ready: true), bank: bank,
                   renderer: renderer)
        var out = [Float](repeating: 0, count: 60 * 44_100)
        for slice in 0..<(out.count / 441) {
            let from = slice * 441
            if slice == 1_000 { timeline.setTempo(180) }
            let fill = timeline.fillBars(renderSample: Int64(from), horizonFrames: 4_410, leadFrames: 2_646)
            feed.fill(renderer: renderer, render: Int64(from), offset: 0, beats: fill.beats)
            out.withUnsafeMutableBufferPointer { buffer in
                guard let base = buffer.baseAddress else { return }
                _ = renderer.render(nodeSample: Int64(from), count: 441, into: base + from)
            }
        }
        let level = { (midi: Int) in 0.5 * QuizGuitarScore.level(recording: midi) }
        XCTAssertEqual(out[2_645], 0, "silent before the first beat")
        XCTAssertEqual(out[2_646], level(40), accuracy: 1e-5, "the low E on its sample")
        XCTAssertEqual(out[2_646 + 22_049], level(40), accuracy: 1e-5, "and until the next")
        XCTAssertEqual(out[2_646 + 22_050 + 1_200], level(43), accuracy: 1e-5, "the next alone, the first died away")
        XCTAssertEqual(feed.schedule?.missedNotes, 0)
        XCTAssertGreaterThan(try XCTUnwrap(feed.schedule?.placedNotes), 150)
        XCTAssertLessThan(feed.keptStates, 10, "old sets of notes are let go")
    }
}
