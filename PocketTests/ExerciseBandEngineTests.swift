import XCTest
@testable import Pocket

/// **An exercise's band on its run's engine** (ADR 0368 D4–D6, D8): put on as the exercise keeps it, its
/// drone in the drill's key while it follows it, its click off only under the drone or the drums, and
/// nothing written to the metronome's app settings. Engines on the simulator's audio, never started.
@MainActor
final class ExerciseBandEngineTests: XCTestCase {

    /// A C natural minor scale run, whose board marks C: the drill's key is 0.
    private func scaleInC(band: BandSetup? = nil) -> Exercise {
        let exercise = Exercise(name: "C minor", template: .scales)
        exercise.setFretboardContent(.scale(ScaleRun(scale: .naturalMinor, rootPitchClass: 0, octaves: 1,
                                                     notesPerBeat: 2)))
        if let band { exercise.setBand(band) }
        return exercise
    }

    /// A drone on in its own key, A, with the drums and a quieter click turned off under them.
    private func droneAndDrums() -> BandSetup {
        var band = BandSetup(clickOn: false, clickLevel: 0.4)
        band.drone.isOn = true
        band.drone.level = 0.6
        band.groove.isOn = true
        band.groove.groove = .jazz
        return band
    }

    func testTheExercisesBandIsPutOnItsEngine() throws {
        let engine = StandaloneMetronomeEngine(band: .exercise)
        let exercise = scaleInC(band: droneAndDrums())
        engine.setBand(of: exercise)

        let drone = try XCTUnwrap(engine.drone)
        XCTAssertTrue(drone.settings.isOn)
        XCTAssertEqual(drone.settings.level, 0.6)
        XCTAssertEqual(engine.groove?.settings, droneAndDrums().groove)
        XCTAssertEqual(engine.clickLevel, 0.4)
        XCTAssertTrue(engine.clickMuted, "the click off under the band")
        XCTAssertEqual(engine.exerciseBand, droneAndDrums().forExercise(beatsPerBar: 4),
                       "what Save would write is what was stored")
    }

    /// The drone plays the drill's key, never stored (D4): Save compares and writes its own key, so the
    /// drill moving to another key is heard and arms nothing.
    func testTheDroneFollowsTheDrillsKeyWithoutStoringIt() throws {
        let engine = StandaloneMetronomeEngine(band: .exercise)
        let exercise = scaleInC(band: droneAndDrums())
        XCTAssertEqual(exercise.drillKey, 0)
        engine.setBand(of: exercise)
        let drone = try XCTUnwrap(engine.drone)
        XCTAssertEqual(drone.playedKey, 0, "the drone isn't in the drill's key")
        XCTAssertEqual(engine.exerciseBand.drone.pitchClass, 9, "the drill's key was taken for the drone's own")

        exercise.setFretboardContent(.scale(ScaleRun(scale: .naturalMinor, rootPitchClass: 7, octaves: 1,
                                                     notesPerBeat: 2)))
        engine.followDrill(of: exercise)
        XCTAssertEqual(drone.playedKey, 7, "the drill moved to G and the drone stayed")
        XCTAssertEqual(engine.exerciseBand, droneAndDrums().forExercise(beatsPerBar: 4), "a moved drill armed Save")
    }

    /// Turned off, the drone keeps the key it was playing, as the metronome's does when it stops following
    /// the chords; turned on again, it takes the drill's.
    func testTurningFollowingOffKeepsTheKeyItWasPlaying() throws {
        let engine = StandaloneMetronomeEngine(band: .exercise)
        engine.setBand(of: scaleInC(band: droneAndDrums()))
        let drone = try XCTUnwrap(engine.drone)

        engine.setDroneFollowsDrill(false)
        XCTAssertFalse(drone.settings.followsDrill)
        XCTAssertEqual(drone.settings.pitchClass, 0, "it jumped back to its old key")
        engine.setDroneKey(5)
        XCTAssertEqual(drone.playedKey, 5, "its own key is set from the grid")
        engine.setDroneFollowsDrill(true)
        XCTAssertEqual(drone.playedKey, 0)
    }

    /// A drill that marks no root has nothing to follow: the drone plays its own key.
    func testADrillWithNoKeyLeavesTheDroneItsOwn() throws {
        let exercise = Exercise(name: "Picking", template: .picking)
        exercise.setFretboardContent(.run(.chromaticWarmup))
        exercise.setBand(droneAndDrums())
        XCTAssertNil(exercise.drillKey, "a picking run marks no root")
        let engine = StandaloneMetronomeEngine(band: .exercise)
        engine.setBand(of: exercise)
        XCTAssertEqual(engine.drone?.playedKey, 9)
    }

    /// A meter the drums rest in would leave nothing playing (ADR 0389 D3), so the click comes back.
    func testAMeterTheDrumsRestInBringsTheClickBack() throws {
        let engine = StandaloneMetronomeEngine(band: .exercise)
        var band = BandSetup(clickOn: false, clickLevel: 0.4)
        band.groove.isOn = true
        engine.setBand(of: scaleInC(band: band))
        XCTAssertTrue(engine.clickMuted, "under the drums the click may be off")
        engine.setTimeSignature(try XCTUnwrap(TimeSignature.presets.first { $0.name == "3/4" }))
        XCTAssertFalse(engine.clickMuted, "the exercise went silent")
        engine.syncTimeline()
        XCTAssertFalse(engine.scheduler.withTimeline { $0.clickIsOff }, "and the click isn't heard")
        engine.setClickMuted(true)
        XCTAssertFalse(engine.clickMuted, "it went off with nothing playing")
    }

