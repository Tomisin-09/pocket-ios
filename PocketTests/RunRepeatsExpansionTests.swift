import XCTest
@testable import Pocket

/// **A run that rests, played** (ADR 0367 D1 to D3): each of the four recipes comes home and then rests to
/// the bar line, across 4/4, 3/4 and 7/8 and each rhythm, on the bar the exercise gives it; and a run that
/// goes straight on plays as it always did. The rest's arithmetic and the key are in `RunRepeatsTests`.
final class RunRepeatsExpansionTests: XCTestCase {

    private let meters = [4, 3, 7]
    private let resting: [RunRepeats] = [.onBeatOne, .afterABarsRest]

    // MARK: - The ADR's scale (D2)

    /// A natural minor, one octave up and back in eighths: 14 notes going straight on, wrapping off the bar
    /// line; resting, it comes home on A for 15, rests one eighth, and is 2 bars of 4/4.
    func testTheADRsScaleComesHomeAndFillsTwoBars() {
        var scale = ScaleRun(scale: .naturalMinor, rootPitchClass: 9, octaves: 1, notesPerBeat: 2)
        XCTAssertEqual(scale.sequence.count, 14)
        XCTAssertNotEqual(scale.sequence.last, scale.sequence.first, "going straight on, it leaves off home")

        scale.repeats = .onBeatOne
        XCTAssertEqual(scale.sequence.count, 15)
        XCTAssertEqual(scale.sequence.last, scale.sequence.first, "it didn't come home before the rest")
        let drill = scale.expanded(instrument: .guitar, beatsPerBar: 4)
        XCTAssertEqual(drill.noteCount, 16)
        XCTAssertEqual(drill.lengthInBeats, 8, "2 bars of 4/4")
        XCTAssertNil(drill.notes.last ?? nil, "the last slot isn't the rest")
    }

    // MARK: - Every recipe, meter and rhythm (D1, D2)

    func testAPickingRunRestsToTheBarLine() {
        for notesPerBeat in 1...4 {
            for repeats in resting {
                var run = FretboardRun.chromaticWarmup
                run.notesPerBeat = notesPerBeat
                run.repeats = repeats
                assertRests(.run(run), sequence: run.sequence, comesHome: true, repeats: repeats)
            }
        }
    }

    func testAScaleRestsToTheBarLine() {
        for notesPerBeat in 1...4 {
            for repeats in resting {
                var scale = ScaleRun.aMinorPentatonic
                scale.notesPerBeat = notesPerBeat
                scale.repeats = repeats
                assertRests(.scale(scale), sequence: scale.sequence, comesHome: true, repeats: repeats)
            }
        }
    }

    func testAnArpeggioRestsToTheBarLine() {
        for notesPerBeat in 1...4 {
            for repeats in resting {
                var arpeggio = ArpeggioRun.aMinorSeventh
                arpeggio.notesPerBeat = notesPerBeat
                arpeggio.repeats = repeats
                assertRests(.arpeggio(arpeggio), sequence: arpeggio.sequence, comesHome: true, repeats: repeats)
            }
        }
    }

    /// Triads up and back come home to the chord they started on, and the rest belongs to no chord, so the
    /// line over the board names none while it plays. Together's companions keep pace with the slots.
    func testATriadsRunRestsToTheBarLineOnItsHomeChord() {
        for notesPerBeat in 1...4 {
            for repeats in resting {
                for playAs in TriadRun.PlayAs.allCases {
                    let run = TriadRun(tonic: 0, playAs: playAs, notesPerBeat: notesPerBeat, roundTrip: true,
                                       repeats: repeats)
                    let placed = run.placed()
                    XCTAssertEqual(placed.last, placed.first, "the run didn't come home to its first chord")
                    for beatsPerBar in meters {
                        let drill = run.expanded(beatsPerBar: beatsPerBar)
                        let perBar = notesPerBeat * beatsPerBar
                        let played = placed.count * 3
                        let rest = drill.noteCount - played
                        let context = "\(playAs), \(notesPerBeat) a beat, \(beatsPerBar) beats a bar, \(repeats)"
                        XCTAssertEqual(drill.noteCount % perBar, 0, "not whole bars: \(context)")
                        XCTAssertTrue(restRange(repeats, perBar: perBar).contains(rest), "rest of \(rest): \(context)")
                        XCTAssertTrue(drill.notes.suffix(rest).allSatisfy { $0 == nil }, "the rest sounds: \(context)")
                        if rest > 0 { XCTAssertNil(drill.chordIndex(at: drill.noteCount - 1), "a chord: \(context)") }
                        if let companions = drill.companions {
                            XCTAssertEqual(companions.count, drill.noteCount, "companions fell out: \(context)")
                        }
                    }
                }
            }
        }
    }

