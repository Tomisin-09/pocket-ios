import SwiftData
import XCTest
@testable import Pocket

/// `NewExercisePlan.finalise(in:)` — the **one** insert path both hosts of `NewExerciseSheet` run:
/// Practice's `+` and the metronome's "Save as exercise" (ADR 0260).
///
/// Worth its own file because of how this seam fails. The sheet was always shared but the insert
/// wasn't, so each host wrote its own — and a field the plan gained could simply go unread on one of
/// them. That is invisible three ways over: ignoring a struct field is legal Swift (the compiler
/// flags a struct's missing *writers*, never its missing *readers*), the shared form still renders
/// the control so the feature looks present, and nobody exercises the automator path by hand. The
/// song link shipped in exactly that state. These tests cover the shared function, so they now stand
/// for both hosts at once — which is the whole point of collapsing the two inserts into one.
///
/// Uses a real in-memory `ModelContainer` rather than bare `@Model` objects because half of what
/// `finalise` does is ordering that only a context can show: `linkedSongs` is a relationship, and
/// assigning it before the insert is a silent no-op.
@MainActor
final class ExercisePlanFinaliseTests: XCTestCase {

    /// The ADR 0111 regression, pinned once for both hosts: songs picked on the create sheet reach
    /// the stored drill. Previously true of the library and quietly false of the automator.
    func testPickedSongsLinkToTheCreatedExercise() throws {
        let context = try makeContext()
        let song = makeSong("Little Wing")
        context.insert(song)
        try context.save()

        let exercise = try XCTUnwrap(makePlan(name: "Thumb-over changes", songs: [song])
            .finalise(in: context))
        try context.save()

        XCTAssertEqual(exercise.linkedSongs.map(\.title), ["Little Wing"])
        let stored = try XCTUnwrap(context.fetch(FetchDescriptor<Song>()).first)
        XCTAssertEqual(stored.linkedExercises.map(\.name), ["Thumb-over changes"],
                       "the inverse populates, so the song's repertoire view shows the new drill")
    }

    /// The instrument axis (ADR 0116) rides onto the exercise. The automator used to read
    /// `plan.instrument` for its analytics event and drop it on the floor for the model, so a bass
    /// player's breakdown was saved as a guitar drill.
    func testInstrumentRidesOntoTheCreatedExercise() throws {
        let context = try makeContext()

        let exercise = try XCTUnwrap(makePlan(name: "Bass run", instrument: .bass).finalise(in: context))

        XCTAssertEqual(exercise.instrument, .bass)
    }

    /// The command is anchored on the entered tempo (ADR 0046) and bound to the rhythm the authored
    /// content states (ADR 0121) — the bind runs *after* the payload is encoded, or there is no
    /// rhythm to read yet.
    func testAuthoredPayloadIsEncodedAndTheCommandBindsToItsRhythm() throws {
        let context = try makeContext()
        let eighths = StrumPattern(slotsPerBeat: 2, slots: [.down, .up, .down, .up])

        let exercise = try XCTUnwrap(makePlan(name: "Folk strum", command: 96,
                                              template: .strumming, strum: eighths)
            .finalise(in: context))

        XCTAssertEqual(exercise.strumPattern, eighths)
        XCTAssertEqual(exercise.commandTempo, 96)
        XCTAssertEqual(exercise.commandNoteRate?.perBeat, 2,
                       "the command is measured at the pattern's rhythm, not left unstated")
    }

    /// The metronome's save (ADR 0260 D1): a `commandOnly` plan makes a drill that plays its command
    /// and nothing else — the run shape ADR 0221 calls command-only.
    func testACommandOnlyPlanCreatesACommandOnlyDrill() throws {
        let context = try makeContext()
        var plan = makePlan(name: "Found at the metronome", command: 132)
        plan.commandOnly = true

        let exercise = try XCTUnwrap(plan.finalise(in: context))

        XCTAssertTrue(exercise.runShape.isCommandOnly)
        XCTAssertEqual(exercise.commandTempo, 132, "the tempo found is still the command")
        XCTAssertEqual(exercise.summitTempo, 132, "with Reach off the run summits at command (ADR 0221 D6)")
    }