    /// The drone keeps playing where the drums rest, so the click the player turned off stays off.
    func testAMeterTheDrumsRestInLeavesTheClickOffUnderTheDrone() throws {
        let engine = StandaloneMetronomeEngine(band: .exercise)
        var band = BandSetup(clickOn: false, clickLevel: 0.4)
        band.groove.isOn = true
        band.drone.isOn = true
        engine.setBand(of: scaleInC(band: band))
        engine.setTimeSignature(try XCTUnwrap(TimeSignature.presets.first { $0.name == "3/4" }))
        XCTAssertTrue(engine.clickMuted)
    }

    /// The Mix page's line about the click's dead button says which of the two reasons it is (ADR 0389 D3).
    func testTheMixPageSaysWhyTheClickStaysOn() throws {
        let engine = StandaloneMetronomeEngine(band: .exercise)
        engine.setBand(of: scaleInC())
        XCTAssertEqual(engine.clickStaysOnLine, "The click turns off while another part plays.")
        try XCTUnwrap(engine.groove).change { $0.isOn = true }
        XCTAssertNil(engine.clickStaysOnLine, "the drums play in 4/4, so the button works")
        engine.setTimeSignature(try XCTUnwrap(TimeSignature.presets.first { $0.name == "3/4" }))
        XCTAssertEqual(engine.clickStaysOnLine, "The drums are resting, so the click stays on.")
    }

    /// D5: with nothing else on the click can't go off, and turning the last other part off brings it back.
    func testTheClickGoesOffOnlyWhileTheDroneOrTheDrumsPlay() throws {
        let engine = StandaloneMetronomeEngine(band: .exercise)
        engine.setBand(of: scaleInC())
        XCTAssertFalse(engine.clickCanGoOff)
        engine.setClickMuted(true)
        XCTAssertFalse(engine.clickMuted, "the click went off with nothing else playing")

        let drone = try XCTUnwrap(engine.drone)
        drone.change { $0.isOn = true }
        engine.setClickMuted(true)
        XCTAssertTrue(engine.clickMuted, "under the drone the click may go off")
        drone.change { $0.isOn = false }
        XCTAssertFalse(engine.clickMuted, "turning the drone off left the run silent")
        engine.syncTimeline()
        XCTAssertFalse(engine.scheduler.withTimeline { $0.clickIsOff }, "and the click isn't heard")
    }

    /// The metronome's click may go off alone, as it always could: the rule is an exercise's.
    func testTheMetronomesClickCanStillGoOffAlone() {
        let engine = StandaloneMetronomeEngine(band: .metronome)
        engine.setClickMuted(true)
        XCTAssertTrue(engine.clickMuted)
        engine.setClickMuted(false)
    }

    /// The tempo preview and a freeform block keep the click alone (D8): an exercise's band, its click's
    /// level and switch included, doesn't reach them.
    func testAnEngineThatPlaysNoBandIgnoresTheExercises() {
        let engine = StandaloneMetronomeEngine()
        engine.setBand(of: scaleInC(band: droneAndDrums()))
        XCTAssertNil(engine.drone)
        XCTAssertEqual(engine.clickLevel, 1)
        XCTAssertFalse(engine.clickMuted)
    }

    /// D6: an exercise's band is its own. Setting it up writes nothing to the app settings the metronome's
    /// band opens with.
    func testAnExercisesBandKeepsNothingInAppSettings() throws {
        let keys = [AppSettings.Key.droneOn, AppSettings.Key.droneKey, AppSettings.Key.droneLevel,
                    AppSettings.Key.droneSound, AppSettings.Key.grooveOn, AppSettings.Key.grooveLevel,
                    AppSettings.Key.groove, AppSettings.Key.grooveFills, AppSettings.Key.clickLevel]
        let standard = UserDefaults.standard
        let stored = keys.map { standard.object(forKey: $0) }
        // Put back whatever a failure wrote, so the metronome's settings outlive this test.
        defer { zip(keys, stored).forEach { standard.set($1, forKey: $0) } }
        let before = stored.map { $0.map { "\($0)" } }

        let engine = StandaloneMetronomeEngine(band: .exercise)
        engine.setBand(of: scaleInC(band: droneAndDrums()))
        engine.drone?.change {
            $0.pitchClass = 3
            $0.sound = .pad
        }
        engine.groove?.change { ($0.level, $0.fills) = (0.2, true) }
        engine.setClickLevel(0.25)

        XCTAssertEqual(keys.map { standard.object(forKey: $0).map { "\($0)" } }, before,
                       "an exercise's band reached the metronome's settings")
    }

    /// An exercise's drone builds its loop only once it's on (D6): most runs have no drone, and build none.
    func testAnExercisesDroneBuildsNothingUntilItsOn() async throws {
        let scheduler = MetronomeScheduler(sampleRate: 44_100, bpm: 90, grid: .standard)
        let drone = MetronomeDrone(sampleRate: 44_100, scheduler: scheduler, defaults: nil)
        XCTAssertEqual(drone.settings, DroneSettings(), "an exercise's drone starts from the starting settings")
        drone.follow(drillKey: 2)
        drone.change { $0.sound = .reed }
        // Asked when the build would start, not after one could have finished, so no wait can hide one.
        XCTAssertNil(drone.requested, "a drone that's off started building a loop")

        drone.change { $0.isOn = true }
        for _ in 0..<100 where !drone.isReady {
            try await Task.sleep(for: .milliseconds(50))
        }
        XCTAssertTrue(drone.isReady, "turned on, it built its loop")
        drone.follow(drillKey: 4)
        XCTAssertFalse(drone.isReady, "a new drill key is a new loop")
        for _ in 0..<100 where !drone.isReady {
            try await Task.sleep(for: .milliseconds(50))
        }
        XCTAssertTrue(drone.isReady, "the drill's key was built")
        XCTAssertNotNil(drone.stretchSchedule().latest)
    }
}
