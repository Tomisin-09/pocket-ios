import XCTest
@testable import Pocket

/// **The nine 1.7 chord types** (ADR 0329): half-diminished, diminished 7, minor-major 7, minor 6, the
/// 13th and the altered dominants. Their shapes are the ones a chart prints, they name themselves as the
/// chord namer names their notes, a progression numbers them as a song's badge does, and each counts as
/// its own chord and no other. Pure: the picker and the builder only draw what these say.
final class ChordTierThreeTests: XCTestCase {

    private static let nine: Set<ChordGrip.Quality> = [
        .min7flat5, .dim7, .minMaj7, .min6, .dom13, .dom7flat9, .dom7sharp9, .dom7sharp5, .dom7alt
    ]

    // MARK: - The shapes

    /// Each grip at C against the chart's tab (ADR 0329 D3), written here from the chart rather than from
    /// the offsets, so a slip in an offset can't agree with itself. The tab reads low string to high, as a
    /// chart does; a voicing's frets are high e first, so the tab is reversed to compare.
    func testEveryGripAtCIsTheChartShape() {
        let expected: [(ChordGrip, String)] = [
            (.aShapeMin7flat5, "x-3-4-3-4-x"), (.eShapeMin7flat5, "8-x-8-8-7-x"),
            (.aShapeDim7, "x-3-4-2-4-x"), (.eShapeDim7, "8-x-7-8-7-x"),
            (.aShapeMinMaj7, "x-3-5-4-4-3"), (.eShapeMinMaj7, "8-x-9-8-8-x"),
            (.aShapeMin6, "x-3-x-2-4-3"), (.eShapeMin6, "8-x-7-8-8-x"),
            (.aShapeDom13, "x-3-x-3-5-5"), (.eShapeDom13, "8-x-8-9-10-x"),
            (.aShapeDom7flat9, "x-3-2-3-2-3"), (.eShapeDom7flat9, "8-x-8-9-8-9"),
            (.aShapeDom7sharp9, "x-3-2-3-4-x"),
            (.aShapeDom7sharp5, "x-3-x-3-5-4"), (.eShapeDom7sharp5, "8-x-8-9-9-x"),
            (.aShapeDom7alt, "x-3-2-3-4-4") // 7♯5♯9, decided 2026-11-30
        ]
        XCTAssertEqual(expected.count, ChordGrip.tier3.count, "every Tier-3 grip has its chart line")
        for (grip, tab) in expected {
            let lowToHigh = tab.split(separator: "-").map { Int($0) }  // "x" reads as nil, a muted string
            XCTAssertEqual(lowToHigh.count, 6, tab)
            XCTAssertEqual(grip.voicing(rootPitchClass: 0).frets, Array(lowToHigh.reversed()),
                           "\(grip.name) \(grip.quality) @ C = \(tab)")
        }
    }

    func testTierThreeIsTheNineTypesAndEachHasAShape() {
        XCTAssertEqual(Set(ChordGrip.tier3.map(\.quality)), Self.nine)
        XCTAssertTrue(ChordGrip.tier3.allSatisfy { Self.nine.contains($0.quality) })
        XCTAssertTrue((ChordGrip.tier1 + ChordGrip.tier2).allSatisfy { !Self.nine.contains($0.quality) })
    }

    func testSevenSharpNineAndAltAreAShapeOnlyAndTheRestHaveBoth() {
        for quality in Self.nine {
            let roots = Set(ChordGrip.tier3.filter { $0.quality == quality }.map(\.rootString))
            let expected: Set<ChordGrip.RootString> = [.dom7sharp9, .dom7alt].contains(quality)
                ? [.aRoot] : [.aRoot, .eRoot]
            XCTAssertEqual(roots, expected, "\(quality)")
        }
    }

    func testEveryGripStaysOnTheNeckAtEveryRoot() {
        for grip in ChordGrip.tier3 {
            for root in 0..<12 {
                let voicing = grip.voicing(rootPitchClass: root)
                XCTAssertTrue(voicing.isValid, "\(grip.name) \(grip.quality) @ \(root)")
                XCTAssertLessThanOrEqual(voicing.highestFret ?? 0, 15, "\(grip.name) \(grip.quality) @ \(root)")
                let fretted = voicing.frets.compactMap { $0 }.filter { $0 > 0 }
                XCTAssertLessThanOrEqual((fretted.max() ?? 0) - (fretted.min() ?? 0), 3,
                                         "\(grip.name) \(grip.quality) @ \(root) spans more than four frets")
            }
        }
    }

