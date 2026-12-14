import XCTest
@testable import Pocket

/// **A run can rest before it repeats** (ADR 0367, slice 1): what the rest comes to, the words under the
/// Repeats row, and the key each recipe keeps the value in. The four recipes' expansions are in
/// `RunRepeatsExpansionTests`.
final class RunRepeatsTests: XCTestCase {

    // MARK: - What the rest comes to (D1)

    /// Across 4/4, 3/4 and 7/8 and each rhythm, *On beat 1* rests the fewest slots that reach the bar line,
    /// and *After a bar's rest* exactly a bar more. Going straight on never rests.
    func testTheRestReachesTheBarLineInEveryMeterAndRhythm() {
        for beatsPerBar in [4, 3, 7] {
            for notesPerBeat in 1...4 {
                let perBar = beatsPerBar * notesPerBeat
                for slots in 1...(3 * perBar) {
                    let context = "\(slots) slots, \(notesPerBeat) a beat, \(beatsPerBar) beats a bar"
                    let onBeatOne = RunRepeats.onBeatOne.restSlots(afterSlots: slots, notesPerBeat: notesPerBeat,
                                                                   beatsPerBar: beatsPerBar)
                    let afterABar = RunRepeats.afterABarsRest.restSlots(afterSlots: slots, notesPerBeat: notesPerBeat,
                                                                        beatsPerBar: beatsPerBar)
                    let straightOn = RunRepeats.straightOn.restSlots(afterSlots: slots, notesPerBeat: notesPerBeat,
                                                                     beatsPerBar: beatsPerBar)
                    XCTAssertEqual((slots + onBeatOne) % perBar, 0, "On beat 1 missed the bar line: \(context)")
                    XCTAssertLessThan(onBeatOne, perBar, "On beat 1 rested a whole bar or more: \(context)")
                    XCTAssertEqual(afterABar, onBeatOne + perBar, "a bar's rest isn't one bar more: \(context)")
                    XCTAssertEqual(straightOn, 0, "straight on rested: \(context)")
                }
            }
        }
    }

    /// The ADR's own numbers. A 15-note scale in eighths rests 1 in 4/4 (2 bars) and 3 in 3/4; a 16-note
    /// one is on the bar line already; quarters in 7/8 fill sevens.
    func testTheADRsExamples() {
        XCTAssertEqual(RunRepeats.onBeatOne.restSlots(afterSlots: 15, notesPerBeat: 2, beatsPerBar: 4), 1)
        XCTAssertEqual(RunRepeats.onBeatOne.restSlots(afterSlots: 15, notesPerBeat: 2, beatsPerBar: 3), 3)
        XCTAssertEqual(RunRepeats.onBeatOne.restSlots(afterSlots: 16, notesPerBeat: 2, beatsPerBar: 4), 0)
        XCTAssertEqual(RunRepeats.afterABarsRest.restSlots(afterSlots: 16, notesPerBeat: 2, beatsPerBar: 4), 8)
        XCTAssertEqual(RunRepeats.onBeatOne.restSlots(afterSlots: 15, notesPerBeat: 1, beatsPerBar: 7), 6)
        XCTAssertEqual(RunRepeats.onBeatOne.restSlots(afterSlots: 10, notesPerBeat: 3, beatsPerBar: 4), 2)
    }

    /// A run with nothing in it yet, a picking run whose pattern is being retyped, doesn't rest.
    func testARunOfNothingDoesNotRest() {
        for repeats in RunRepeats.allCases {
            XCTAssertEqual(repeats.restSlots(afterSlots: 0, notesPerBeat: 2, beatsPerBar: 4), 0, "\(repeats)")
            XCTAssertNil(repeats.line(afterSlots: 0, notesPerBeat: 2, beatsPerBar: 4), "\(repeats)")
        }
    }

    // MARK: - Coming home (D2)

    /// Going straight on, the way down leaves off the peak and the home note; resting, it keeps the home
    /// note. A way up of two notes comes home only if it rests, and one note has no way down.
    func testTheWayDownKeepsTheHomeNoteOnlyWhenTheRunRests() {
        XCTAssertEqual(RunRepeats.straightOn.descentIndices(ascentCount: 4), [2, 1])
        XCTAssertEqual(RunRepeats.onBeatOne.descentIndices(ascentCount: 4), [2, 1, 0])
        XCTAssertEqual(RunRepeats.afterABarsRest.descentIndices(ascentCount: 4), [2, 1, 0])
        XCTAssertEqual(RunRepeats.straightOn.descentIndices(ascentCount: 2), [])
        XCTAssertEqual(RunRepeats.onBeatOne.descentIndices(ascentCount: 2), [0])
        XCTAssertEqual(RunRepeats.straightOn.descentIndices(ascentCount: 1), [])
        XCTAssertEqual(RunRepeats.onBeatOne.descentIndices(ascentCount: 1), [])
    }

