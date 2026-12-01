import XCTest
@testable import Pocket

/// ADR 0328: the box families for the scales and arpeggios outside the major scale. Every claim the ADR
/// makes about the shapes is checked here over all twelve keys and five positions, because the agreed
/// rule (a four-fret diminished window) passed a span check in one key and still skipped notes.
final class BoxFamilyTests: XCTestCase {

    private let openMidi = [64, 59, 55, 50, 45, 40]
    private func midi(_ note: FretNote) -> Int { openMidi[note.string] + note.fret }
    private func pitchClass(_ note: FretNote) -> Int { GuitarScale.pitchClass(string: note.string, fret: note.fret) }

    private let newScales: [GuitarScale] = [.harmonicMinor, .phrygianDominant, .melodicMinor, .locrianNatural2,
                                            .altered, .diminishedHalfWhole, .diminishedWholeHalf]
    private let newArpeggios: [ArpeggioQuality] = [.minorMajorSeventh, .halfDiminished, .dominantSeventhFlatFive,
                                                   .dominantSeventhSharpFive, .diminishedSeventh,
                                                   .dominantSeventhFlatNine, .dominantSeventhSharpNine]

    /// The pitches of `degrees` above `root` that a run from `notes`' lowest to highest note should play
    /// and doesn't.
    private func skipped(_ notes: [FretNote], root: Int, degrees: Set<Int>) -> Set<Int> {
        let pitches = Set(notes.map(midi))
        guard let low = pitches.min(), let high = pitches.max() else { return [] }
        return Set((low...high).filter { degrees.contains((($0 - root) % 12 + 12) % 12) }).subtracting(pitches)
    }

    /// The major box a family box was built from, filtered to the major scale it holds.
    private func parentMajorBox(position: Int, source: BoxSource, root: Int) -> [FretNote] {
        let familyRoot = (root + source.semitones) % 12
        let majorRoot = source.family == .harmonicMinor ? familyRoot + 3 : familyRoot
        return CAGEDShape.filteredBox(position: position, root: majorRoot % 12, source: .major(0),
                                      degrees: GuitarScale.major.degrees)
    }

    // MARK: - Every new scale and arpeggio: in key, climbing, on the neck, one hand

    func testEveryNewScaleBoxIsInKeyAscendingOnTheNeckAndWithinFiveFrets() {
        for scale in newScales {
            for root in 0..<12 {
                for position in 1...5 {
                    for octaves in 1...2 {
                        for starts in [false, true] {
                            let run = ScaleRun(scale: scale, rootPitchClass: root, position: position,
                                               octaves: octaves, roundTrip: false, startsFromLowestRoot: starts)
                            assertPlayable(run.ascendingNotes, allowed: scale.pitchClasses(root: root),
                                           root: root, "\(scale) root \(root) pos \(position) oct \(octaves)")
                        }
                    }
                }
            }
        }
    }

    func testEveryNewArpeggioBoxIsChordTonesAscendingOnTheNeckAndWithinFiveFrets() {
        for quality in newArpeggios {
            for root in 0..<12 {
                for position in 1...5 {
                    for octaves in 1...2 {
                        let run = ArpeggioRun(quality: quality, rootPitchClass: root, position: position,
                                              octaves: octaves, roundTrip: false)
                        let allowed = Set(quality.intervals.map { (root + $0) % 12 })
                        assertPlayable(run.ascendingNotes, allowed: allowed, root: root,
                                       "\(quality) root \(root) pos \(position) oct \(octaves)")
                    }
                }
            }
        }
    }

    private func assertPlayable(_ notes: [FretNote], allowed: Set<Int>, root: Int, _ context: String,
                                file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertFalse(notes.isEmpty, "\(context): no notes", file: file, line: line)
        XCTAssertTrue(notes.allSatisfy { allowed.contains(pitchClass($0)) }, "\(context): a note out of key",
                      file: file, line: line)
        XCTAssertEqual(notes.map(midi), notes.map(midi).sorted(), "\(context): doesn't climb", file: file, line: line)
        XCTAssertEqual(Set(notes.map(midi)).count, notes.count, "\(context): repeats a pitch", file: file, line: line)
        XCTAssertTrue(notes.allSatisfy { $0.fret >= 0 && $0.fret <= 24 }, "\(context): off the neck",
                      file: file, line: line)
        XCTAssertTrue(notes.contains { pitchClass($0) == root }, "\(context): no root", file: file, line: line)
        let frets = notes.map(\.fret)
        XCTAssertLessThanOrEqual((frets.max() ?? 0) - (frets.min() ?? 0), 4, "\(context): wider than five frets",
                                 file: file, line: line)
    }

