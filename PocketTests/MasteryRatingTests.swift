import XCTest
@testable import Pocket

/// The dots you rate a drill with: what a tap and a swipe set (ADR 0440 D8).
final class MasteryRatingTests: XCTestCase {
    func testATapSetsItAndOnItsOwnDotTakesOneOff() {
        XCTAssertEqual(MasteryRating.tapped(3, from: nil), 3)
        XCTAssertEqual(MasteryRating.tapped(5, from: 2), 5)
        XCTAssertEqual(MasteryRating.tapped(1, from: 4), 1)
        XCTAssertEqual(MasteryRating.tapped(4, from: 4), 3)
        XCTAssertNil(MasteryRating.tapped(1, from: 1), "tapping the first dot again doesn't clear it")
    }

    func testVoiceOverGoesFromNoneToFiveAndBack() {
        var mastery: Int?, went: [Int?] = []
        for step in [-1, 1, 1, 1, 1, 1, 1, -1, -1, -1, -1, -1, -1] {
            mastery = MasteryRating.stepped(step, from: mastery)
            went.append(mastery)
        }
        XCTAssertEqual(went, [nil, 1, 2, 3, 4, 5, 5, 4, 3, 2, 1, nil, nil])
    }
}
