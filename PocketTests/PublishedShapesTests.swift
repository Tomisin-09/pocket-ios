import XCTest
@testable import Pocket

/// ADR 0403: the scale and arpeggio boxes held to fingerings other people have published, and to the two rules
/// those fingerings keep. The five major boxes were worked out by hand and every other shape is built from them,
/// so a slip in one box is a slip in every scale drawn from it: two such slips shipped, and only a player
/// noticing found one of them.
///
/// The shapes are read off LANDR's CAGED page, Applied Guitar Theory's major, minor, harmonic minor and blues
/// pages, Guitar Command's natural and harmonic minor pages, Online Guitar Books' melodic minor and arpeggio
/// pages, and Jazz Guitar Licks' major 7 page (December 2026).
final class PublishedShapesTests: XCTestCase {

    // MARK: - The five major boxes, note for note

    func testTheMajorBoxesAreThePublishedOnes() {
        let landr = [1: "7 8 10 | 7 8 10 | 7 9 10 | 7 9 10 | 8 10 | 7 8 10",
                     2: "10 12 13 | 10 12 | 9 10 12 | 9 10 12 | 10 12 13 | 10 12 13",
                     3: "12 13 15 | 12 14 15 | 12 14 15 | 12 14 | 12 13 15 | 12 13 15",
                     4: "3 5 | 2 3 5 | 2 3 5 | 2 4 5 | 3 5 6 | 3 5",
                     5: "5 7 8 | 5 7 8 | 5 7 | 4 5 7 | 5 6 8 | 5 7 8"]
        let theory = [1: "2 3 5 | 2 3 5 | 2 4 5 | 2 4 5 | 3 5 | 2 3 5",
                      2: "5 7 8 | 5 7 | 4 5 7 | 4 5 7 | 5 7 8 | 5 7 8",
                      3: "7 8 10 | 7 9 10 | 7 9 10 | 7 9 | 7 8 10 | 7 8 10",
                      4: "8 10 12 | 9 10 12 | 9 10 12 | 9 11 12 | 10 12 13 | 10 12",
                      5: "12 14 15 | 12 14 15 | 12 14 | 11 12 14 | 12 13 15 | 12 14 15"]
        for position in 1...5 {
            assertSame(landr[position], in: 0, at: position, as: scale(.major), "LANDR")
            assertSame(theory[position], in: 7, at: position, as: scale(.major), "Applied Guitar Theory")
        }
    }

    /// The boxes as they were before ADR 0403, held to the same page: proves the comparison can fail, and says
    /// how each of the two was wrong.
    func testTheOldBoxesFailTheSameComparison() {
        let gap = differences(notes([5: [12, 14], 4: [11, 12, 14], 3: [11, 12, 14], 2: [11, 13, 14],
                                     1: [12, 14], 0: [12, 14]]),
                              from: published("3 5 | 2 3 5 | 2 3 5 | 2 4 5 | 3 5 6 | 3 5", up: 9))
        XCTAssertEqual(gap?.skipped.count, 1, "the A shape left out its top 4th")
        XCTAssertEqual(gap?.moved.count, 0)
        let split = differences(notes([5: [2, 4, 5], 4: [2, 4, 5], 3: [2, 4, 6], 2: [2, 4],
                                       1: [2, 3, 5], 0: [2, 4, 5]]),
                                from: published("5 7 8 | 5 7 8 | 5 7 | 4 5 7 | 5 6 8 | 5 7 8", up: -3))
        XCTAssertEqual(split?.skipped.count, 0)
        XCTAssertEqual(split?.moved.count, 1, "the G shape had its 7th on the D string")
    }

    // MARK: - Scales built from them