    // MARK: - A box skips no note its major box didn't already skip

    /// D4's whole correction: the five-fret diminished window plays every scale note between its lowest
    /// and highest, in every key and position.
    func testTheDiminishedWindowSkipsNoScaleNote() {
        for scale in [GuitarScale.diminishedHalfWhole, .diminishedWholeHalf] {
            for root in 0..<12 {
                for position in 1...5 {
                    let box = ScaleRun(scale: scale, rootPitchClass: root, position: position,
                                       startsFromLowestRoot: false).boxNotes
                    XCTAssertEqual(skipped(box, root: root, degrees: scale.degrees), [],
                                   "\(scale) root \(root) pos \(position)")
                }
            }
        }
    }

    /// The four-fret window the plan first agreed would skip notes: proves the test above can fail.
    func testAFourFretWindowWouldHaveSkippedNotes() {
        let start = CAGEDShape.placedMajorBox(position: 1, majorRoot: 9).map(\.fret).min() ?? 0
        let window = (0..<6).flatMap { string in (start..<(start + 4)).map { FretNote(string: string, fret: $0) } }
        let degrees = GuitarScale.diminishedHalfWhole.degrees
        let notes = window.filter { degrees.contains(((pitchClass($0) - 9) % 12 + 12) % 12) }
        XCTAssertFalse(skipped(notes, root: 9, degrees: degrees).isEmpty)
    }

    /// The harmonic and melodic minor boxes move one note each, so the only notes a run skips are ones its
    /// major box skipped (the A-shape box's top 4th, a shipped quirk; see ADR 0328 *Not in this slice*).
    func testMinorBoxesSkipOnlyWhatTheirMajorBoxSkips() {
        for scale in GuitarScale.sevenNoteNonMajor {
            for root in 0..<12 {
                for position in 1...5 {
                    let box = ScaleRun(scale: scale, rootPitchClass: root, position: position,
                                       startsFromLowestRoot: false).boxNotes
                    let major = parentMajorBox(position: position, source: scale.boxSource, root: root)
                    let majorRoot = (root + scale.boxSource.majorKeySemitones) % 12
                    let majorSkips = skipped(major, root: majorRoot, degrees: GuitarScale.major.degrees)
                    let skips = skipped(box, root: root, degrees: scale.degrees)
                    XCTAssertTrue(skips.isSubset(of: majorSkips),
                                  "\(scale) root \(root) pos \(position) skips \(skips.subtracting(majorSkips))")
                }
            }
        }
    }

    // MARK: - The rules themselves (D2, D3, D4)

    /// D2: harmonic minor is the natural-minor box with every ♭7 a fret higher, and nothing else moved.
    func testHarmonicMinorIsTheNaturalMinorBoxWithTheSeventhRaised() {
        for root in 0..<12 {
            for position in 1...5 {
                let natural = ScaleRun(scale: .naturalMinor, rootPitchClass: root, position: position,
                                       startsFromLowestRoot: false).boxNotes
                let raised = natural.map { note in
                    guard (pitchClass(note) - root + 12) % 12 == 10 else { return note }
                    return FretNote(string: note.string, fret: note.fret + 1)
                }
                let harmonic = ScaleRun(scale: .harmonicMinor, rootPitchClass: root, position: position,
                                        startsFromLowestRoot: false).boxNotes
                XCTAssertEqual(harmonic, raised, "root \(root) pos \(position)")
            }
        }
    }

    /// D3 locked in A, position 3: the C♯ on the low E at fret 9 would drop to fret 8, below the box and
    /// with no string beneath it, so it is left out. The high e's C♯, also at fret 9, moves to the B string
    /// at fret 13; the D string's, at fret 11, just drops a fret.
    func testAMelodicMinorPositionThreeDropsTheLowEStrayAndMovesTheHighEThird() {
        let box = ScaleRun(scale: .melodicMinor, rootPitchClass: 9, position: 3, startsFromLowestRoot: false).boxNotes
        XCTAssertFalse(box.contains(FretNote(string: 5, fret: 8)), "the low-E ♭3 is left out")
        XCTAssertTrue(box.contains(FretNote(string: 1, fret: 13)), "the high e's ♭3, on the B string")
        XCTAssertTrue(box.contains(FretNote(string: 3, fret: 10)), "the D string's ♭3, a fret lower")
        XCTAssertFalse(box.contains { pitchClass($0) == 1 }, "no major 3rd survives")
        XCTAssertEqual(box.first, FretNote(string: 5, fret: 10), "the box now opens on the 4th")
        let frets = box.map(\.fret)
        XCTAssertEqual(frets.min(), 9)
        XCTAssertEqual(frets.max(), 13)
    }

