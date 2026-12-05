import XCTest
@testable import Pocket

/// Which recording a beat plays (ADR 0327): the level picks the take, a missing level falls back to the
/// nearest, alternate takes take turns per level, and the files group by piece and format.
final class SampleKitTests: XCTestCase {

    private func kit(_ files: [String]) -> SampleKit {
        SampleKit(members: files.map {
            let name = SampleName(fileName: $0)
            return .init(id: $0, layer: name.layer, take: name.take)
        })
    }

    private let fullKick = ["kick_s_1.wav", "kick_m_1.wav", "kick_h_1.wav"]

    // MARK: - Levels

    func testAnAccentPlaysHardABeatMediumAndAGhostSoft() {
        let kick = kit(fullKick)
        XCTAssertEqual(kick.files(for: .accent)?.ids, ["kick_h_1.wav"])
        XCTAssertEqual(kick.files(for: .beat)?.ids, ["kick_m_1.wav"])
        XCTAssertEqual(kick.files(for: .ghost)?.ids, ["kick_s_1.wav"])
        XCTAssertEqual(kick.files(for: .subdivision)?.ids, ["kick_s_1.wav"])
    }

    /// The test batch: one medium file per drum. Every level plays it, as recorded.
    func testAKitWithOneLevelPlaysItForEveryLevel() {
        let snare = kit(["snare_m_1.wav"])
        for level in ClickLevel.allCases {
            XCTAssertEqual(snare.files(for: level)?.ids, ["snare_m_1.wav"], "\(level)")
        }
    }

    func testAMissingLevelTakesTheNearestWithAStrongBeatOverAWeakOne() {
        let ends = kit(["kick_s_1.wav", "kick_h_1.wav"])
        XCTAssertEqual(ends.files(for: .beat)?.layer, .hard)
        let loud = kit(["kick_m_1.wav", "kick_h_1.wav"])
        XCTAssertEqual(loud.files(for: .ghost)?.layer, .medium)
        let quiet = kit(["kick_s_1.wav", "kick_m_1.wav"])
        XCTAssertEqual(quiet.files(for: .accent)?.layer, .medium)
    }

    func testFilesWithoutALayerAnswerEveryLevel() {
        let mutes = kit(["mute_down_2.wav", "mute_down_1.wav"])
        XCTAssertEqual(mutes.files(for: .accent)?.ids, ["mute_down_1.wav", "mute_down_2.wav"])
        XCTAssertNil(SampleKit(members: []).files(for: .beat))
    }

    // MARK: - Takes

    func testTakesOfALevelAlternateWhateverPlaysBetweenThem() {
        let hats = kit(["hat_closed_m_2.wav", "hat_closed_m_1.wav", "hat_closed_s_1.wav", "hat_closed_s_2.wav",
                        "hat_closed_s_3.wav"])
        var playhead = SampleKit.Playhead()
        let played = [ClickLevel.beat, .ghost, .beat, .ghost, .beat, .ghost, .beat].compactMap {
            playhead.next(in: hats, level: $0)
        }
        XCTAssertEqual(played, ["hat_closed_m_1.wav", "hat_closed_s_1.wav", "hat_closed_m_2.wav",
                                "hat_closed_s_2.wav", "hat_closed_m_1.wav", "hat_closed_s_3.wav",
                                "hat_closed_m_2.wav"])
    }

    // MARK: - Rhythms

    private func bar(_ rhythm: AuditionRhythm) -> [ClickLevel?] {
        (0..<rhythm.ticksPerBar).map(rhythm.level(atTick:))
    }

    func testEachRhythmPlaysTheLevelsItSays() {
        XCTAssertEqual(bar(.everyBeat), [.accent, .beat, .beat, .beat])
        XCTAssertEqual(bar(.downbeat), [.beat, nil, nil, nil])
        XCTAssertEqual(bar(.backbeat), [nil, .beat, nil, .beat])
        XCTAssertEqual(bar(.eighths), [.beat, .ghost, .beat, .ghost, .beat, .ghost, .beat, .ghost])
        XCTAssertEqual(bar(.levels), [.accent, .beat, .ghost, nil])
        XCTAssertEqual(AuditionRhythm.everyBeat.level(atTick: 4), .accent, "the bar repeats")
    }

