import XCTest
@testable import Pocket

/// The way to a place from a note the player knows (ADR 0379 D2): every place on both necks has one, never
/// counted from the nut, and what it says is true of the neck.
final class QuizRouteTests: XCTestCase {
    private let necks: [QuizNeck] = [.guitar, .bass]

    private func every(on neck: QuizNeck) -> [NeckSpot] {
        neck.strings.flatMap { string in QuizNeck.frets.map { NeckSpot(string: string, fret: $0) } }
    }

    private func line(_ string: Int, _ fret: Int, on neck: QuizNeck = .guitar) -> String {
        QuizCopy.routeLine(to: NeckSpot(string: string, fret: fret), on: neck)
    }

    func testEveryPlaceOnBothNecksHasAWay() throws {
        for neck in necks {
            for spot in every(on: neck) {
                let route = try XCTUnwrap(NeckRoute(to: spot, on: neck), "\(spot)")
                XCTAssertFalse(QuizCopy.routeLine(to: spot, on: neck).isEmpty, "\(spot)")
                XCTAssertLessThanOrEqual(route.landmarks.count, 2, "\(spot): one shape and one fret at most")
            }
        }
        XCTAssertNil(NeckRoute(to: NeckSpot(string: 0, fret: 13), on: .guitar))
        XCTAssertNil(NeckRoute(to: NeckSpot(string: 4, fret: 2), on: .bass), "a bass has four strings")
    }

    /// Each kind of way says something about the neck; this checks it's so, place by place.
    func testWhatEachWaySaysIsTrue() throws {
        for neck in necks {
            for spot in every(on: neck) {
                let route = try XCTUnwrap(NeckRoute(to: spot, on: neck))
                let midi = try XCTUnwrap(neck.midi(spot))
                switch route.way {
                case .openString:
                    XCTAssertEqual(spot.fret, 0)
                case .octave:
                    XCTAssertEqual(route.landmarks, [NeckSpot(string: spot.string, fret: 0)])
                    XCTAssertEqual(neck.midi(route.landmarks[0]).map { $0 + 12 }, midi)
                case .onADot:
                    XCTAssertTrue(NeckRoute.hasDots(spot.string, on: neck), "\(spot)")
                    XCTAssertTrue(NeckRoute.dotFrets.contains(spot.fret), "\(spot)")
                case .besideLandmark:
                    let landmark = try XCTUnwrap(route.landmarks.first)
                    XCTAssertEqual(landmark.string, spot.string, "\(spot)")
                    XCTAssertEqual(abs(landmark.fret - spot.fret), 1, "\(spot)")
                    XCTAssertTrue(NeckRoute.isLandmark(landmark, on: neck), "\(spot)")
                case .shape(let shape, let then):
                    try checkShape(shape, then: then, route: route, to: spot, on: neck)
                }
            }
        }
    }

    private func checkShape(_ shape: NeckRoute.Shape, then: Int, route: NeckRoute, to spot: NeckSpot,
                            on neck: QuizNeck) throws {
        let landmark = try XCTUnwrap(route.landmarks.first)
        XCTAssertTrue(NeckRoute.isLandmark(landmark, on: neck), "\(spot): from \(landmark)")
        let via = then == 0 ? spot : NeckSpot(string: spot.string, fret: spot.fret - then)
        if then != 0 { XCTAssertEqual(route.landmarks, [landmark, via], "\(spot): the fret before the last move") }
        let from = try XCTUnwrap(neck.midi(landmark)), to = try XCTUnwrap(neck.midi(via))
        XCTAssertEqual(try XCTUnwrap(neck.midi(spot)) - to, then, "\(spot): then one fret")
        let strings = NeckRoute.position(via.string, on: neck) - NeckRoute.position(landmark.string, on: neck)
        switch shape {
        case .octaveSkippingAString:
            XCTAssertEqual(to - from, 12, "\(spot)")
            XCTAssertEqual(strings, 2, "\(spot): skip a string")
            XCTAssertEqual(via.fret - landmark.fret, 2, "\(spot): two frets on")
        case .octaveOnTheB:
            XCTAssertEqual(to - from, 12, "\(spot)")
            XCTAssertEqual(via.fret - landmark.fret, -2, "\(spot): two frets back")
        case .sameNoteOnTheD:
            XCTAssertEqual(to, from, "\(spot)")
            XCTAssertEqual(via.fret - landmark.fret, -5, "\(spot): five frets back")
        case .sameNoteOnTheG:
            XCTAssertEqual(to, from, "\(spot)")
            XCTAssertEqual(via.fret - landmark.fret, 4, "\(spot): four frets on")
        case .sameNoteOnTheB:
            XCTAssertEqual(to, from, "\(spot)")
            XCTAssertEqual(via.fret - landmark.fret, 5, "\(spot): five frets on")
        }
    }

