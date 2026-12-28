import XCTest
@testable import Pocket

/// **Which octave a one-octave box plays** (ADR 0338): **Lower**, as every one-octave run did before, or
/// **Upper**, the box's top octave measured down from its highest note. Scales and arpeggios, guitar and
/// bass scales; a bass arpeggio plays its two-octave box whatever Octaves says. These are runs over the **whole shape**,
/// as every run was; one that goes root to root is `RootToRootTests`'. Pure, SwiftUI-free.
final class BoxOctaveTests: XCTestCase {

    private func pitches(_ notes: [FretNote]) -> [Int] { notes.map(CAGEDShape.midi) }

    /// What makes a run a box's upper octave, without restating how it's cut: it ends on the box's highest
    /// note, spans an octave at most, is the top of the box with no gaps, and leaves out only notes more
    /// than an octave below that highest note.
    private func assertIsTheTopOctave(_ upper: [FretNote], of box: [FretNote], _ context: String,
                                      file: StaticString = #filePath, line: UInt = #line) {
        guard let top = pitches(box).max(), let bottom = pitches(upper).min() else {
            return XCTFail("\(context): no notes", file: file, line: line)
        }
        XCTAssertEqual(pitches(upper).max(), top, "\(context): ends below the box's top", file: file, line: line)
        XCTAssertLessThanOrEqual(top - bottom, 12, "\(context): more than an octave", file: file, line: line)
        XCTAssertEqual(Array(box.suffix(upper.count)), upper, "\(context): not the top of the box",
                       file: file, line: line)
        if let below = box.dropLast(upper.count).last {
            XCTAssertLessThan(CAGEDShape.midi(below), top - 12, "\(context): stopped short of an octave",
                              file: file, line: line)
        }
    }

    // MARK: - Scales

    func testUpperIsTheBoxsTopOctaveForEveryScalePositionAndKey() {
        for scale in GuitarScale.allCases {
            for position in 1...scale.positionCount {
                for root in [0, 4, 9] {
                    let run = ScaleRun(scale: scale, rootPitchClass: root, position: position, octaves: 1,
                                       roundTrip: false, oneOctave: .upper, rootToRoot: .never)
                    XCTAssertTrue(run.playsUpperOctave)
                    assertIsTheTopOctave(run.ascendingNotes, of: run.boxNotes, "\(scale) pos \(position) root \(root)")
                }
            }
        }
    }

    /// The 5th-fret A minor pentatonic, the box everyone learns: its upper octave is C to C on the G, B and
    /// high e strings (the lower, from the low E's A, is the other four strings' worth).
    func testTheFamousBoxsUpperOctaveIsCToCOnTheTopThreeStrings() {
        var run = ScaleRun.aMinorPentatonic
        run.octaves = 1
        run.roundTrip = false
        run.rootToRoot = .never
        run.oneOctaveRaw = BoxOctave.upper.rawValue
        let frets = run.ascendingNotes.map { [$0.string, $0.fret] }
        XCTAssertEqual(frets, [[2, 5], [2, 7], [1, 5], [1, 8], [0, 5], [0, 8]])
    }

    /// Lower is what one octave always played: a run that never chose, or chose Lower, plays the same, from
    /// the box's start (its lowest root when the run starts there) up an octave.
    func testLowerIsWhatOneOctaveAlwaysPlayed() {
        for scale in GuitarScale.allCases {
            for position in 1...scale.positionCount {
                for fromRoot in [true, false] {
                    let unchosen = ScaleRun(scale: scale, rootPitchClass: 9, position: position, octaves: 1,
                                            startsFromLowestRoot: fromRoot, rootToRoot: .never)
                    let lower = ScaleRun(scale: scale, rootPitchClass: 9, position: position, octaves: 1,
                                         startsFromLowestRoot: fromRoot, oneOctave: .lower, rootToRoot: .never)
                    XCTAssertEqual(unchosen, lower)
                    XCTAssertFalse(lower.playsUpperOctave)
                    let start = fromRoot ? CAGEDShape.startingAtLowestRoot(lower.boxNotes, root: 9) : lower.boxNotes
                    let notes = lower.ascendingNotes
                    XCTAssertEqual(notes.first, start.first, "\(scale) pos \(position)")
                    XCTAssertLessThanOrEqual((pitches(notes).max() ?? 0) - (pitches(notes).min() ?? 0), 12)
                }
            }
        }
    }