    // MARK: - What doesn't change (D3)

    /// Going straight on, every recipe plays exactly what it did before Repeats: no rest, the home note left
    /// off, and the same in any bar.
    func testARunThatGoesStraightOnIsTheSameInEveryBar() {
        let contents: [FretboardContent] = [
            .run(.chromaticWarmup), .run(.hammerOnPullOff), .scale(.aMinorPentatonic),
            .scale(.aMinorPentatonicExtended), .arpeggio(.aMinorSeventh), .triads(TriadRun(tonic: 0, roundTrip: true))
        ]
        for content in contents {
            let inFour = content.drill(instrument: .guitar, beatsPerBar: 4)
            XCTAssertFalse(inFour.notes.contains { $0 == nil }, "a rest in \(content)")
            for beatsPerBar in meters {
                XCTAssertEqual(content.drill(instrument: .guitar, beatsPerBar: beatsPerBar), inFour,
                               "\(content) changed with the bar")
            }
        }
        XCTAssertEqual(FretboardRun.chromaticWarmup.sequence.count, 2 * 24 - 2, "the warm-up's home note came back")
    }

    /// A run going one way doesn't gain a note; it only rests.
    func testAOneWayRunOnlyRests() {
        var scale = ScaleRun.aMinorPentatonic
        scale.roundTrip = false
        let notes = scale.sequence
        scale.repeats = .onBeatOne
        XCTAssertEqual(scale.sequence, notes)
        assertRests(.scale(scale), sequence: notes, comesHome: false, repeats: .onBeatOne)
    }

    /// A triad run through a progression is whole bars already, so it never rests, whatever it holds.
    func testATriadsProgressionNeverRests() {
        var run = TriadRun(tonic: 0, source: .progression, progression: TriadRun.defaultProgression)
        let before = run.expanded(beatsPerBar: 3)
        run.repeats = .afterABarsRest
        XCTAssertEqual(run.playedRepeats, .straightOn)
        XCTAssertEqual(run.expanded(beatsPerBar: 3), before)
    }

    // MARK: - The harder shapes (D2)

    /// A climbing run comes home on its last pass only, to that pass's start, then rests. The passes before
    /// it climb on as they did, and the rest keeps the last pass's focus.
    func testAClimbingRunComesHomeOnItsLastPass() throws {
        var run = FretboardRun(fingers: [1, 2, 3, 4], baseFret: 1, fromString: 5, toString: 4, roundTrip: true,
                               notesPerBeat: 2, fretShiftPerPass: 2, passCount: 3)
        let straight = run.sequenceWithPasses
        run.repeats = .onBeatOne
        let resting = run.sequenceWithPasses
        XCTAssertEqual(resting.notes.count, straight.notes.count + 1, "more than the home note was added")
        XCTAssertEqual(Array(resting.notes.dropLast()), straight.notes, "a pass before the last changed")
        // By position: the pass's first note slides in from the pass before, and coming home it's picked.
        let lastPassStart = try XCTUnwrap(resting.passes.firstIndex(of: 2))
        XCTAssertEqual(resting.notes.last?.position, resting.notes[lastPassStart].position,
                       "the last pass didn't come home")
        XCTAssertNil(resting.notes.last?.technique, "the way home slid")
        let drill = run.expanded(instrument: .guitar, beatsPerBar: 4)
        XCTAssertEqual(drill.noteGroups?.count, drill.noteCount)
        XCTAssertEqual(drill.noteGroups?.last, 2, "the rest moved the focus off the last pass")
    }

    /// Restated, the way down plays each string's pattern as written, so the run adds its home note after
    /// the last string to come home. On a single string restated there's no way down, so nothing is added.
    func testARestatedRunComesHomeAfterItsLastString() {
        var run = FretboardRun.hammerOnPullOff
        let straight = run.sequence
        run.repeats = .onBeatOne
        XCTAssertEqual(run.sequence, straight + [straight[0]])

        var oneString = FretboardRun(fingers: [1, 2, 3, 4], baseFret: 5, fromString: 5, toString: 5,
                                     returnStyle: .restate)
        let alone = oneString.sequence
        oneString.repeats = .onBeatOne
        XCTAssertEqual(oneString.sequence, alone)
    }

