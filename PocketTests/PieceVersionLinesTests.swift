import XCTest
@testable import Pocket

/// The words on a version's card (ADR 0375): where it sits (D2), how it relates to the one in use (D3), and
/// Watch's pills (D6). They say what differs, never which is right (ADR 0070).
final class PieceVersionLinesTests: XCTestCase {

    /// Standard tuning, highest-first: e B G D A E.
    private let standard = [64, 59, 55, 50, 45, 40]

    private func piece(_ labels: [PieceLabel?]) -> PieceTranscription {
        PieceTranscription(taps: labels.enumerated().map { .init(seconds: Double($0.offset), label: $0.element) },
                           openMidi: labels.contains { $0?.isOnTheNeck == true } ? standard : nil)
    }

    private func fret(_ string: Int, _ fret: Int) -> PieceLabel { .fretted(string: string, fret: fret) }

    private func sits(_ piece: PieceTranscription, chords: Bool = false) -> String {
        PieceVersionLines.whereItSits(piece, chords: chords, tunerOpenMidi: standard)
    }

    private func relation(_ one: PieceTranscription, _ inUse: PieceTranscription, chords: Bool = false) -> String {
        PieceVersionLines.relation(of: one, to: inUse, chords: chords, tunerOpenMidi: standard)
    }

    // MARK: - Where it sits (D2)

    func testAPlacedLickSaysItsFretsAndStringsLowStringFirst() {
        // G string 7, B string 5 and 8: frets 5–8, from G to B.
        XCTAssertEqual(sits(piece([fret(2, 7), fret(1, 5), fret(1, 8)])), "Frets 5–8 · G to B strings")
    }

    func testOneFretOnOneStringIsSaidInTheSingular() {
        XCTAssertEqual(sits(piece([fret(2, 7), fret(2, 7)])), "Fret 7 · G string")
    }

    func testTheStringsAreNamedForTheTuningThePieceWasPlacedIn() {
        // Drop D: the lowest string is D, so string 5 fret 0 and string 4 fret 2 sit on D to A.
        var dropD = piece([fret(5, 0), fret(4, 2)])
        dropD.openMidi = [64, 59, 55, 50, 45, 38]
        XCTAssertEqual(sits(dropD), "Frets 0–2 · D to A strings")
    }

    func testABendsReachIsntAFretButAGraceNotesStartIs() {
        var bent = FrettedNote(string: 1, fret: 8)
        bent.bend = 2
        var grace = FrettedNote(string: 1, fret: 10)
        grace.leadIn = LeadIn(from: .fret(9), join: .legato)
        XCTAssertEqual(sits(piece([.fretted([bent], into: nil), .fretted([grace], into: nil)])),
                       "Frets 8–10 · B string", "the bend reaches 10's pitch at fret 8; the grace note starts at 9")
        grace.leadIn = LeadIn(from: .fret(7), join: .legato)
        XCTAssertEqual(sits(piece([.fretted([grace], into: nil)])), "Frets 7–10 · B string")
    }

    func testAVersionWithNothingOnTheNeckSaysWhy() {
        XCTAssertEqual(sits(piece([.pitchClass(9), nil])), "Named by ear, not on the neck")
        XCTAssertEqual(sits(piece([nil, nil])), "Counted, not named yet")
        XCTAssertEqual(sits(piece([.muted(strings: [4, 5]), nil])), "Muted on the neck")
    }

    func testAChordsLoopNamedByEarSaysNothingAboutTheNeck() {
        let chords = piece([.chord(root: 9, suffix: "m"), .chord(root: 2, suffix: "")])
        XCTAssertEqual(sits(chords, chords: true), "Named by ear")
    }

    // MARK: - How it relates (D3)

    func testTheSameNotesInTheSamePlacesSaySo() {
        let one = piece([fret(2, 7), fret(1, 5)])
        XCTAssertEqual(relation(one, one), "Same notes, same frets")
    }

    func testTheSameNotesElsewhereOnTheNeckArePlayedAnotherWay() {
        // G string 7 (D) and B string 5 (E) are D string 12 and G string 9.
        let box = piece([fret(2, 7), fret(1, 5)])
        let higher = piece([fret(3, 12), fret(2, 9)])
        XCTAssertEqual(relation(higher, box), "Same notes, played another way")
    }

