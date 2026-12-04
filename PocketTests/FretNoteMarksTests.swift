import XCTest
@testable import Pocket

/// A drill note's **bend and vibrato** (ADR 0336 D6): optional keys under `FrettedNote`'s names, written only
/// when set, so the payload stays at version 1. A plain note encodes as it always has, a drill saved before
/// them decodes unchanged, and the board plots one dot per string and fret however a note there is played.
final class FretNoteMarksTests: XCTestCase {

    private func json(_ value: some Encodable) throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        return try XCTUnwrap(String(data: encoder.encode(value), encoding: .utf8))
    }

    private func bent(_ semitones: Int, releases: Bool = false, preBent: Bool = false,
                      vibrato: Bool = false) -> FrettedNote {
        var note = FrettedNote(string: 2, fret: 7)
        note.bend = semitones
        note.releases = releases
        note.preBent = preBent
        note.vibrato = vibrato
        return note
    }

    // MARK: - The payload stays version 1

    func testAPlainNoteEncodesExactlyAsBefore() throws {
        XCTAssertEqual(try json(FretNote(string: 5, fret: 3)), #"{"fret":3,"string":5}"#)
        XCTAssertEqual(try json(FretNote(string: 5, fret: 3, technique: .hammerOn)),
                       #"{"fret":3,"string":5,"technique":"hammerOn"}"#)
    }

    func testADrillSavedBeforeBendsDecodesUnchangedAndWritesBackAsItWas() throws {
        let saved = #"{"version":1,"notesPerBeat":2,"notes":[{"string":5,"fret":3},null,"#
            + #"{"string":5,"fret":5,"technique":"hammerOn"},{"string":4,"fret":3,"technique":"pick"}],"#
            + #""stringCount":6,"rootPitchClass":7}"#
        let drill = try JSONDecoder().decode(FretboardDrill.self, from: Data(saved.utf8))
        XCTAssertEqual(drill.notes, [FretNote(string: 5, fret: 3), nil,
                                     FretNote(string: 5, fret: 5, technique: .hammerOn),
                                     FretNote(string: 4, fret: 3, technique: .pick)])
        XCTAssertEqual(drill.version, 1)
        XCTAssertEqual(drill.notesPerBeat, 2)
        XCTAssertEqual(drill.rootPitchClass, 7)
        let played = drill.notes.compactMap { $0 }
        XCTAssertTrue(played.allSatisfy { $0.fretted == FrettedNote(string: $0.string, fret: $0.fret) },
                      "nothing bent and nothing shaking")
        let again = try JSONSerialization.jsonObject(with: JSONEncoder().encode(drill)) as? NSDictionary
        let original = try JSONSerialization.jsonObject(with: Data(saved.utf8)) as? NSDictionary
        XCTAssertEqual(again, original, "no key it didn't have")
    }

    func testTheKeysAreTheOnesNameTheNotesWrites() throws {
        XCTAssertEqual(try json(FretNote(string: 2, fret: 7).marked(like: bent(2))), #"{"bend":2,"fret":7,"string":2}"#)
        let marks = bent(2, releases: true, preBent: true, vibrato: true)
        let stored = FretNote(string: 2, fret: 7).marked(like: marks)
        XCTAssertEqual(try json(stored), #"{"fret":7,"preBend":true,"release":2,"string":2,"vibrato":true}"#)
        XCTAssertEqual(try json(stored), try json(marks), "the same note, written the same way in both payloads")
    }

    func testEveryBendShapeRoundTripsWithItsTechnique() throws {
        for semitones in 1...3 {
            for releases in [false, true] {
                for preBent in [false, true] {
                    for vibrato in [false, true] {
                        let marks = bent(semitones, releases: releases, preBent: preBent, vibrato: vibrato)
                        let note = FretNote(string: 2, fret: 7, technique: .slide).marked(like: marks)
                        let decoded = try JSONDecoder().decode(FretNote.self, from: JSONEncoder().encode(note))
                        XCTAssertEqual(decoded, note)
                        XCTAssertEqual(decoded.fretted, marks)
                        XCTAssertEqual(decoded.technique, .slide)
                    }
                }
            }
        }
    }

    // MARK: - Reading, as forgiving as FrettedNote's decoder

    func testABendIsReadFirstAndOnlyInRange() {
        var note = FretNote(string: 2, fret: 7)
        note.bend = 7
        XCTAssertEqual(note.fretted.bend, 0, "past 1½ steps is no bend")
        XCTAssertNil(note.bentFret)
        note.bend = 2
        note.release = 3
        XCTAssertEqual(note.fretted, bent(2), "`bend` first, as an older build reads it")
        var preBent = FretNote(string: 2, fret: 7)
        preBent.preBend = true
        XCTAssertFalse(preBent.fretted.preBent, "a pre-bend with no bend is none")
    }

    func testMarkingWithNothingTakesEveryKeyOff() {
        let marked = FretNote(string: 2, fret: 7, technique: .pick).marked(like: bent(3, releases: true, vibrato: true))
        XCTAssertEqual(marked.bentFret, 10, "a release still reaches the fret it was bent to")
        XCTAssertEqual(marked.marked(like: FrettedNote(string: 2, fret: 7)),
                       FretNote(string: 2, fret: 7, technique: .pick))
    }

    // MARK: - The board plots positions (the dots)

    func testAFretHammeredOnceAndPickedOnceIsOneDot() {
        let drill = FretboardDrill(notesPerBeat: 1, notes: [
            FretNote(string: 5, fret: 3), FretNote(string: 5, fret: 5, technique: .hammerOn),
            FretNote(string: 5, fret: 3, technique: .pullOff), FretNote(string: 5, fret: 5)
        ])
        XCTAssertEqual(drill.plottedPositions.map(\.note), [FretNote(string: 5, fret: 3), FretNote(string: 5, fret: 5)])
        XCTAssertEqual(drill.plottedPositions.map(\.indices), [[0, 2], [1, 3]])
    }

    func testABentNoteAndAStraightOneOnTheSameFretAreOneDot() {
        let drill = FretboardDrill(notesPerBeat: 1, notes: [FretNote(string: 2, fret: 7).marked(like: bent(2)),
                                                            FretNote(string: 2, fret: 7)])
        XCTAssertEqual(drill.plottedPositions.count, 1)
        XCTAssertEqual(drill.notes[0]?.bentFret, 9, "the played note keeps its bend for the walk's cue")
    }

    func testTheStaticBoardKeepsABendsGhostInView() {
        let drill = FretboardDrill(notesPerBeat: 1, notes: [FretNote(string: 2, fret: 5),
                                                            FretNote(string: 2, fret: 8).marked(like: bent(3))])
        XCTAssertEqual(drill.displayLowestFret, 5)
        XCTAssertEqual(drill.displayFretSpan, 7, "5 to 11, where the bend lands")
    }
}

/// The archive carries a drill's payload as plain JSON (ADR 0181), so the bend keys cross an export and a
/// restore as they are.
@MainActor
final class FretNoteMarksArchiveTests: XCTestCase {

    func testABentDrillSurvivesAnExportAndARestore() throws {
        var marks = FrettedNote(string: 2, fret: 7)
        marks.bend = 2
        marks.releases = true
        marks.vibrato = true
        let drill = FretboardDrill(notesPerBeat: 2, notes: [FretNote(string: 2, fret: 7).marked(like: marks), nil,
                                                            FretNote(string: 2, fret: 5, technique: .pullOff), nil])
        let exercise = Exercise()
        exercise.templatePayload = try JSONEncoder().encode(FretboardContent.custom(drill))
        let archive = ArchiveBuilder.snapshot(from: ArchiveSource(exercises: [exercise]), appVersion: "1.7 (1)",
                                              includesTakeAudio: false, exportedAt: Date(timeIntervalSince1970: 0))
        let restored = try ArchiveBuilder.decode(ArchiveBuilder.encode(archive))
        let data = try XCTUnwrap(ArchiveRestoreWriter.templateData(restored.exercises.first?.template))
        guard case .custom(let back) = try JSONDecoder().decode(FretboardContent.self, from: data) else {
            return XCTFail("the restored payload isn't a drawn drill")
        }
        XCTAssertEqual(back.notes, drill.notes)
        XCTAssertEqual(back.notes.first??.fretted, marks)
    }
}
