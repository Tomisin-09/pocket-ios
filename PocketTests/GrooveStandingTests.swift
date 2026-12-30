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
        let standing = GrooveStanding(.rock, beatsPerBar: 12, among: [.plainRock, groove("Shuffle", in: 12)])
        XCTAssertEqual(standing.tile(in: "12/8"), "Pick one for 12/8")
        for onExercise in [false, true] {
            XCTAssertEqual(standing.line(in: "12/8", onExercise: onExercise),
                           "Rock is in 4/4, so the drums rest in 12/8. Pick a groove for 12/8 below.")
        }
    }

    func testWhereNonePlayItSaysSo() {
        let standing = GrooveStanding(.rock, beatsPerBar: 5)
        XCTAssertEqual(standing.tile(in: "5/4"), "None in 5/4 yet")
        XCTAssertEqual(standing.line(in: "5/4", onExercise: false),
                       "No grooves in 5/4 yet. The drums rest until the metronome is back in 4/4.")
        XCTAssertEqual(standing.line(in: "5/4", onExercise: true),
                       "No grooves in 5/4 yet, so the drums rest under this exercise.")
        let shuffle = groove("Shuffle", in: 12)
        XCTAssertEqual(GrooveStanding(shuffle.id, beatsPerBar: 5, among: [shuffle]).line(in: "5/4", onExercise: false),
                       "No grooves in 5/4 yet. The drums rest until the metronome is back in 12/8 or 4/4.")
    }

    func testAGrooveFromANewerRedMoonSaysSo() {
        let here = GrooveStanding(samba, beatsPerBar: 4)
        XCTAssertEqual(here.tile(in: "4/4"), "Needs a newer Red Moon")
        XCTAssertEqual(here.line(in: "4/4", onExercise: false),
                       "This groove came from a newer Red Moon, so the drums rest. Update the app to hear it, or pick "
                       + "another below.")
        XCTAssertEqual(GrooveStanding(samba, beatsPerBar: 5).line(in: "5/4", onExercise: true),
                       "This groove came from a newer Red Moon, so the drums rest. Update the app to hear it.",
                       "with none in 5/4 there's nothing to pick")
    }

    func testThePageListsTheMetersOwnGroovesOrEveryOne() {
        let all = [DrumGroove.plainRock, groove("Shuffle", in: 12), groove("Waltz", in: 3)]
        XCTAssertEqual(DrumGroove.choices(beatsPerBar: 12, among: all).map(\.title), ["Shuffle"])
        XCTAssertEqual(DrumGroove.choices(beatsPerBar: 3, among: all).map(\.title), ["Waltz"])
        XCTAssertEqual(DrumGroove.choices(beatsPerBar: 4, among: all).map(\.title), ["Rock", "Shuffle"],
                       "a 12/8 groove plays in four too (ADR 0390 D3)")
        XCTAssertEqual(DrumGroove.choices(beatsPerBar: 5, among: all).map(\.title), ["Rock", "Shuffle", "Waltz"])
    }

    /// The app's own list, meter by meter (ADR 0425 D1): what the page offers in each, in the order it offers them.
    func testWhatRedMoonHasInEachMeter() {
        let inFour = ["Rock", "Funk", "R&B", "Boom bap", "Lo-fi", "Afrobeats", "Sangotedo Rhythm", "Bossa nova", "Jazz",
                      "Walking Jazz", "Shuffle", "Molawa's Groove", "Lekside's Groove", "Raven's Groove",
                      "Deco's Groove", "AB's Groove"]
        for (beats, titles) in [(4, inFour), (12, ["Slow blues", "Shuffle"]), (6, ["Ballad"]), (3, ["Jazz waltz"])] {
            XCTAssertEqual(DrumGroove.choices(beatsPerBar: beats).map(\.title), titles, "\(beats) in a bar")
        }
        for beats in [2, 5, 7] {
            XCTAssertEqual(DrumGroove.choices(beatsPerBar: beats), DrumGroove.all, "none in \(beats), so every one")
        }
    }
}
