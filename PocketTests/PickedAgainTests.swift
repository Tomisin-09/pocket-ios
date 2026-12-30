import XCTest
@testable import Pocket

/// **A note picked twice in a row shows on the board** (ADR 0427 D4). The rule is held to the sound: the dot dips where the
/// recorded guitar picks the place it's still on, and nowhere else.
final class PickedAgainTests: XCTestCase {

    private func note(_ string: Int, _ fret: Int, tied: Bool = false) -> FretNote {
        var note = FretNote(string: string, fret: fret)
        if tied { note.tied = true }
        return note
    }

    /// The slot before each, as the run goes round.
    private func before(_ slot: Int, in drill: FretboardDrill) -> Int { (slot == 0 ? drill.noteCount : slot) - 1 }

    private func dips(_ drill: FretboardDrill) -> [Int] {
        drill.notes.indices.filter { drill.picksAgain(at: $0, after: before($0, in: drill)) }
    }

    private var pentatonicPosition: Int { ScaleRun.aMinorPentatonic.position }

    /// Scales and arpeggios in every sequence, both ways, one way and resting; a picking run; and drawn ones with the same
    /// note over and over, held on, and after a rest.
    private var drills: [(name: String, drill: FretboardDrill)] {
        var drills: [(String, FretboardDrill)] = []
        for sequence in SequencePattern.allCases {
            for repeats in RunRepeats.allCases {
                for roundTrip in [true, false] {
                    let scale = ScaleRun(scale: .minorPentatonic, rootPitchClass: 9, position: pentatonicPosition,
                                         roundTrip: roundTrip, sequence: sequence, repeats: repeats)
                    let arpeggio = ArpeggioRun(quality: .minorSeventh, rootPitchClass: 9, roundTrip: roundTrip,
                                               sequence: sequence, repeats: repeats)
                    let how = "\(sequence), \(repeats), \(roundTrip ? "both ways" : "one way")"
                    drills.append(("a scale, \(how)", scale.expanded(beatsPerBar: 4)))
                    drills.append(("an arpeggio, \(how)", arpeggio.expanded(beatsPerBar: 4)))
                }
            }
        }
        let again = [note(5, 3), note(5, 3), note(5, 3, tied: true), note(5, 3), nil, note(5, 3), note(4, 3),
                     note(5, 3)]
        drills.append(("a picking run", FretboardRun.chromaticWarmup.expanded(beatsPerBar: 4)))
        drills.append(("drawn", FretboardDrill(notesPerBeat: 2, notes: again)))
        let uneven = [12, 6, 6, 4, 4, 4, 3, 9]
        drills.append(("drawn, uneven", FretboardDrill(notesPerBeat: 2, notes: again, lengths: uneven)))
        return drills
    }

    func testTheDotDipsWhereTheGuitarPicksItsNoteAgain() throws {
        for (name, drill) in drills {
            let steps = try XCTUnwrap(DrillLine(drill), name).steps
            // The place sounding at each slot: a tie holds the one before it on.
            var places: [[NeckSpot]] = []
            for step in steps { places.append(step.holds ? places.last ?? [] : step.picks) }
            let again = steps.indices.filter { slot in
                !steps[slot].picks.isEmpty && places[slot] == places[before(slot, in: drill)]
            }
            XCTAssertEqual(dips(drill), again, name)
        }
    }

    /// Up and back it's the two ends, and one way there's nothing to tell apart.
    func testARunInASequenceDipsAtItsTwoEnds() {
        var run = ScaleRun(scale: .minorPentatonic, rootPitchClass: 9, position: pentatonicPosition, sequence: .thirds)
        XCTAssertEqual(run.sequence.count, 36)
        XCTAssertEqual(dips(run.expanded(beatsPerBar: 4)), [0, 18])
        run.roundTrip = false
        XCTAssertEqual(dips(run.expanded(beatsPerBar: 4)), [])
        XCTAssertEqual(dips(ScaleRun.aMinorPentatonic.expanded(beatsPerBar: 4)), [])
    }

    func testDrawnNotesDipUnlessTheyAreHeldOn() {
        let drill = FretboardDrill(notesPerBeat: 1, notes: [note(5, 3), note(5, 3), note(5, 3, tied: true), note(5, 3)])
        XCTAssertEqual(dips(drill), [0, 1, 3])
        // Nothing comes before a run's first note to hold on, so there a tie is picked.
        let tiedFirst = FretboardDrill(notesPerBeat: 1, notes: [note(5, 3, tied: true), note(5, 3)])
        XCTAssertEqual(dips(tiedFirst), [0, 1])
        // The same fret, bent and then not, is the same place picked again.
        var bent = note(2, 7)
        bent.bend = 2
        XCTAssertEqual(dips(FretboardDrill(notesPerBeat: 1, notes: [bent, note(2, 7), note(1, 5)])), [1])
    }

    /// A first note isn't picked again, nor is one the board reached by missing out a slot, or none at all.
    func testNothingDipsWithoutTheNoteBeforeIt() {
        let drill = FretboardDrill(notesPerBeat: 1, notes: Array(repeating: note(5, 3), count: 4))
        XCTAssertTrue(drill.picksAgain(at: 1, after: 0), "so the rest prove something")
        XCTAssertFalse(drill.picksAgain(at: 0, after: nil), "the run starting")
        XCTAssertFalse(drill.picksAgain(at: nil, after: 3), "the run stopping")
        XCTAssertFalse(drill.picksAgain(at: 3, after: 1))
        XCTAssertFalse(drill.picksAgain(at: 1, after: 2))
        XCTAssertFalse(drill.picksAgain(at: 4, after: 3))
        XCTAssertFalse(FretboardDrill(notesPerBeat: 1, notes: []).picksAgain(at: 0, after: 0))
    }

    /// On a board that plays chords a place stays lit from one into the next, and it stays as it was.
    func testABoardOfChordsNeverDips() {
        for playAs in TriadRun.PlayAs.allCases {
            let drill = TriadRun(tonic: 0, playAs: playAs, roundTrip: true).expanded(beatsPerBar: 4)
            XCTAssertGreaterThan(drill.noteCount, 1)
            XCTAssertEqual(dips(drill), [], "\(playAs)")
        }
    }
}
