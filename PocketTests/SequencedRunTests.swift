import XCTest
@testable import Pocket

/// **A scale's or an arpeggio's run in a sequence** (ADRs 0427, 0428): how it turns, over every run the editors can make on
/// a guitar and on a bass; what a run is offered, and what each is called there; the line that says its notes; and what's
/// kept. The order itself is `ScaleSequenceTests`', and what the board shows is `PickedAgainTests`'.
final class SequencedRunTests: XCTestCase {

    /// One cycle of a run, with its notes going up.
    private struct Played {
        let what: String
        let sequence: SequencePattern
        let goingUp: [FretNote]
        let cycle: [FretNote]
    }

    /// Every shape of every scale and arpeggio in A, in one octave (the lower and the upper) and two, in each of `sequences`,
    /// on both instruments; and the scales' two neck-spanning layouts.
    private func everyRun(in sequences: [SequencePattern], roundTrip: Bool = true,
                          repeats: RunRepeats = .straightOn) -> [Played] {
        let extents: [(octaves: Int, which: BoxOctave)] = [(2, .lower), (1, .lower), (1, .upper)]
        var runs: [Played] = []
        for sequence in sequences {
            for scale in GuitarScale.allCases {
                for position in 1...scale.positionCount {
                    for extent in extents {
                        let run = ScaleRun(scale: scale, rootPitchClass: 9, position: position, octaves: extent.octaves,
                                           roundTrip: roundTrip, sequence: sequence, oneOctave: extent.which,
                                           repeats: repeats)
                        runs += played(run, on: position == 1 ? [.guitar, .bass] : [.guitar],
                                       "\(scale) \(position), \(extent)")
                    }
                }
                for layout in scale.supportedLayouts where layout != .box {
                    let run = ScaleRun(scale: scale, rootPitchClass: 9, roundTrip: roundTrip, layout: layout,
                                       sequence: sequence, repeats: repeats)
                    runs += played(run, on: [.guitar], "\(scale), \(layout)")
                }
            }
            for quality in ArpeggioQuality.allCases {
                for position in 1...5 {
                    for extent in extents {
                        let run = ArpeggioRun(quality: quality, rootPitchClass: 9, position: position,
                                              octaves: extent.octaves, roundTrip: roundTrip, sequence: sequence,
                                              oneOctave: extent.which, repeats: repeats)
                        runs += played(run, on: position == 1 ? [.guitar, .bass] : [.guitar],
                                       "\(quality) \(position), \(extent)")
                    }
                }
            }
        }
        return runs
    }

    private func played(_ run: ScaleRun, on instruments: [Instrument], _ what: String) -> [Played] {
        instruments.map { instrument in
            let open = instrument.engineOpenMidi
            return Played(what: "\(what), \(instrument)", sequence: run.playedSequence(on: instrument),
                          goingUp: run.notesGoingUp(on: instrument),
                          cycle: instrument == .guitar ? run.sequence : run.bassSequence(openMidi: open))
        }
    }

    private func played(_ run: ArpeggioRun, on instruments: [Instrument], _ what: String) -> [Played] {
        instruments.map { instrument in
            let open = instrument.engineOpenMidi
            return Played(what: "\(what), \(instrument)", sequence: run.playedSequence(on: instrument),
                          goingUp: run.notesGoingUp(on: instrument),
                          cycle: instrument == .guitar ? run.sequence : run.bassSequence(openMidi: open))
        }
    }

    // MARK: - The turn (ADR 0427 D1)

    /// A sequence comes back through all of its way up. So the top note is played twice where it turns, the bottom one
    /// twice where one pass meets the next, and no other note twice in a row: nothing repeats itself at the top.
    func testASequenceTurnsOnItsTopNoteAndComesHome() {
        let sequences = SequencePattern.allCases.filter { $0 != .straight }
        // One a run can't play is straight there, which is another test's.
        let runs = everyRun(in: sequences).filter { $0.sequence != .straight }
        XCTAssertEqual(Set(runs.map(\.sequence)), Set(sequences), "one was never played")
        for run in runs {
            let turn = run.cycle.count / 2, ascent = Array(run.cycle.prefix(turn))
            XCTAssertEqual(Array(run.cycle.dropFirst(turn)), ascent.reversed(), run.what)
            XCTAssertEqual(ascent.first, run.goingUp.first, "\(run.what), \(run.sequence): doesn't start at the bottom")
            XCTAssertEqual(ascent.last, run.goingUp.last, "\(run.what), \(run.sequence): doesn't turn at the top")
            XCTAssertEqual(Set(ascent), Set(run.goingUp), "\(run.what), \(run.sequence): a note is missing")
            let twice = run.cycle.indices.dropFirst().filter { run.cycle[$0] == run.cycle[$0 - 1] }
            XCTAssertEqual(twice, [turn], "\(run.what), \(run.sequence): the notes played twice")
        }
    }

