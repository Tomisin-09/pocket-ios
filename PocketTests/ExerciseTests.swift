import XCTest
import SwiftData
@testable import Pocket

/// `Exercise` model logic (ADR 0043, slice 2). The `@Model` is exercised as a
/// plain in-memory object for the computed accessors and enum round-trips; a real
/// in-memory `ModelContainer` is used once to prove the new model joins the schema
/// (the additive migration) without wiping the store.
final class ExerciseTests: XCTestCase {

    // MARK: - Defaults

    func testDefaultsAreSensible() {
        let exercise = Exercise()
        XCTAssertEqual(exercise.currentTempo, 80)
        XCTAssertEqual(exercise.targetTempo, 120)
        XCTAssertEqual(exercise.beatsPerBar, 4)
        XCTAssertEqual(exercise.noteValue, 4)
        XCTAssertEqual(exercise.accentBeats, [0])
        XCTAssertEqual(exercise.subdivision, .none)
        XCTAssertEqual(exercise.rampIntervalUnit, .bars)
        XCTAssertEqual(exercise.dwellIntervals, 4)
        XCTAssertTrue(exercise.includeBackoff)
    }

    func testEachExerciseGetsAUniqueUID() {
        XCTAssertNotEqual(Exercise().uid, Exercise().uid)
    }

    // MARK: - String-backed enum round-trips

    func testSubdivisionRoundTripsThroughStringBacking() {
        let exercise = Exercise()
        exercise.subdivision = .triplets
        XCTAssertEqual(exercise.subdivisionRaw, "triplets")
        XCTAssertEqual(exercise.subdivision, .triplets)
        XCTAssertEqual(exercise.subdivision.ticksPerBeat, 3)
    }

    func testSubdivisionFallsBackToNoneOnUnknownRaw() {
        let exercise = Exercise()
        exercise.subdivisionRaw = "not-a-subdivision"
        XCTAssertEqual(exercise.subdivision, .none)
    }

    func testIntervalUnitRoundTripsThroughStringBacking() {
        let exercise = Exercise()
        exercise.rampIntervalUnit = .seconds
        XCTAssertEqual(exercise.rampIntervalUnitRaw, "seconds")
        XCTAssertEqual(exercise.rampIntervalUnit, .seconds)
    }

    func testIntervalUnitFallsBackToBarsOnUnknownRaw() {
        let exercise = Exercise()
        exercise.rampIntervalUnitRaw = "fortnights"
        XCTAssertEqual(exercise.rampIntervalUnit, .bars)
    }

    // MARK: - Template + derived renderer + payload (ADR 0068 revised / 0065)

    func testTemplateDefaultsToBasicAndKindToMetronome() {
        XCTAssertEqual(Exercise().template, .basic)
        XCTAssertEqual(Exercise().kind, .metronome)
        XCTAssertNil(Exercise().templatePayload)
    }

    func testTemplateRoundTripsThroughStringBacking() {
        let exercise = Exercise()
        exercise.template = .strumming
        XCTAssertEqual(exercise.templateRaw, "strumming")
        XCTAssertEqual(exercise.template, .strumming)
    }

    func testTemplateFallsBackToBasicOnUnknownRaw() {
        // Forward compatibility: an older build opening a newer template runs it as a plain drill.
        let exercise = Exercise()
        exercise.templateRaw = "hologram"
        XCTAssertEqual(exercise.template, .basic)
        XCTAssertEqual(exercise.kind, .metronome)
    }

    func testKindIsDerivedFromTemplate() {
        // Strumming has its lane; the fretboard family shares the board (build 2); the rest fall to
        // the metronome underlay.
        XCTAssertEqual(Exercise(template: .strumming).kind, .strumming)
        XCTAssertEqual(Exercise(template: .scales).kind, .fretboard)
        XCTAssertEqual(Exercise(template: .basic).kind, .metronome)
        XCTAssertEqual(Exercise(template: .strumChords).kind, .strumChords)
    }

    func testSetStrumPatternEncodesPayloadAndReadsBack() {
        let exercise = Exercise(template: .strumming)
        exercise.setStrumPattern(.folk)
        XCTAssertNotNil(exercise.templatePayload)
        XCTAssertEqual(exercise.strumPattern, .folk)
    }

    func testStrumPatternIsNilForNonStrummingTemplate() {
        // Even with a payload present, a non-strumming template decodes to nil (the renderer gate).
        let exercise = Exercise(template: .scales)
        exercise.setStrumPattern(.folk)   // writes the blob, but the template isn't strumming
        XCTAssertNil(exercise.strumPattern)
    }

