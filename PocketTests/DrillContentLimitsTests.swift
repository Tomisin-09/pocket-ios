import XCTest
@testable import Pocket

/// A drill's own content held to its editors' ranges (ADR 0356 D7): what an editor makes passes through
/// unchanged, and what no editor makes is held, read through the accessors every screen reads.
///
/// The hostile cases are written as JSON, the way a file or an archive carries them, so they go
/// through the real decoders. `DrillContentFuzzTests` throws many more at the same doors.
///
/// Each hostile test stops at its first failure (`continueAfterFailure`): what an unheld value does next
/// is loop or trap, and a test that hangs is no use as a test. Set per test, not in `setUp`: CI's
/// toolchain refuses that override in a main-actor class.
@MainActor
final class DrillContentLimitsTests: XCTestCase {

    private typealias Limits = DrillContentLimits

    // MARK: - What an editor makes passes through

    func testEveryStarterRunAndPresetIsUnchanged() {
        var bent = FretNote(string: 2, fret: 7)
        bent.bend = 2
        let drawn = FretboardDrill(notesPerBeat: 4, notes: [bent, nil, FretNote(string: 3, fret: 0)],
                                   stringCount: 4, rootPitchClass: 9, lengths: [6, 3, 3])
        let triads = TriadRun(tonic: 9, isMinor: true, source: .progression,
                              progression: TriadRun.Progression(name: "Long", steps: [
                                  ProgressionStep(0, .minor, bars: ProgressionDraft.maxBars),
                                  ProgressionStep(5, .major, bars: 1)
                              ]))
        let contents: [FretboardContent] = ExerciseTemplate.allCases.compactMap(\.defaultFretboardContent) + [
            .run(.chromaticWarmup), .run(.hammerOnPullOff),
            .run(FretboardRun(fingers: [4, 3, 2, 1], baseFret: 15, fromString: 5, toString: 0, notesPerBeat: 4,
                              fretShiftPerPass: 5, passCount: FretboardRun.passCountUICap, fretShiftPerString: -2)),
            .scale(.aMinorPentatonic), .scale(.aMinorPentatonicExtended), .scale(.gMajorThreePerString),
            .scale(.gMajorInThirds), .scale(.eMinorPentatonicBass),
            .arpeggio(.aMinorSeventh), .arpeggio(.eMinorSeventhBass),
            .triads(.starter), .triads(triads),
            .custom(.spiderWalk), .custom(.emptyBar(beatsPerBar: 12, notesPerBeat: 4, bars: 4)), .custom(drawn)
        ]
        for content in contents { XCTAssertEqual(content.held, content) }
        XCTAssertNotNil(drawn.held.unevenLengths, "a drawn run's lengths are kept when every one fits")
    }

    func testEveryStrumChordAndBeatRowAnEditorMakesIsUnchanged() {
        let patterns = StrumPattern.presets.map(\.pattern) + [.downstrokes(beatsPerBar: 12), .empty()]
        for pattern in patterns { XCTAssertEqual(pattern.held, pattern) }

        let progression = ChordProgression.empty
            .appending(ChordVoicing("G", frets: [3, 0, 0, 0, 2, 3], fingers: [4, nil, nil, nil, 1, 2]), beats: 16)
            .appending(ChordVoicing("E", frets: [nil, 2, 2, 0]), beats: 1)
        XCTAssertEqual(progression.held, progression)
        let sheet = StrumChordSheet(strumPattern: .folk, chordProgression: progression)
        XCTAssertEqual(sheet.held, sheet)

        for setup in [MetronomeSetup(beats: [.accent, .beat, .ghost, .off, .beat, .beat, .beat], grouping: [2, 2, 3]),
                      MetronomeSetup(beats: Array(repeating: .beat, count: 12), grouping: [3, 3, 3, 3])] {
            XCTAssertEqual(setup.held, setup)
        }
    }

    // MARK: - What no editor makes is held