    /// On bass too: each recipe's four-string run comes home and rests to the bar line.
    func testBassRunsRestToo() {
        var scale = ScaleRun.eMinorPentatonicBass
        scale.repeats = .onBeatOne
        var arpeggio = ArpeggioRun.eMinorSeventhBass
        arpeggio.repeats = .onBeatOne
        var run = FretboardRun.chromaticWarmup
        run.repeats = .onBeatOne
        let openMidi = Instrument.bass.engineOpenMidi
        let sequences: [(FretboardContent, [FretNote])] = [
            (.scale(scale), scale.bassSequence(openMidi: openMidi)),
            (.arpeggio(arpeggio), arpeggio.bassSequence(openMidi: openMidi)),
            (.run(run), run.stringClamped(to: Instrument.bass.stringCount).sequence)
        ]
        for (content, sequence) in sequences {
            XCTAssertEqual(sequence.last, sequence.first, "\(content) didn't come home on bass")
            for beatsPerBar in meters {
                let drill = content.drill(instrument: .bass, beatsPerBar: beatsPerBar)
                XCTAssertEqual(drill.stringCount, 4)
                XCTAssertEqual(drill.noteCount % (content.notesPerBeat * beatsPerBar), 0, "\(content), \(beatsPerBar)")
                XCTAssertEqual(Array(drill.notes.prefix(sequence.count)), sequence.map { Optional($0) })
            }
        }
    }

    // MARK: - The exercise's bar (D9)

    /// An exercise plays its run's rest in the exercise's own bar: the same scale fills 3/4 bars in 3/4.
    func testAnExercisePlaysTheRestInItsOwnBar() throws {
        var scale = ScaleRun(scale: .naturalMinor, rootPitchClass: 9, octaves: 1, notesPerBeat: 2)
        scale.repeats = .onBeatOne
        let exercise = Exercise(name: "Scale", template: .scales)
        exercise.setFretboardContent(.scale(scale))
        exercise.beatsPerBar = 3
        let drill = try XCTUnwrap(exercise.fretboardDrill)
        XCTAssertEqual(drill.noteCount, 18, "15 notes and 3 rests: 3 bars of 3/4 in eighths")
        exercise.beatsPerBar = 4
        XCTAssertEqual(exercise.fretboardDrill?.noteCount, 16)
    }

    // MARK: - Helpers

    /// The slots a rest may take: short of a bar for *On beat 1*, a bar and up to a bar more after a bar's
    /// rest. With the length a whole number of bars, this pins the rest exactly.
    private func restRange(_ repeats: RunRepeats, perBar: Int) -> Range<Int> {
        repeats == .afterABarsRest ? perBar..<(2 * perBar) : 0..<perBar
    }

    /// The content in each meter plays `sequence` and then rests to the bar line, the rest silent, and
    /// `sequence` ends on its home note when it comes back.
    private func assertRests(_ content: FretboardContent, sequence: [FretNote], comesHome: Bool, repeats: RunRepeats,
                             file: StaticString = #filePath, line: UInt = #line) {
        if comesHome { XCTAssertEqual(sequence.last, sequence.first, "it didn't come home", file: file, line: line) }
        for beatsPerBar in meters {
            let drill = content.drill(instrument: .guitar, beatsPerBar: beatsPerBar)
            let perBar = content.notesPerBeat * beatsPerBar
            let rest = drill.noteCount - sequence.count
            let context = "\(content.notesPerBeat) a beat, \(beatsPerBar) beats a bar, \(repeats)"
            XCTAssertEqual(drill.noteCount % perBar, 0, "not whole bars: \(context)", file: file, line: line)
            XCTAssertTrue(restRange(repeats, perBar: perBar).contains(rest), "rest of \(rest): \(context)",
                          file: file, line: line)
            XCTAssertEqual(Array(drill.notes.prefix(sequence.count)), sequence.map { Optional($0) },
                           "the notes before the rest changed: \(context)", file: file, line: line)
            XCTAssertTrue(drill.notes.suffix(rest).allSatisfy { $0 == nil }, "the rest sounds: \(context)",
                          file: file, line: line)
        }
    }
}