    /// Two octaves play the whole box, so the choice waits there for the next time Octaves is 1.
    func testTwoOctavesPlayTheWholeBoxWhicheverIsChosen() {
        for scale in [GuitarScale.minorPentatonic, .major, .blues] {
            let lower = ScaleRun(scale: scale, rootPitchClass: 7, octaves: 2, rootToRoot: .never)
            let upper = ScaleRun(scale: scale, rootPitchClass: 7, octaves: 2, oneOctave: .upper, rootToRoot: .never)
            XCTAssertEqual(upper.sequence, lower.sequence)
            XCTAssertFalse(upper.playsUpperOctave)
            XCTAssertEqual(upper.oneOctave, .upper, "kept for when Octaves goes back to 1")
        }
    }

    /// Upper is measured from the box's top, so where the box starts plays no part: *Start from the lowest
    /// root note* changes nothing under it, and the editor hides it.
    func testUpperIgnoresTheLowestRootStart() {
        for position in 1...5 {
            let fromRoot = ScaleRun(scale: .major, rootPitchClass: 2, position: position, octaves: 1,
                                    startsFromLowestRoot: true, oneOctave: .upper, rootToRoot: .never)
            var fromLowest = fromRoot
            fromLowest.startsFromLowestRoot = false
            XCTAssertEqual(fromRoot.ascendingNotes, fromLowest.ascendingNotes)
            XCTAssertFalse(fromRoot.appliesLowestRootStart)
        }
    }

    /// The position label, the "from fret" caption and the suggested name describe the **box**, so choosing
    /// its upper octave leaves them as they were.
    func testUpperLeavesTheBoxsLabelsAndSuggestedNameAlone() {
        for position in 1...5 {
            let lower = ScaleRun(scale: .minorPentatonic, rootPitchClass: 9, position: position, octaves: 1)
            var upper = lower
            upper.oneOctaveRaw = BoxOctave.upper.rawValue
            XCTAssertNotEqual(upper.ascendingNotes, lower.ascendingNotes)
            XCTAssertEqual(upper.positionLabel, lower.positionLabel)
            XCTAssertEqual(upper.anchorFret, lower.anchorFret)
            XCTAssertEqual(SuggestedExerciseName.name(for: upper, instrument: .guitar),
                           SuggestedExerciseName.name(for: lower, instrument: .guitar))
        }
    }

    /// A sequence and up-and-back work on the upper octave as on the lower: the same notes, reordered.
    func testASequencedRoundTripPlaysOnlyTheUpperOctave() {
        var run = ScaleRun.gMajorInThirds
        run.octaves = 1
        run.oneOctaveRaw = BoxOctave.upper.rawValue
        XCTAssertEqual(Set(run.sequence), Set(run.ascendingNotes))
        XCTAssertGreaterThan(run.sequence.count, run.ascendingNotes.count, "up and back, in thirds")
    }

    /// Only the box has octaves: the neck-spanning layouts define their own reach and ignore the choice.
    func testTheNeckSpanningLayoutsIgnoreTheChoice() {
        for layout in [ScaleLayout.extended, .threePerString] {
            let scale: GuitarScale = layout == .extended ? .minorPentatonic : .major
            let lower = ScaleRun(scale: scale, rootPitchClass: 9, octaves: 1, layout: layout)
            let upper = ScaleRun(scale: scale, rootPitchClass: 9, octaves: 1, layout: layout, oneOctave: .upper)
            XCTAssertEqual(upper.sequence, lower.sequence, "\(layout)")
            XCTAssertFalse(upper.playsUpperOctave)
        }
    }

    // MARK: - Bass scales

