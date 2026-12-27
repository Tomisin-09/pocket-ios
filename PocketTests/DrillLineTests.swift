import XCTest
@testable import Pocket

/// A drill's notes as its run plays them (ADR 0416): each slot where the board lights it, however long the run plays;
/// what's picked, held and let go, read as Hear reads it; and where the click's swing puts a note.
final class DrillLineTests: XCTestCase {

    private func note(_ string: Int, _ fret: Int) -> FretNote { FretNote(string: string, fret: fret) }

    private func spots(_ line: DrillLine) -> [[NeckSpot]] { line.steps.map(\.picks) }

    /// Drills of every kind the board plays: a scale, one going round part-way through a beat, a picking run, triads a note
    /// at a time and together, and a drawn one with a length for each note.
    private var drills: [(name: String, drill: FretboardDrill)] {
        let notes = [note(5, 3), note(5, 5), note(4, 3), note(4, 5), note(3, 3)]
        return [
            ("a scale", ScaleRun.aMinorPentatonic.expanded(instrument: .guitar, beatsPerBar: 4)),
            ("five in eighths", FretboardDrill(notesPerBeat: 2, notes: notes)),
            ("five in sixteenths", FretboardDrill(notesPerBeat: 4, notes: notes)),
            ("a picking run", FretboardRun.chromaticWarmup.expanded(beatsPerBar: 4)),
            ("triads", TriadRun(tonic: 0, playAs: .broken, roundTrip: true).expanded(beatsPerBar: 4)),
            ("triads together", TriadRun(tonic: 0, playAs: .together).expanded(beatsPerBar: 4)),
            ("a drawn drill", FretboardDrill(notesPerBeat: 2, notes: notes, lengths: [12, 6, 4, 8, 3]))
        ]
    }

    /// The board and the sound come from one drill by two roads, so they're held to each other: whatever slot begins in a
    /// beat, the board lights it as it begins, for ten times through and more.
    func testEachNoteSoundsAsTheBoardLightsIt() throws {
        for (name, drill) in drills {
            let line = try XCTUnwrap(DrillLine(drill), name)
            XCTAssertEqual(line.steps.count, drill.noteCount, name)
            var heard: [Int] = []
            for beat in 0..<(10 * Int(drill.lengthInBeats.rounded(.up)) + 1) {
                for placed in line.steps(inBeat: beat) {
                    let begins = Double(beat) + Double(placed.part) / Double(line.partsPerBeat)
                    let lit = try XCTUnwrap(drill.activeNoteIndex(atBeat: begins + 1e-6), name)
                    XCTAssertEqual(line.steps[lit], placed.step, "\(name), \(begins) beats in")
                    heard.append(lit)
                }
            }
            XCTAssertGreaterThan(heard.count, 9 * drill.noteCount, name)
            XCTAssertEqual(heard, heard.indices.map { $0 % drill.noteCount }, "\(name) lost its place")
        }
    }

    /// Three eighths go round on the second half of a beat.
    func testADrillThatEndsPartWayThroughABeatBeginsAgainThere() throws {
        let three = FretboardDrill(notesPerBeat: 2, notes: [note(5, 1), note(5, 2), note(5, 3)])
        let line = try XCTUnwrap(DrillLine(three))
        let frets = { (beat: Int) in line.steps(inBeat: beat).map { [$0.part, $0.step.picks[0].fret] } }
        XCTAssertEqual(frets(0), [[0, 1], [1, 2]])
        XCTAssertEqual(frets(1), [[0, 3], [1, 1]])
        XCTAssertEqual(frets(2), [[0, 2], [1, 3]])
        XCTAssertEqual(frets(3), [[0, 1], [1, 2]])
        XCTAssertTrue(line.steps(inBeat: -1).isEmpty)
    }

    func testATieHoldsARestLetsGoAndABendSoundsWhereItLands() throws {
        var tie = note(3, 2), bent = note(1, 7)
        tie.tied = true
        bent.bend = 2
        let line = try XCTUnwrap(DrillLine(FretboardDrill(notesPerBeat: 1, notes: [note(3, 2), tie, nil, bent, tie])))
        XCTAssertEqual(line.steps.map(\.holds), [false, true, false, false, false], "a tie to another note is picked")
        XCTAssertEqual(spots(line), [[NeckSpot(string: 3, fret: 2)], [], [], [NeckSpot(string: 1, fret: 9)],
                                     [NeckSpot(string: 3, fret: 2)]])
    }

