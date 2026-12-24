import XCTest
@testable import Pocket

/// **A metronome preset** (ADR 0346): what it stores, what *Update* says, its name, and that a backup
/// carries it. Presets are left uninserted (`docs/swiftdata-gotchas.md`).
@MainActor
final class MetronomePresetTests: XCTestCase {

    private let date = Date(timeIntervalSince1970: 1_700_000_000)

    private func signature(_ name: String) throws -> TimeSignature {
        try XCTUnwrap(TimeSignature.presets.first { $0.name == name })
    }

    private func setting(_ bpm: Int, _ meter: String = "4/4", beats: [BeatState]? = nil,
                         grouping: [Int]? = nil) throws -> MetronomePresetSetting {
        let signature = try signature(meter)
        return MetronomePresetSetting(bpm: bpm, signature: signature,
                                      beats: beats ?? BeatState.defaults(for: signature),
                                      grouping: grouping ?? signature.defaultGrouping)
    }

    /// A bar that is nothing's default: its own grouping and its own row.
    private func unusualBar() throws -> MetronomePresetSetting {
        try setting(88, "7/8", beats: [.accent, .ghost, .beat, .off, .accent, .beat, .beat], grouping: [2, 2, 3])
    }

    // MARK: - What a preset stores

    func testAPresetPutsBackTheTempoAndBarItWasSavedWith() throws {
        let saved = try unusualBar()
        XCTAssertEqual(MetronomePreset(name: "Odd", setting: saved).setting, saved)
    }

    func testUpdateWritesTheWholeBarOverTheOldOne() throws {
        let preset = MetronomePreset(name: "Odd", setting: try unusualBar())
        let plain = try setting(120)
        preset.write(plain)
        XCTAssertEqual(preset.setting, plain)
        XCTAssertNil(preset.metronomeSetupPayload, "a meter's own row and grouping store nothing")
    }

    func testATempoOutsideTheMetronomesRangeIsHeldToIt() throws {
        let preset = MetronomePreset(name: "Fast", setting: try setting(90))
        preset.bpm = 900
        XCTAssertEqual(preset.setting.bpm, StandaloneMetronomeEngine.bpmRange.upperBound)
    }

    // MARK: - The name

    func testANameIsTrimmedAndHeldToTheLimit() {
        XCTAssertEqual(MetronomePreset.committedName("  Warm up  "), "Warm up")
        XCTAssertEqual(MetronomePreset.committedName("abcdefghijklmnopqrstuvwxyz"), "abcdefghijklmnopqrstuvwx")
        XCTAssertEqual(MetronomePreset.committedName("abcdefghijklmnopqrstuvw yz"), "abcdefghijklmnopqrstuvw")
        XCTAssertEqual(MetronomePreset.committedName("   "), "")
    }

    // MARK: - What Update says

    func testNothingToUpdateWhenTheScreenSaysWhatThePresetSays() throws {
        XCTAssertNil(MetronomePresetChange(preset: try setting(80), screen: try setting(80)))
    }

    func testTheButtonNamesTheTempoAndTheMeter() throws {
        let change = MetronomePresetChange(preset: try setting(80), screen: try setting(88, "7/8"))
        XCTAssertEqual(change?.summary, "80 → 88 BPM, 7/8")
        XCTAssertEqual(change?.spokenSummary, "80 to 88 beats per minute, 7/8")
    }

    func testAChangeInsideTheMeterIsNamedByItsGroupingOrItsRow() throws {
        let regrouped = MetronomePresetChange(preset: try setting(80, "7/8"),
                                              screen: try setting(80, "7/8", grouping: [2, 2, 3]))
        XCTAssertEqual(regrouped?.summary, "2+2+3")

        let row: [BeatState] = [.accent, .ghost, .beat, .beat]
        let edited = MetronomePresetChange(preset: try setting(80), screen: try setting(80, beats: row))
        XCTAssertEqual(edited?.summary, "beat row")
    }

    // MARK: - The feel and the band (ADR 0364)