    func testTheNaturalMinorBoxesAreThePublishedOnes() {
        let theory = [1: "5 6 8 | 5 6 8 | 5 7 8 | 5 7 8 | 6 8 | 5 6 8",
                      2: "8 10 11 | 8 10 | 7 8 10 | 7 8 10 | 8 10 11 | 8 10 11",
                      3: "10 11 13 | 10 12 13 | 10 12 13 | 10 12 | 10 11 13 | 10 11 13",
                      4: "11 13 15 | 12 13 15 | 12 13 15 | 12 14 15 | 13 15 16 | 13 15",
                      5: "3 5 6 | 3 5 6 | 3 5 | 2 3 5 | 3 4 6 | 3 5 6"]
        for position in 1...5 {
            assertSame(theory[position], in: 7, at: position, as: scale(.naturalMinor), "Applied Guitar Theory")
        }
        assertSame("8 | 5 6 8 | 5 6 8 | 5 7 8 | 6 8 9 | 6 8", in: 0, at: 4, as: scale(.naturalMinor), "Guitar Command")
        assertSame("8 10 11 | 8 10 11 | 8 10 | 7 8 10 | 8 9 11 | 8", in: 0, at: 5, as: scale(.naturalMinor),
                   "Guitar Command")
    }

    /// The blues is where a half step crosses strings on purpose: its ♭5 is a fret above the 4th and the 5th is
    /// on the next string, in all five printed boxes. So the one-string rule below doesn't cover it; this does.
    func testTheBluesBoxesAreThePublishedOnes() {
        let theory = [1: "8 10 11 | 7 10 | 7 10 | 7 8 9 | 8 10 | 8 10 11",
                      2: "10 11 12 | 10 12 | 10 12 13 | 9 12 | 10 13 | 10 11 12",
                      3: "12 15 | 12 15 | 12 13 14 | 12 14 | 13 15 16 | 12 15",
                      4: "15 17 | 15 17 18 | 14 17 | 14 17 | 15 16 17 | 15 17",
                      5: "5 8 | 5 6 7 | 5 7 | 5 7 8 | 5 8 | 5 8"]
        for position in 1...5 {
            assertSame(theory[position], in: 9, at: position, as: scale(.blues), "Applied Guitar Theory")
        }
    }

    /// The two pages put the raised 7th on different strings in positions 1 to 3, and the app matches one of
    /// them each time. In position 5 they agree with each other, and now with the app.
    func testTheHarmonicMinorBoxesAreEachAPublishedOne() {
        let run = scale(.harmonicMinor)
        assertSame("5 6 8 | 5 6 9 | 5 7 8 | 5 7 8 | 7 8 | 5 6 8", in: 7, at: 1, as: run, "Guitar Command")
        assertSame("8 10 11 | 9 10 | 7 8 10 | 7 8 11 | 8 10 11 | 8 10 11", in: 7, at: 2, as: run,
                   "Applied Guitar Theory")
        assertSame("10 11 14 | 10 12 13 | 10 12 13 | 11 12 | 10 11 13 | 10 11 14", in: 7, at: 3, as: run,
                   "Guitar Command")
        assertSame("14 15 | 12 13 15 | 12 13 16 | 12 14 15 | 13 15 16 | 14 15", in: 7, at: 4, as: run,
                   "Guitar Command")
        assertSame("3 5 6 | 3 5 6 | 4 5 | 2 3 5 | 3 4 | 2 3", in: 7, at: 5, as: run, "Guitar Command")
        assertSame("2 3 5 6 | 3 5 6 | 4 5 | 2 3 5 | 3 4 | 2 3 5 6", in: 7, at: 5, as: run, "Applied Guitar Theory")
    }

    /// Melodic minor and three of the arpeggio shapes are fingered another way by the page I found, on purpose
    /// (ADR 0403, *Checked and left*), so what is held is that no note of theirs is missing.
    func testNoNoteOfThePublishedMelodicMinorIsMissing() {
        let books = [1: "2 3 5 | 1 3 5 | 2 4 5 | 2 3 5 | 3 5 | 2 3 5",
                     2: "5 6 8 | 5 7 9 | 5 7 8 | 5 7 | 5 7 8 | 5 6 8",
                     3: "6 8 10 | 7 9 10 | 7 8 10 | 7 9 | 7 8 10 | 6 8 10",
                     4: "8 10 12 | 9 10 12 | 8 10 12 | 9 11 12 | 10 11 | 8 10 12",
                     5: "12 14 15 | 12 13 15 | 12 14 | 11 12 14 | 11 13 15 | 12 14 15"]
        for position in 1...5 {
            assertNoneMissing(books[position], in: 7, at: position, as: scale(.melodicMinor), "Online Guitar Books")
        }
    }