    /// Resting changes nothing about a sequence, which is home before the rest either way.
    func testASequenceIsTheSameNotesWhenItRests() {
        let sequences: [SequencePattern] = [.thirds, .groupsOfFour]
        let resting = everyRun(in: sequences, repeats: .onBeatOne)
        for (goesOn, rests) in zip(everyRun(in: sequences), resting) where goesOn.sequence != .straight {
            XCTAssertEqual(goesOn.cycle, rests.cycle, "\(goesOn.what), \(goesOn.sequence)")
        }
    }

    /// One way, it's the way up and nothing else.
    func testOneWayIsTheWayUp() {
        let sequences: [SequencePattern] = [.fourths, .groupsOfThree]
        let oneWays = everyRun(in: sequences, roundTrip: false)
        for (oneWay, both) in zip(oneWays, everyRun(in: sequences)) where oneWay.sequence != .straight {
            let ascent = Array(both.cycle.prefix(both.cycle.count / 2))
            XCTAssertEqual(oneWay.cycle, ascent, "\(oneWay.what), \(oneWay.sequence)")
        }
    }

    /// Straight, every run plays what it always has: up, and back without the note it has just played, or its first unless
    /// it rests (ADR 0367 D2).
    func testStraightPlaysAsItAlwaysHas() {
        for run in everyRun(in: [.straight]) {
            XCTAssertEqual(run.cycle, run.goingUp + run.goingUp.dropFirst().dropLast().reversed(), run.what)
        }
        for run in everyRun(in: [.straight], repeats: .onBeatOne) {
            XCTAssertEqual(run.cycle, run.goingUp + run.goingUp.dropLast().reversed(), run.what)
        }
    }

    // MARK: - What it's called (ADR 0427 D2)

    /// The jumps between the notes of each group, in semitones, in every scale: whether each name is true of them.
    func testEveryNameIsTrueOfTheNotes() {
        for scale in GuitarScale.allCases {
            var run = ScaleRun(scale: scale, rootPitchClass: 9, roundTrip: false)
            for sequence in run.sequenceChoices(on: .guitar) where sequence != .straight {
                run.sequenceRaw = sequence.rawValue
                let pitches = run.sequence.map(CAGEDShape.midi)
                let size = sequence == .triads ? 3 : 2
                let jumps = Set(pitches.indices.filter { $0 % size > 0 }.map { pitches[$0] - pitches[$0 - 1] })
                let what = "\(scale), \(sequence): \(jumps.sorted())"
                switch sequence.name(over: scale.intervals) {
                case "In 3rds", "In triads": XCTAssertTrue(jumps.isSubset(of: [3, 4]), what)
                case "Skip one": XCTAssertFalse(jumps.isSubset(of: [3, 4]), "\(what), 3rds after all")
                case "In 4ths": XCTAssertTrue(jumps.isSubset(of: [4, 5, 6]), what)
                case "Skip two": XCTAssertNotEqual(scale.intervals.count, 7, what)
                case "In 6ths": XCTAssertTrue(jumps.isSubset(of: [8, 9]), what)
                case "Groups of 3", "Groups of 4": XCTAssertTrue(jumps.isSubset(of: [-4, -3, -2, -1, 1, 2, 3, 4]), what)
                case let name: XCTFail("\(what) is called \(name)")
                }
            }
        }
    }

    func testWhichScalesHave3rdsAnd4ths() {
        let none: [GuitarScale] = [.minorPentatonic, .majorPentatonic, .blues, .bebopMajor, .bebopDominant]
        for scale in GuitarScale.allCases {
            let names = [SequencePattern.thirds, .fourths].map { $0.name(over: scale.intervals) }
            switch scale {
            case .diminishedHalfWhole, .diminishedWholeHalf: XCTAssertEqual(names, ["In 3rds", "Skip two"], "\(scale)")
            case _ where none.contains(scale): XCTAssertEqual(names, ["Skip one", "Skip two"], "\(scale)")
            default: XCTAssertEqual(names, ["In 3rds", "In 4ths"], "\(scale)")
            }
        }
        for quality in ArpeggioQuality.allCases {
            let names = [SequencePattern.thirds, .fourths].map { $0.name(over: quality.intervals) }
            XCTAssertEqual(names, ["Skip one", "Skip two"], "\(quality)")
        }
    }

