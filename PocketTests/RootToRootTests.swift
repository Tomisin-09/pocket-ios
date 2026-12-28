import XCTest
@testable import Pocket

/// **A run that goes root to root** (ADR 0421): from its box's lowest root to its highest and back, each octave too. A new
/// run does so in the boxes that hold two octaves of that, and one saved before the choice existed plays as it did.
/// Pure, SwiftUI-free.
final class RootToRootTests: XCTestCase {

    private func pitches(_ notes: [FretNote]) -> [Int] { notes.map(CAGEDShape.midi) }

    private func frets(_ notes: [FretNote]) -> [[Int]] { notes.map { [$0.string, $0.fret] } }

    private func degree(_ note: FretNote?, _ root: Int) -> Int? { note.map { CAGEDShape.degree(of: $0, root: root) } }

    /// A natural minor at the 5th fret, the box everyone learns: position 5.
    private var famous: ScaleRun { ScaleRun(scale: .naturalMinor, rootPitchClass: 9, position: 5) }

    /// Every scale in every box and key, and every arpeggio.
    private func everyBox(_ check: (_ run: any BoxRun, _ name: String) -> Void) {
        for root in 0..<12 {
            for scale in GuitarScale.allCases {
                for position in 1...5 {
                    check(ScaleRun(scale: scale, rootPitchClass: root, position: position, rootToRoot: .always),
                          "\(scale) \(position) on \(root)")
                }
            }
            for quality in ArpeggioQuality.allCases {
                for position in 1...5 {
                    check(ArpeggioRun(quality: quality, rootPitchClass: root, position: position, rootToRoot: .always),
                          "\(quality) \(position) on \(root)")
                }
            }
        }
    }

    // MARK: - What it plays

    /// The one Tomisin heard: with the whole shape the top is C, and the way down from it sounds like C major.
    func testANaturalMinorsFamousBoxTurnsRoundOnItsRoot() {
        XCTAssertEqual(famous.position, CAGEDShape.flagshipPosition(root: 9, source: GuitarScale.naturalMinor.boxSource,
                                                                    degrees: GuitarScale.naturalMinor.degrees))
        XCTAssertTrue(famous.playsRootToRoot, "a new run in the most common shape")
        XCTAssertEqual(pitches(famous.sequence).map { $0 % 12 },
                       [9, 11, 0, 2, 4, 5, 7, 9, 11, 0, 2, 4, 5, 7, 9, 7, 5, 4, 2, 0, 11, 9, 7, 5, 4, 2, 0, 11])
        XCTAssertEqual(frets(famous.ascendingNotes).first, [5, 5])
        XCTAssertEqual(frets(famous.ascendingNotes).last, [0, 5])
        var whole = famous
        whole.rootToRoot = .never
        XCTAssertEqual(whole.ascendingNotes.last.map { CAGEDShape.midi($0) % 12 }, 0, "C, as it was")
        XCTAssertEqual(whole.ascendingNotes.count, famous.ascendingNotes.count + 2, "its B and C on the high e")
    }

    func testARunStartsAndTurnsRoundOnItsRootInEveryBoxAndKey() {
        everyBox { run, name in
            let notes = run.ascendingNotes, root = run.rootPitchClass
            XCTAssertTrue(run.playsRootToRoot, name)
            XCTAssertEqual(self.degree(notes.first, root), 0, "\(name) starts off the root")
            XCTAssertEqual(self.degree(notes.last, root), 0, "\(name) turns round off the root")
            let span = (self.pitches(notes).last ?? 0) - (self.pitches(notes).first ?? 0)
            XCTAssertTrue([12, 24].contains(span), "\(name): \(span) semitones isn't whole octaves")
            // The box's own notes between those two, all of them.
            let low = self.pitches(notes).first ?? 0, high = self.pitches(notes).last ?? 0
            XCTAssertEqual(notes, run.boxNotes.filter { (low...high).contains(CAGEDShape.midi($0)) }, name)
            XCTAssertFalse(run.boxNotes.contains { note in
                self.degree(note, root) == 0 && !(low...high).contains(CAGEDShape.midi(note))
            }, "\(name) leaves a root out")
        }
    }

    // MARK: - Where a new run does