    func testNothingIsCountedFromTheNut() {
        for neck in necks {
            for spot in every(on: neck) {
                let text = QuizCopy.routeLine(to: spot, on: neck)
                XCTAssertFalse(text.contains("Up from"), text)
                XCTAssertFalse(text.contains("Down from"), text)
            }
        }
    }

    /// The mockup's words (canvas "Red Moon puzzles", approved 2026-12-19), string by string.
    func testTheWordsAreTheMockups() {
        XCTAssertEqual(line(5, 0), "The open strings, low to high: E A D G B E.")
        XCTAssertEqual(line(3, 12), "Fret 12 is the open string, an octave up.")
        XCTAssertEqual(line(4, 7), "On a dot. The A string's dots: C at 3, D at 5, E at 7, F♯ at 9.")
        XCTAssertEqual(line(5, 3), "On a dot. The low E's dots: G at 3, A at 5, B at 7, C♯ at 9.")
        XCTAssertEqual(line(0, 9), "On a dot. The high E's dots are the low E's: G at 3, A at 5, B at 7, C♯ at 9.")
        XCTAssertEqual(line(5, 1), "One fret above the open low E.")
        XCTAssertEqual(line(4, 4), "One fret above C, the dot at 3.")
        XCTAssertEqual(line(4, 2), "One fret below C, the dot at 3.")
        XCTAssertEqual(line(5, 11), "One fret below E at fret 12.")
        XCTAssertEqual(line(3, 5), "G, the low E's dot at 3, an octave up: skip a string, two frets on.")
        XCTAssertEqual(line(3, 4), "F♯, the A string's dot at 9, the same note on the D string: five frets back.")
        XCTAssertEqual(line(3, 3), "The open low E, an octave up: skip a string, two frets on. Then one fret up.")
        XCTAssertEqual(line(2, 2), "The open A, an octave up: skip a string, two frets on.")
        XCTAssertEqual(line(2, 4), "The open B, the same note on the G string: four frets on.")
        XCTAssertEqual(line(1, 1), "C, the A string's dot at 3, an octave up on the B string: two frets back.")
        XCTAssertEqual(line(1, 5), "The open high E, the same note on the B string: five frets on.")
        XCTAssertEqual(line(1, 9),
                       "G, the high E's dot at 3, the same note on the B string: five frets on. Then one fret up.")
        XCTAssertEqual(line(1, 11), "One fret below B at fret 12.")
    }

    func testABassFindsItsNotesFromItsEAndA() {
        XCTAssertEqual(line(3, 0, on: .bass), "The open strings, low to high: E A D G.")
        XCTAssertEqual(line(3, 5, on: .bass), "On a dot. The E string's dots: G at 3, A at 5, B at 7, C♯ at 9.")
        XCTAssertEqual(line(0, 3, on: .bass),
                       "The open A, an octave up: skip a string, two frets on. Then one fret up.")
        XCTAssertEqual(line(0, 4, on: .bass), "C, the A string's dot at 3, an octave up: skip a string, two frets on. "
                       + "Then one fret down.")
        XCTAssertEqual(line(1, 4, on: .bass),
                       "F♯, the A string's dot at 9, the same note on the D string: five frets back.")
    }
}
