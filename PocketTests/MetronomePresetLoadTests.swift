import XCTest
@testable import Pocket

/// **A preset put back on the metronome** (ADR 0364 D4): everything it keeps lands, a preset saved before
/// the band loads as the click alone, a following drone holds the chords' key, and a running ramp stops.
/// The band's parts keep their settings in the app's defaults, which the whole suite shares, so each test
/// puts every one back as it found it.
@MainActor
final class MetronomePresetLoadTests: XCTestCase {

    private static let bandKeys = [
        AppSettings.Key.clickLevel, AppSettings.Key.droneOn, AppSettings.Key.droneKey, AppSettings.Key.droneSound,
        AppSettings.Key.droneVoicing, AppSettings.Key.droneRegister, AppSettings.Key.droneLevel,
        AppSettings.Key.droneFollowsChords, AppSettings.Key.chordsOn, AppSettings.Key.chordsLevel,
        AppSettings.Key.chordsLoop, AppSettings.Key.grooveOn, AppSettings.Key.grooveLevel, AppSettings.Key.groove,
        AppSettings.Key.grooveFills
    ]

    private func keepingTheBand(_ body: () throws -> Void) rethrows {
        let kept = bandAsItIs
        defer { putBack(kept) }
        try body()
    }

    private var bandAsItIs: [(key: String, value: Any?)] {
        Self.bandKeys.map { ($0, UserDefaults.standard.object(forKey: $0)) }
    }

    private func putBack(_ kept: [(key: String, value: Any?)]) {
        let defaults = UserDefaults.standard
        for (key, value) in kept {
            if let value { defaults.set(value, forKey: key) } else { defaults.removeObject(forKey: key) }
        }
    }

    /// A band with every part moved off its starting value.
    private func unusualBand() -> BandSetup {
        var drone = DroneSettings()
        drone.isOn = true
        drone.followsChords = false
        drone.pitchClass = 2
        drone.sound = .reed
        drone.voicing = .rootFifthOctave
        drone.register = .low
        drone.level = 0.4
        var chords = ChordsSettings(droneKey: 7)
        chords.isOn = true
        chords.level = 0.5
        chords.loop.setChord(nil, atBar: 2)
        chords.loop.sound = .guitar
        return BandSetup(clickOn: false, clickLevel: 0.6, drone: drone, chords: chords,
                         groove: GrooveSettings(isOn: true, level: 0.7, groove: .jazz, fills: true))
    }

    private func setting(_ band: BandSetup?) throws -> MetronomePresetSetting {
        let signature = try XCTUnwrap(TimeSignature.presets.first { $0.name == "7/8" })
        return MetronomePresetSetting(bpm: 132, signature: signature,
                                      beats: [.accent, .ghost, .beat, .off, .accent, .beat, .ghost],
                                      grouping: [2, 2, 3], subdivision: .sixteenths, swing: .light, band: band)
    }

    func testALoadedPresetIsWhatTheMetronomeThenShows() throws {
        try keepingTheBand {
            let engine = StandaloneMetronomeEngine(band: .metronome)
            let saved = try setting(unusualBand())
            engine.load(saved)
            XCTAssertEqual(engine.presetSetting, saved)
            XCTAssertNil(MetronomePresetChange(preset: saved, screen: engine.presetSetting), "so Update doesn't show")
        }
    }

    /// The widget's way back in (ADR 0396 D4). Chords written since the click last played are kept nowhere else, and the
    /// click's own switch is on whenever the Metronome opens (ADR 0364 D2).
    func testWhatLastPlayedComesBackOverTheBandAsItWasLeft() throws {
        try keepingTheBand {
            let before = StandaloneMetronomeEngine(band: .metronome)
            before.load(try setting(unusualBand()))
            let last = LastPlayedClick(before.presetSetting)
            before.chords?.change { $0.loop.setChord(nil, atBar: 3) }

            let opened = StandaloneMetronomeEngine(band: .metronome)
            let left = try XCTUnwrap(opened.bandSetup)
            XCTAssertNotEqual(left.chords, unusualBand().chords, "nothing was written since, so this proves nothing")
            opened.load(last)
            XCTAssertEqual(opened.bpm, 132)
            XCTAssertEqual(opened.subdivision, .sixteenths)
            XCTAssertEqual(opened.bandSetup, left)
            XCTAssertFalse(opened.clickMuted, "it plays nothing")
        }
    }