    func testStrumPatternIsNilWithoutPayload() {
        // A strumming template with no encoded payload yet reads nil (falls back to the underlay).
        XCTAssertNil(Exercise(template: .strumming).strumPattern)
    }

    func testSetStrumChordSheetEncodesPayloadAndReadsBack() {
        let exercise = Exercise(template: .strumChords)
        exercise.setStrumChordSheet(.popGroove)
        XCTAssertNotNil(exercise.templatePayload)
        XCTAssertEqual(exercise.strumChordSheet, .popGroove)
    }

    func testStrumChordSheetIsNilForNonStrumChordsTemplate() {
        // Even with a payload present, a non-strum-chords template decodes to nil (the renderer gate).
        let exercise = Exercise(template: .chords)
        exercise.setStrumChordSheet(.popGroove)
        XCTAssertNil(exercise.strumChordSheet)
    }

    func testStrumChordSheetIsNilWithoutPayload() {
        // A strum-chords template with no encoded payload yet reads nil (falls back to the underlay).
        XCTAssertNil(Exercise(template: .strumChords).strumChordSheet)
    }

    // MARK: - Computed accessors

    func testTempoMarkingDerivesFromCurrentTempo() {
        XCTAssertEqual(Exercise(currentTempo: 90).tempoMarking, .andante)
        XCTAssertEqual(Exercise(currentTempo: 140).tempoMarking, .allegro)
    }

    func testTimeSignatureLabel() {
        XCTAssertEqual(Exercise(beatsPerBar: 6, noteValue: 8).timeSignatureLabel, "6/8")
    }

    // MARK: - Creation factory (ADR 0046/0052)

    func testCommandAnchoredCarriesTheChosenMeter() {
        // The create sheet's time-signature picker must reach the stored model (ADR 0052),
        // so the run metronome's accents + count-in length honor it.
        let exercise = Exercise.commandAnchored(name: "Waltz drill", command: 100,
                                                beatsPerBar: 3, noteValue: 4)
        XCTAssertEqual(exercise.beatsPerBar, 3)
        XCTAssertEqual(exercise.noteValue, 4)
        XCTAssertEqual(exercise.timeSignatureLabel, "3/4")
    }

    func testCommandAnchoredDefaultsToFourFour() {
        let exercise = Exercise.commandAnchored(name: "Plain", command: 90)
        XCTAssertEqual(exercise.beatsPerBar, 4)
        XCTAssertEqual(exercise.noteValue, 4)
    }

    // MARK: - Instrument axis (ADR 0116)

    func testInstrumentDefaultsToGuitar() {
        // Additive migration: every existing / freshly-defaulted exercise is a guitar drill.
        XCTAssertEqual(Exercise().instrument, .guitar)
        XCTAssertEqual(Exercise().instrumentRaw, "guitar")
        XCTAssertEqual(Exercise.commandAnchored(name: "Plain", command: 90).instrument, .guitar)
    }

    func testInstrumentRoundTripsThroughStringBacking() {
        let exercise = Exercise()
        exercise.instrument = .bass
        XCTAssertEqual(exercise.instrumentRaw, "bass")
        XCTAssertEqual(exercise.instrument, .bass)
    }

    func testInstrumentFallsBackToGuitarOnUnknownRaw() {
        // Forward compatibility: an older build opening a newer instrument reads it as guitar rather
        // than failing (mirrors templateRaw's fallback).
        let exercise = Exercise()
        exercise.instrumentRaw = "sitar"
        XCTAssertEqual(exercise.instrument, .guitar)
    }

    func testCommandAnchoredCarriesTheChosenInstrument() {
        let bass = Exercise.commandAnchored(name: "Bass run", command: 90, instrument: .bass)
        XCTAssertEqual(bass.instrument, .bass)
    }

    // MARK: - Training ramp (ADR 0046 — the run(ramp:) seam)

    func testRampMapsTheSavedRecipe() {
        let exercise = Exercise(currentTempo: 70, commandTempo: 100,
                                rampStepBPM: 8, rampIntervalCount: 4,
                                rampIntervalUnit: .bars, dwellIntervals: 6, includeBackoff: false)
        let ramp = exercise.ramp
        XCTAssertEqual(ramp.working, 70)
        XCTAssertEqual(ramp.command, 100)
        XCTAssertEqual(ramp.target, TempoStretch.targetBPM(forCommand: 100, notesPerBeat: 1))
        // A stored 8-BPM stride over 70 → 100 seeds 3 intermediate stops (ADR 0221 D4).
        XCTAssertEqual(ramp.warmupSteps, 3)
        // The stored dwell of 6 four-bar intervals plays as 24 one-bar intervals (ADR 0344 D2).
        XCTAssertEqual(ramp.intervalCount, 1)
        XCTAssertEqual(ramp.unit, .bars)
        // dwell + backoff now come from native storage, not a fixed routine shape.
        XCTAssertEqual(ramp.dwellIntervals, 24)
        XCTAssertFalse(ramp.includeBackoff)
    }