    func testARunOfATrillionPassesPlaysTheEditorsEight() throws {
        continueAfterFailure = false
        let hostile = try exercise(.warmup, ["kind": "run", "run": [
            "version": 1, "fingers": [Int.max, 1, Int.min], "baseFret": Int.max, "roundTrip": true,
            "fromString": -1_000_000_000, "toString": 1_000_000_000, "notesPerBeat": Int.max,
            "fretShiftPerPass": Int.max, "passCount": 1_000_000_000_000, "fretShiftPerString": Int.min
        ] as [String: Any]])
        let run = try XCTUnwrap(hostile.fretboardContent?.runValue)
        XCTAssertEqual(run.passCount, FretboardRun.passCountUICap)
        XCTAssertEqual(run.fingers, [4, 1, 1])
        XCTAssertEqual(run.baseFret, FretboardRun.maxFret)
        XCTAssertEqual([run.fromString, run.toString], [0, 5])
        XCTAssertEqual(run.notesPerBeat, 8)
        XCTAssertEqual([run.fretShiftPerPass, run.fretShiftPerString], [24, -24])

        let drill = try XCTUnwrap(hostile.fretboardDrill, "the run expands: no trap, no endless loop")
        XCTAssertLessThanOrEqual(drill.noteCount, FretboardRun.passCountUICap * 6 * 3 * 2)
        XCTAssertTrue(drill.notes.compactMap { $0 }.allSatisfy { Limits.frets.contains($0.fret) })
    }

    func testADrawnRunKeepsToTheBoardItIsDrawnOn() throws {
        continueAfterFailure = false
        let hostile = try exercise(.picking, ["kind": "custom", "drill": [
            "version": 1, "notesPerBeat": 0, "stringCount": 1_000_000, "rootPitchClass": -7,
            "notes": [["string": -5, "fret": Int.max, "bend": 99], NSNull(), ["string": 40, "fret": Int.min]],
            "lengths": [Int.max, 6, 6]
        ] as [String: Any]])
        let drill = try XCTUnwrap(hostile.fretboardContent?.customValue)
        var top = FretNote(string: 0, fret: FretboardRun.maxFret)
        top.bend = 3
        XCTAssertEqual(drill.notes, [top, nil, FretNote(string: 5, fret: 0)])
        XCTAssertEqual([drill.notesPerBeat, drill.stringCount, drill.rootPitchClass], [1, 6, 5])
        XCTAssertNil(drill.lengths, "a length no note has drops the list, and the run plays the even grid")
        XCTAssertEqual(drill.lengthInBeats, 3)
        XCTAssertEqual(drill.pitchClass(of: top), 4, "high E at the 24th: the addition that overflowed")
    }

    func testAChordThatHoldsForeverHoldsSixteenBeats() throws {
        continueAfterFailure = false
        let hostile = try exercise(.chords, ["version": 1, "keyRoot": 100, "keyIsMinor": false, "changes": [
            ["beats": Int.max, "voicing": ["name": "G", "frets": [Int.max, -3, NSNull(), 3, 0, 0, 7, 7, 7, 7],
                                           "fingers": [9, 2, NSNull()]] as [String: Any]],
            ["beats": Int.min, "voicing": ["name": "C", "frets": [0, 1, 0, 2, 3, NSNull()]] as [String: Any]]
        ] as [Any]])
        let progression = try XCTUnwrap(hostile.chordProgression)
        XCTAssertEqual(progression.changes.map(\.beats), [16, 1])
        XCTAssertEqual(progression.lengthInBeats, 17, "the sum that overflowed")
        XCTAssertEqual(progression.changes[0].voicing.frets, [24, 0, nil, 3, 0, 0])
        XCTAssertEqual(progression.changes[0].voicing.fingers, [nil, 2, nil])
        XCTAssertEqual(progression.keyRoot, 4)
    }

