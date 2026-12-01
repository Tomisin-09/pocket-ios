import XCTest
@testable import Pocket

/// **Shells** (ADR 0330): a maj7, 7 and m7 as their root, 3rd and 7th, from each root string. They're the
/// chart's shapes, they name themselves as the chord namer reads them, each counts as its own seventh and
/// nothing else, and they stay out of the shapes a progression picks from, so *Use a progression* inserts
/// what it did before. Pure: the picker only draws what these say.
final class ChordShellTests: XCTestCase {

    private static let sevenths: Set<ChordGrip.Quality> = [.maj7, .dom7, .min7]

    // MARK: - The shapes

    /// Each shell at C against the chart's tab (ADR 0330), written from the chart rather than the offsets.
    /// The tab reads low string to high; a voicing's frets are high e first, so it's reversed to compare.
    func testEveryShellAtCIsTheChartShape() {
        let expected: [(ChordGrip, String)] = [
            (.eShell173Maj7, "8-x-9-9-x-x"), (.eShell173Dom7, "8-x-8-9-x-x"), (.eShell173Min7, "8-x-8-8-x-x"),
            (.aShell137Maj7, "x-3-2-4-x-x"), (.aShell137Dom7, "x-3-2-3-x-x"), (.aShell137Min7, "x-3-1-3-x-x"),
            // Root on the 4th string, from Tomisin's chart (2026-12-01).
            (.dShell137Maj7, "x-x-10-9-12-x"), (.dShell137Dom7, "x-x-10-9-11-x"), (.dShell137Min7, "x-x-10-8-11-x"),
            (.dShell173Maj7, "x-x-10-x-12-12"), (.dShell173Dom7, "x-x-10-x-11-12"), (.dShell173Min7, "x-x-10-x-11-11")
        ]
        XCTAssertEqual(expected.count, ChordGrip.shells.count, "every shell has its chart line")
        for (grip, tab) in expected {
            let lowToHigh = tab.split(separator: "-").map { Int($0) }  // "x" reads as nil, a muted string
            XCTAssertEqual(lowToHigh.count, 6, tab)
            XCTAssertEqual(grip.voicing(rootPitchClass: 0).frets, Array(lowToHigh.reversed()),
                           "\(grip.name) \(grip.quality) @ C = \(tab)")
        }
    }

    /// Four families of three, one to a row of the grid, each named by its root string and its notes.
    func testTheShellsAreTheThreeSeventhsInFourFamilies() {
        let families = ["Root on E · 1 7 3", "Root on A · 1 3 7", "Root on D · 1 3 7", "Root on D · 1 7 3"]
        XCTAssertEqual(ChordGrip.shells.map(\.name), families.flatMap { Array(repeating: $0, count: 3) })
        let row: [ChordGrip.Quality] = [.maj7, .dom7, .min7]
        XCTAssertEqual(ChordGrip.shells.map(\.quality), Array(repeating: row, count: 4).flatMap { $0 })
        let rootStrings: [String: ChordGrip.RootString] = ["E": .eRoot, "A": .aRoot, "D": .dRoot]
        for grip in ChordGrip.shells {
            let letter = String(grip.name.dropFirst("Root on ".count).prefix(1))
            XCTAssertEqual(grip.rootString, rootStrings[letter], grip.name)
        }
    }

    /// The name says the notes low to high, as the chart labels them: *Root on D · 1 7 3* sounds the root,
    /// then the 7th, then the 3rd, at every root.
    func testEachShellSoundsItsNotesInTheOrderItsNameSays() {
        for grip in ChordGrip.shells {
            let order = grip.name.components(separatedBy: " · ").last ?? ""
            for root in 0..<12 {
                let degrees = grip.voicing(rootPitchClass: root).midiNotes.sorted().map { midi -> String in
                    switch ((midi - root) % 12 + 12) % 12 {
                    case 0: return "1"
                    case 3, 4: return "3"
                    case 10, 11: return "7"
                    default: return "?"
                    }
                }
                XCTAssertEqual(degrees.joined(separator: " "), order, "\(grip.name) \(grip.quality) @ \(root)")
            }
        }
    }

    /// Root, 3rd and 7th on three strings, the root lowest, and no 5th, at every root.
    func testEveryShellSoundsItsRootThirdAndSeventhAndNoFifth() {
        let wanted: [ChordGrip.Quality: Set<Int>] = [.maj7: [0, 4, 11], .dom7: [0, 4, 10], .min7: [0, 3, 10]]
        for grip in ChordGrip.shells {
            for root in 0..<12 {
                let voicing = grip.voicing(rootPitchClass: root)
                let label = "\(grip.name) \(grip.quality) @ \(root)"
                XCTAssertEqual(voicing.frets.compactMap { $0 }.count, 3, label)
                XCTAssertEqual(Set(voicing.pitchClasses.map { (($0 - root) % 12 + 12) % 12 }),
                               wanted[grip.quality], label)
                XCTAssertEqual(voicing.rootPitchClass, root, "\(label): the root is the lowest note")
            }
        }
    }