    // MARK: - Groups

    func testTheTestBatchGroupsInTheBriefsOrder() {
        let groups = SampleGroup.groups(fileNames: ["e4_h.wav", "g3_m.wav", "hat_closed_m_1.wav", "snare_m_1.wav",
                                                    "kick_m_1.wav"])
        XCTAssertEqual(groups.map(\.title), ["Kick", "Snare", "Hi-hat, closed", "G3", "E4"])
        XCTAssertEqual(groups.map(\.files), [["kick_m_1.wav"], ["snare_m_1.wav"], ["hat_closed_m_1.wav"],
                                             ["g3_m.wav"], ["e4_h.wav"]])
    }

    func testAPieceGroupsSoftToHardThenByTake() throws {
        let groups = SampleGroup.groups(fileNames: ["kick_h_1.wav", "kick_m_2.wav", "kick_s_1.wav", "kick_m_1.wav"])
        let kick = try XCTUnwrap(groups.first)
        XCTAssertEqual(groups.count, 1)
        XCTAssertEqual(kick.files, ["kick_s_1.wav", "kick_m_1.wav", "kick_m_2.wav", "kick_h_1.wav"])
        XCTAssertEqual(kick.kit.files(for: .beat)?.ids, ["kick_m_1.wav", "kick_m_2.wav"])
    }

    /// A WAV and its conversion are two groups, each played as itself, WAV first.
    func testOnePieceInTwoFormatsIsTwoGroupsNamedByFormat() {
        let groups = SampleGroup.groups(fileNames: ["hat_closed_m_1.m4a", "hat_closed_m_1.wav", "hat_closed_m_1.caf"])
        XCTAssertEqual(groups.map(\.title), ["Hi-hat, closed (WAV)", "Hi-hat, closed (CAF)", "Hi-hat, closed (M4A)"])
        XCTAssertEqual(groups.map(\.files), [["hat_closed_m_1.wav"], ["hat_closed_m_1.caf"], ["hat_closed_m_1.m4a"]])
    }

    func testNotesRunLowToHighAndUnknownNamesComeLast() {
        let groups = SampleGroup.groups(fileNames: ["Kick M 2.wav", "mute_up_1.wav", "g5_m.wav", "e2_m.wav",
                                                    "crash_m_1.wav"])
        XCTAssertEqual(groups.map(\.title), ["Crash", "E2", "G5", "Muted strum, up", "Kick M 2"])
    }

    /// Keys follow the guitar, low to high, and a keys note never joins the guitar note at its pitch.
    func testKeysComeAfterTheGuitarLowToHighAndBeforeUnknownNames() {
        let groups = SampleGroup.groups(fileNames: ["Kick M 2.wav", "keys_a4_h.wav", "mute_up_1.wav", "e4_m.wav",
                                                    "keys_c2_m.wav", "shaker_s_1.wav", "keys_e4_m.wav", "clap_m_1.wav",
                                                    "keys_a4_s.wav"])
        XCTAssertEqual(groups.map(\.title), ["Clap", "Shaker", "E4", "Muted strum, up", "Keys, C2", "Keys, E4",
                                             "Keys, A4", "Kick M 2"])
        XCTAssertEqual(groups.first { $0.title == "Keys, A4" }?.files, ["keys_a4_s.wav", "keys_a4_h.wav"])
    }
}

/// The readout's numbers (ADR 0327): a true minus, and no minus on a number that rounds to zero.
final class AuditionReadoutTests: XCTestCase {

    func testNumbersUseATrueMinusAndNeverANegativeZero() {
        XCTAssertEqual(AuditionReadout.fixed(-6.02, 1), "−6.0")
        XCTAssertEqual(AuditionReadout.fixed(-0.0002, 1), "0.0")
        XCTAssertEqual(AuditionReadout.decibels(-0.0002), "0.0 dB")
        XCTAssertEqual(AuditionReadout.signed(15.04, 1), "+15.0")
        XCTAssertEqual(AuditionReadout.signed(-3.26, 1), "−3.3")
        XCTAssertEqual(AuditionReadout.decibels(-.infinity), "−∞ dB")
    }
}