    // MARK: - Words (D8)

    func testTheMenuSaysEachValue() {
        XCTAssertEqual(RunRepeats.allCases.map(\.label), ["Straight on", "On beat 1", "After a bar's rest"])
    }

    /// The row's ⓘ gives every value the menu offers a line of its own, starting with the value's name, so a
    /// value added to the menu has to be explained there too.
    func testTheInfoExplainsEveryValueOnALineOfItsOwn() {
        let lines = RunRepeats.info.components(separatedBy: "\n")
        XCTAssertEqual(lines.count, 1 + RunRepeats.allCases.count, "the ⓘ isn't a heading and a line a value")
        for value in RunRepeats.allCases {
            XCTAssertTrue(lines.contains { $0.hasPrefix(value.label + ": ") }, "the ⓘ doesn't explain \(value.label)")
        }
    }

    /// The line under the row, in the ADR's words, counted in the run's own notes. No line going straight on.
    func testTheLineSaysWhatTheRestComesTo() {
        XCTAssertEqual(RunRepeats.onBeatOne.line(afterSlots: 15, notesPerBeat: 2, beatsPerBar: 4),
                       "Rests for 1 note, then starts again on beat 1.")
        XCTAssertEqual(RunRepeats.onBeatOne.line(afterSlots: 13, notesPerBeat: 2, beatsPerBar: 4),
                       "Rests for 3 notes, then starts again on beat 1.")
        XCTAssertEqual(RunRepeats.onBeatOne.line(afterSlots: 16, notesPerBeat: 2, beatsPerBar: 4),
                       "Ends on the bar line, so it starts again on beat 1 with no rest.")
        XCTAssertEqual(RunRepeats.afterABarsRest.line(afterSlots: 15, notesPerBeat: 2, beatsPerBar: 4),
                       "Rests for 1 note and a bar, then starts again on beat 1.")
        XCTAssertEqual(RunRepeats.afterABarsRest.line(afterSlots: 16, notesPerBeat: 2, beatsPerBar: 4),
                       "Rests for a bar, then starts again on beat 1.")
        XCTAssertNil(RunRepeats.straightOn.line(afterSlots: 15, notesPerBeat: 2, beatsPerBar: 4))
    }

    /// The editors' collapsed summary names the value unless the run goes straight on, and the picking
    /// run's Movement row does the same, in its lower-case run of parts.
    func testTheSummaryNamesTheValueUnlessItGoesStraightOn() {
        XCTAssertNil(RunRepeats.straightOn.summaryPart)
        XCTAssertEqual(RunRepeats.onBeatOne.summaryPart, "On beat 1")
        XCTAssertEqual(RunRepeats.afterABarsRest.summaryPart, "After a bar's rest")

        var run = FretboardRun.chromaticWarmup
        XCTAssertEqual(run.movementSummaryParts, ["Up and back"])
        run.repeats = .afterABarsRest
        XCTAssertEqual(run.movementSummaryParts, ["Up and back", "after a bar's rest"])
        run.roundTrip = false
        run.repeats = .onBeatOne
        XCTAssertEqual(run.movementSummaryParts, ["One way", "on beat 1"])
    }

    /// Each recipe's line counts the notes it plays, the home note included: A natural minor, one octave
    /// up and back in eighths, is 15 notes once it comes home, so it rests 1.
    func testARecipesLineCountsTheHomeNote() {
        var scale = ScaleRun(scale: .naturalMinor, rootPitchClass: 9, octaves: 1, notesPerBeat: 2)
        XCTAssertNil(scale.repeatsLine(instrument: .guitar, beatsPerBar: 4))
        scale.repeats = .onBeatOne
        XCTAssertEqual(scale.repeatsLine(instrument: .guitar, beatsPerBar: 4),
                       "Rests for 1 note, then starts again on beat 1.")

        var triads = TriadRun(tonic: 0, source: .progression, progression: TriadRun.defaultProgression)
        triads.repeats = .onBeatOne
        XCTAssertNil(triads.repeatsLine(beatsPerBar: 4), "a progression has no Repeats row, so no line")
    }

    // MARK: - Stored (D3, D9)

    /// A run that goes straight on, every new run among them (D3), writes no key at all, so it encodes as
    /// it did before Repeats existed.
    func testARunThatGoesStraightOnWritesNoKey() throws {
        XCTAssertNil(try encodedKeys(FretboardRun.chromaticWarmup)["repeats"])
        XCTAssertNil(try encodedKeys(ScaleRun.aMinorPentatonic)["repeats"])
        XCTAssertNil(try encodedKeys(ArpeggioRun.aMinorSeventh)["repeats"])
        XCTAssertNil(try encodedKeys(TriadRun.starter)["repeats"])
        XCTAssertEqual(FretboardRun.chromaticWarmup.repeats, .straightOn)
        XCTAssertEqual(TriadRun.starter.repeats, .straightOn)
    }