    private func band(click: Bool = true, drone: Bool = false, chords: Bool = false,
                      groove: Bool = false) -> BandSetup {
        var setup = BandSetup(clickOn: click)
        setup.drone.isOn = drone
        setup.chords.isOn = chords
        setup.groove.isOn = groove
        return setup
    }

    private func banded(_ bpm: Int = 96, _ meter: String = "4/4", subdivision: Subdivision = .none,
                        swing: Swing = .straight, band: BandSetup?) throws -> MetronomePresetSetting {
        let signature = try signature(meter)
        return MetronomePresetSetting(bpm: bpm, signature: signature, beats: BeatState.defaults(for: signature),
                                      grouping: signature.defaultGrouping, subdivision: subdivision,
                                      swing: swing, band: band)
    }

    func testAPresetKeepsTheFeelAndTheBand() throws {
        var kept = band(click: false, drone: true, groove: true)
        kept.drone.followsChords = false
        kept.drone.pitchClass = 2
        kept.groove.groove = .jazz
        kept.chords.loop.setChord(nil, atBar: 1)
        let saved = try banded(subdivision: .eighths, swing: .medium, band: kept)
        XCTAssertEqual(MetronomePreset(name: "Late", setting: saved).setting, saved)
    }

    func testAPresetSavedBeforeTheBandHasNone() throws {
        let preset = MetronomePreset(name: "Odd", setting: try unusualBar())
        XCTAssertNotNil(preset.metronomeSetupPayload)
        XCTAssertNil(preset.setting.band, "so it loads as the click alone")
        XCTAssertEqual(preset.setting.subdivision, Subdivision.none)
        XCTAssertEqual(preset.setting.swing, .straight)
    }