    func testRampCarriesReachAndBackoffSteps() {
        let exercise = Exercise(currentTempo: 70, commandTempo: 100,
                                rampReachSteps: 2, rampBackoffSteps: 3)
        XCTAssertEqual(exercise.ramp.reachSteps, 2)
        XCTAssertEqual(exercise.ramp.backoffSteps, 3)
    }

    func testRampDefaultsToNoReachOrBackoffSteps() {
        let ramp = Exercise(currentTempo: 70, commandTempo: 100).ramp
        XCTAssertEqual(ramp.reachSteps, 0)
        XCTAssertEqual(ramp.backoffSteps, 0)
    }

    /// An un-promoted exercise (no measured command) still produces a usable ramp: **command** falls
    /// back to the working tempo, but the floor the ramp climbs *from* is now derived rather than equal
    /// to it — so the staircase keeps a real warm-up and backoff instead of collapsing to a flat
    /// hold-and-stretch (ADR 0129 sub-decision 1; the plateau sequence is pinned in `RampFloorTests`).
    func testRampFallsBackToWorkingWhenUnpromoted() {
        let exercise = Exercise(currentTempo: 90)   // commandTempo nil
        let ramp = exercise.ramp
        XCTAssertEqual(ramp.command, 90)
        XCTAssertEqual(ramp.target, TempoStretch.targetBPM(forCommand: 90, notesPerBeat: 1))
        // 15% of 90 = 13.5 → 14, inside the 5…20 clamp ⇒ floor 76, strictly below command.
        XCTAssertEqual(ramp.working, 76)
        XCTAssertLessThan(ramp.working, ramp.command)
    }

    /// Interval and dwell are clamped to at least 1 so the ramp always advances and the plateau math
    /// never divides by zero. A zero stride seeds no intermediate warm-up stops rather than a stride.
    func testRampClampsStepAndIntervalToAtLeastOne() {
        let exercise = Exercise(rampStepBPM: 0, rampIntervalCount: 0, dwellIntervals: 0)
        XCTAssertEqual(exercise.ramp.warmupSteps, 0)
        XCTAssertEqual(exercise.ramp.intervalCount, 1)
        XCTAssertEqual(exercise.ramp.dwellIntervals, 1)
    }

    // MARK: - Schema / persistence (additive migration)

    func testExercisePersistsAndFetchesInItsOwnStore() throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(
            for: Song.self, Loop.self, Marker.self, JournalEntry.self, Exercise.self,
            configurations: config)
        let context = ModelContext(container)

        let spider = Exercise(name: "Spider", currentTempo: 100, targetTempo: 160,
                                       subdivision: .sixteenths, template: .strumming,
                                       rampIntervalUnit: .seconds, tags: ["picking"])
        spider.setStrumPattern(.folk)
        context.insert(spider)
        try context.save()

        let fetched = try context.fetch(FetchDescriptor<Exercise>())
        XCTAssertEqual(fetched.count, 1)
        XCTAssertEqual(fetched.first?.name, "Spider")
        XCTAssertEqual(fetched.first?.subdivision, .sixteenths)
        XCTAssertEqual(fetched.first?.rampIntervalUnit, .seconds)
        XCTAssertEqual(fetched.first?.tags, ["picking"])
        XCTAssertEqual(fetched.first?.targetTempo, 160)
        // The content template (kind + Codable payload blob) round-trips through the store.
        XCTAssertEqual(fetched.first?.kind, .strumming)
        XCTAssertEqual(fetched.first?.strumPattern, .folk)
    }

    /// The new model shares a container with the existing `Song` graph without
    /// disturbing it — the additive-migration guarantee (ADR 0011/0012).
    func testCoexistsWithSongGraphInOneContainer() throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(
            for: Song.self, Loop.self, Marker.self, JournalEntry.self, Exercise.self,
            configurations: config)
        let context = ModelContext(container)

        context.insert(Song(title: "Song", duration: 100,
                            ref: SongRef(id: "x", source: .localFile, bookmark: nil)))
        context.insert(Exercise(name: "Alternating picking"))
        try context.save()

        XCTAssertEqual(try context.fetch(FetchDescriptor<Song>()).count, 1)
        XCTAssertEqual(try context.fetch(FetchDescriptor<Exercise>()).count, 1)
    }
}