    // MARK: - Names

    func testTheyAreNamedWithTheSuffixesTheAppAlreadyUses() {
        let names = ChordGrip.tier3.map { $0.voicing(rootPitchClass: 0).name }
        XCTAssertEqual(Set(names), ["Cm7♭5", "Cdim7", "CmMaj7", "Cm6", "C13", "C7♭9", "C7♯9", "C7♯5", "C7alt"])
    }

    /// Decided by Tomisin (2026-12-01): one set of names. A placed grip and the caption that reads its notes
    /// must say the same thing at every root.
    func testEveryGripNamesItselfAsTheChordNamerReadsIt() {
        for grip in ChordGrip.tier3 {
            for root in 0..<12 {
                let voicing = grip.voicing(rootPitchClass: root)
                XCTAssertEqual(ChordNamer.bestName(for: voicing), voicing.name,
                               "\(grip.name) \(grip.quality) @ \(root): \(voicing.frets)")
            }
        }
    }

    // MARK: - In a progression

    func testTheirNumeralsAreTheOnesChordNumeralWrites() throws {
        XCTAssertEqual(ProgressionStep(11, .min7flat5).numeral, "viiø7")
        XCTAssertEqual(ProgressionStep(11, .dim7).numeral, "vii°7")
        XCTAssertEqual(ProgressionStep(0, .minMaj7).numeral, "imaj7")
        XCTAssertEqual(ProgressionStep(2, .min6).numeral, "ii6")
        XCTAssertEqual(ProgressionStep(7, .dom13).numeral, "V13")
        XCTAssertEqual(ProgressionStep(7, .dom7flat9).numeral, "V7♭9")
        XCTAssertEqual(ProgressionStep(7, .dom7sharp9).numeral, "V7♯9")
        XCTAssertEqual(ProgressionStep(7, .dom7sharp5).numeral, "V7♯5")
        XCTAssertEqual(ProgressionStep(7, .dom7alt).numeral, "V7alt")
        // A song's chord badge (ADR 0308) and a progression's numeral must not number one chord two ways:
        // every quality, on every root.
        for quality in ChordGrip.Quality.allCases {
            for semitones in 0..<12 {
                let step = ProgressionStep(semitones, quality)
                let badge = try XCTUnwrap(ChordNumeral.read(root: semitones, suffix: quality.nameSuffix, in: .cMajor))
                XCTAssertEqual(step.numeral, badge.numeral, "\(quality) on \(semitones)")
            }
        }
    }

    func testTheOnesWithAMinorThirdAreMinorFamily() {
        let minor: Set<ChordGrip.Quality> = [.min7flat5, .dim7, .minMaj7, .min6]
        for quality in Self.nine {
            XCTAssertEqual(ProgressionStep(0, quality).isMinorFamily, minor.contains(quality), "\(quality)")
        }
    }

    func testEachPlaysTheTriadUnderIt() {
        let triads: [ChordGrip.Quality: ChordGrip.Quality] = [
            .min7flat5: .diminished, .dim7: .diminished, .minMaj7: .minor, .min6: .minor,
            .dom13: .major, .dom7flat9: .major, .dom7sharp9: .major, .dom7sharp5: .augmented, .dom7alt: .augmented
        ]
        for (quality, triad) in triads {
            XCTAssertEqual(quality.triadQuality, triad, "\(quality)")
            XCTAssertEqual(quality.triadIntervals, triad.triadIntervals, "\(quality) plays its triad's three notes")
        }
    }

    func testTheBuildersMenuListsEveryTypeOnce() {
        let listed = ChordGrip.Quality.pickerSections.flatMap(\.items)
        XCTAssertEqual(listed.count, ChordGrip.Quality.allCases.count)
        XCTAssertEqual(Set(listed), Set(ChordGrip.Quality.allCases))
        XCTAssertEqual(ChordGrip.Quality.pickerSections.last?.items, [.dom7flat9, .dom7sharp9, .dom7sharp5, .dom7alt])
    }