    func testAPresetFromBeforeTheBandLoadsAsTheClickAlone() throws {
        try keepingTheBand {
            let engine = StandaloneMetronomeEngine(band: .metronome)
            engine.load(try setting(unusualBand()))
            let signature = try XCTUnwrap(TimeSignature.presets.first { $0.name == "3/4" })
            engine.load(MetronomePresetSetting(bpm: 70, signature: signature, beats: BeatState.defaults(for: signature),
                                               grouping: signature.defaultGrouping))

            let band = try XCTUnwrap(engine.bandSetup)
            XCTAssertTrue(band.clickOn)
            XCTAssertFalse(band.drone.isOn)
            XCTAssertFalse(band.chords.isOn)
            XCTAssertFalse(band.groove.isOn)
            XCTAssertEqual(band.chords.loop, unusualBand().chords.loop, "the bars are left where they are")
            XCTAssertEqual(band.drone.sound, .reed, "and each part's settings")
            XCTAssertEqual(band.clickLevel, 0.6, "and the levels")
            XCTAssertEqual(engine.bpm, 70)
            XCTAssertEqual(engine.subdivision, Subdivision.none)
            XCTAssertEqual(engine.swing, .straight)
        }
    }

    func testADroneThatFollowsTheChordsLandsInTheirKey() throws {
        try keepingTheBand {
            let engine = StandaloneMetronomeEngine(band: .metronome)
            var band = unusualBand()
            band.drone.followsChords = true
            band.drone.pitchClass = 2       // a band the reader never gives: the engine holds its rule anyway
            engine.load(try setting(band))
            XCTAssertEqual(engine.drone?.settings.pitchClass, 7, "the chords' key")
            XCTAssertEqual(engine.drone?.settings.sound, .reed, "and the rest as the preset has it")
        }
    }

    // MARK: - What a preset somebody sent waits for before it starts (ADR 0415 D5)

    /// Each part that's on, by itself. One that's off isn't waited for.
    func testTheBandSaysWhenEachPartIsReady() async throws {
        let kept = bandAsItIs
        defer { putBack(kept) }
        let click = BandSetup.clickAlone(over: unusualBand())
        StandaloneMetronomeEngine(band: .metronome).load(try setting(click))     // so each below opens with nothing on
        let parts: [(name: String, turnOn: (inout BandSetup) -> Void)] = [
            ("drone", { $0.drone.isOn = true }), ("chords", { $0.chords.isOn = true }),
            ("groove", { $0.groove.isOn = true })]
        for part in parts {
            var band = click
            part.turnOn(&band)
            let engine = StandaloneMetronomeEngine(band: .metronome)
            XCTAssertFalse(engine.bandIsGettingReady, "nothing's on")
            engine.load(try setting(band))
            XCTAssertTrue(engine.bandIsGettingReady, "the \(part.name) was only just turned on")
            await untilReady(engine)
            XCTAssertFalse(engine.bandIsGettingReady, "the \(part.name) never came")
            engine.load(try setting(click))
        }
    }

    /// A drone in one key that's given another has a loop, and it's the wrong one.
    func testADroneInAnotherKeyIsWaitedFor() async throws {
        let kept = bandAsItIs
        defer { putBack(kept) }
        var band = BandSetup.clickAlone(over: unusualBand())
        band.drone.isOn = true
        let engine = StandaloneMetronomeEngine(band: .metronome)
        engine.load(try setting(band))
        await untilReady(engine)
        XCTAssertFalse(engine.bandIsGettingReady)

        band.drone.pitchClass = 9
        engine.load(try setting(band))
        XCTAssertTrue(engine.bandIsGettingReady)
        await untilReady(engine)
        XCTAssertFalse(engine.bandIsGettingReady)
    }

    /// The wait a sent preset starts after. Three of them, since a busy machine can be longer over a drone than one allows.
    private func untilReady(_ engine: StandaloneMetronomeEngine) async {
        for _ in 0..<3 { await engine.waitForTheBand() }
    }

    // MARK: - The ramp

    /// The ramp stops so it doesn't climb away from what was just loaded; still armed, its next Start
    /// climbs from the preset's tempo (ADR 0346 D3).
    func testARunningRampStopsAndStaysArmed() throws {
        try keepingTheBand {
            let engine = StandaloneMetronomeEngine(band: .metronome)
            engine.setAutomatorMode(.bars)
            engine.automatorRunning = true      // a live run, without starting audio
            engine.load(try setting(nil))
            XCTAssertFalse(engine.automatorRunning)
            XCTAssertTrue(engine.automatorEnabled)
            XCTAssertEqual(engine.automatorStartBPM, 132, "the floor is the preset's tempo")
        }
    }
}