    /// D3 in C, position 3, the case that found the rule: the box sits at the nut, and lowering the open
    /// low E would put it at fret −1.
    func testCMelodicMinorPositionThreeNeverReachesBehindTheNut() {
        let box = ScaleRun(scale: .melodicMinor, rootPitchClass: 0, position: 3, startsFromLowestRoot: false).boxNotes
        XCTAssertTrue(box.allSatisfy { $0.fret >= 0 })
        XCTAssertTrue(box.contains { pitchClass($0) == 3 }, "the ♭3 is still in the box, moved")
    }

    /// D3's B-to-G reach is four frets, not five. In position 5 the B string's 3rd leaves the box and lands
    /// on the G string's own lowered 3rd, so the filtered box can't tell the two apart; the family box,
    /// before filtering and de-duping, can: both 3rds end up at the G string's fret 5 (in A).
    func testMelodicMinorMovesTheBStringThirdFourFretsUpTheG() {
        let box = CAGEDShape.familyBox(.melodicMinor, position: 5, familyRoot: 9)
        XCTAssertEqual(box.filter { $0 == FretNote(string: 2, fret: 5) }.count, 2)
        XCTAssertFalse(box.contains { $0.string == 1 && $0.fret < 2 }, "nothing left below the box on the B")
    }

    /// D3: every note of the melodic minor box is a note of the major box, except the 3rds, which are each
    /// a fret lower on their string or the same pitch on the string below.
    func testMelodicMinorMovesOnlyTheThird() {
        for root in 0..<12 {
            for position in 1...5 {
                let major = Set(ScaleRun(scale: .major, rootPitchClass: root, position: position,
                                         startsFromLowestRoot: false).boxNotes)
                let melodic = ScaleRun(scale: .melodicMinor, rootPitchClass: root, position: position,
                                       startsFromLowestRoot: false).boxNotes
                for note in melodic where !major.contains(note) {
                    XCTAssertEqual((pitchClass(note) - root + 12) % 12, 3, "root \(root) pos \(position): \(note)")
                }
            }
        }
    }

    /// D4: positions 2 and 3, and 4 and 5, are the same diminished shape three frets apart.
    func testDiminishedPositionsRepeatThreeFretsApart() {
        func shape(_ notes: [FretNote]) -> [FretNote] {
            let low = notes.map(\.fret).min() ?? 0
            return notes.map { FretNote(string: $0.string, fret: $0.fret - low) }
        }
        for scale in [GuitarScale.diminishedHalfWhole, .diminishedWholeHalf] {
            for root in 0..<12 {
                let boxes = (1...5).map {
                    ScaleRun(scale: scale, rootPitchClass: root, position: $0, startsFromLowestRoot: false).boxNotes
                }
                XCTAssertEqual(shape(boxes[1]), shape(boxes[2]), "\(scale) root \(root): positions 2 and 3")
                XCTAssertEqual(shape(boxes[3]), shape(boxes[4]), "\(scale) root \(root): positions 4 and 5")
            }
        }
    }

    // MARK: - Modes borrow the parent box (ADR 0085 S1)

    func testModesAreTheirParentBoxFromANewTonic() {
        let modes: [Borrowed<GuitarScale>] = [Borrowed(.phrygianDominant, from: .harmonicMinor, up: 5),
                                              Borrowed(.locrianNatural2, from: .melodicMinor, up: 3),
                                              Borrowed(.altered, from: .melodicMinor, up: 1)]
        for borrowed in modes {
            let (mode, parent, offset) = (borrowed.item, borrowed.parent, borrowed.offset)
            for root in 0..<12 {
                for position in 1...5 {
                    let modeBox = ScaleRun(scale: mode, rootPitchClass: root, position: position,
                                           startsFromLowestRoot: false).boxNotes
                    let parentBox = ScaleRun(scale: parent, rootPitchClass: (root + offset) % 12,
                                             position: position, startsFromLowestRoot: false).boxNotes
                    XCTAssertEqual(modeBox, parentBox, "\(mode) root \(root) pos \(position)")
                }
            }
        }
    }