    /// Where the box holds two octaves from root to root, and nowhere else: there it leaves a note or two off the ends,
    /// and in the others it would leave out half the box.
    func testANewRunGoesRootToRootWhereItsBoxHoldsTwoOctaves() {
        var two = 0, one = 0
        everyBox { run, name in
            let span = (self.pitches(run.ascendingNotes).last ?? 0) - (self.pitches(run.ascendingNotes).first ?? 0)
            let isNew = RootToRoot.whereItHoldsTwo.applies(to: run.boxNotes, root: run.rootPitchClass)
            XCTAssertEqual(isNew, span == 24, name)
            let left = 1 - Double(run.ascendingNotes.count) / Double(run.boxNotes.count)
            if isNew { XCTAssertLessThan(left, 0.2, name) } else { XCTAssertGreaterThan(left, 0.4, name) }
            if isNew { two += 1 } else { one += 1 }
        }
        XCTAssertGreaterThan(two, 700)
        XCTAssertGreaterThan(one, 1_100)
        XCTAssertEqual(ScaleRun(scale: .dorian, rootPitchClass: 2).rootToRoot, .whereItHoldsTwo)
        XCTAssertEqual(ArpeggioRun(quality: .major, rootPitchClass: 2).rootToRoot, .whereItHoldsTwo)
    }

    /// The shape learned first is always one of them, in every scale and key.
    func testTheMostCommonShapeIsAlwaysOneOfThem() {
        for root in 0..<12 {
            for scale in GuitarScale.allCases {
                let position = CAGEDShape.flagshipPosition(root: root, source: scale.boxSource, degrees: scale.degrees)
                XCTAssertTrue(ScaleRun(scale: scale, rootPitchClass: root, position: position).playsRootToRoot,
                              "\(scale) on \(root)")
            }
        }
    }

    /// It's the same shape in every key, for every scale and arpeggio (D7). Lydian's and the minor arpeggio's was the one
    /// that reaches back from the root in nine keys, and the one that goes on up from it in the other three.
    func testTheMostCommonShapeIsTheSameInEveryKey() {
        for scale in GuitarScale.allCases {
            let positions = Set((0..<12).map { ScaleRun(scale: scale, rootPitchClass: $0).flagshipPosition })
            XCTAssertEqual(positions.count, 1, "\(scale): \(positions.sorted())")
        }
        for quality in ArpeggioQuality.allCases {
            let positions = Set((0..<12).map { ArpeggioRun(quality: quality, rootPitchClass: $0).flagshipPosition })
            XCTAssertEqual(positions.count, 1, "\(quality): \(positions.sorted())")
        }
        let lydian = ScaleRun(scale: .lydian, rootPitchClass: 9, position: 3)
        XCTAssertTrue(lydian.isMostCommon)
        XCTAssertEqual(lydian.boxNotes.map(\.fret).min(), 4, "where A major's is")
        let minor = ArpeggioRun(quality: .minor, rootPitchClass: 9, position: 5)
        XCTAssertTrue(minor.isMostCommon)
        XCTAssertEqual(minor.boxNotes.map(\.fret).min(), 5, "with the first finger on the root")
    }

    // MARK: - Octaves

    /// Lower and Upper are each root to root, and meet on the root in the middle.
    func testEachOctaveIsRootToRootToo() {
        var lower = famous, upper = famous
        lower.octaves = 1
        upper.octaves = 1
        upper.oneOctaveRaw = BoxOctave.upper.rawValue
        XCTAssertEqual(pitches(lower.ascendingNotes).map { $0 % 12 }, [9, 11, 0, 2, 4, 5, 7, 9])
        XCTAssertEqual(pitches(upper.ascendingNotes).map { $0 % 12 }, [9, 11, 0, 2, 4, 5, 7, 9], "C to C before")
        XCTAssertEqual(lower.ascendingNotes.last, upper.ascendingNotes.first)
        XCTAssertEqual(upper.ascendingNotes.last, famous.ascendingNotes.last)
        XCTAssertTrue(upper.hasOctavesToChoose)

        // A pentatonic's, on the top four strings: the same box's was C to C.
        var pentatonic = ScaleRun.aMinorPentatonic
        pentatonic.octaves = 1
        pentatonic.oneOctaveRaw = BoxOctave.upper.rawValue
        XCTAssertEqual(frets(pentatonic.ascendingNotes), [[3, 7], [2, 5], [2, 7], [1, 5], [1, 8], [0, 5]])
    }

