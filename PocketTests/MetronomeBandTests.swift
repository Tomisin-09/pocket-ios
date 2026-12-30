import XCTest
@testable import Pocket

/// The metronome as a band (ADR 0353): the tempo tape's arithmetic, the Ramp tile's words, and the
/// drone belonging to the free-play metronome alone.
final class MetronomeBandTests: XCTestCase {

    // MARK: - The tempo tape (D2)

    func testATapeDragMovesOneTempoEveryEightPointsAndLeftIsFaster() {
        XCTAssertEqual(TempoTape.bpm(from: 90, translation: 0), 90)
        XCTAssertEqual(TempoTape.bpm(from: 90, translation: -80), 100, "ten tempos left")
        XCTAssertEqual(TempoTape.bpm(from: 90, translation: 80), 80)
        XCTAssertEqual(TempoTape.bpm(from: 90, translation: -3), 90, "under half a tempo stays put")
        XCTAssertEqual(TempoTape.bpm(from: 90, translation: -5), 91)
    }

    func testATapeDragStopsAtTheEndsOfTheRange() {
        XCTAssertEqual(TempoTape.bpm(from: 295, translation: -800), 300)
        XCTAssertEqual(TempoTape.bpm(from: 35, translation: 800), 30)
    }

    /// The ruler writes each marking where the readout starts saying it, so the two never disagree.
    func testEachMarkingOnTheTapeStartsWhereTheReadoutStartsSayingIt() {
        let starts = TempoMarking.starts
        XCTAssertEqual(starts.map(\.marking), [.grave, .largo, .larghetto, .adagio, .andante, .moderato,
                                               .allegro, .vivace, .presto, .prestissimo])
        for start in starts {
            XCTAssertEqual(TempoMarking.marking(forBPM: start.from), start.marking, "\(start.marking) at \(start.from)")
            XCTAssertNotEqual(TempoMarking.marking(forBPM: start.from - 1), start.marking, "not before it")
        }
    }

    /// A name is left out where it would run into the next (ADR 0414 D5). At the usual size that's *Larghetto* alone,
    /// 47 points of it in the 48 before *Adagio*.
    func testANameIsLeftOutWhereItWouldRunIntoTheNext() throws {
        let starts = TempoMarking.starts
        let usual = UITraitCollection(preferredContentSizeCategory: .large)
        let size = UIFont.preferredFont(forTextStyle: .caption2, compatibleWith: usual).pointSize
        let font = try XCTUnwrap(UIFont(name: "Futura-Medium", size: size))
        let leftOut = starts.indices.filter { index in
            let width = NSString(string: starts[index].marking.name).size(withAttributes: [.font: font]).width
            let next = index + 1 < starts.count ? starts[index + 1].from : nil
            return !TempoTape.nameFits(width: width, from: starts[index].from, next: next)
        }
        XCTAssertEqual(leftOut.map { starts[$0].marking }, [.larghetto])
        XCTAssertTrue(TempoTape.nameFits(width: 500, from: 200, next: nil), "nothing after the last to run into")
        XCTAssertTrue(TempoTape.nameFits(width: 74, from: 60, next: 70))
        XCTAssertFalse(TempoTape.nameFits(width: 75, from: 60, next: 70), "no room between the two")
    }

    // MARK: - The Ramp tile (D3, D4)

    func testTheRampTileSaysItsStepIntervalAndLimit() {
        XCTAssertEqual(MetronomeView.rampSummary(step: 5, every: 4, unit: .bars, upTo: 110), "+5 every 4 bars, to 110")
        XCTAssertEqual(MetronomeView.rampSummary(step: 2, every: 1, unit: .bars, upTo: 140), "+2 every 1 bar, to 140")
        XCTAssertEqual(MetronomeView.rampSummary(step: 3, every: 30, unit: .seconds, upTo: nil),
                       "+3 every 30 sec, no limit")
    }

    // MARK: - Whose drone (D6; ADR 0368)

    /// The metronome has the whole band, and so does an exercise's run (ADR 0369); every other host, as the
    /// tempo preview, the click alone.
    @MainActor
    func testEachHostHasTheBandsPartsItPlays() {
        let alone = StandaloneMetronomeEngine()
        XCTAssertNil(alone.drone, "a tempo preview has the click alone")
        XCTAssertNil(alone.chords)
        XCTAssertNil(alone.groove)
        let metronome = StandaloneMetronomeEngine(band: .metronome)
        XCTAssertNotNil(metronome.drone)
        XCTAssertNotNil(metronome.chords)
        XCTAssertNotNil(metronome.groove)
        let exercise = StandaloneMetronomeEngine(band: .exercise)
        XCTAssertNotNil(exercise.drone)
        XCTAssertNotNil(exercise.chords, "an exercise's run has no chords (ADR 0369)")
        XCTAssertNotNil(exercise.groove)
    }

