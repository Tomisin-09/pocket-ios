import XCTest
@testable import Pocket

/// What the Groove tile and page say in each meter (ADR 0389 D2), word for word.
final class GrooveStandingTests: XCTestCase {

    private let samba = DrumGroove.Name("samba")

    /// A groove of one hit, in a meter of `beats`.
    private func groove(_ title: String, in beats: Int) -> DrumGroove {
        DrumGroove(id: DrumGroove.Name(title.lowercased()), title: title, detail: "", beatsPerBar: beats,
                   hits: [DrumGroove.Hit(0, .onBeat, .kick, .hard)], trimDecibels: 0)
    }

    func testAGrooveInItsOwnMeterIsNamedAndNothingMore() {
        let standing = GrooveStanding(.jazz, beatsPerBar: 4)
        XCTAssertEqual(standing, .plays(.jazz))
        XCTAssertEqual(standing.tile(in: "4/4"), "Jazz")
        XCTAssertNil(standing.line(in: "4/4", onExercise: false))
    }

    func testWhereOthersPlayItSaysToPickOne() {
        let standing = GrooveStanding(.rock, beatsPerBar: 12, among: [.rock, groove("Shuffle", in: 12)])
        XCTAssertEqual(standing.tile(in: "12/8"), "Pick one for 12/8")
        for onExercise in [false, true] {
            XCTAssertEqual(standing.line(in: "12/8", onExercise: onExercise),
                           "Rock is in 4/4, so the drums rest in 12/8. Pick a groove for 12/8 below.")
        }
    }

    func testWhereNonePlayItSaysSo() {
        let standing = GrooveStanding(.rock, beatsPerBar: 3)
        XCTAssertEqual(standing.tile(in: "3/4"), "None in 3/4 yet")
        XCTAssertEqual(standing.line(in: "3/4", onExercise: false),
                       "No grooves in 3/4 yet. The drums rest until the metronome is back in 4/4.")
        XCTAssertEqual(standing.line(in: "3/4", onExercise: true),
                       "No grooves in 3/4 yet, so the drums rest under this exercise.")
    }

    func testAGrooveFromANewerRedMoonSaysSo() {
        let here = GrooveStanding(samba, beatsPerBar: 4)
        XCTAssertEqual(here.tile(in: "4/4"), "Needs a newer Red Moon")
        XCTAssertEqual(here.line(in: "4/4", onExercise: false),
                       "This groove came from a newer Red Moon, so the drums rest. Update the app to hear it, or pick "
                       + "another below.")
        XCTAssertEqual(GrooveStanding(samba, beatsPerBar: 3).line(in: "3/4", onExercise: true),
                       "This groove came from a newer Red Moon, so the drums rest. Update the app to hear it.",
                       "with none in 3/4 there's nothing to pick")
    }

    func testThePageListsTheMetersOwnGroovesOrEveryOne() {
        let both = [DrumGroove.rock, groove("Shuffle", in: 12)]
        XCTAssertEqual(DrumGroove.choices(beatsPerBar: 12, among: both).map(\.title), ["Shuffle"])
        XCTAssertEqual(DrumGroove.choices(beatsPerBar: 4, among: both).map(\.title), ["Rock"])
        XCTAssertEqual(DrumGroove.choices(beatsPerBar: 5, among: both).map(\.title), ["Rock", "Shuffle"])
    }
}
