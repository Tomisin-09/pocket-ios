import XCTest
@testable import Pocket

/// **A drill's own notes on its run's engine** (ADR 0416): put on as the exercise keeps them, the drill's as it's drawn,
/// turned down under a take, the click off under them only where there are some, and the guitar in memory only while they
/// play. Engines on the simulator's audio, never started.
@MainActor
final class DrillNotesOnTheRunTests: XCTestCase {

    private func scaleInC(band: BandSetup) -> Exercise {
        let exercise = Exercise(name: "C minor", template: .scales)
        exercise.setFretboardContent(.scale(ScaleRun(scale: .naturalMinor, rootPitchClass: 0, octaves: 1,
                                                     notesPerBeat: 2)))
        exercise.setBand(band)
        return exercise
    }

    private func notesAlone() -> BandSetup {
        BandSetup(clickOn: false, notes: NotesSettings(isOn: true, level: 0.5))
    }

    func testTheDrillsNotesArePutOnItsEngine() throws {
        let engine = StandaloneMetronomeEngine(band: .exercise)
        let exercise = scaleInC(band: notesAlone())
        engine.setBand(of: exercise)
        let notes = try XCTUnwrap(engine.notes)
        XCTAssertTrue(notes.plays)
        XCTAssertEqual(notes.line, exercise.fretboardDrill.flatMap(DrillLine.init))
        XCTAssertEqual(notes.voice.volume, 0.5)
        XCTAssertTrue(engine.clickMuted, "the click may go off under them")
        XCTAssertEqual(engine.exerciseBand, exercise.band, "putting a band on armed Save")
    }

    /// *Edit shape* gives them the drill as it's drawn now. On the bass there are none to play, so the click comes back,
    /// and the switch waits for a guitar.
    func testTheNotesFollowTheDrillAndRestWhereThereAreNone() throws {
        let engine = StandaloneMetronomeEngine(band: .exercise)
        let exercise = scaleInC(band: notesAlone())
        engine.setBand(of: exercise)
        let notes = try XCTUnwrap(engine.notes)
        let first = notes.line

        exercise.setFretboardContent(.scale(ScaleRun(scale: .naturalMinor, rootPitchClass: 7, octaves: 1,
                                                     notesPerBeat: 2)))
        engine.followDrill(of: exercise)
        XCTAssertNotNil(notes.line)
        XCTAssertNotEqual(notes.line, first, "the drill moved to G and its notes stayed")
        XCTAssertTrue(engine.clickMuted)

        exercise.instrument = .bass
        exercise.setFretboardContent(.scale(.eMinorPentatonicBass))
        engine.followDrill(of: exercise)
        XCTAssertNil(notes.line)
        XCTAssertFalse(notes.plays)
        XCTAssertTrue(notes.settings.isOn, "the switch went with them")
        XCTAssertFalse(engine.clickMuted, "nothing was left playing")
        XCTAssertFalse(engine.clickCanGoOff)

        let opened = StandaloneMetronomeEngine(band: .exercise)
        opened.setBand(of: exercise)
        XCTAssertFalse(opened.clickMuted, "it opened silent")
        XCTAssertEqual(opened.exerciseBand, exercise.band, "opening it armed Save")
    }

    /// A take through a speaker turns them down with the drone and the chords (0360 D2), and only the click is left alone.
    func testATakeTurnsTheDrillsNotesDown() throws {
        let engine = StandaloneMetronomeEngine(band: .exercise)
        engine.setBand(of: scaleInC(band: notesAlone()))
        let notes = try XCTUnwrap(engine.notes)
        engine.setBandDuck(BandDuck.gain)
        engine.applyBandDuck()                       // as the next play stretch begins
        XCTAssertEqual(notes.voice.volume, 0.5 * BandDuck.gain, accuracy: 1e-6)
        notes.change { $0.level = 0.8 }
        XCTAssertEqual(notes.voice.volume, 0.8 * BandDuck.gain, accuracy: 1e-6, "a fader moved under a take lifted it")
        engine.setBandDuck(1)
        engine.applyBandDuck()
        XCTAssertEqual(notes.voice.volume, 0.8, accuracy: 1e-6)
    }

    /// They need a drill: the free-play metronome has none, and nor do the tempo preview and a freeform block.
    func testOnlyAnExercisesRunHasNotes() {
        XCTAssertNil(StandaloneMetronomeEngine(band: .metronome).notes)
        XCTAssertNil(StandaloneMetronomeEngine().notes)
    }

    /// The recordings are 35 MB in memory, so they're loaded when they're wanted and let go when they aren't.
    func testTheGuitarIsLoadedOnlyWhileItsNotesPlay() async throws {
        let scheduler = MetronomeScheduler(sampleRate: 44_100, bpm: 90, grid: .standard)
        let notes = MetronomeNotes(sampleRate: 44_100, scheduler: scheduler)
        notes.change { $0.isOn = true }
        XCTAssertFalse(notes.plays, "there's no drill to play")
        XCTAssertFalse(notes.stretchSchedule().schedule.isOn && notes.stretchSchedule().schedule.line != nil)

        notes.follow(ScaleRun.aMinorPentatonic.expanded(instrument: .guitar, beatsPerBar: 4))
        XCTAssertTrue(notes.plays)
        XCTAssertFalse(notes.isLoaded, "it was loaded before it could be")
        for _ in 0..<200 where !notes.isLoaded { try await Task.sleep(for: .milliseconds(50)) }
        XCTAssertTrue(notes.isLoaded, "the guitar never loaded")
        XCTAssertNotNil(notes.stretchSchedule().bank)

        notes.change { $0.isOn = false }
        XCTAssertFalse(notes.isLoaded, "it was kept with nothing to play")
        XCTAssertNil(notes.stretchSchedule().bank)
    }
}