    /// Since ADR 0261 the metronome's save runs the template picker, so command-only meets an
    /// authored payload. The phases are switched off before the payload goes on and the rhythm is
    /// bound, and neither step may switch them back on.
    func testACommandOnlyPlanStaysCommandOnlyUnderAnAuthoredPayload() throws {
        let context = try makeContext()
        let eighths = StrumPattern(slotsPerBeat: 2, slots: [.down, .up, .down, .up])
        var plan = makePlan(name: "Found at the metronome", command: 132,
                            template: .strumming, strum: eighths)
        plan.commandOnly = true

        let exercise = try XCTUnwrap(plan.finalise(in: context))

        XCTAssertEqual(exercise.template, .strumming, "the picked template, not Basic")
        XCTAssertEqual(exercise.strumPattern, eighths)
        XCTAssertEqual(exercise.commandNoteRate?.perBeat, 2)
        XCTAssertTrue(exercise.runShape.isCommandOnly)
    }

    /// The default stays what it was: a drill made in Practice keeps all three optional phases, so
    /// `commandOnly` can only ever be a choice a host makes, never a change of the default.
    func testADefaultPlanKeepsEveryPhaseOn() throws {
        let context = try makeContext()

        let shape = try XCTUnwrap(makePlan(name: "From Practice").finalise(in: context)).runShape

        XCTAssertTrue(shape.includeWarmup)
        XCTAssertTrue(shape.includeReach)
        XCTAssertTrue(shape.includeBackoff)
    }

    /// A nameless plan creates nothing at all — the guard lives on the shared path so it can't be
    /// one host's private belt-and-braces.
    func testAnEmptyNameCreatesNothing() throws {
        let context = try makeContext()

        XCTAssertNil(makePlan(name: "").finalise(in: context))

        XCTAssertTrue(try context.fetch(FetchDescriptor<Exercise>()).isEmpty)
    }

    /// Save as exercise carries the metronome's beat row and grouping (ADR 0326 D7), and a plan that
    /// carries none stores no setup, so Practice's `+` makes exactly what it made before.
    func testTheMetronomesBeatRowReachesTheSavedDrill() throws {
        let context = try makeContext()
        let sevenEight = try XCTUnwrap(TimeSignature.presets.first { $0.name == "7/8" })
        let row: [BeatState] = [.accent, .off, .accent, .ghost, .accent, .beat, .off]
        var plan = NewExercisePlan(name: "Seven", command: 90, signature: sevenEight, template: .basic,
                                   instrument: .guitar, strum: nil, fretboard: nil, chords: nil,
                                   strumChords: nil, songs: [])
        plan.beats = row
        plan.grouping = [2, 2, 3]
        let exercise = try XCTUnwrap(plan.finalise(in: context))
        try context.save()

        XCTAssertEqual(exercise.beatStates, row)
        XCTAssertEqual(exercise.beatGrouping, [2, 2, 3])
        XCTAssertEqual(exercise.accentBeats, [0, 2, 4], "older builds still hear the accents")

        let plain = try XCTUnwrap(makePlan(name: "Plain").finalise(in: context))
        XCTAssertNil(plain.metronomeSetupPayload)
    }

    /// Save as exercise and Make exercise carry the subdivision and the swing (ADR 0365 D5), and a plan
    /// that carries neither stores nothing new.
    func testTheMetronomesSubdivisionAndSwingReachTheSavedDrill() throws {
        let context = try makeContext()
        var plan = makePlan(name: "Shuffle")
        plan.subdivision = .eighths
        plan.swing = .medium
        let exercise = try XCTUnwrap(plan.finalise(in: context))
        try context.save()

        XCTAssertEqual(exercise.clickSubdivision, .eighths)
        XCTAssertEqual(exercise.clickSwing, .medium)
        XCTAssertNil(exercise.metronomeSetup?.beats, "the meter's own row is still not stored")
    }

