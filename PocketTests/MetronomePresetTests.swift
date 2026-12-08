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