    /// Stored as these words, which never change. An older build reads each as major (ADR 0218 D2).
    func testTheyAreStoredUnderTheirOwnNamesAndRoundTrip() throws {
        let steps = ChordGrip.Quality.allCases.filter(Self.nine.contains).map { ProgressionStep(7, $0) }
        let data = try JSONEncoder().encode(steps)
        let json = try XCTUnwrap(String(data: data, encoding: .utf8))
        let words = ["min7flat5", "dim7", "minMaj7", "min6", "dom13",
                     "dom7flat9", "dom7sharp9", "dom7sharp5", "dom7alt"]
        for word in words {
            XCTAssertTrue(json.contains(#""quality":"\#(word)""#), word)
        }
        XCTAssertEqual(try JSONDecoder().decode([ProgressionStep].self, from: data), steps)
    }

    // MARK: - What counts as the chord

    /// Each grip, at every root, is its own chord and no other of the nine: the altered tone that makes it
    /// must sound, and a ♯9 isn't read as a minor third.
    func testEachGripFitsItsOwnTypeAndNoOtherOfTheNine() {
        for grip in ChordGrip.tier3 {
            for root in 0..<12 {
                let voicing = grip.voicing(rootPitchClass: root)
                let fits = Self.nine.filter { ProgressionResolver.fits(voicing, root: root, quality: $0) }
                XCTAssertEqual(fits, [grip.quality], "\(grip.name) \(grip.quality) @ \(root)")
            }
        }
    }

    /// The older shapes never stand in for the new chords: a C7 is not a C13 or a C7♯9, a Cdim not a Cdim7.
    func testNoTierOneOrTwoGripFitsANewType() {
        for grip in ChordGrip.tier1 + ChordGrip.tier2 {
            for root in 0..<12 {
                let voicing = grip.voicing(rootPitchClass: root)
                let fits = Self.nine.filter { ProgressionResolver.fits(voicing, root: root, quality: $0) }
                XCTAssertTrue(fits.isEmpty, "\(grip.name) \(grip.quality) @ \(root) fits \(fits)")
            }
        }
    }

    /// The other way, only the colour rule (ADR 0218 D4) lets one through: a 6th may colour a chord, so a
    /// C13 still counts as a C7 and a Cm6 as a Cm. A 7♯9 never counts as a C7, nor a Cm7♭5 as a Cm7.
    func testANewShapeStandsInForAnOlderTypeOnlyByTheColourRule() {
        let older = Set(ChordGrip.Quality.allCases).subtracting(Self.nine)
        for grip in ChordGrip.tier3 {
            let voicing = grip.voicing(rootPitchClass: 0)
            let fits = older.filter { ProgressionResolver.fits(voicing, root: 0, quality: $0) }
            let expected: Set<ChordGrip.Quality> = switch grip.quality {
            case .dom13: [.dom7]
            case .min6: [.minor]
            default: []
            }
            XCTAssertEqual(fits, expected, "\(grip.name) \(grip.quality)")
        }
    }

    /// A 7♭9 or 7♯9 takes no other colour: with a 13th added (C13♭9, x-3-2-3-2-5) it's another chord, and
    /// neither the 7♭9 nor the 13 stands in for it.
    func testAnAlteredNinthTakesNoOtherColour() {
        let thirteenFlatNine = ChordVoicing("C13♭9", frets: [5, 2, 3, 2, 3, nil])
        XCTAssertEqual(Set(thirteenFlatNine.pitchClasses), [0, 4, 10, 1, 9], "C E B♭ D♭ A")
        XCTAssertFalse(ProgressionResolver.fits(thirteenFlatNine, root: 0, quality: .dom7flat9))
        XCTAssertFalse(ProgressionResolver.fits(thirteenFlatNine, root: 0, quality: .dom13))
        let sharpNine = ChordVoicing("C7♯9", frets: [nil, 4, 3, 2, 3, nil])
        XCTAssertTrue(ProgressionResolver.fits(sharpNine, root: 0, quality: .dom7sharp9), "the plain 7♯9 does")
        let addedNine = ChordVoicing("C7♯9 + 9", frets: [10, 4, 3, 2, 3, nil])
        XCTAssertEqual(Set(addedNine.pitchClasses), [0, 4, 10, 3, 2], "C E B♭ D♯ D")
        XCTAssertFalse(ProgressionResolver.fits(addedNine, root: 0, quality: .dom7sharp9))
    }

    func testOnBassTheyPlayTheirTenthOrTheSeventhShell() {
        for quality in Self.nine {
            let voicing = ProgressionResolver.resolve(ProgressionStep(0, quality), in: ProgressionKey(tonic: 0),
                                                      instrument: .bass).voicing
            let intervals = Set(voicing.pitchClasses)
            let minor = ProgressionStep(0, quality).isMinorFamily
            XCTAssertTrue(intervals.contains(minor ? 3 : 4), "\(quality) states its third on bass: \(voicing.frets)")
        }
    }
}