    /// A box that holds one octave of it has none to choose, and plays that one whichever was chosen before.
    func testABoxThatHoldsOneHasNoOctavesToChoose() {
        for position in 1...3 {
            var run = ScaleRun(scale: .naturalMinor, rootPitchClass: 9, position: position)
            XCTAssertFalse(run.playsRootToRoot, "a new run plays the whole of box \(position)")
            XCTAssertTrue(run.hasOctavesToChoose)
            XCTAssertEqual(run.ascendingNotes.last, run.boxNotes.last)
            run.rootToRoot = .always
            XCTAssertFalse(run.hasOctavesToChoose, "box \(position)")
            let one = run.ascendingNotes
            XCTAssertEqual(one.count, 8)
            run.octaves = 1
            XCTAssertEqual(run.ascendingNotes, one)
            run.oneOctaveRaw = BoxOctave.upper.rawValue
            XCTAssertEqual(run.ascendingNotes, one)
        }
    }

    // MARK: - What it leaves alone

    /// A sequence reorders the same notes, and the start-from-the-root switch has nothing to do.
    func testASequenceKeepsToTheSameNotes() {
        for pattern in SequencePattern.allCases {
            let run = ScaleRun(scale: .naturalMinor, rootPitchClass: 9, position: 5, sequence: pattern)
            XCTAssertEqual(Set(run.sequence), Set(famous.ascendingNotes), "\(pattern)")
            XCTAssertEqual(degree(run.sequence.first, 9), 0, "\(pattern)")
        }
        var fromLowest = famous
        fromLowest.startsFromLowestRoot = false
        XCTAssertEqual(fromLowest.sequence, famous.sequence)
        XCTAssertFalse(famous.appliesLowestRootStart)
    }

    /// The layouts that span the neck are patterns of their own, and a bass box runs root to root already.
    func testOtherLayoutsAndABassPlayAsTheyDid() {
        for layout in [ScaleLayout.extended, .threePerString] {
            let scale: GuitarScale = layout == .extended ? .minorPentatonic : .major
            let runs = RootToRoot.allCases.map {
                ScaleRun(scale: scale, rootPitchClass: 9, layout: layout, rootToRoot: $0)
            }
            XCTAssertEqual(Set(runs.map { frets($0.sequence) }).count, 1, "\(layout)")
            XCTAssertFalse(runs.contains(where: \.playsRootToRoot))
            XCTAssertFalse(runs.contains(where: \.hasOctavesToChoose))
        }
        let open = Instrument.bass.engineOpenMidi
        let scales = RootToRoot.allCases.map { ScaleRun(scale: .dorian, rootPitchClass: 2, rootToRoot: $0) }
        XCTAssertEqual(Set(scales.map { frets($0.bassSequence(openMidi: open)) }).count, 1)
        let chords = RootToRoot.allCases.map { ArpeggioRun(quality: .major, rootPitchClass: 2, rootToRoot: $0) }
        XCTAssertEqual(Set(chords.map { frets($0.bassSequence(openMidi: open)) }).count, 1)
    }

    /// The labels and the suggested name say which box it is, and it's the same box.
    func testTheBoxsLabelsAndSuggestedNameStayPut() {
        var differing = 0
        for position in 1...5 {
            let whole = ScaleRun(scale: .naturalMinor, rootPitchClass: 9, position: position, rootToRoot: .never)
            var between = whole
            between.rootToRoot = .always
            if between.ascendingNotes != whole.ascendingNotes { differing += 1 }
            XCTAssertEqual(between.positionLabel, whole.positionLabel)
            XCTAssertEqual(between.anchorFret, whole.anchorFret)
            XCTAssertEqual(SuggestedExerciseName.name(for: between, instrument: .guitar),
                           SuggestedExerciseName.name(for: whole, instrument: .guitar))
        }
        XCTAssertEqual(differing, 4, "All but the shape whose highest note is an A, where the two are the same run")
    }

    // MARK: - What the editor says

