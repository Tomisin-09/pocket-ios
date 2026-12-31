import XCTest
@testable import Pocket

/// What the tuner says over the note (ADR 0115).
final class TunerStatusTests: XCTestCase {

    private func status(_ cents: Double?, isConfirmed: Bool = false) -> TunerStatus {
        TunerStatus(reading: cents.map { TunerReading(midiNote: 40, octave: 2, cents: $0, spelling: .sharps) },
                    isConfirmed: isConfirmed)
    }

    func testItSaysWhichSideOfTheNoteYouAreOn() {
        XCTAssertEqual(status(nil), .listening)
        XCTAssertEqual(status(-20), .flat)
        XCTAssertEqual(status(20), .sharp)
        XCTAssertEqual(status(-TunerReading.inTuneTolerance), .inTune)
        XCTAssertEqual(status(TunerReading.inTuneTolerance), .inTune)
        XCTAssertEqual(status(2, isConfirmed: true), .locked)
        XCTAssertEqual(status(nil, isConfirmed: true), .listening, "with nothing heard there's nothing to be in tune")
    }

    /// Only Guided has a string to turn.
    func testOnlyGuidedSaysWhichWayToTurn() {
        XCTAssertEqual(TunerStatus.flat.words(in: .guided), "Too flat, tune up")
        XCTAssertEqual(TunerStatus.sharp.words(in: .guided), "Too sharp, tune down")
        XCTAssertEqual(TunerStatus.flat.words(in: .chromatic), "Flat")
        XCTAssertEqual(TunerStatus.sharp.words(in: .chromatic), "Sharp")
        for status in [TunerStatus.listening, .locked, .inTune] {
            XCTAssertEqual(status.words(in: .guided), status.words(in: .chromatic))
        }
    }
}