    // MARK: - The drums (ADR 0361)

    @MainActor
    private func groove(_ name: String) throws -> MetronomeGroove {
        let suite = "MetronomeBandTests.\(name)"
        UserDefaults().removePersistentDomain(forName: suite)
        addTeardownBlock { UserDefaults().removePersistentDomain(forName: suite) }
        let scheduler = MetronomeScheduler(sampleRate: 44_100, bpm: 90, grid: .standard)
        return MetronomeGroove(sampleRate: 44_100, scheduler: scheduler,
                               defaults: try XCTUnwrap(UserDefaults(suiteName: suite)))
    }

    /// The tile says the groove, or that there's none in the meter yet (D2).
    @MainActor
    func testTheGrooveTileSaysTheGrooveOrThatTheMeterHasNoneYet() throws {
        let drums = try groove("tile")
        XCTAssertEqual(drums.summary(meter: .standard), "Rock")
        drums.change { $0.groove = .jazz }
        XCTAssertEqual(drums.summary(meter: .standard), "Jazz")
        let waltz = try XCTUnwrap(TimeSignature.presets.first { $0.name == "3/4" })
        XCTAssertEqual(drums.summary(meter: waltz), "Pick one for 3/4")
        let five = try XCTUnwrap(TimeSignature.presets.first { $0.name == "5/4" })
        XCTAssertEqual(drums.summary(meter: five), "None in 5/4 yet")
        drums.change { $0.groove = DrumGroove.Name("samba") }
        XCTAssertEqual(drums.summary(meter: .standard), "Needs a newer Red Moon")
    }

    @MainActor
    func testAGrooveChangeIsKeptAndTheNextPlayStartsWithIt() throws {
        let drums = try groove("kept")
        drums.change {
            $0.isOn = true
            $0.groove = .jazz
            $0.level = 0.6
            $0.fills = true
        }
        XCTAssertEqual(drums.voice.volume, 0.6, "the level is heard at once")
        let next = drums.stretchSchedule().schedule
        XCTAssertTrue(next.isOn)
        XCTAssertEqual(next.groove, .jazz)
        let store = try XCTUnwrap(UserDefaults(suiteName: "MetronomeBandTests.kept"))
        XCTAssertEqual(GrooveSettings.load(from: store),
                       GrooveSettings(isOn: true, level: 0.6, groove: .jazz, fills: true),
                       "and the metronome opens with it next time")
    }

    /// A take through the speaker turns the drone and the chords down; the drums keep their level, as the
    /// click does (D5).
    @MainActor
    func testATakeLeavesTheDrumsAtTheirLevel() throws {
        let engine = StandaloneMetronomeEngine(band: .metronome)
        let drums = try XCTUnwrap(engine.groove)
        let level = drums.voice.volume
        engine.setBandDuck(BandDuck.gain)
        engine.applyBandDuck()
        XCTAssertEqual(engine.drone?.duck, BandDuck.gain, "the drone is turned down")
        XCTAssertEqual(engine.chords?.duck, BandDuck.gain)
        XCTAssertEqual(drums.voice.volume, level, "the drums are not")
        engine.setBandDuck(1)
        engine.applyBandDuck()
    }

    @MainActor
    func testMutingTheClickKeepsItsLevel() {
        let engine = StandaloneMetronomeEngine()
        engine.setClickMuted(true)
        XCTAssertTrue(engine.clickMuted)
        XCTAssertEqual(engine.clickLevel, 1)
        engine.setClickMuted(false)
        XCTAssertFalse(engine.clickMuted)
    }

    @MainActor
    func testADroneChangeIsKeptAndANewToneIsBuilt() async throws {
        let suite = "MetronomeBandTests.drone"
        UserDefaults().removePersistentDomain(forName: suite)
        defer { UserDefaults().removePersistentDomain(forName: suite) }
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        let scheduler = MetronomeScheduler(sampleRate: 44_100, bpm: 90, grid: .standard)
        let drone = MetronomeDrone(sampleRate: 44_100, scheduler: scheduler, defaults: defaults)
        XCTAssertFalse(drone.settings.isOn)

        drone.change {
            $0.isOn = true
            $0.pitchClass = 4
        }
        XCTAssertEqual(DroneSettings.load(from: defaults).pitchClass, 4, "kept at once")
        XCTAssertTrue(DroneSettings.load(from: defaults).isOn)
        XCTAssertTrue(drone.stretchSchedule().droneOn, "the next play starts with it on")

        for _ in 0..<100 where !drone.isReady {
            try await Task.sleep(for: .milliseconds(50))
        }
        XCTAssertTrue(drone.isReady, "E's loop was built")
        XCTAssertNotNil(drone.stretchSchedule().latest)
    }
}
