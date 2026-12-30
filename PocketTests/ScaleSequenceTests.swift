import XCTest
@testable import Pocket

/// The **scale sequence axis** (ADR 0108): the order each `SequencePattern` puts a run's notes in, and its
/// integration into `ScaleRun` — sequencing reorders the *played* run without disturbing the ascending box the
/// labels/anchors read. Every run the editors can make, and what a sequence is called there, is
/// `SequencedRunTests`'. All SwiftUI-free (the repo's pure-logic rule).
final class ScaleSequenceTests: XCTestCase {

    // MARK: - SequencePattern index math

    func testStraightIsIdentity() {
        XCTAssertEqual(SequencePattern.straight.indices(count: 5), [0, 1, 2, 3, 4])
        XCTAssertEqual(SequencePattern.straight.indices(count: 0), [])
    }

    /// Each pattern written out, as far as its last complete group, which ends on the top note (ADR 0427 D1). They used
    /// to go on through the groups the top cut short: 3rds over five notes ended 3 5, 4, 5.
    func testEachPatternStopsAtItsLastCompleteGroup() {
        let overSeven: [SequencePattern: [Int]] = [
            .thirds: [0, 2, 1, 3, 2, 4, 3, 5, 4, 6],
            .fourths: [0, 3, 1, 4, 2, 5, 3, 6],
            .sixths: [0, 5, 1, 6],
            .triads: [0, 2, 4, 1, 3, 5, 2, 4, 6],
            .groupsOfThree: [0, 1, 2, 1, 2, 3, 2, 3, 4, 3, 4, 5, 4, 5, 6],
            .groupsOfFour: [0, 1, 2, 3, 1, 2, 3, 4, 2, 3, 4, 5, 3, 4, 5, 6]
        ]
        for pattern in SequencePattern.allCases where pattern != .straight {
            XCTAssertEqual(pattern.indices(count: 7), overSeven[pattern], "\(pattern)")
        }
        XCTAssertEqual(SequencePattern.thirds.indices(count: 5), [0, 2, 1, 3, 2, 4])
    }

    /// No pattern may drop a note, so one is played only from the length where its complete groups reach them all, in two
    /// groups or more. Under that the run is straight (ADR 0428 D3).
    func testAPatternIsPlayedOnlyWhereItReachesEveryNote() {
        let shortest: [SequencePattern: Int] = [.straight: 0, .thirds: 4, .fourths: 6, .sixths: 10, .triads: 6,
                                                .groupsOfThree: 4, .groupsOfFour: 5]
        for pattern in SequencePattern.allCases {
            for count in 0...20 {
                let played = pattern.played(over: GuitarScale.major.intervals, count: count)
                XCTAssertEqual(played, count >= shortest[pattern, default: 99] ? pattern : .straight,
                               "\(pattern) over \(count) notes")
                let indices = played.indices(count: count)
                XCTAssertEqual(Set(indices), Set(0..<count), "\(pattern) over \(count) notes misses one")
                XCTAssertEqual(indices.last, count > 0 ? count - 1 : nil, "\(pattern) doesn't end on the top note")
            }
        }
    }

    /// Down, a sequence is its way up backwards. Straight leaves out the note it has just played, and its first unless it
    /// rests (ADR 0367 D2), as it always has.
    func testTheWayDown() {
        for repeats in RunRepeats.allCases {
            for pattern in SequencePattern.allCases where pattern != .straight {
                let descent = pattern.descentIndices(ascentCount: 6, repeats: repeats)
                XCTAssertEqual(descent, [5, 4, 3, 2, 1, 0], "\(pattern)")
            }
        }
        XCTAssertEqual(SequencePattern.straight.descentIndices(ascentCount: 6, repeats: .straightOn), [4, 3, 2, 1])
        XCTAssertEqual(SequencePattern.straight.descentIndices(ascentCount: 6, repeats: .onBeatOne), [4, 3, 2, 1, 0])
    }

    // MARK: - ScaleRun integration

    func testDefaultSequenceIsStraight() {
        XCTAssertEqual(ScaleRun.aMinorPentatonic.chosenSequence, .straight)
    }

    func testSequencingLeavesTheAscendingBoxUnchanged() {
        // Sequencing reorders only the *played* run — the ascending box (which the labels/anchors read)
        // must be byte-identical to the straight run's, so nothing about the box shifts.
        let straight = ScaleRun(scale: .major, rootPitchClass: 7, position: 1, octaves: 2)
        let thirds = ScaleRun(scale: .major, rootPitchClass: 7, position: 1, octaves: 2, sequence: .thirds)
        XCTAssertEqual(thirds.ascendingNotes, straight.ascendingNotes)
        XCTAssertEqual(thirds.rootAnchor, straight.rootAnchor)
    }

    func testSequencingChangesThePlayedRun() {
        let straight = ScaleRun(scale: .major, rootPitchClass: 7, position: 1,
                                octaves: 2, roundTrip: false)
        let thirds = ScaleRun(scale: .major, rootPitchClass: 7, position: 1,
                              octaves: 2, roundTrip: false, sequence: .thirds)
        XCTAssertNotEqual(thirds.sequence, straight.sequence, "the played order differs")
        // The thirds run is a permutation-with-repeats of the box's notes, so every straight note still
        // appears — no note leaves the scale (FretNote is Equatable, not Hashable, so check membership).
        XCTAssertTrue(straight.sequence.allSatisfy { thirds.sequence.contains($0) },
                      "every box note still appears in the thirds run")
        XCTAssertGreaterThan(thirds.sequence.count, straight.sequence.count, "thirds emits pairs")
    }

