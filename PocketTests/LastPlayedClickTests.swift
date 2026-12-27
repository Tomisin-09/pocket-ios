import XCTest
@testable import Pocket

/// What the Metronome last played, kept for its widget (ADR 0396 D4) and for the next time it opens (ADR 0415 D2).
@MainActor
final class LastPlayedClickTests: XCTestCase {

    private func makeDefaults() throws -> UserDefaults {
        let name = "LastPlayedClickTests"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defaults.removePersistentDomain(forName: name)
        addTeardownBlock { defaults.removePersistentDomain(forName: name) }
        return defaults
    }

    /// A tempo, an odd bar with its own row and the feel. The band isn't kept: what's on the Metronome by then is newer,
    /// chords written since included, and it goes under what comes back.
    func testItComesBackOverTheBandThatsThere() throws {
        let defaults = try makeDefaults()
        XCTAssertNil(LastPlayedClick.kept(in: defaults))
        var band = BandSetup(clickOn: true, clickLevel: 0.5)
        band.drone.isOn = true
        band.groove.isOn = true
        let seven = try XCTUnwrap(TimeSignature.presets.first { $0.name == "7/8" })
        let played = MetronomePresetSetting(
            bpm: 133, signature: seven, beats: [.accent, .ghost, .beat, .off, .accent, .beat, .beat],
            grouping: [2, 2, 3], subdivision: .eighths, swing: .light, band: band)
        LastPlayedClick(played).keep(in: defaults)
        let back = try XCTUnwrap(LastPlayedClick.kept(in: defaults)).setting
        XCTAssertEqual(back, played.over(nil))
        var since = BandSetup(clickOn: true, clickLevel: 0.8)
        since.chords.isOn = true
        XCTAssertEqual(back.over(since).band, since)
        XCTAssertEqual(back.over(since).bpm, 133)
        XCTAssertEqual(back.over(since).beats, played.beats)
    }

    func testTheWidgetSaysItsTempoAndMeter() throws {
        let three = try XCTUnwrap(TimeSignature.presets.first { $0.name == "3/4" })
        let played = LastPlayedClick(MetronomePresetSetting(
            bpm: 152, signature: three, beats: BeatState.defaults(for: three), grouping: three.defaultGrouping))
        let said = WidgetSnapshot.LastClick(played)
        XCTAssertEqual(said, WidgetSnapshot.LastClick(bpm: 152, marking: "Allegro", meter: "3/4"))
    }

    /// From Home it opens on what it last played, stopped, with the band as it was left. A song's tempo carried here
    /// comes in 4/4, whatever that was.
    func testTheMetronomeOpensAsItLastPlayedUnlessASongBroughtATempo() throws {
        let defaults = try makeDefaults()
        let first = MetronomeView.engine(at: nil, lastPlayed: defaults)
        XCTAssertEqual(first.bpm, 90)
        XCTAssertEqual(first.timeSignature.name, "4/4")

        let seven = try XCTUnwrap(TimeSignature.presets.first { $0.name == "7/8" })
        let played = MetronomePresetSetting(
            bpm: 133, signature: seven, beats: [.accent, .ghost, .beat, .off, .accent, .beat, .beat],
            grouping: [2, 2, 3], subdivision: .eighths, swing: .light)
        LastPlayedClick(played).keep(in: defaults)
        let opened = MetronomeView.engine(at: nil, lastPlayed: defaults)
        XCTAssertEqual(opened.presetSetting.over(nil), played)
        XCTAssertEqual(opened.bandSetup, first.bandSetup)
        XCTAssertEqual(opened.transport, .stopped)

        let carried = MetronomeView.engine(at: 96, lastPlayed: defaults)
        XCTAssertEqual(carried.bpm, 96)
        XCTAssertEqual(carried.timeSignature.name, "4/4")

        LastPlayedClick.forget(in: defaults)
        XCTAssertEqual(MetronomeView.engine(at: nil, lastPlayed: defaults).bpm, 90)
    }

    func testSomethingUnreadableIsNothing() throws {
        let defaults = try makeDefaults()
        defaults.set(Data("nonsense".utf8), forKey: AppSettings.Key.lastPlayedClick)
        XCTAssertNil(LastPlayedClick.kept(in: defaults))
    }
}