    /// What the metronome's two doors make (ADR 0365 D5): the bar only in the meter it was set in, the
    /// subdivision and swing whatever the meter, and always command only (ADR 0260 D1).
    func testADrillSavedFromTheMetronomeTakesItsFeelInAnyMeter() throws {
        let threeFour = try XCTUnwrap(TimeSignature.presets.first { $0.name == "3/4" })
        let row: [BeatState] = [.accent, .off, .ghost, .beat]
        let setting = MetronomePresetSetting(bpm: 96, signature: .standard, beats: row, grouping: [4],
                                             subdivision: .sixteenths, swing: .light)

        let kept = MetronomePresetSheet.savedDrillPlan(makePlan(name: "Kept"), from: setting)
        XCTAssertTrue(kept.commandOnly)
        XCTAssertEqual(kept.beats, row)
        XCTAssertEqual(kept.subdivision, .sixteenths)
        XCTAssertEqual(kept.swing, .light)

        let moved = MetronomePresetSheet.savedDrillPlan(
            NewExercisePlan(name: "Moved", command: 96, signature: threeFour, template: .basic,
                            instrument: .guitar, strum: nil, fretboard: nil, chords: nil, strumChords: nil,
                            songs: []),
            from: setting)
        XCTAssertNil(moved.beats, "another meter starts from its own row")
        XCTAssertEqual(moved.subdivision, .sixteenths)
        XCTAssertEqual(moved.swing, .light)
    }

    /// Save as exercise and Make exercise carry the band (ADR 0368 D7): the click's switch and level, the
    /// drone, the chords and the drums, as they stood, the chords as a loop of the drill's own (ADR 0369
    /// D8). A drill with no root keeps the drone's key.
    func testADrillSavedFromTheMetronomeCarriesTheBandAndItsChords() throws {
        let context = try makeContext()
        var band = BandSetup(clickOn: false, clickLevel: 0.6)
        band.drone.isOn = true
        band.drone.pitchClass = 4
        band.drone.followsChords = false
        band.chords.isOn = true
        band.groove.isOn = true
        let setting = MetronomePresetSetting(bpm: 96, signature: .standard, beats: BeatState.defaults(for: .standard),
                                             grouping: [4], subdivision: .none, swing: .straight, band: band)

        let plan = MetronomePresetSheet.savedDrillPlan(makePlan(name: "Banded"), from: setting)
        var carried = band
        carried.chords.followsDrill = false
        XCTAssertEqual(plan.band, carried, "the chords weren't carried as the drill's own")
        let exercise = try XCTUnwrap(plan.finalise(in: context))
        try context.save()

        XCTAssertEqual(exercise.band, carried.forExercise(beatsPerBar: 4))
        XCTAssertTrue(exercise.band.chords.isOn, "the metronome's chords stayed behind")
        XCTAssertEqual(exercise.band.chords.loop, band.chords.loop)
        XCTAssertTrue(exercise.band.drone.isOn)
        XCTAssertEqual(exercise.band.drone.pitchClass, 4, "the drone lost the key it was saved in")
        XCTAssertFalse(exercise.band.clickOn, "the click's switch")
        XCTAssertEqual(exercise.band.clickLevel, 0.6)

        let plain = try XCTUnwrap(makePlan(name: "No band").finalise(in: context))
        XCTAssertEqual(plain.band, .exerciseStart, "a drill made in Practice starts with the click alone")
        XCTAssertNil(plain.metronomeSetupPayload)
    }

    // MARK: - Helpers

    private func makePlan(name: String,
                          command: Int = 90,
                          template: ExerciseTemplate = .basic,
                          instrument: Instrument = .guitar,
                          strum: StrumPattern? = nil,
                          songs: [Song] = []) -> NewExercisePlan {
        NewExercisePlan(name: name, command: command, signature: .standard, template: template,
                        instrument: instrument, strum: strum, fretboard: nil, chords: nil,
                        strumChords: nil, songs: songs)
    }

    private func makeSong(_ title: String) -> Song {
        Song(title: title, duration: 100, ref: SongRef(id: title, source: .localFile, bookmark: nil))
    }

    private func makeContext() throws -> ModelContext {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(
            for: Song.self, Loop.self, Marker.self, JournalEntry.self, Exercise.self,
            Routine.self, RoutineItem.self, configurations: config)
        return ModelContext(container)
    }
}