    func testAStrumPatternFasterThanAnyIsHeld() throws {
        continueAfterFailure = false
        let hostile = try exercise(.strumming, ["version": 2, "slotsPerBeat": Int.max, "slots": ["down", "up"]])
        let pattern = try XCTUnwrap(hostile.strumPattern)
        XCTAssertEqual(pattern.slotsPerBeat, 8)
        XCTAssertEqual(pattern.activeSlotIndex(atBeat: 1_000_000), 0, "the conversion that overflowed")
    }

    func testATriadProgressionHeldForeverIsHeld() throws {
        continueAfterFailure = false
        let steps: [[String: Any]] = (0..<1_000).map { ["semitones": $0, "quality": "major", "bars": Int.max] }
        let hostile = try exercise(.arpeggios, ["kind": "triads", "triads": [
            "version": 1, "tonic": 0, "source": "progression", "notesPerBeat": Int.max,
            "progression": ["name": "Forever", "steps": steps] as [String: Any]
        ] as [String: Any]])
        let run = try XCTUnwrap(hostile.fretboardContent?.triadsValue)
        XCTAssertEqual(run.notesPerBeat, 8)
        XCTAssertEqual(run.progression?.steps.count, Limits.mostChords)
        XCTAssertEqual(Set(run.progression?.steps.map(\.bars) ?? []), [ProgressionDraft.maxBars])
        XCTAssertNotNil(hostile.fretboardDrill, "the run expands")
    }

    /// The grouping check added the groups, so `[Int.max, 1]` overflowed before it could say no.
    func testABeatRowNoBarHoldsIsDroppedForTheMetersOwn() throws {
        continueAfterFailure = false
        let signature = try XCTUnwrap(TimeSignature.presets.first { $0.beats == 7 })
        let overflowing = try MetronomeSetup.decoding(json(["grouping": [Int.max, 1]]))
        XCTAssertNil(overflowing?.grouping)
        XCTAssertEqual(overflowing?.grouping(for: signature), signature.defaultGrouping)

        let tooLong = try MetronomeSetup.decoding(json(["beats": Array(repeating: "accent", count: 1_000)]))
        XCTAssertNil(tooLong?.beats)
        let zero = try MetronomeSetup.decoding(json(["grouping": [0, 7]]))
        XCTAssertNil(zero?.grouping, "dropped, not clamped to [1, 7], which a meter of 8 would take")
    }

    // MARK: - Through the door

    /// A received drill lands with its hostile content, and the screens that read it read it held.
    func testAReceivedDrillsContentIsHeldWhereItIsRead() throws {
        continueAfterFailure = false
        let content = try json(["kind": "run", "run": [
            "version": 1, "fingers": [1, 2], "baseFret": 3, "fromString": 5, "toString": 0, "roundTrip": false,
            "notesPerBeat": 2, "passCount": 1_000_000_000_000
        ] as [String: Any]])
        var payload = SharedPracticeBuilder.exercise(ReceivedRoutineFixture.exercise(), appVersion: "1.7 (16)")
        payload.exercises[0].templateRaw = ExerciseTemplate.warmup.rawValue
        payload.exercises[0].template = JSONValue.decoding(content)

        guard case let .exercise(received) = try ReceivedPracticeBuilder.evaluate(
            data: ReceivedRoutineFixture.encoded(payload)).get() else { return XCTFail("expected a drill") }
        let landed = ReceivedPracticeBuilder.materialize(received).exercise
        XCTAssertEqual(landed.fretboardContent?.runValue?.passCount, FretboardRun.passCountUICap)
        XCTAssertNotNil(landed.fretboardDrill)
    }

    // MARK: - Fixtures

    private func json(_ object: Any) throws -> Data {
        try JSONSerialization.data(withJSONObject: object)
    }

    private func exercise(_ template: ExerciseTemplate, _ content: [String: Any]) throws -> Exercise {
        Exercise(name: "Hostile", template: template, templatePayload: try json(content))
    }
}