    /// A bass box is two octaves root to root, so its upper octave is the top one, root to root, and starts
    /// on the root the lower one ends on.
    func testABassScalesUpperOctaveIsItsTopRootToRootOctave() {
        let openMidi = Instrument.bass.engineOpenMidi
        let pitch = { (note: FretNote) in BassNeckLayout.midi(note, openMidi: openMidi) }
        for scale in [GuitarScale.minorPentatonic, .major, .dorian] {
            var run = ScaleRun(scale: scale, rootPitchClass: 4, octaves: 1, roundTrip: false)
            let lower = run.bassSequence(openMidi: openMidi).map(pitch)
            run.oneOctaveRaw = BoxOctave.upper.rawValue
            let upper = run.bassSequence(openMidi: openMidi).map(pitch)
            XCTAssertEqual(upper.first, lower.last, "\(scale): the octaves share their middle root")
            XCTAssertEqual((upper.last ?? 0) - (upper.first ?? 0), 12, "\(scale)")
            XCTAssertEqual((upper.last ?? 0) % 12, 4, "\(scale): ends on the root")
            XCTAssertEqual(upper, upper.sorted())
        }
    }

    // MARK: - Arpeggios

    func testArpeggioUpperIsTheBoxsTopOctaveForEveryQualityAndPosition() {
        for quality in ArpeggioQuality.allCases {
            for position in 1...5 {
                let run = ArpeggioRun(quality: quality, rootPitchClass: 9, position: position, octaves: 1,
                                      roundTrip: false, oneOctave: .upper, rootToRoot: .never)
                XCTAssertTrue(run.playsUpperOctave)
                XCTAssertFalse(run.appliesLowestRootStart)
                assertIsTheTopOctave(run.ascendingNotes, of: run.boxNotes, "\(quality) pos \(position)")
                XCTAssertEqual(run.positionLabel, ArpeggioRun(quality: quality, rootPitchClass: 9,
                                                              position: position, octaves: 1).positionLabel)
            }
        }
    }

    /// A bass arpeggio plays its two-octave box whatever Octaves says (ADR 0116), so it has no octave to
    /// choose, and choosing one in the payload changes nothing.
    func testABassArpeggioPlaysItsTwoOctaveBoxWhicheverIsChosen() {
        let openMidi = Instrument.bass.engineOpenMidi
        let lower = ArpeggioRun(quality: .minorSeventh, rootPitchClass: 4, octaves: 1)
        let upper = ArpeggioRun(quality: .minorSeventh, rootPitchClass: 4, octaves: 1, oneOctave: .upper)
        XCTAssertEqual(upper.bassSequence(openMidi: openMidi), lower.bassSequence(openMidi: openMidi))
    }

    // MARK: - Stored

    /// A run saved before the choice existed has no key, and plays the lower octave it always played.
    func testARunSavedBeforeTheChoicePlaysTheLowerOctave() throws {
        let scale = """
        {"version":1,"scaleRaw":"minorPentatonic","rootPitchClass":9,"position":5,"octaves":1,\
        "roundTrip":true,"notesPerBeat":1}
        """
        let arpeggio = """
        {"version":1,"qualityRaw":"minorSeventh","rootPitchClass":9,"position":1,"octaves":1,\
        "roundTrip":true,"notesPerBeat":2}
        """
        XCTAssertEqual(try JSONDecoder().decode(ScaleRun.self, from: Data(scale.utf8)).oneOctave, .lower)
        XCTAssertEqual(try JSONDecoder().decode(ArpeggioRun.self, from: Data(arpeggio.utf8)).oneOctave, .lower)
    }

    func testTheChoiceRoundTripsAndOneThisBuildDoesntKnowPlaysTheLower() throws {
        let scale = ScaleRun(scale: .dorian, rootPitchClass: 2, octaves: 1, oneOctave: .upper)
        let arpeggio = ArpeggioRun(quality: .major, rootPitchClass: 7, octaves: 1, oneOctave: .upper)
        let scaleData = try JSONEncoder().encode(FretboardContent.scale(scale))
        let arpeggioData = try JSONEncoder().encode(FretboardContent.arpeggio(arpeggio))
        XCTAssertEqual(try JSONDecoder().decode(FretboardContent.self, from: scaleData), .scale(scale))
        XCTAssertEqual(try JSONDecoder().decode(FretboardContent.self, from: arpeggioData), .arpeggio(arpeggio))

        XCTAssertEqual(BoxOctave(storage: "middle"), .lower)
        XCTAssertEqual(BoxOctave(storage: nil), .lower)
        var newer = ScaleRun(scale: .major, rootPitchClass: 0, octaves: 1)
        newer.oneOctaveRaw = "middle"
        XCTAssertEqual(newer.ascendingNotes, ScaleRun(scale: .major, rootPitchClass: 0, octaves: 1).ascendingNotes)
    }
}