    /// An extended scale's notes keep the box each is in, whatever order they come in, so the board's focus is on the box
    /// being played (ADR 0083 S2b).
    func testEachNoteKeepsItsBoxInASequence() throws {
        for shape in 1...2 {
            var run = ScaleRun(scale: .minorPentatonic, rootPitchClass: 9, position: shape, roundTrip: false,
                               layout: .extended)
            let (goingUp, boxes) = run.sequenceWithGroups
            let box = Dictionary(uniqueKeysWithValues: zip(goingUp, try XCTUnwrap(boxes)))
            XCTAssertGreaterThan(Set(box.values).count, 1, "one box, so this proves nothing")
            run.roundTrip = true
            for pattern in run.sequenceChoices(on: .guitar) {
                run.sequenceRaw = pattern.rawValue
                let (notes, groups) = run.sequenceWithGroups
                XCTAssertEqual(groups, notes.compactMap { box[$0] }, "\(pattern), shape \(shape)")
            }
        }
    }

    func testSequenceRawRoundTripsThroughCodable() throws {
        let original = ScaleRun(scale: .major, rootPitchClass: 0, position: 2,
                                octaves: 2, sequence: .groupsOfThree)
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(ScaleRun.self, from: data)
        XCTAssertEqual(decoded, original)
        XCTAssertEqual(decoded.chosenSequence, .groupsOfThree)
    }

    func testBlobWithoutSequenceDecodesToStraight() throws {
        // A ScaleRun encoded before this axis existed has no `sequenceRaw` key — it must decode to the
        // straight pattern (the additive, no-migration guarantee).
        let json = """
        {"version":1,"scaleRaw":"major","rootPitchClass":7,"position":1,"octaves":2,\
        "roundTrip":true,"notesPerBeat":2,"layoutRaw":"box"}
        """
        let decoded = try JSONDecoder().decode(ScaleRun.self, from: Data(json.utf8))
        XCTAssertEqual(decoded.chosenSequence, .straight)
    }

    func testCuratedThirdsPresetIsSequenced() {
        XCTAssertEqual(ScaleRun.gMajorInThirds.chosenSequence, .thirds)
        XCTAssertEqual(ScaleRun.gMajorInThirds.playedSequence(on: .guitar), .thirds)
    }

    // MARK: - The board plots positions, not events (device repro 2026-07-28)

    /// The bug behind "dots grey out when a sequence is picked": groups of four play a note up to four
    /// times, and the renderer drew one translucent dot **per played slot**, so a position's brightness
    /// tracked how often the rolling window happened to include it — solid white at four hits, still
    /// grey at one. Proves the premise (a sequenced run really does repeat positions) and the fix
    /// (`plottedPositions` collapses them to one entry each).
    func testSequencedRunRepeatsPositionsButPlotsThemOnce() {
        let run = ScaleRun(scale: .minorPentatonic, rootPitchClass: 9, position: 5,
                           roundTrip: false, sequence: .groupsOfFour)
        let drill = run.expanded()
        let played = drill.notes.compactMap { $0 }
        let plotted = drill.plottedPositions

        XCTAssertGreaterThan(played.count, plotted.count,
                             "groups of four must repeat positions, or there is nothing to dedupe")
        XCTAssertEqual(plotted.count, Set(played).count, "one entry per distinct position")
        XCTAssertEqual(plotted.map(\.note).count, Set(plotted.map(\.note)).count, "no duplicates")
    }

    /// Every played slot is accounted for exactly once across the entries, so nothing is dropped and
    /// the renderer's per-index concerns (which position is lit, ADR 0083 pass focus) stay answerable.
    func testPlottedPositionsPartitionEveryPlayedSlot() {
        let drill = ScaleRun(scale: .minorPentatonic, rootPitchClass: 9, position: 5,
                             sequence: .groupsOfFour).expanded()
        let covered = drill.plottedPositions.flatMap(\.indices).sorted()
        let expected = drill.notes.indices.filter { drill.notes[$0] != nil }
        XCTAssertEqual(covered, expected)
        for entry in drill.plottedPositions {
            for index in entry.indices {
                XCTAssertEqual(drill.notes[index], entry.note, "index \(index) filed under the wrong position")
            }
        }
    }

    /// A straight run has nothing to collapse beyond its own up-and-back overlap, so the fix can't have
    /// changed what an unsequenced board draws.
    func testStraightRunPlotsItsDistinctPositions() {
        let drill = ScaleRun(scale: .minorPentatonic, rootPitchClass: 9, position: 5,
                             roundTrip: false, sequence: .straight).expanded()
        XCTAssertEqual(drill.plottedPositions.map(\.note), drill.notes.compactMap { $0 },
                       "a straight one-way run already visits each position once")
    }

    /// Rests hold a slot in the grid but aren't positions, so they must not become an entry.
    func testPlottedPositionsSkipRests() {
        let drill = FretboardDrill(notesPerBeat: 2,
                                   notes: [FretNote(string: 5, fret: 5), nil,
                                           FretNote(string: 5, fret: 5), nil])
        XCTAssertEqual(drill.plottedPositions.count, 1)
        XCTAssertEqual(drill.plottedPositions.first?.indices, [0, 2])
    }
}
