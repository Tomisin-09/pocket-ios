import XCTest
@testable import Pocket

/// **An exercise's chords on its run's engine** (ADR 0369): a chord drill's followed and never kept, Follow
/// turned off keeping what played, a loop of a scale's own kept in its key as *Edit shape* moves it, a drill
/// the band can't follow playing its own loop, and the click going off under the chords. Engines on the
/// simulator's audio, never started, the chords never turned on, so no recorded notes load.
@MainActor
final class ExerciseChordsEngineTests: XCTestCase {

    /// G for two beats, C for two: a bar of two chords.
    private func changes() -> Exercise {
        let exercise = Exercise(name: "Changes", template: .chords)
        exercise.setChordProgression(ChordProgression(changes: [ChordChange(ChordVoicing.gMajor, beats: 2),
                                                                ChordChange(ChordVoicing.cMajor, beats: 2)]))
        return exercise
    }

    private func scale(root: Int) -> FretboardContent {
        .scale(ScaleRun(scale: .naturalMinor, rootPitchClass: root, octaves: 1, notesPerBeat: 2))
    }

    func testAChordDrillsChordsAreFollowedAndNeverKept() throws {
        let engine = StandaloneMetronomeEngine(band: .exercise)
        engine.setBand(of: changes())
        let chords = try XCTUnwrap(engine.chords)

        XCTAssertTrue(chords.followsDrillChords)
        XCTAssertEqual(chords.playedLoop.bars.map(\.name), ["G | C"])
        XCTAssertEqual(engine.exerciseBand, .exerciseStart, "the drill's chords were kept on the exercise")

        chords.change { $0.loop.sound = .guitar }
        XCTAssertEqual(chords.playedLoop.sound, .guitar, "the page's sound didn't reach the drill's chords")
        XCTAssertEqual(chords.playedLoop.bars.map(\.name), ["G | C"])
    }

    /// Turned off, the chords it was following become its own (D1): nothing jumps, and they're kept.
    func testTurningFollowOffKeepsTheChordsItWasPlaying() throws {
        let engine = StandaloneMetronomeEngine(band: .exercise)
        engine.setBand(of: changes())
        let chords = try XCTUnwrap(engine.chords)

        engine.setChordsFollowDrill(false)
        XCTAssertFalse(chords.followsDrillChords)
        XCTAssertEqual(chords.settings.loop.bars.map(\.name), ["G | C"], "it jumped to other chords")
        XCTAssertEqual(engine.exerciseBand.chords.loop.bars.map(\.name), ["G | C"], "its own loop isn't kept")
        XCTAssertFalse(engine.exerciseBand.chords.followsDrill)

        chords.change { $0.loop.setChord(LoopChord(letter: 1), atBar: 0) }
        XCTAssertEqual(chords.playedLoop.bars.first?.chord?.name, "D", "its own loop can't be changed")
        engine.setChordsFollowDrill(true)
        XCTAssertEqual(chords.playedLoop.bars.map(\.name), ["G | C"], "turned on, it didn't take the drill's")
    }

    /// A scale has no chords: its loop is its own, in its key, and moves with the drill (D1).
    func testAScalesOwnLoopIsInItsKeyAndMovesWithIt() throws {
        let exercise = Exercise(name: "Scale", template: .scales)
        exercise.setFretboardContent(scale(root: 9))
        let engine = StandaloneMetronomeEngine(band: .exercise)
        engine.setBand(of: exercise)
        let chords = try XCTUnwrap(engine.chords)

        XCTAssertFalse(chords.followsDrillChords)
        XCTAssertEqual(chords.drillHarmony, .none)
        XCTAssertEqual(chords.playedLoop.key, 9, "the loop isn't in the drill's key")
        XCTAssertEqual(chords.playedLoop.bars.first?.name, "A")
        XCTAssertEqual(engine.exerciseBand, .exerciseStart, "opening a drill in A armed Save")

        exercise.setFretboardContent(scale(root: 7))
        engine.followDrill(of: exercise)
        XCTAssertEqual(chords.playedLoop.key, 7, "the drill moved to G and the chords stayed")
        XCTAssertEqual(chords.playedLoop.bars.first?.name, "G")
        XCTAssertEqual(engine.exerciseBand, .exerciseStart, "a moved drill armed Save")

        // A chord picked by name lands as it reads, in the drill's key, and is kept there.
        chords.change { $0.loop.setChord(LoopChord(letter: 0), atBar: 1) }
        XCTAssertEqual(chords.playedLoop.bars.map(\.name).prefix(2), ["G", "C"], "the chord picked isn't the one heard")
        XCTAssertEqual(engine.exerciseBand.chords.loop.key, 7)

        chords.change { $0.loop.setKey(2) }
        XCTAssertEqual(chords.playedLoop.key, 7, "the loop left the drill's key")
    }

    /// A drill changing every beat has chords the band can't follow (D2): Follow can't be on, and its own
    /// loop plays.
    func testADrillTheBandCantFollowPlaysItsOwnLoop() throws {
        let exercise = Exercise(name: "Every beat", template: .chords)
        exercise.setChordProgression(ChordProgression(changes: [ChordVoicing.gMajor, ChordVoicing.cMajor,
                                                                ChordVoicing.dMajor, ChordVoicing.gMajor]
                                                                .map { ChordChange($0, beats: 1) }))
        let engine = StandaloneMetronomeEngine(band: .exercise)
        engine.setBand(of: exercise)
        let chords = try XCTUnwrap(engine.chords)

        XCTAssertEqual(chords.drillHarmony, .cannotFollow(.moreThanTwoInABar))
        XCTAssertFalse(chords.followsDrillChords)
        XCTAssertEqual(chords.playedLoop, chords.settings.loop)
    }

    /// D7: the click can go off while the chords play, and comes back when they stop.
    func testTheClickCanGoOffUnderTheChords() throws {
        let engine = StandaloneMetronomeEngine(band: .exercise)
        engine.setBand(of: changes())
        let chords = try XCTUnwrap(engine.chords)
        engine.setClickMuted(true)
        XCTAssertFalse(engine.clickMuted, "the click went off with nothing else playing")

        chords.change { $0.isOn = true }
        engine.setClickMuted(true)
        XCTAssertTrue(engine.clickMuted, "under the chords the click can't go off")
        chords.change { $0.isOn = false }
        XCTAssertFalse(engine.clickMuted, "turning the chords off left the run silent")
    }

    /// The chords on an exercise write nothing to the metronome's app settings (ADR 0368 D6).
    func testAnExercisesChordsKeepNothingInAppSettings() throws {
        let keys = [AppSettings.Key.chordsOn, AppSettings.Key.chordsLevel, AppSettings.Key.chordsLoop]
        let standard = UserDefaults.standard
        let stored = keys.map { standard.object(forKey: $0) }
        defer { zip(keys, stored).forEach { standard.set($1, forKey: $0) } }
        let before = stored.map { $0.map { "\($0)" } }

        let engine = StandaloneMetronomeEngine(band: .exercise)
        engine.setBand(of: changes())
        engine.setChordsFollowDrill(false)
        engine.chords?.change {
            $0.level = 0.3
            $0.loop.setBarCount(3)
        }
        XCTAssertEqual(keys.map { standard.object(forKey: $0).map { "\($0)" } }, before,
                       "an exercise's chords reached the metronome's settings")
    }
}