    func testASwingItsSubdivisionCantPlayReadsAsStraight() throws {
        let preset = MetronomePreset(name: "Odd", setting: try setting(80))
        preset.metronomeSetupPayload = Data(#"{"subdivision":"triplets","swing":"hard"}"#.utf8)
        XCTAssertEqual(preset.setting.subdivision, .triplets)
        XCTAssertEqual(preset.setting.swing, .straight)
    }

    func testUpdateWritesTheBandAndKeepsItWhenGivenNone() throws {
        let preset = MetronomePreset(name: "Late", setting: try banded(band: band(drone: true)))
        preset.write(try banded(band: band(groove: true)))
        XCTAssertEqual(preset.setting.band, band(groove: true))
        preset.write(try banded(band: nil))
        XCTAssertEqual(preset.setting.band, band(groove: true), "a metronome with no band leaves the preset's")
    }

    func testTheListLineNamesWhatPlays() throws {
        XCTAssertEqual(try banded(band: nil).summary, "96 BPM · 4/4")
        XCTAssertEqual(try banded(band: band()).summary, "96 BPM · 4/4")
        XCTAssertEqual(try banded(band: band(drone: true, chords: true, groove: true)).summary,
                       "96 BPM · 4/4 · drone · chords · Rock")
        XCTAssertEqual(try banded(band: band(click: false, drone: true)).summary, "96 BPM · 4/4 · no click · drone")
        XCTAssertEqual(try banded(96, "3/4", band: band(groove: true)).summary, "96 BPM · 3/4",
                       "a groove with none in 3/4 doesn't play, so it isn't named")
    }

    /// ADR 0389 D1: it rests, so it isn't named, and reading it changes nothing to update.
    func testAGrooveFromANewerRedMoonIsntNamedAndOffersNoUpdate() throws {
        var newer = band(groove: true)
        newer.groove.groove = DrumGroove.Name("samba")
        let preset = try banded(band: newer)
        XCTAssertEqual(preset.summary, "96 BPM · 4/4")
        XCTAssertNil(MetronomePresetChange(preset: preset, screen: preset))
    }

    func testUpdateNamesTheSubdivisionOrTheSwing() throws {
        let straight = try banded(band: band())
        let eighths = try banded(subdivision: .eighths, band: band())
        let swung = try banded(subdivision: .eighths, swing: .light, band: band())
        XCTAssertEqual(MetronomePresetChange(preset: straight, screen: eighths)?.summary, "eighths")
        XCTAssertEqual(MetronomePresetChange(preset: swung, screen: eighths)?.summary, "swing")
        XCTAssertEqual(MetronomePresetChange(preset: swung, screen: straight)?.summary, "no subdivision",
                       "the subdivision's word covers the swing it takes with it")
    }

    func testUpdateNamesEachPartThenTheMix() throws {
        var screen = band(drone: true, groove: true)
        screen.chords.level = 0.3
        let change = MetronomePresetChange(preset: try banded(80, band: band()),
                                           screen: try banded(88, "7/8", subdivision: .eighths, band: screen))
        XCTAssertEqual(change?.summary, "80 → 88 BPM, 7/8, eighths, drone, groove, mix")
        XCTAssertEqual(change?.spokenSummary, "80 to 88 beats per minute, 7/8, eighths, drone, groove, mix")
    }

    /// A preset saved before the band reads as the click alone (D4): a part playing now is offered, and
    /// a level never is, since the click alone takes the screen's.
    func testABandlessPresetOffersThePartsThatPlay() throws {
        let old = try banded(band: nil)
        XCTAssertNil(MetronomePresetChange(preset: old, screen: try banded(band: band())))
        var droning = band(drone: true)
        droning.drone.level = 0.2
        XCTAssertEqual(MetronomePresetChange(preset: old, screen: try banded(band: droning))?.band, ["drone"])
        XCTAssertEqual(MetronomePresetChange(preset: old, screen: try banded(band: band(click: false)))?.band,
                       ["click"])
    }

    // MARK: - Backups

    private func exported(_ preset: MetronomePreset) -> PracticeArchive {
        var source = ArchiveSource()
        source.metronomePresets = [preset]
        return ArchiveBuilder.snapshot(from: source, appVersion: "1.7", includesTakeAudio: false,
                                       exportedAt: date)
    }

    func testABackupCarriesAPresetThereAndBack() throws {
        let preset = MetronomePreset(name: "Odd", setting: try unusualBar())
        let read = try ArchiveBuilder.decode(ArchiveBuilder.encode(exported(preset)))
        let landing = ArchiveRestoreWriter.materialize(read, existing: RestoreExistingKeys())
        let landed = try XCTUnwrap(landing.metronomePresets.first)
        XCTAssertEqual(landed.uid, preset.uid)
        XCTAssertEqual(landed.name, "Odd")
        XCTAssertEqual(landed.setting, preset.setting)
        XCTAssertEqual(landing.rowCount, 1)
    }

    func testABackupCarriesTheFeelAndTheBand() throws {
        let saved = try banded(subdivision: .sixteenths, swing: .hard, band: band(click: false, chords: true))
        let preset = MetronomePreset(name: "Late", setting: saved)
        let read = try ArchiveBuilder.decode(ArchiveBuilder.encode(exported(preset)))
        let landing = ArchiveRestoreWriter.materialize(read, existing: RestoreExistingKeys())
        XCTAssertEqual(try XCTUnwrap(landing.metronomePresets.first).setting, saved)
    }

    func testARestoreSkipsAPresetAlreadyThereAndCountsIt() throws {
        let preset = MetronomePreset(name: "Odd", setting: try unusualBar())
        var existing = RestoreExistingKeys()
        existing.metronomePresetUIDs = [preset.uid]
        let archive = exported(preset)
        XCTAssertTrue(ArchiveRestoreWriter.materialize(archive, existing: existing).metronomePresets.isEmpty)
        let plan = RestorePlan.make(for: archive, existing: existing, takeAudio: [])
        XCTAssertEqual(plan.lines.first { $0.kind == .metronomePresets }?.alreadyPresent, 1)
        XCTAssertEqual(RestorePlan.Kind.metronomePresets.label, "Metronome presets")
    }

    /// An archive from before 0346 has no such key, and one missing non-optional key fails the file.
    func testABackupWrittenBeforePresetsStillDecodes() throws {
        let data = try ArchiveBuilder.encode(exported(MetronomePreset(name: "Odd", setting: try setting(80))))
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertNotNil(object.removeValue(forKey: "metronomePresets"))
        let read = try ArchiveBuilder.decode(JSONSerialization.data(withJSONObject: object))
        XCTAssertNil(read.metronomePresets)
    }
}
