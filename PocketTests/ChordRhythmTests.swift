import XCTest
@testable import Pocket

/// The rhythms as the Chords page lists them (ADR 0431 D5): what each sound offers, under which heading and in which meters,
/// their names and lines, and the groove each is heard with. Pure.
final class ChordRhythmTests: XCTestCase {

    private func listed(_ sound: ChordSound, _ beats: Int = 4) -> [String: [String]] {
        Dictionary(uniqueKeysWithValues: ChordRhythm.shelves(for: sound, beatsPerBar: beats)
            .map { ($0.title ?? "", $0.rhythms.map(\.label)) })
    }

    func testWhatEachSoundOffers() {
        let comps = ["On 1", "Two-feel", "Charleston", "Push", "Mix", "Boom-chick", "Bossa", "Stabs"]
        XCTAssertEqual(ChordRhythm.shelves(for: .keys).map(\.title), [nil, "One note at a time"])
        XCTAssertEqual(listed(.keys), ["": comps + ["Yours"], "One note at a time": ["Up and down", "Rolling"]])
        XCTAssertEqual(ChordRhythm.shelves(for: .guitar).map(\.title), ["Strum", "Pick", "Comp"])
        XCTAssertEqual(listed(.guitar), ["Strum": ["Folk", "Down-up", "Reggae", "Yours"],
                                         "Pick": ["Up and down", "Rolling", "Travis"], "Comp": comps])
        XCTAssertTrue(ChordRhythm.default.isOffered(by: .keys))
        XCTAssertTrue(ChordRhythm.guitarDefault.isOffered(by: .guitar))
    }

    /// Only what plays in the meter is offered, with no heading over nothing.
    func testOtherMetersOfferWhatPlaysThere() {
        XCTAssertEqual(listed(.keys, 3), ["": ["On 1", "Boom-chick", "Yours"], "One note at a time": ["Up and down"]])
        XCTAssertEqual(listed(.guitar, 6), ["Strum": ["Yours"], "Pick": ["Up and down"],
                                            "Comp": ["On 1", "Two-feel", "Boom-chick"]])
        XCTAssertEqual(listed(.keys, 5), ["": ["On 1", "Yours"]])
        XCTAssertEqual(listed(.guitar, 5), ["Strum": ["Yours"], "Comp": ["On 1"]])
    }

    func testEveryRhythmHasItsOwnNameAndALine() {
        XCTAssertEqual(Set(ChordRhythm.allCases.map(\.label)).count, ChordRhythm.allCases.count)
        for rhythm in ChordRhythm.allCases {
            XCTAssertTrue(rhythm.line.hasSuffix("."), "\(rhythm)")
            XCTAssertLessThanOrEqual(rhythm.line.count, 90, "\(rhythm): two lines on a phone")
        }
    }

    /// *With Rock*: a groove that plays in the meter, the rhythm's own if it can.
    func testEachIsHeardWithAGrooveThatPlaysInTheMeter() throws {
        let rock = DrumGroove.Name.rock
        XCTAssertEqual(ChordRhythm.bossa.partner(beatsPerBar: 4, picked: rock)?.title, "Bossa nova")
        XCTAssertEqual(ChordRhythm.charleston.partner(beatsPerBar: 4, picked: rock)?.title, "Jazz")
        XCTAssertEqual(ChordRhythm.boomChick.partner(beatsPerBar: 4, picked: rock)?.title, "Shuffle")
        XCTAssertEqual(ChordRhythm.boomChick.partner(beatsPerBar: 3, picked: rock)?.title, "Jazz waltz",
                       "the one that plays in 3/4")
        let blues = DrumGroove.Name("slow_blues")
        XCTAssertEqual(ChordRhythm.twoFeel.partner(beatsPerBar: 12, picked: blues)?.id, blues, "the one picked")
        XCTAssertEqual(ChordRhythm.own.partner(beatsPerBar: 4, picked: DrumGroove.Name("funk"))?.title, "Funk")
        XCTAssertNil(ChordRhythm.onOne.partner(beatsPerBar: 7, picked: rock), "no groove plays in 7/8")
        for sound in ChordSound.allCases {
            for rhythm in ChordRhythm.shelves(for: sound).flatMap(\.rhythms) {
                XCTAssertNotNil(rhythm.partner(beatsPerBar: 4, picked: DrumGroove.Name("gone")), "\(rhythm)")
            }
        }
    }

    /// Stabs says it goes with the claps in Sangotedo Rhythm, and that's the groove its button plays. Its five chords are the
    /// five kicks of a bar of Afrobeats too.
    func testStabsFallWithTheClapsAndTheKick() throws {
        let strikes = try XCTUnwrap(ChordPattern.stabs.strikes(beatsPerBar: 4))
        let stabs = strikes.filter { $0.stroke == .pluck }.map(\.place)
        XCTAssertTrue(places(of: .clap, in: "sangotedo").isSuperset(of: stabs))
        XCTAssertEqual(places(of: .kick, in: "afrobeats"), Set(stabs))
        let partner = try XCTUnwrap(ChordRhythm.stabs.partner(beatsPerBar: 4, picked: .rock))
        XCTAssertTrue(ChordRhythm.stabs.line.contains(partner.title), "the line and the button name the same groove")
    }

    private func places(of piece: DrumSound.Piece, in groove: String) -> Set<Double> {
        let hits = DrumGroove.named(DrumGroove.Name(groove)).hits.filter { $0.sound.piece == piece }
        return Set(hits.map { hit in
            switch hit.place {
            case .and: Double(hit.beat) + 0.5
            case .fourths(let fourth): Double(hit.beat) + Double(fourth) / 4
            default: Double(hit.beat)
            }
        })
    }

    // MARK: - Kept with the chords

    /// A band as the build before ADR 0431 wrote it, for every rhythm it offered. The rhythms' names are what's stored, so none
    /// of them may change.
    func testABandKeptBeforeTheNewRhythmsReadsAsItWas() throws {
        let bars = #"[{"chord":{"accidental":0,"letter":5,"quality":"major"}},{},{"chord":{"accidental":-1,"letter":1,"#
            + #""quality":"min7"},"split":{"beat":2,"chord":{"accidental":0,"letter":4,"quality":"major"}}}]"#
        let comps = ["onOne", "twoFeel", "charleston", "push", "mix"]
        for sound in ["keys", "guitar"] {
            for keys in comps {
                for guitar in comps + ["folk", "downUp", "reggae"] {
                    let kept = #"{"bars":\#(bars),"guitarRhythm":"\#(guitar)","key":5,"#
                        + #""rhythm":"\#(keys)","sound":"\#(sound)"}"#
                    let loop = try JSONDecoder().decode(ChordLoop.self, from: Data(kept.utf8))
                    XCTAssertEqual([loop.sound.rawValue, loop.rhythm.rawValue, loop.guitarRhythm.rawValue],
                                   [sound, keys, guitar])
                    XCTAssertEqual(loop.bars.map(\.name), ["A", nil, "D♭m7 | G"])
                    XCTAssertEqual(loop.own, OwnRhythm(), "nothing tapped out")
                }
            }
        }
    }
}
