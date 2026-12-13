import XCTest
@testable import Pocket

/// The beat row's rules (ADR 0326): patterns, grouping, swing and the cycle a tap steps through, as
/// the pure `ClickFeel` the engine holds. No audio.
final class ClickFeelTests: XCTestCase {

    private func preset(_ name: String) -> TimeSignature {
        TimeSignature.presets.first { $0.name == name } ?? .standard
    }

    // MARK: - A tap

    func testATapCyclesAccentBeatGhostOff() {
        var feel = ClickFeel()
        var seen: [BeatState] = []
        for _ in 0..<5 {
            feel.cycleBeat(at: 1)
            seen.append(feel.beats[1])
        }
        XCTAssertEqual(seen, [.ghost, .off, .accent, .beat, .ghost], "beat 2 starts as a beat")
        XCTAssertEqual(feel.beats[0], .accent, "only the tapped beat changes")
    }

    func testPreviousUndoesNext() {
        for state in BeatState.allCases {
            XCTAssertEqual(state.next.previous, state)
        }
    }

    func testATapOffTheRowChangesNothing() {
        var feel = ClickFeel()
        feel.cycleBeat(at: 4)
        XCTAssertEqual(feel, ClickFeel())
    }

    // MARK: - Patterns

    func testEachPatternFillsTheRow() {
        let grouping = [4]
        XCTAssertEqual(BeatPattern.all.row(grouping: grouping), [.accent, .beat, .beat, .beat])
        XCTAssertEqual(BeatPattern.twoAndFour.row(grouping: grouping), [.off, .accent, .off, .accent])
        XCTAssertEqual(BeatPattern.downbeat.row(grouping: grouping), [.accent, .off, .off, .off])
        XCTAssertEqual(BeatPattern.offbeats.row(grouping: grouping), [.off, .off, .off, .off])
    }

    /// A meter's own row is All under its own grouping, so an untouched metronome reads as All and
    /// not as Custom.
    func testEveryMetersOwnRowIsAll() {
        for signature in TimeSignature.presets {
            let feel = ClickFeel(signature: signature)
            XCTAssertEqual(feel.pattern, .all, signature.name)
        }
    }

    func testATapAfterAPatternReadsCustom() {
        var feel = ClickFeel()
        feel.applyPattern(.downbeat)
        XCTAssertEqual(feel.pattern, .downbeat)
        feel.cycleBeat(at: 2)
        XCTAssertNil(feel.pattern, "an edited row is Custom")
        XCTAssertEqual(feel.summaryParts, ["Custom"])
    }

    func testTwoAndFourIsOnlyFor44() {
        var waltz = ClickFeel(signature: preset("3/4"))
        waltz.applyPattern(.twoAndFour)
        XCTAssertEqual(waltz.pattern, .all, "not available in 3/4, so nothing changes")

        var march = ClickFeel(signature: preset("2/4"))
        march.setBeats([.off, .accent])
        XCTAssertNil(march.pattern, "the same shape in 2/4 is Custom, not a 2 & 4 that can't be picked")
    }

    func testOffbeatsNeedsASubdivision() {
        var feel = ClickFeel()
        feel.applyPattern(.offbeats)
        XCTAssertEqual(feel.beats, BeatPattern.all.row(grouping: [4]), "no subdivision: it would be silence")

        feel.setSubdivision(.eighths)
        feel.applyPattern(.offbeats)
        XCTAssertEqual(feel.beats, [.off, .off, .off, .off])
        XCTAssertEqual(feel.pattern, .offbeats)
    }

    /// Taking the subdivision away from Offbeats would leave a metronome that makes no sound.
    func testTakingTheSubdivisionFromOffbeatsGoesBackToAll() {
        var feel = ClickFeel()
        feel.setSubdivision(.eighths)
        feel.applyPattern(.offbeats)
        feel.setSubdivision(.triplets)
        XCTAssertEqual(feel.pattern, .offbeats, "triplets still have ticks between the beats")
        feel.setSubdivision(.none)
        XCTAssertEqual(feel.pattern, .all)
    }