    /// A chord's notes are strummed down, the lowest string first.
    func testAChordPlayedTogetherIsStrummedFromItsLowestString() throws {
        let line = try XCTUnwrap(DrillLine(TriadRun(tonic: 0, playAs: .together).expanded(beatsPerBar: 4)))
        let chord = try XCTUnwrap(line.steps.first { $0.picks.count == 3 }, "no chord in it")
        XCTAssertEqual(chord.picks.map(\.string), chord.picks.map(\.string).sorted(by: >))
    }

    /// The guitar is the only instrument recorded, and a drill of rests has nothing to play.
    func testABassDrillAndAnEmptyOneHaveNoLine() {
        XCTAssertNil(DrillLine(ScaleRun.eMinorPentatonicBass.expanded(instrument: .bass, beatsPerBar: 4)))
        XCTAssertNil(DrillLine(.emptyBar(beatsPerBar: 4)))
        XCTAssertNil(DrillLine(FretboardDrill(notesPerBeat: 1, notes: [])))
    }

    // MARK: - Swing (D3)

    /// A drill in halves and quarters of a beat goes with the click's swing, and one with a triplet in it doesn't.
    func testWhichDrillsTakeTheClicksSwing() {
        let takes = { (perBeat: Int) in FretboardDrill(notesPerBeat: perBeat, notes: [self.note(5, 3)]).takesSwing }
        XCTAssertEqual([1, 2, 3, 4, 6].map(takes), [true, true, false, true, false])
        let drawn = { (lengths: [Int]) in
            FretboardDrill(notesPerBeat: 2, notes: lengths.map { _ in self.note(5, 3) }, lengths: lengths).takesSwing
        }
        XCTAssertTrue(drawn([12, 6, 3, 3]))
        XCTAssertFalse(drawn([12, 4, 4, 4]))
    }

    /// In eighths over a click in swung eighths, and in sixteenths over swung sixteenths, each note falls on its click.
    func testNotesFallOnASwungClicksOwnTicks() throws {
        for ticks in [2, 4] {
            let grid = ClickGrid(ticksPerBeat: ticks, beatLevels: [.accent, .beat, .beat, .beat], swing: 0.62)
            var timeline = MetronomeTimeline(sampleRate: 44_100, bpm: 90, grid: grid)
            let fill = timeline.fillBars(renderSample: 0, horizonFrames: 4 * 29_400, leadFrames: 100)
            let notes = fill.beats.flatMap { beat in
                (0..<ticks).map { beat.sample(ofPart: $0, of: ticks, swung: true) }
            }
            let clicks = fill.clicks.map(\.sampleTime)
            XCTAssertGreaterThan(clicks.count, 3 * ticks)
            for (note, click) in zip(notes, clicks) { XCTAssertEqual(note, click, accuracy: 1, "\(ticks) to a beat") }
        }
    }

    /// A triplet stays in thirds whatever the click does, and a straight click moves nothing.
    func testAThirdIsAThirdAndAStraightClickMovesNothing() throws {
        let swung = MetronomeTimeline.Beat(sample: 1_000, indexInBar: 0, beatsPerBar: 4, andSample: 1_080,
                                           framesPerBeat: 120, ticksPerBeat: 2, swing: 2.0 / 3)
        XCTAssertEqual((0..<3).map { swung.sample(ofPart: $0, of: 3, swung: false) }, [1_000, 1_040, 1_080])
        XCTAssertEqual((0..<4).map { swung.sample(ofPart: $0, of: 4, swung: true) }, [1_000, 1_040, 1_080, 1_100])
        let straight = MetronomeTimeline.Beat(sample: 1_000, indexInBar: 0, beatsPerBar: 4, andSample: 1_060,
                                              framesPerBeat: 120, ticksPerBeat: 2)
        XCTAssertEqual((0..<4).map { straight.sample(ofPart: $0, of: 4, swung: true) }, [1_000, 1_030, 1_060, 1_090])
    }
}