    // MARK: - Arpeggios built from them

    func testTheArpeggioBoxesAreThePublishedOnes() {
        let major7 = [1: "3 | 2 5 | 4 5 | 4 | 3 | 2 3", 3: "7 10 | 9 10 | 9 | 7 | 7 8 | 7 10",
                      4: "10 | 9 10 | 9 12 | 11 12 | 12 | 10"]
        for (position, frets) in major7 {
            assertSame(frets, in: 7, at: position, as: arpeggio(.majorSeventh), "Online Guitar Books")
        }
        assertSame("7 | 5 | 4 5 | 4 7 | 7 8 | 7", in: 7, at: 2, as: arpeggio(.majorSeventh), "Jazz Guitar Licks")
        assertSame("14 15 | 14 | 12 | 11 12 | 12 15 | 14 15", in: 7, at: 5, as: arpeggio(.majorSeventh),
                   "Jazz Guitar Licks")
        let dominant = [1: "7 10 | 8 10 | 9 | 7 10 | 8 | 7 10", 2: "10 13 | 10 | 9 12 | 10 12 | 12 | 10 13",
                        3: "13 15 | 14 | 12 15 | 12 | 12 15 | 13 15", 4: "3 | 2 5 | 3 5 | 4 | 3 6 | 3"]
        for (position, frets) in dominant {
            assertSame(frets, in: 7, at: position, as: arpeggio(.dominantSeventh), "Online Guitar Books")
        }
        let halfDiminished = [1: "3 6 | 4 | 3 5 | 3 6 | 6 | 3 6", 2: "6 9 | 8 | 5 8 | 6 | 6 8 | 6 9",
                              3: "9 | 8 10 | 8 11 | 10 | 8 11 | 9"]
        for (position, frets) in halfDiminished {
            assertSame(frets, in: 7, at: position, as: arpeggio(.halfDiminished), "Online Guitar Books")
        }
        assertNoneMissing("3 7 | 5 | 3 5 | 4 7 | 6 | 3 7", in: 7, at: 5, as: arpeggio(.dominantSeventh), "OGB")
        assertNoneMissing("9 13 | 10 13 | 11 | 10 12 | 11 | 9 13", in: 7, at: 4, as: arpeggio(.halfDiminished), "OGB")
        assertNoneMissing("13 15 | 13 | 11 15 | 12 15 | 14 | 13 15", in: 7, at: 5, as: arpeggio(.halfDiminished), "OGB")
    }

    // MARK: - The two rules they keep, over everything the app can draw

    /// A run plays every note of its scale or chord between its lowest and its highest.
    func testNoBoxSkipsANote() {
        for root in 0..<12 {
            for position in 1...5 {
                for scale in GuitarScale.allCases {
                    let box = ScaleRun(scale: scale, rootPitchClass: root, position: position).boxNotes
                    XCTAssertEqual(skipped(box, root: root, degrees: scale.degrees), [],
                                   "\(scale) root \(root) pos \(position)")
                }
                for quality in ArpeggioQuality.allCases {
                    let box = ArpeggioRun(quality: quality, rootPitchClass: root, position: position).boxNotes
                    XCTAssertEqual(skipped(box, root: root, degrees: quality.degrees), [],
                                   "\(quality) root \(root) pos \(position)")
                }
            }
        }
    }

    /// Notes a semitone apart are played on one string, in the major scale, its modes and the melodic minors.
    /// The one box that can't is the G shape at the nut (G major and its relatives), where the lower note would
    /// be behind it.
    func testEveryHalfStepIsPlayedOnOneString() {
        let scales: [GuitarScale] = [.major, .naturalMinor, .dorian, .phrygian, .lydian, .mixolydian, .locrian,
                                     .melodicMinor, .locrianNatural2, .altered]
        for scale in scales {
            for root in 0..<12 {
                let atTheNut = (root + scale.boxSource.semitones) % 12 == 7
                for position in 1...5 {
                    let box = ScaleRun(scale: scale, rootPitchClass: root, position: position).boxNotes
                    let split = zip(box, box.dropFirst())
                        .filter { CAGEDShape.midi($1) - CAGEDShape.midi($0) == 1 && $0.string != $1.string }
                    XCTAssertEqual(split.count, position == 5 && atTheNut ? 1 : 0,
                                   "\(scale) root \(root) pos \(position): \(split)")
                }
            }
        }
    }