    func testTheSameNameAnOctaveAwayIsADifferentNote() {
        // G string 7 is D4; D string 0 is D3.
        XCTAssertEqual(relation(piece([fret(3, 0)]), piece([fret(2, 7)])), "Same count · 1 note differs")
    }

    func testANameByEarMatchesAPlacedNoteOfThatName() {
        XCTAssertEqual(relation(piece([.pitchClass(2)]), piece([fret(2, 7)])), "Same notes, played another way")
    }

    func testDifferencesAreCountedAndOutrankUnnamedNotes() {
        let inUse = piece([fret(2, 7), fret(1, 5), fret(1, 8)])
        let other = piece([fret(2, 5), fret(1, 6), nil])
        XCTAssertEqual(relation(other, inUse), "Same count · 2 notes differ")
    }

    func testUnnamedNotesSaySoWhenNothingElseDiffers() {
        XCTAssertEqual(relation(piece([fret(2, 7), nil]), piece([fret(2, 7), fret(1, 5)])),
                       "Same count · not all named yet")
        XCTAssertEqual(relation(piece([fret(2, 7), fret(1, 5)]), piece([fret(2, 7), nil])),
                       "Same count · not all named yet", "a note the one in use hasn't named is unknown too")
    }

    func testADifferentCountIsSaidWithItsOwnCount() {
        XCTAssertEqual(relation(piece([nil, nil, nil]), piece([nil, nil])), "3 notes · a different count")
        XCTAssertEqual(relation(piece([nil]), piece([nil, nil]), chords: true), "1 chord · a different count")
    }

    func testTwoVersionsNamedByEarAlikeAreTheSameNotesWithNoFretsToSpeakOf() {
        let ear = piece([.pitchClass(2), .chord(root: 9, suffix: "m")])
        XCTAssertEqual(relation(ear, ear), "Same notes")
        XCTAssertEqual(relation(ear, ear, chords: true), "Same chords")
    }

    func testAChordPlacedOnTheNeckMatchesTheSameChordNamedByEar() {
        // x02210, an open A minor.
        let notes = [0, 1, 2, 2, 0].enumerated().map { FrettedNote(string: $0.offset, fret: $0.element) }
        let grip = PieceLabel.fretted(notes, into: nil)
        XCTAssertEqual(relation(piece([.chord(root: 9, suffix: "m")]), piece([grip])), "Same notes, played another way")
        XCTAssertEqual(relation(piece([.chord(root: 9, suffix: "")]), piece([grip])), "Same count · 1 note differs")
    }

    func testADeadNoteMatchesOnlyADeadNote() {
        XCTAssertEqual(relation(piece([.muted]), piece([.muted(strings: [5])])), "Same notes, played another way")
        XCTAssertEqual(relation(piece([.muted]), piece([.pitchClass(2)])), "Same count · 1 note differs")
    }

    func testTheSamePlacesReadAgainstOtherStringsAreNotTheSameNotes() {
        // String 5 fret 2 is F♯ in standard and E in drop D.
        let standardOne = piece([fret(5, 2)])
        var dropD = standardOne
        dropD.openMidi = [64, 59, 55, 50, 45, 38]
        XCTAssertEqual(relation(dropD, standardOne), "Same count · 1 note differs")
    }

    // MARK: - Watch's pills (D6)

    func testAPillSaysItsFretsAndItsCountWhenTheCountDiffers() {
        let lick = piece([fret(2, 10), fret(1, 13)])
        XCTAssertEqual(PieceVersionLines.pill(lick, inUseCount: 2, chords: false), "Frets 10–13")
        XCTAssertEqual(PieceVersionLines.pill(lick, inUseCount: 3, chords: false), "2 notes, frets 10–13")
        XCTAssertEqual(PieceVersionLines.pill(lick, inUseCount: 3, chords: true), "2 chords, frets 10–13")
        XCTAssertNil(PieceVersionLines.pill(piece([.pitchClass(2)]), inUseCount: 1, chords: false),
                     "nothing placed, nothing to watch")
    }
}