/// Where a run has got to, for the board that lights it (ADR 0416 D2, D3): from the first beat after the count-in, and with
/// the click's swing. That a pause sets it back is `DrillNotesLiveTests`'s.
final class RunWalkTests: XCTestCase {

    private let start = Date(timeIntervalSinceReferenceDate: 1_000)

    private func heard(_ beat: Int) -> MetronomeTimeline.Heard {
        MetronomeTimeline.Heard(beat: beat, beatInBar: beat % 4, drillBar: nil, tickInBeat: 0, bar: beat / 4,
                                beatsPerBar: 4)
    }

    /// Nothing through the count-in; the drill's first beat is the one the count-in counts to.
    func testTheDrillBeginsWhereTheCountInEnds() throws {
        var walk = RunWalk()
        for beat in -1..<4 {
            walk.hear(beat, at: start)
            XCTAssertNil(walk.position(at: start, from: 4, bpm: 60), "beat \(beat) of the count-in")
        }
        walk.hear(4, at: start)
        XCTAssertEqual(try XCTUnwrap(walk.position(at: start + 0.25, from: 4, bpm: 60)), 0.25, accuracy: 1e-9)
        walk.hear(9, at: start)
        XCTAssertEqual(try XCTUnwrap(walk.position(at: start, from: 4, bpm: 60)), 5, accuracy: 1e-9)
    }

    /// The engine reads the beat on the main thread. Held up as the drill begins, it may read the second first, and the drill
    /// is still a beat in by then: it used to start there, and stay a beat behind its notes for the whole run.
    func testABeatNeverReadDoesntMoveTheDrill() throws {
        var stage = MetronomeStage(originBeat: 4), walk = RunWalk()
        stage.hear(heard(3), chord: nil, countingIn: true)
        stage.hear(heard(5), chord: nil, countingIn: false)
        walk.hear(5, at: start)
        XCTAssertEqual(try XCTUnwrap(walk.position(at: start, from: stage.originBeat, bpm: 60)), 1, accuracy: 1e-9)
    }

    /// Between two beats it goes by the clock at the tempo, and waits at the next.
    func testItMovesWithinABeatAtTheTempoAndNeverPastTheNext() throws {
        var walk = RunWalk()
        walk.hear(3, at: start)
        XCTAssertEqual(try XCTUnwrap(walk.position(at: start + 0.25, from: 0, bpm: 120)), 3.5, accuracy: 1e-9)
        XCTAssertEqual(try XCTUnwrap(walk.position(at: start + 9, from: 0, bpm: 120)), 4, accuracy: 1e-9)
        XCTAssertEqual(try XCTUnwrap(walk.position(at: start - 1, from: 0, bpm: 120)), 3, accuracy: 1e-9)
    }

    /// The board lights a note as it sounds: read back, each quarter of a swung beat is the quarter it was written at.
    func testASwungNoteIsLitAsItSounds() throws {
        let levels: [ClickLevel?] = [.accent, .beat, .beat, .beat]
        var walk = RunWalk()
        walk.hear(2, at: start)
        for ticks in [2, 4] {
            for swing in Swing.allCases {
                let grid = ClickGrid(ticksPerBeat: ticks, beatLevels: levels, swing: swing.ratio)
                var clicks = MetronomeTimeline(sampleRate: 48_000, bpm: 60, grid: grid)
                let beat = clicks.fillBars(renderSample: 0, horizonFrames: 9_600, leadFrames: 0).beats[0]
                for quarter in 0..<4 {
                    let sounds = Double(beat.sample(ofPart: quarter, of: 4, swung: true) - beat.sample) / 48_000
                    let lit = try XCTUnwrap(walk.position(at: start + sounds, from: 0, bpm: 60, swing: grid))
                    XCTAssertEqual(lit, 2 + Double(quarter) / 4, accuracy: 1e-4,
                                   "\(swing.label), \(ticks) to a beat, quarter \(quarter)")
                }
            }
        }
        let straight = try XCTUnwrap(walk.position(at: start + 0.3, from: 0, bpm: 60, swing: .standard))
        XCTAssertEqual(straight, 2.3, accuracy: 1e-9, "a straight click moved it")
    }
}