    func testTheLineSaysWhichNotesTheRunGoesBetween() {
        XCTAssertEqual(famous.rootToRootLine(preference: .sharps), "Two octaves, A up to A and back.")
        var run = famous
        run.octaves = 1
        XCTAssertEqual(run.rootToRootLine(preference: .sharps), "One octave, A up to A and back.")
        run = famous
        run.rootToRoot = .never
        XCTAssertEqual(run.rootToRootLine(preference: .sharps), "A up to C and back.")
        run.roundTrip = false
        XCTAssertEqual(run.rootToRootLine(preference: .sharps), "A up to C.")
        let small = ScaleRun(scale: .naturalMinor, rootPitchClass: 9, position: 1, rootToRoot: .always)
        XCTAssertEqual(small.rootToRootLine(preference: .sharps),
                       "One octave, A up to A and back. It's all this shape holds.")
        // In the key's own spelling, whatever the player's: G minor has a B♭.
        let flat = ScaleRun(scale: .naturalMinor, rootPitchClass: 7, position: 5, rootToRoot: .never)
        XCTAssertEqual(flat.rootToRootLine(preference: .sharps), "G up to B♭ and back.")
        let chord = ArpeggioRun(quality: .minorSeventh, rootPitchClass: 9,
                                position: ArpeggioRun.aMinorSeventh.position)
        XCTAssertEqual(chord.rootToRootLine(preference: .sharps), "Two octaves, A up to A and back.")
    }

    /// The closed Advanced row says only what isn't how a new run would be.
    func testTheClosedRowSaysOnlyWhatsUnusual() {
        for (position, usual) in [(5, true), (1, false)] {
            func summary(_ choice: RootToRoot) -> String? {
                ScaleRun(scale: .naturalMinor, rootPitchClass: 9, position: position, rootToRoot: choice)
                    .rootToRootSummary
            }
            XCTAssertNil(summary(.whereItHoldsTwo))
            XCTAssertEqual(summary(.always), usual ? nil : "Root to root")
            XCTAssertEqual(summary(.never), usual ? "Whole shape" : nil)
        }
        XCTAssertNil(ScaleRun.aMinorPentatonicExtended.rootToRootSummary)
        XCTAssertNil(ScaleRun(scale: .major, rootPitchClass: 7, layout: .threePerString, rootToRoot: .never)
            .rootToRootSummary)
    }

    // MARK: - Stored

    /// A run saved before the choice existed has no key, and plays what it always played: up to the C.
    func testARunSavedBeforePlaysAsItDid() throws {
        let saved = """
        {"version":1,"scaleRaw":"naturalMinor","rootPitchClass":9,"position":5,"octaves":2,"roundTrip":true,\
        "notesPerBeat":1,"layoutRaw":"box","sequenceRaw":"straight","startsFromLowestRoot":true,"oneOctaveRaw":"lower"}
        """
        let scale = try JSONDecoder().decode(ScaleRun.self, from: Data(saved.utf8))
        XCTAssertEqual(scale.rootToRoot, .never)
        XCTAssertEqual(frets(scale.ascendingNotes), [[5, 5], [5, 7], [5, 8], [4, 5], [4, 7], [4, 8], [3, 5], [3, 7],
                                                     [2, 4], [2, 5], [2, 7], [1, 5], [1, 6], [1, 8], [0, 5], [0, 7],
                                                     [0, 8]])
        let chord = """
        {"version":1,"qualityRaw":"minorSeventh","rootPitchClass":9,"position":5,"octaves":2,"roundTrip":true,\
        "notesPerBeat":1,"startsFromLowestRoot":true}
        """
        let arpeggio = try JSONDecoder().decode(ArpeggioRun.self, from: Data(chord.utf8))
        XCTAssertEqual(arpeggio.rootToRoot, .never)
        XCTAssertEqual(arpeggio.ascendingNotes.last, arpeggio.boxNotes.last)
    }

    func testTheChoiceRoundTripsAndOneThisBuildDoesntKnowPlaysTheWholeShape() throws {
        for choice in RootToRoot.allCases {
            let scale = ScaleRun(scale: .dorian, rootPitchClass: 2, rootToRoot: choice)
            let arpeggio = ArpeggioRun(quality: .major, rootPitchClass: 7, rootToRoot: choice)
            let kept = try [FretboardContent.scale(scale), .arpeggio(arpeggio)].map { content in
                try JSONDecoder().decode(FretboardContent.self, from: JSONEncoder().encode(content))
            }
            XCTAssertEqual(kept, [.scale(scale), .arpeggio(arpeggio)])
            let keys = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(scale)) as? [String: Any])
            XCTAssertEqual(keys["rootToRoot"] as? String, choice == .never ? nil : choice.rawValue,
                           "one that never does is kept as it was before the choice")
        }
        XCTAssertEqual(RootToRoot(storage: "aLaterChoice"), .never)
        XCTAssertEqual(RootToRoot(storage: nil), .never)
    }
}