    /// The arpeggios keep their parent box's chord tones (D6).
    func testArpeggiosAreTheirParentBoxFiltered() {
        let parents: [Borrowed<ArpeggioQuality>] = [Borrowed(.minorMajorSeventh, from: .melodicMinor),
                                                     Borrowed(.dominantSeventhSharpFive, from: .altered),
                                                     Borrowed(.dominantSeventhFlatFive, from: .altered),
                                                     Borrowed(.diminishedSeventh, from: .diminishedWholeHalf),
                                                     Borrowed(.dominantSeventhFlatNine, from: .diminishedHalfWhole),
                                                     Borrowed(.dominantSeventhSharpNine, from: .diminishedHalfWhole),
                                                     Borrowed(.halfDiminished, from: .locrian)]
        for borrowed in parents {
            let (quality, scale) = (borrowed.item, borrowed.parent)
            for root in 0..<12 {
                for position in 1...5 {
                    let arpeggio = ArpeggioRun(quality: quality, rootPitchClass: root, position: position,
                                               startsFromLowestRoot: false).boxNotes
                    let filtered = ScaleRun(scale: scale, rootPitchClass: root, position: position,
                                            startsFromLowestRoot: false).boxNotes
                        .filter { quality.degrees.contains((pitchClass($0) - root + 12) % 12) }
                    XCTAssertEqual(arpeggio, filtered, "\(quality) root \(root) pos \(position)")
                }
            }
        }
    }

    // MARK: - Naming, spelling, pickers

    func testSpellingFollowsTheMajorWhoseBoxItBorrows() {
        XCTAssertEqual(ScaleRun(scale: .harmonicMinor, rootPitchClass: 2).keySpelling, .flats, "D minor → F major")
        XCTAssertEqual(ScaleRun(scale: .melodicMinor, rootPitchClass: 2).keySpelling, .sharps, "D major")
        XCTAssertEqual(ScaleRun(scale: .diminishedHalfWhole, rootPitchClass: 10).title, "B♭ Diminished (half–whole)")
        XCTAssertEqual(ScaleRun(scale: .altered, rootPitchClass: 11).keySpelling, nil, "B altered → C, undecided")
        XCTAssertEqual(ArpeggioRun(quality: .halfDiminished, rootPitchClass: 4).keySpelling, .flats, "Eø7 → F")
    }

    func testOnlyTheDiminishedWindowDropsTheCAGEDLetter() {
        XCTAssertEqual(GuitarScale.diminishedHalfWhole.boxSource.shapeCaption(position: 2), "Position 2")
        XCTAssertEqual(GuitarScale.harmonicMinor.boxSource.shapeCaption(position: 2), "CAGED D shape")
        XCTAssertEqual(GuitarScale.minorPentatonic.boxSource.shapeCaption(position: 5), "CAGED G shape")
    }

    func testPickerSectionsListEveryOptionOnce() {
        XCTAssertEqual(GuitarScale.pickerSections.flatMap(\.items).sorted { $0.rawValue < $1.rawValue },
                       GuitarScale.allCases.sorted { $0.rawValue < $1.rawValue })
        XCTAssertEqual(ArpeggioQuality.pickerSections.flatMap(\.items).sorted { $0.rawValue < $1.rawValue },
                       ArpeggioQuality.allCases.sorted { $0.rawValue < $1.rawValue })
    }

    /// D10: a box arpeggio carries a minor key into a triad run exactly when its 3rd is minor.
    func testAnArpeggioCarriesAMinorKeyWhenItsThirdIsMinor() {
        for quality in ArpeggioQuality.allCases {
            let minorThird = quality.intervals.contains(3) && !quality.intervals.contains(4)
            XCTAssertEqual(quality.hasMinorThird, minorThird, "\(quality)")
            let carried = TriadRun.starter.carryingKey(from: ArpeggioRun(quality: quality, rootPitchClass: 9))
            XCTAssertEqual(carried.isMinor, minorThird, "\(quality)")
            XCTAssertEqual(carried.tonic, 9)
        }
    }

    // MARK: - Stored and read back (ADR 0036)

    func testNewScalesAndArpeggiosRoundTrip() throws {
        for scale in newScales {
            let run = ScaleRun(scale: scale, rootPitchClass: 4, position: 3)
            XCTAssertEqual(try JSONDecoder().decode(ScaleRun.self, from: JSONEncoder().encode(run)), run)
        }
        for quality in newArpeggios {
            let run = ArpeggioRun(quality: quality, rootPitchClass: 4, position: 2)
            XCTAssertEqual(try JSONDecoder().decode(ArpeggioRun.self, from: JSONEncoder().encode(run)), run)
        }
    }
}

/// A scale or arpeggio and the scale whose box it borrows, `offset` semitones up.
private struct Borrowed<Item> {
    let item: Item
    let parent: GuitarScale
    let offset: Int

    init(_ item: Item, from parent: GuitarScale, up offset: Int = 0) {
        self.item = item
        self.parent = parent
        self.offset = offset
    }
}
