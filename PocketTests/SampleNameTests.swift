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
        XCTAssertEqual(SampleName.drumOrder.count, 9)
        XCTAssertEqual(Set(SampleName.drumOrder), Set(SampleName.drumPieces.keys))
        for piece in SampleName.drumOrder {
            XCTAssertEqual(SampleName(fileName: "\(piece)_h_1.wav").kind, .drum(piece), piece)
        }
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
    }

    /// A name the brief doesn't use is said to be one, and stands alone rather than joining a piece.
    func testNamesTheBriefDoesNotUseAreUnknown() {
        for file in ["Kick M 1.wav", "kick_x_1.wav", "kick_m.wav", "kick_m_0.wav", "tom_m_1.wav", "h3_m.wav",
                     "g3.wav", "g3_m_1.wav", "gx3_m.wav", "mute_side_1.wav", "g10_m.wav"] {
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