    /// A run that rests keeps its value through an encode, under one key on all four recipes.
    func testARunThatRestsKeepsItsValue() throws {
        var run = FretboardRun.chromaticWarmup
        run.repeats = .onBeatOne
        var scale = ScaleRun.aMinorPentatonic
        scale.repeats = .afterABarsRest
        var arpeggio = ArpeggioRun.aMinorSeventh
        arpeggio.repeats = .onBeatOne
        var triads = TriadRun.starter
        triads.repeats = .afterABarsRest

        XCTAssertEqual(try roundTrip(run), run)
        XCTAssertEqual(try roundTrip(scale), scale)
        XCTAssertEqual(try roundTrip(arpeggio), arpeggio)
        XCTAssertEqual(try roundTrip(triads), triads)
        XCTAssertEqual(try encodedKeys(scale)["repeats"] as? String, "afterABarsRest")
        XCTAssertEqual(try encodedKeys(triads)["repeats"] as? String, "afterABarsRest")

        let content = FretboardContent.scale(scale)
        XCTAssertEqual(try JSONDecoder().decode(FretboardContent.self, from: JSONEncoder().encode(content)), content)
    }

    /// A run saved before Repeats has no key, and goes straight on.
    func testARunSavedBeforeRepeatsGoesStraightOn() throws {
        let json = #"{"version":1,"fingers":[1,2],"baseFret":3,"fromString":5,"toString":0,"#
            + #""roundTrip":true,"notesPerBeat":2}"#
        XCTAssertEqual(try JSONDecoder().decode(FretboardRun.self, from: Data(json.utf8)).repeats, .straightOn)
        let triads = #"{"version":1,"tonic":0}"#
        XCTAssertEqual(try JSONDecoder().decode(TriadRun.self, from: Data(triads.utf8)).repeats, .straightOn)
    }

    /// A value this build doesn't know, a word or not a word at all, leaves the run playing straight on
    /// rather than unreadable. A word is kept as written, so the build that wrote it finds it again.
    func testAValueThisBuildDoesNotKnowReadsAsStraightOn() throws {
        for value: Any in ["everyOtherBar", 3] {
            var keys = try encodedKeys(ScaleRun.aMinorPentatonic)
            keys["repeats"] = value
            let scale = try JSONDecoder().decode(ScaleRun.self, from: JSONSerialization.data(withJSONObject: keys))
            XCTAssertEqual(scale.repeats, .straightOn, "\(value)")
            XCTAssertEqual(scale.expanded(beatsPerBar: 3), ScaleRun.aMinorPentatonic.expanded(beatsPerBar: 3),
                           "an unknown value played differently: \(value)")

            var triadKeys = try encodedKeys(TriadRun.starter)
            triadKeys["repeats"] = value
            let triadData = try JSONSerialization.data(withJSONObject: triadKeys)
            let triads = try JSONDecoder().decode(TriadRun.self, from: triadData)
            XCTAssertEqual(triads.repeats, .straightOn, "\(value)")
        }
        var keys = try encodedKeys(ArpeggioRun.aMinorSeventh)
        keys["repeats"] = "everyOtherBar"
        let arpeggio = try JSONDecoder().decode(ArpeggioRun.self, from: JSONSerialization.data(withJSONObject: keys))
        XCTAssertEqual(arpeggio.repeatsRaw, "everyOtherBar", "a newer build's word was lost")
    }

    /// The value survives what an exercise does to its content on the way in: held to the editors' ranges
    /// (ADR 0356 D7), and stored and read back as its payload.
    func testTheValueSurvivesTheExercise() {
        var arpeggio = ArpeggioRun.aMinorSeventh
        arpeggio.repeats = .afterABarsRest
        XCTAssertEqual(FretboardContent.arpeggio(arpeggio).held.arpeggioValue?.repeats, .afterABarsRest)

        let exercise = Exercise(name: "Arpeggios", template: .arpeggios)
        exercise.setFretboardContent(.arpeggio(arpeggio))
        XCTAssertEqual(exercise.fretboardContent?.arpeggioValue?.repeats, .afterABarsRest)
    }

    // MARK: - Helpers

    private func encodedKeys<Value: Encodable>(_ value: Value) throws -> [String: Any] {
        let object = try JSONSerialization.jsonObject(with: JSONEncoder().encode(value))
        return try XCTUnwrap(object as? [String: Any])
    }

    private func roundTrip<Value: Codable>(_ value: Value) throws -> Value {
        try JSONDecoder().decode(Value.self, from: JSONEncoder().encode(value))
    }
}