    /// Every seven- and eight-note box sits under one hand. Past a bebop box's top note the high e has no next
    /// string to move to, so its last passing tone may reach a sixth fret.
    func testEveryBoxCoversFiveFrets() {
        for scale in GuitarScale.allCases {
            for root in 0..<12 {
                for position in 1...5 {
                    let box = ScaleRun(scale: scale, rootPitchClass: root, position: position).boxNotes
                    let under = scale.passingToneAnchorDegree == nil ? box : box.filter { $0.string > 0 }
                    let frets = under.map(\.fret)
                    XCTAssertLessThanOrEqual((frets.max() ?? 0) - (frets.min() ?? 0), 4,
                                             "\(scale) root \(root) pos \(position)")
                }
            }
        }
    }

    // MARK: - The notes that were reported, and what stays put

    /// Tomisin's note: in A natural minor's most common box the B before the C is on the G string.
    func testANaturalMinorsBIsOnTheGString() {
        let run = ScaleRun(scale: .naturalMinor, rootPitchClass: 9, position: 5)
        XCTAssertTrue(run.isMostCommon)
        XCTAssertTrue(run.boxNotes.contains(FretNote(string: 2, fret: 4)), "B on the G string, fret 4")
        XCTAssertFalse(run.boxNotes.contains(FretNote(string: 3, fret: 9)), "and not on the D string, fret 9")
    }

    /// A Mixolydian's most common box left out its top ♭7, the note that makes it Mixolydian.
    func testAMixolydiansMostCommonBoxHasBothFlatSevenths() {
        let run = ScaleRun(scale: .mixolydian, rootPitchClass: 9, position: 4)
        XCTAssertTrue(run.isMostCommon)
        XCTAssertTrue(run.boxNotes.contains(FretNote(string: 1, fret: 8)), "G on the B string, fret 8")
        let flatSevenths = run.boxNotes.filter { CAGEDShape.degree(of: $0, root: 9) == 10 }
        XCTAssertEqual(flatSevenths.count, 2)
    }

    /// The G shape leans a fret behind the hand, and still drops to the open strings in G: E natural minor's
    /// most common box is the open-position scale, its F♯ on the D string.
    func testENaturalMinorStaysAtTheNut() {
        let run = ScaleRun(scale: .naturalMinor, rootPitchClass: 4, position: 5)
        XCTAssertTrue(run.isMostCommon)
        XCTAssertEqual(run.boxNotes, notes([5: [0, 2, 3], 4: [0, 2, 3], 3: [0, 2, 4], 2: [0, 2],
                                            1: [0, 1, 3], 0: [0, 2, 3]]))
    }

    /// Where the hand sits: the first fret of every box but the G shape's, which leans one note behind it.
    func testTheHandSitsAtTheBoxsFirstSharedFret() {
        let hands = CAGEDShape.allCases.map { CAGEDShape.handFret(of: $0.referenceNotes) }
        let lowest = CAGEDShape.allCases.map { $0.referenceNotes.map(\.fret).min() }
        XCTAssertEqual(hands, [4, 6, 9, 11, 2])
        XCTAssertEqual(lowest, [4, 6, 9, 11, 1])
    }
}

// MARK: - Reading a printed shape

private extension PublishedShapesTests {
    typealias Box = (_ root: Int, _ position: Int) -> [FretNote]

    func scale(_ scale: GuitarScale) -> Box {
        { root, position in ScaleRun(scale: scale, rootPitchClass: root, position: position).boxNotes }
    }

    func arpeggio(_ quality: ArpeggioQuality) -> Box {
        { root, position in ArpeggioRun(quality: quality, rootPitchClass: root, position: position).boxNotes }
    }