    // MARK: - Grouping

    func testOnlyTheOddMetersOfferAGrouping() {
        XCTAssertEqual(preset("7/8").groupings, [[4, 3], [2, 2, 3], [3, 2, 2], [2, 3, 2]])
        XCTAssertEqual(preset("5/4").groupings, [[3, 2], [2, 3]])
        for name in ["4/4", "3/4", "2/4", "6/8", "12/8"] {
            XCTAssertTrue(preset(name).groupings.isEmpty, name)
        }
    }

    /// 7/8 keeps 4+3 (Tomisin, 2026-11-30): its first grouping is the one its accents already make.
    func testEachMetersFirstGroupingIsItsOwn() {
        XCTAssertEqual(preset("7/8").defaultGrouping, [4, 3])
        XCTAssertEqual(preset("5/4").defaultGrouping, [3, 2])
        XCTAssertEqual(preset("6/8").defaultGrouping, [3, 3])
        XCTAssertEqual(preset("12/8").defaultGrouping, [3, 3, 3, 3])
        XCTAssertEqual(preset("4/4").defaultGrouping, [4])
        for signature in TimeSignature.presets where !signature.groupings.isEmpty {
            XCTAssertEqual(signature.groupings.first, signature.defaultGrouping, signature.name)
        }
    }

    func testAGroupingAccentsTheFirstBeatOfEachGroup() {
        var feel = ClickFeel(signature: preset("7/8"))
        feel.setGrouping([2, 2, 3])
        XCTAssertEqual(feel.beats, [.accent, .beat, .accent, .beat, .accent, .beat, .beat])
        XCTAssertEqual(feel.pattern, .all)
        XCTAssertEqual(feel.summaryParts, ["2+2+3"])
    }

    func testANewGroupingKeepsTheRowsPattern() {
        var feel = ClickFeel(signature: preset("7/8"))
        feel.applyPattern(.downbeat)
        feel.setGrouping([3, 2, 2])
        XCTAssertEqual(feel.pattern, .downbeat)
        XCTAssertEqual(feel.grouping, [3, 2, 2])
    }

    func testANewGroupingTurnsACustomRowBackToAll() {
        var feel = ClickFeel(signature: preset("7/8"))
        feel.cycleBeat(at: 6)
        feel.setGrouping([2, 3, 2])
        XCTAssertEqual(feel.beats, BeatPattern.all.row(grouping: [2, 3, 2]))
    }

    func testAGroupingThatDoesntFitIsIgnored() {
        var feel = ClickFeel(signature: preset("7/8"))
        feel.setGrouping([3, 3])
        XCTAssertEqual(feel.grouping, [4, 3])
        feel.setGrouping([2, 0, 5])
        XCTAssertEqual(feel.grouping, [4, 3])
    }

    func testANewMeterBringsItsOwnRowAndGrouping() {
        var feel = ClickFeel(signature: preset("7/8"))
        feel.setGrouping([2, 2, 3])
        feel.cycleBeat(at: 1)
        feel.setSubdivision(.eighths)
        feel.setSwing(.hard)

        feel.setSignature(preset("5/4"))
        XCTAssertEqual(feel.grouping, [3, 2])
        XCTAssertEqual(feel.beats, BeatState.defaults(for: preset("5/4")))
        XCTAssertEqual(feel.subdivision, .eighths, "the subdivision stays")
        XCTAssertEqual(feel.swing, .hard, "and so does the swing")
    }

    func testSendingTheSameMeterKeepsAnEditedRow() {
        var feel = ClickFeel()
        feel.cycleBeat(at: 3)
        let edited = feel
        feel.setSignature(.standard)
        XCTAssertEqual(feel, edited)
    }

