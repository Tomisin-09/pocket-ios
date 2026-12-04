import XCTest
@testable import Pocket

/// Draw your own's guide on the shared neck (ADR 0107, ADR 0336 D1): which spots it marks, and its root.
final class NeckGuideTests: XCTestCase {

    private let gMinor = NeckGuide(pitchClasses: [7, 9, 10, 0, 2, 3, 5], root: 7)

    func testItMarksTheRootTheTonesAndNothingElse() {
        XCTAssertEqual(gMinor.mark(pitchClass: 7), .root)
        XCTAssertEqual(gMinor.mark(pitchClass: 10), .tone)
        XCTAssertNil(gMinor.mark(pitchClass: 11), "B isn't in G natural minor")
    }

    func testAnyOctaveOfAPitchReadsTheSame() {
        XCTAssertEqual(gMinor.mark(pitchClass: 55), .root, "MIDI 55 is a G")
        XCTAssertEqual(gMinor.mark(pitchClass: -5), .root, "-5 wraps to 7")
    }
}