    // MARK: - What a run is offered (ADR 0428 D3)

    func testARunIsOfferedWhatItCanPlay() {
        let all = SequencePattern.allCases
        let major = ScaleRun(scale: .major, rootPitchClass: 7)
        XCTAssertEqual(major.sequenceChoices(on: .guitar), all)
        XCTAssertEqual(major.sequenceChoices(on: .bass), all)
        XCTAssertEqual(ScaleRun(scale: .major, rootPitchClass: 7, octaves: 1).sequenceChoices(on: .guitar),
                       all.filter { $0 != .sixths }, "an octave of 6ths leaves the middle of it out")
        let anywhere: [SequencePattern] = [.straight, .thirds, .fourths, .groupsOfThree, .groupsOfFour]
        XCTAssertEqual(ScaleRun.aMinorPentatonic.sequenceChoices(on: .guitar), anywhere)
        XCTAssertEqual(ScaleRun.eMinorPentatonicBass.sequenceChoices(on: .bass), anywhere)
        XCTAssertEqual(ArpeggioRun.aMinorSeventh.sequenceChoices(on: .guitar), anywhere)
        XCTAssertEqual(ArpeggioRun.eMinorSeventhBass.sequenceChoices(on: .bass), anywhere)
        XCTAssertEqual(ScaleRun(scale: .diminishedHalfWhole, rootPitchClass: 9).sequenceChoices(on: .guitar),
                       all.filter { $0 != .sixths }, "a diminished has triads, and nothing it could call a 6th")
        let triad = ArpeggioRun(quality: .major, rootPitchClass: 9, octaves: 1, rootToRoot: .always)
        XCTAssertEqual(triad.ascendingNotes.count, 4)
        XCTAssertEqual(triad.sequenceChoices(on: .guitar), [.straight, .thirds, .groupsOfThree])
    }

    /// A choice the run can't play is kept, and plays again when it can: 6ths need two octaves of a scale of seven notes.
    func testAChoiceTheRunCantPlayComesBack() {
        var run = ScaleRun(scale: .major, rootPitchClass: 7, sequence: .sixths)
        let inSixths = run.sequence
        XCTAssertEqual(run.sequenceName(on: .guitar), "In 6ths")
        run.octaves = 1
        XCTAssertEqual(run.playedSequence(on: .guitar), .straight)
        XCTAssertEqual(run.sequence, ScaleRun(scale: .major, rootPitchClass: 7, octaves: 1).sequence)
        XCTAssertNil(run.sequenceName(on: .guitar))
        XCTAssertNil(run.sequenceLine(on: .guitar, preference: .sharps))
        XCTAssertEqual(run.chosenSequence, .sixths)
        run.octaves = 2
        XCTAssertEqual(run.sequence, inSixths)
        let pentatonic = ScaleRun(scale: .minorPentatonic, rootPitchClass: 9, sequence: .triads)
        XCTAssertEqual(pentatonic.playedSequence(on: .guitar), .straight)
        XCTAssertEqual(pentatonic.chosenSequence, .triads)
    }

    // MARK: - The line under Sequence (ADR 0427 D3)

    func testTheLineSaysTheNotesItStartsWith() {
        let pentatonic: [(SequencePattern, String?)] = [
            (.straight, nil), (.thirds, "A D, C E, D G and so on, up and back."),
            (.fourths, "A E, C G, D A and so on, up and back."),
            (.groupsOfThree, "A C D, C D E, D E G and so on, up and back."),
            (.groupsOfFour, "A C D E, C D E G, D E G A and so on, up and back.")
        ]
        for (sequence, line) in pentatonic {
            var run = ScaleRun.aMinorPentatonic
            run.sequenceRaw = sequence.rawValue
            XCTAssertEqual(run.sequenceLine(on: .guitar, preference: .sharps), line, "\(sequence)")
        }
        let major: [(SequencePattern, String)] = [
            (.thirds, "G B, A C, B D and so on, up and back."), (.sixths, "G E, A F♯, B G and so on, up and back."),
            (.triads, "G B D, A C E, B D F♯ and so on, up and back.")
        ]
        for (sequence, line) in major {
            let run = ScaleRun(scale: .major, rootPitchClass: 7, sequence: sequence)
            XCTAssertEqual(run.sequenceLine(on: .guitar, preference: .flats), line, "\(sequence)")
        }
        XCTAssertEqual(ScaleRun(scale: .major, rootPitchClass: 5, sequence: .triads)
            .sequenceLine(on: .guitar, preference: .sharps), "F A C, G B♭ D, A C E and so on, up and back.",
                       "F major has a flat, whatever's preferred")
        var bass = ScaleRun.eMinorPentatonicBass
        bass.sequenceRaw = SequencePattern.thirds.rawValue
        XCTAssertEqual(bass.sequenceLine(on: .bass, preference: .sharps), "E A, G B, A D and so on, up and back.")
        XCTAssertEqual(ArpeggioRun(quality: .minorSeventh, rootPitchClass: 9, position: 5, sequence: .groupsOfThree)
            .sequenceLine(on: .guitar, preference: .sharps), "A C E, C E G, E G A and so on, up and back.")
    }