    func testALoadedBarTakesItsRowAndGroupingAsSaved() {
        var feel = ClickFeel()
        let row: [BeatState] = [.accent, .off, .ghost, .accent, .beat, .off, .beat]
        feel.setBar(preset("7/8"), beats: row, grouping: [3, 2, 2])
        XCTAssertEqual(feel.beats, row, "a load doesn't refill the row from the grouping")
        XCTAssertEqual(feel.grouping, [3, 2, 2])

        feel.setBar(preset("3/4"), beats: row, grouping: [3, 2, 2])
        XCTAssertEqual(feel.beats, [.accent, .beat, .beat], "a row that doesn't fit falls back")
        XCTAssertEqual(feel.grouping, [3])
    }

    // MARK: - Swing

    func testSwingNeedsEighthsOrSixteenths() {
        var feel = ClickFeel()
        feel.setSwing(.medium)
        XCTAssertEqual(feel.swing, .straight)
        for subdivision in [Subdivision.eighths, .sixteenths] {
            feel.setSubdivision(subdivision)
            feel.setSwing(.medium)
            XCTAssertEqual(feel.swing, .medium, subdivision.label)
        }
        feel.setSubdivision(.triplets)
        XCTAssertEqual(feel.swing, .straight, "triplets have no pairs to swing")
    }

    func testSwingRatiosAreTheAgreedOnes() {
        XCTAssertEqual(Swing.allCases.map(\.ratioLabel), ["50 : 50", "55 : 45", "60 : 40", "67 : 33"])
        XCTAssertEqual(Swing.hard.ratio, 2.0 / 3.0, accuracy: 1e-12, "Hard is a triplet feel")
    }

    // MARK: - A preset's feel (ADR 0364 D3, D4)

    func testAPresetsFeelLandsWhole() {
        var feel = ClickFeel()
        let row: [BeatState] = [.accent, .ghost, .beat, .off, .accent, .beat, .ghost]
        feel.load(preset("7/8"), beats: row, grouping: [2, 2, 3], subdivision: .eighths, swing: .medium)
        XCTAssertEqual(feel.signature.name, "7/8")
        XCTAssertEqual(feel.beats, row)
        XCTAssertEqual(feel.grouping, [2, 2, 3])
        XCTAssertEqual(feel.subdivision, .eighths)
        XCTAssertEqual(feel.swing, .medium, "the swing lands after the subdivision that lets it")
    }

    /// Taking the subdivision away refills a row with every beat off. The bar goes last, so a preset's
    /// row lands as it was saved, silent or not.
    func testARowWithEveryBeatOffLandsAsSaved() {
        var feel = ClickFeel()
        feel.setSubdivision(.eighths)
        let silent: [BeatState] = [.off, .off, .off, .off]
        feel.load(.standard, beats: silent, grouping: nil, subdivision: .none, swing: .straight)
        XCTAssertEqual(feel.beats, silent)
        XCTAssertEqual(feel.subdivision, .none)

        feel.load(.standard, beats: silent, grouping: nil, subdivision: .eighths, swing: .straight)
        XCTAssertEqual(feel.beats, silent, "Offbeats: only the subdivision sounds")
        XCTAssertEqual(feel.subdivision, .eighths)
    }

    // MARK: - The chip

    func testTheSummarySaysWhatChangedFromTheMetersOwn() {
        XCTAssertEqual(ClickFeel().summaryParts, [], "4/4 untouched says just 4/4")
        var feel = ClickFeel()
        feel.setSubdivision(.eighths)
        feel.setSwing(.light)
        feel.applyPattern(.twoAndFour)
        XCTAssertEqual(feel.summaryParts, ["2 & 4", "♫", "Swing light"])
        XCTAssertEqual(feel.spokenSummary,
                       "Time signature 4/4, pattern 2 & 4, subdivision Eighths, swing Light")
        XCTAssertEqual(ClickFeel(signature: preset("7/8")).summaryParts, ["4+3"],
                       "a meter with a choice of grouping always says which")
    }
}
