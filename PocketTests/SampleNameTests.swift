import XCTest
@testable import Pocket

/// The recording brief's file names, read (ADR 0327). A name is the only thing that says which note or
/// drum a file is, so every form the brief uses is pinned here, and so is a name it doesn't use.
final class SampleNameTests: XCTestCase {

    func testADrumNameIsItsPieceLayerAndTake() {
        let name = SampleName(fileName: "kick_m_2.wav")
        XCTAssertEqual(name.kind, .drum("kick"))
        XCTAssertEqual(name.layer, .medium)
        XCTAssertEqual(name.take, 2)
        XCTAssertEqual(name.title, "Kick")
        XCTAssertTrue(name.isBriefName)
        XCTAssertNil(name.expectedFrequency)
    }

    func testAPieceWhoseNameHasAnUnderscoreStillParses() {
        let hat = SampleName(fileName: "hat_closed_s_3.wav")
        XCTAssertEqual(hat.kind, .drum("hat_closed"))
        XCTAssertEqual(hat.layer, .soft)
        XCTAssertEqual(hat.take, 3)
        XCTAssertEqual(hat.title, "Hi-hat, closed")
        XCTAssertEqual(SampleName(fileName: "ride_bell_m_1.wav").kind, .drum("ride_bell"))
    }

    func testEveryPieceTheBriefListsIsKnownInItsOrder() {
        XCTAssertEqual(SampleName.drumOrder.count, 14)
        XCTAssertEqual(Set(SampleName.drumOrder), Set(SampleName.drumPieces.keys))
        for piece in SampleName.drumOrder {
            XCTAssertEqual(SampleName(fileName: "\(piece)_h_1.wav").kind, .drum(piece), piece)
        }
    }

    /// The kit has two kicks (ADR 0357): the jazz kick is a piece of its own, listed after the kick, and
    /// its hits never join the kick's.
    func testTheJazzKickIsItsOwnPieceAfterTheKick() {
        let jazz = SampleName(fileName: "kick_jazz_s_2.wav")
        XCTAssertEqual(jazz.kind, .drum("kick_jazz"))
        XCTAssertEqual(jazz.layer, .soft)
        XCTAssertEqual(jazz.take, 2)
        XCTAssertEqual(jazz.title, "Kick, jazz")
        XCTAssertTrue(jazz.isBriefName)
        XCTAssertNotEqual(jazz.piece, SampleName(fileName: "kick_s_2.wav").piece)
        XCTAssertEqual(SampleName.drumOrder.firstIndex(of: "kick_jazz"), 1)
    }

    /// The 2026-12-05 brief adds a clap and a shaker for the Afrobeats groove.
    func testTheClapAndTheShakerAreKitPieces() {
        let clap = SampleName(fileName: "clap_h_2.wav")
        XCTAssertEqual(clap.kind, .drum("clap"))
        XCTAssertEqual(clap.layer, .hard)
        XCTAssertEqual(clap.take, 2)
        XCTAssertEqual(clap.title, "Clap")
        let shaker = SampleName(fileName: "shaker_s_3.wav")
        XCTAssertEqual(shaker.kind, .drum("shaker"))
        XCTAssertEqual(shaker.layer, .soft)
        XCTAssertEqual(shaker.take, 3)
        XCTAssertEqual(shaker.title, "Shaker")
    }

    /// The two toms the producer's grooves and fills play (ADR 0425 D3).
    func testTheTomsAreKitPieces() {
        let high = SampleName(fileName: "tom_high_m_2.wav")
        XCTAssertEqual(high.kind, .drum("tom_high"))
        XCTAssertEqual(high.take, 2)
        XCTAssertEqual(high.title, "Tom, high")
        XCTAssertEqual(SampleName(fileName: "tom_low_h_1.wav").title, "Tom, low")
    }

    /// The brief's keys table, C2 to C6 a minor third apart: `eb` is E♭ and `fs` is F♯.
    func testTheBriefsSeventeenKeysNotesReadAsTheirMIDINumbers() {
        let stems = ["c2", "eb2", "fs2", "a2", "c3", "eb3", "fs3", "a3", "c4", "eb4", "fs4", "a4", "c5", "eb5", "fs5",
                     "a5", "c6"]
        let notes = ["C2", "E♭2", "F♯2", "A2", "C3", "E♭3", "F♯3", "A3", "C4", "E♭4", "F♯4", "A4", "C5", "E♭5", "F♯5",
                     "A5", "C6"]
        for (index, (stem, note)) in zip(stems, notes).enumerated() {
            let midi = 36 + 3 * index
            let name = SampleName(fileName: "keys_\(stem)_h.wav")
            XCTAssertEqual(name.kind, .keys(midi), stem)
            XCTAssertEqual(name.layer, .hard, stem)
            XCTAssertNil(name.take, stem)
            XCTAssertEqual(name.title, "Keys, \(note)", stem)
            XCTAssertTrue(name.isBriefName, stem)
        }
    }