    /// Where there are three groups or fewer, they're all said, so nothing goes on. One way, nothing comes back.
    func testTheLineSaysNoMoreThanThereIs() {
        var run = ScaleRun(scale: .minorPentatonic, rootPitchClass: 9, position: ScaleRun.aMinorPentatonic.position,
                           octaves: 1, sequence: .groupsOfFour, rootToRoot: .always)
        XCTAssertEqual(run.ascendingNotes.count, 6)
        XCTAssertEqual(run.sequenceLine(on: .guitar, preference: .sharps), "A C D E, C D E G, D E G A, up and back.")
        run.roundTrip = false
        XCTAssertEqual(run.sequenceLine(on: .guitar, preference: .sharps), "A C D E, C D E G, D E G A.")
        run.sequenceRaw = SequencePattern.thirds.rawValue
        XCTAssertEqual(run.sequenceLine(on: .guitar, preference: .sharps), "A D, C E, D G and so on.")
        let triad = ArpeggioRun(quality: .major, rootPitchClass: 9, octaves: 1, sequence: .thirds, rootToRoot: .always)
        XCTAssertEqual(triad.sequenceLine(on: .guitar, preference: .sharps), "A E, C♯ A, up and back.")
    }

    // MARK: - What's kept (ADR 0428 D1)

    /// An arpeggio saved before it could have a sequence has no key for one, and a straight one still hasn't.
    func testAnArpeggioWithNoSequencePlaysAndIsKeptAsItWas() throws {
        let saved = """
        {"version":1,"qualityRaw":"minorSeventh","rootPitchClass":9,"position":5,"octaves":2,"roundTrip":true,\
        "notesPerBeat":1,"startsFromLowestRoot":true}
        """
        let run = try JSONDecoder().decode(ArpeggioRun.self, from: Data(saved.utf8))
        XCTAssertEqual(run.chosenSequence, .straight)
        XCTAssertEqual(run.sequence, run.ascendingNotes + run.ascendingNotes.dropFirst().dropLast().reversed())
        for straight in [run, ArpeggioRun(quality: .minorSeventh, rootPitchClass: 9)] {
            let kept = try json(straight)
            XCTAssertFalse(kept.contains("sequence"), kept)
        }
    }

    private func json(_ run: ArpeggioRun) throws -> String {
        try XCTUnwrap(String(bytes: JSONEncoder().encode(run), encoding: .utf8))
    }

    /// The key an exercise, a backup and a shared link are all read by, so it can't change.
    func testAnArpeggiosSequenceIsKeptUnderItsKey() throws {
        let kept = try json(ArpeggioRun(quality: .minorSeventh, rootPitchClass: 9, sequence: .groupsOfThree))
        XCTAssertTrue(kept.contains(#""sequence":"groupsOfThree""#), kept)
    }

    func testASequenceIsKeptAndOneThisBuildDoesntKnowPlaysStraight() throws {
        for sequence in SequencePattern.allCases {
            let scale = ScaleRun(scale: .major, rootPitchClass: 7, sequence: sequence)
            let arpeggio = ArpeggioRun(quality: .minorSeventh, rootPitchClass: 9, sequence: sequence)
            for content in [FretboardContent.scale(scale), .arpeggio(arpeggio)] {
                let kept = try JSONDecoder().decode(FretboardContent.self, from: JSONEncoder().encode(content))
                XCTAssertEqual(kept, content)
                XCTAssertEqual(kept.scaleValue?.chosenSequence ?? kept.arpeggioValue?.chosenSequence, sequence)
            }
        }
        for later in [#""aLaterOne""#, "7", "null"] {
            let written = """
            {"version":1,"qualityRaw":"major","rootPitchClass":0,"position":1,"octaves":2,"roundTrip":true,\
            "notesPerBeat":2,"sequence":\(later)}
            """
            let run = try JSONDecoder().decode(ArpeggioRun.self, from: Data(written.utf8))
            XCTAssertEqual(run.chosenSequence, .straight, later)
            XCTAssertEqual(run.quality, .major, "the rest of it was lost")
        }
    }
}