    func testEveryShellStaysOnTheNeckAtEveryRoot() {
        for grip in ChordGrip.shells {
            for root in 0..<12 {
                let voicing = grip.voicing(rootPitchClass: root)
                let label = "\(grip.name) \(grip.quality) @ \(root)"
                XCTAssertTrue(voicing.isValid, label)
                XCTAssertLessThanOrEqual(voicing.highestFret ?? 0, 15, label)
                let fretted = voicing.frets.compactMap { $0 }.filter { $0 > 0 }
                XCTAssertLessThanOrEqual((fretted.max() ?? 0) - (fretted.min() ?? 0), 3, label)
            }
        }
    }

    // MARK: - Names

    func testAShellIsNamedAsTheSeventhItVoices() {
        XCTAssertEqual(ChordGrip.shells.map { $0.voicing(rootPitchClass: 0).name },
                       Array(repeating: ["Cmaj7", "C7", "Cm7"], count: 4).flatMap { $0 })
    }

    /// A placed shell and the caption that reads its notes say the same thing at every root (as ADR 0329
    /// D2 holds for the chord types).
    func testEveryShellNamesItselfAsTheChordNamerReadsIt() {
        for grip in ChordGrip.shells {
            for root in 0..<12 {
                let voicing = grip.voicing(rootPitchClass: root)
                XCTAssertEqual(ChordNamer.bestName(for: voicing), voicing.name,
                               "\(grip.name) \(grip.quality) @ \(root): \(voicing.frets)")
            }
        }
    }

    /// Each new note set reads one way only, so adding them renamed nothing: no other root makes a chord of
    /// them.
    func testAShellsNotesReadAsNoOtherChord() {
        for intervals: Set<Int> in [[0, 4, 10], [0, 3, 10], [0, 4, 11]] {
            let readings = ChordNamer.candidates(pitchClasses: intervals)
            XCTAssertEqual(readings.map(\.rootPitchClass), [0], "\(intervals.sorted())")
        }
    }

    // MARK: - In a progression

    func testEachShellFitsItsOwnSeventhAndNoOtherType() {
        for grip in ChordGrip.shells {
            for root in 0..<12 {
                let voicing = grip.voicing(rootPitchClass: root)
                let fitting = ChordGrip.Quality.allCases.filter {
                    ProgressionResolver.fits(voicing, root: root, quality: $0)
                }
                XCTAssertEqual(fitting, [grip.quality], "\(grip.name) \(grip.quality) @ \(root)")
            }
        }
    }

    /// A progression places the lowest-sitting curated grip (ADR 0218 D4), and a shell sits lower than the
    /// barre. Kept out of `curated`, no seventh in a progression becomes a shell.
    func testAProgressionStillPlacesTheFullChordNotTheShell() {
        XCTAssertFalse(ChordGrip.shells.contains(where: ChordGrip.curated.contains))
        for quality in Self.sevenths {
            for root in 0..<12 {
                let placed = ProgressionResolver.resolve(ProgressionStep(0, quality), in: ProgressionKey(tonic: root),
                                                         instrument: .guitar).voicing
                let shells = ChordGrip.shells.map { $0.voicing(rootPitchClass: root).frets }
                XCTAssertFalse(shells.contains(placed.frets), "\(quality) @ \(root) placed a shell: \(placed.frets)")
                XCTAssertGreaterThan(placed.frets.compactMap { $0 }.count, 3, "\(quality) @ \(root)")
            }
        }
    }

    // MARK: - In the picker

    func testThePickerOffersThemAsTheirOwnSetAndASwapKnowsThem() {
        XCTAssertEqual(ChordPicker.insertShellGrips, ChordGrip.shells)
        XCTAssertTrue(ChordPicker.insertShellGrips.allSatisfy(ChordPicker.placeableGrips.contains),
                      "a shell a swap can't recognise would be a chip it can never mark")
        for grip in ChordGrip.shells {
            for root in 0..<12 {
                let placement = ChordPicker.gripPlacement(of: grip.voicing(rootPitchClass: root))
                XCTAssertEqual(placement?.grip, grip, "\(grip.name) \(grip.quality) @ \(root)")
                XCTAssertEqual(placement?.rootPitchClass, root)
            }
        }
    }

    func testSearchFindsThemAsShellsNotBarres() {
        for grip in ChordGrip.shells {
            let text = ChordPicker.shellSearchText(grip)
            XCTAssertTrue(ChordPicker.matches(query: "shell", in: text), text)
            XCTAssertFalse(ChordPicker.matches(query: "barre", in: text), text)
        }
        XCTAssertTrue(ChordPicker.matches(query: "dominant",
                                          in: ChordPicker.shellSearchText(.aShell137Dom7)))
        XCTAssertTrue(ChordPicker.matches(query: "Cm7",
                                          in: ChordPicker.shellSearchText(.eShell173Min7, placedName: "Cm7")))
        XCTAssertTrue(ChordPicker.matches(query: "root on d", in: ChordPicker.shellSearchText(.dShell173Maj7)))
        XCTAssertTrue(ChordPicker.matches(query: "1 7 3", in: ChordPicker.shellSearchText(.dShell173Dom7)))
        XCTAssertFalse(ChordPicker.matches(query: "1 7 3", in: ChordPicker.shellSearchText(.dShell137Dom7)))
        XCTAssertEqual(ChordGrip.dShell173Maj7.name, "Root on D · 1 7 3", "the chip's subtitle")
    }
}