    /// A keys note is its own sound: it never joins the guitar note at the same pitch, and its pitch is
    /// still checked against its name.
    func testAKeysNoteIsNotTheGuitarNoteAtItsPitch() throws {
        let keys = SampleName(fileName: "keys_e4_m.wav")
        let guitar = SampleName(fileName: "e4_m.wav")
        XCTAssertEqual(keys.kind, .keys(64))
        XCTAssertEqual(guitar.kind, .note(64))
        XCTAssertNotEqual(keys.piece, guitar.piece)
        XCTAssertEqual(keys.piece, SampleName(fileName: "keys_e4_s.wav").piece)
        XCTAssertEqual(try XCTUnwrap(SampleName(fileName: "keys_a4_m.wav").expectedFrequency), 440, accuracy: 0.01)
        XCTAssertEqual(try XCTUnwrap(SampleName(fileName: "keys_c2_s.wav").expectedFrequency), 65.41, accuracy: 0.01)
    }

    /// The brief's table, E2 to G5 a minor third apart: `bb` is B♭ and `cs` is C♯.
    func testTheBriefsFourteenGuitarNotesReadAsTheirMIDINumbers() {
        let stems = ["e2", "g2", "bb2", "cs3", "e3", "g3", "bb3", "cs4", "e4", "g4", "bb4", "cs5", "e5", "g5"]
        let titles = ["E2", "G2", "B♭2", "C♯3", "E3", "G3", "B♭3", "C♯4", "E4", "G4", "B♭4", "C♯5", "E5", "G5"]
        for (index, (stem, title)) in zip(stems, titles).enumerated() {
            let midi = 40 + 3 * index
            let name = SampleName(fileName: "\(stem)_s.wav")
            XCTAssertEqual(name.kind, .note(midi), stem)
            XCTAssertEqual(name.layer, .soft, stem)
            XCTAssertNil(name.take, stem)
            XCTAssertEqual(name.title, title, stem)
        }
    }

    func testANotesExpectedFrequencyIsAt440() throws {
        XCTAssertEqual(try XCTUnwrap(SampleName(fileName: "g3_m.wav").expectedFrequency), 196.00, accuracy: 0.01)
        XCTAssertEqual(try XCTUnwrap(SampleName(fileName: "e4_h.wav").expectedFrequency), 329.63, accuracy: 0.01)
        XCTAssertEqual(try XCTUnwrap(SampleName(fileName: "e2_m.wav").expectedFrequency), 82.41, accuracy: 0.01)
    }

    func testMutedStrumsHaveATakeAndNoLayer() {
        let name = SampleName(fileName: "mute_up_2.wav")
        XCTAssertEqual(name.kind, .mute("up"))
        XCTAssertNil(name.layer)
        XCTAssertEqual(name.take, 2)
        XCTAssertEqual(name.title, "Muted strum, up")
    }

    func testCaseAndExtensionDoNotMatter() {
        XCTAssertEqual(SampleName(fileName: "KICK_M_1.WAV").kind, .drum("kick"))
        XCTAssertEqual(SampleName(fileName: "g3_m.m4a").kind, .note(55))
        XCTAssertEqual(SampleName(fileName: "KEYS_C4_M.WAV").kind, .keys(60))
    }

    /// A name the brief doesn't use is said to be one, and stands alone rather than joining a piece.
    func testNamesTheBriefDoesNotUseAreUnknown() {
        for file in ["Kick M 1.wav", "kick_x_1.wav", "kick_m.wav", "kick_m_0.wav", "tom_m_1.wav", "h3_m.wav",
                     "g3.wav", "g3_m_1.wav", "gx3_m.wav", "mute_side_1.wav", "g10_m.wav", "keys_c4.wav",
                     "keys_c4_m_1.wav", "keys_h4_m.wav", "keys_c4_x.wav", "keys_m.wav", "piano_c4_m.wav",
                     "clap_m.wav", "shaker_1.wav"] {
            let name = SampleName(fileName: file)
            XCTAssertEqual(name.kind, .unknown, file)
            XCTAssertFalse(name.isBriefName, file)
            XCTAssertNil(name.layer, file)
            XCTAssertEqual(name.piece, name.stem, file)
        }
        // Its heading is the name as written, so it can be matched to the file; its grouping ignores case.
        let misnamed = SampleName(fileName: "Kick M 2.wav")
        XCTAssertEqual(misnamed.title, "Kick M 2")
        XCTAssertEqual(misnamed.piece, SampleName(fileName: "kick m 2.wav").piece)
    }

    func testFilesOfOneSoundShareAPiece() {
        XCTAssertEqual(SampleName(fileName: "kick_s_1.wav").piece, SampleName(fileName: "kick_h_3.wav").piece)
        XCTAssertEqual(SampleName(fileName: "g3_s.wav").piece, SampleName(fileName: "g3_h.wav").piece)
        XCTAssertNotEqual(SampleName(fileName: "g3_m.wav").piece, SampleName(fileName: "g4_m.wav").piece)
        XCTAssertNotEqual(SampleName(fileName: "mute_up_1.wav").piece, SampleName(fileName: "mute_down_1.wav").piece)
    }
}