    /// `[string: frets]` as notes, low E first, as `boxNotes` returns them.
    func notes(_ byString: [Int: [Int]]) -> [FretNote] {
        byString.sorted { $0.key > $1.key }.flatMap { string, frets in
            frets.map { FretNote(string: string, fret: $0) }
        }
    }

    /// A shape as its page prints it, low E first with a bar between strings, moved `up` some frets.
    func published(_ frets: String, up semitones: Int) -> [FretNote] {
        let strings = frets.split(separator: "|").map { $0.split(separator: " ").compactMap { Int($0) } }
        XCTAssertEqual(strings.count, 6, "six strings in \(frets)")
        XCTAssertTrue(strings.allSatisfy { !$0.isEmpty }, "a string with no notes in \(frets)")
        return strings.enumerated().flatMap { index, frets in
            frets.map { FretNote(string: 5 - index, fret: $0 + semitones) }
        }
    }

    /// The pitches the printed shape has and `box` skips between its own lowest and highest, and those the two
    /// play on different strings. `nil` when the printed shape would be behind the nut where the app plays it.
    func differences(_ box: [FretNote], from printed: [FretNote]) -> (skipped: Set<Int>, moved: Set<Int>)? {
        func strings(_ notes: [FretNote]) -> [Int: Int] {
            Dictionary(notes.map { (CAGEDShape.midi($0), $0.string) }, uniquingKeysWith: min)
        }
        // The same shape an octave along the neck is the same shape.
        let gap = (box.map(\.fret).min() ?? 0) - (printed.map(\.fret).min() ?? 0)
        let octave = 12 * Int((Double(gap) / 12).rounded())
        let there = printed.map { FretNote(string: $0.string, fret: $0.fret + octave) }
        guard there.allSatisfy({ $0.fret >= 0 }) else { return nil }
        let app = strings(box), page = strings(there)
        guard let low = app.keys.min(), let high = app.keys.max() else { return nil }
        let inside = page.filter { $0.key > low && $0.key < high }
        return (Set(inside.keys.filter { app[$0] == nil }),
                Set(page.keys.filter { app[$0] != nil && app[$0] != page[$0] }))
    }

    /// A printed shape's differences from the app's in every key, the key it's printed in first. One key may be
    /// left out: the one whose shape sits at the nut, where the printed one can't go.
    func inEveryKey(_ frets: String, printedIn key: Int, at position: Int,
                    as box: Box) -> [(skipped: Set<Int>, moved: Set<Int>)] {
        (0..<12).compactMap { semitones in
            differences(box((key + semitones) % 12, position), from: published(frets, up: semitones))
        }
    }

    func assertSame(_ frets: String?, in key: Int, at position: Int, as box: Box, _ source: String,
                    line: UInt = #line) {
        let found = inEveryKey(frets ?? "", printedIn: key, at: position, as: box)
        XCTAssertGreaterThanOrEqual(found.count, 11, "\(source) pos \(position): keys left out", line: line)
        XCTAssertTrue(found.allSatisfy { $0.skipped.isEmpty }, "\(source) pos \(position): skipped", line: line)
        XCTAssertTrue(found.allSatisfy { $0.moved.isEmpty }, "\(source) pos \(position): other string", line: line)
    }

    /// Two of these shapes start two frets behind the app's hand, so two keys of theirs are behind the nut.
    func assertNoneMissing(_ frets: String?, in key: Int, at position: Int, as box: Box, _ source: String,
                           line: UInt = #line) {
        let found = inEveryKey(frets ?? "", printedIn: key, at: position, as: box)
        XCTAssertGreaterThanOrEqual(found.count, 10, "\(source) pos \(position): keys left out", line: line)
        XCTAssertTrue(found.allSatisfy { $0.skipped.isEmpty }, "\(source) pos \(position): skipped", line: line)
    }

    /// The pitches of `degrees` above `root` between the box's lowest and highest note that it doesn't play.
    func skipped(_ box: [FretNote], root: Int, degrees: Set<Int>) -> Set<Int> {
        let pitches = Set(box.map(CAGEDShape.midi))
        guard let low = pitches.min(), let high = pitches.max() else { return [-1] }
        return Set((low...high).filter { degrees.contains((($0 - root) % 12 + 12) % 12) }).subtracting(pitches)
    }
}
