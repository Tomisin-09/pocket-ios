import XCTest
@testable import Pocket

/// How the Groove page lays the grooves out, and the tempo it gives each (ADR 0430 D1, D3).
final class GrooveShelvesTests: XCTestCase {

    /// "Rock and funk: Rock 100, Funk 100", a line to a family.
    private func page(_ beatsPerBar: Int) -> [String] {
        DrumGroove.shelves(beatsPerBar: beatsPerBar).map { shelf in
            let tiles = shelf.grooves.map { "\($0.title) \($0.tempo(beatsPerBar: beatsPerBar))" }
            return "\(shelf.family.title): " + tiles.joined(separator: ", ")
        }
    }

    func testInFourTheGroovesAreUnderTheirFamilies() {
        XCTAssertEqual(page(4), [
            "Rock and funk: Rock 100, Funk 100",
            "R&B and hip-hop: R&B 95, Boom bap 90, Lo-fi 70",
            "African and Latin: Afrobeats 100, Sangotedo Rhythm 107, Bossa nova 136",
            "Jazz and blues: Jazz 136, Walking Jazz 136, Shuffle 120",
            "Originals: Molawa's Groove 100, Lekside's Groove 80, Raven's Groove 80, Deco's Groove 80, AB's Groove 80"
        ])
    }

    /// The other meters have a family or none, counted as the metronome counts them: eighths in 6/8 and 12/8.
    func testTheOtherMetersHaveWhatTheyHave() {
        XCTAssertEqual(page(3), ["Jazz and blues: Jazz waltz 158"])
        XCTAssertEqual(page(6), ["Rock and funk: Ballad 214"])
        XCTAssertEqual(page(12), ["Jazz and blues: Slow blues 180, Shuffle 300"])
    }

    /// None play in 7/8, so every one is there, at the tempo it has in its own meter.
    func testWhereNonePlayTheyAreAllThere() {
        XCTAssertEqual(DrumGroove.shelves(beatsPerBar: 7).map(\.family), DrumGroove.Family.allCases)
        XCTAssertEqual(DrumGroove.shelves(beatsPerBar: 7).flatMap(\.grooves).count, DrumGroove.all.count)
        XCTAssertEqual(page(7).first, "Rock and funk: Rock 100, Funk 100, Ballad 214")
    }

    /// The shuffle is written at 120 to a beat of three eighths: 360 of them a minute, which no metronome here plays.
    func testNoTempoIsPastTheMetronomesOwn() {
        for groove in DrumGroove.all {
            for beats in [3, 4, 6, 7, 12] {
                XCTAssertTrue(StandaloneMetronomeEngine.bpmRange.contains(groove.tempo(beatsPerBar: beats)),
                              "\(groove.title), \(beats) in a bar")
            }
        }
    }

    /// Resting, a groove says the tempo it has in its own meter.
    func testInAMeterItRestsInAGrooveKeepsItsOwnTempo() {
        XCTAssertEqual(DrumGroove.named(DrumGroove.Name("ballad")).tempo(beatsPerBar: 4), 214)
        XCTAssertEqual(DrumGroove.named(.rock).tempo(beatsPerBar: 12), 100)
    }

    /// Two lines under its name on the narrowest phone, at the size most people have.
    func testEveryGrooveSaysHowItFeelsInAFewWords() {
        for groove in DrumGroove.all {
            XCTAssertTrue((8...40).contains(groove.feel.count), "\(groove.title): \(groove.feel)")
            XCTAssertFalse(groove.feel.hasSuffix("."), groove.title)
        }
        XCTAssertEqual(Set(DrumGroove.all.map(\.feel)).count, DrumGroove.all.count, "two feel the same")
    }
}
