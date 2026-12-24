import XCTest
@testable import Pocket

/// The grooves as data (ADR 0361 D1, D7) and the drums' settings (D9): what each stand-in plays, the
/// kick each one names, their trims, and settings that open as they were left.
final class DrumGrooveTests: XCTestCase {

    /// Beat by beat, what a groove plays: "1 on ride_m", and "bar 2, 1 on ride_m" in its second bar.
    private func written(_ hits: [DrumGroove.Hit]) -> [String] {
        hits.map { hit in
            let place = switch hit.place {
            case .onBeat: "on"
            case .and: "and"
            case .thirds(let thirds): "\(thirds)/3"
            case .fourths(let fourths): "\(fourths)/4"
            }
            return (hit.bar == 0 ? "" : "bar \(hit.bar + 1), ")
                + "\(hit.beat + 1) \(place) \(hit.sound.piece.rawValue)_\(hit.sound.strength.rawValue)"
        }.sorted()
    }

    private func written(_ groove: DrumGroove) -> [String] { written(groove.hits) }

    func testRockIsTheBeatTomisinApproved() {
        XCTAssertEqual(written(.rock), [
            "1 and hat_closed_s", "1 on hat_closed_m", "1 on kick_h",
            "2 and hat_closed_s", "2 on hat_closed_m", "2 on snare_h",
            "3 and hat_closed_s", "3 and kick_m", "3 on hat_closed_m", "3 on kick_m",
            "4 and hat_closed_s", "4 on hat_closed_m", "4 on snare_h"
        ])
    }

    func testJazzIsTheSwingTomisinApproved() {
        XCTAssertEqual(written(.jazz), [
            "1 on kick_jazz_s", "1 on ride_m",
            "2 2/3 ride_s", "2 on hat_foot_m", "2 on kick_jazz_s", "2 on ride_h",
            "3 on kick_jazz_s", "3 on ride_m",
            "4 2/3 ride_s", "4 on hat_foot_m", "4 on kick_jazz_s", "4 on ride_h", "4 on xstick_m"
        ])
    }

    /// Each groove names its kick (ADR 0357): Big Rusty's for rock, Virtuosity's own for jazz.
    func testEachGrooveNamesItsKick() {
        XCTAssertTrue(DrumGroove.rock.sounds.contains { $0.piece == .kick })
        XCTAssertFalse(DrumGroove.rock.sounds.contains { $0.piece == .kickJazz })
        XCTAssertTrue(DrumGroove.jazz.sounds.contains { $0.piece == .kickJazz })
        XCTAssertFalse(DrumGroove.jazz.sounds.contains { $0.piece == .kick })
    }

    func testEveryGrooveIsInFourFourForNow() {
        XCTAssertEqual(DrumGroove.all.map(\.beatsPerBar), [4, 4])
        XCTAssertTrue(DrumGroove.all.allSatisfy { $0.hits.allSatisfy { (0..<4).contains($0.beat) } })
    }

    /// The trims that make the two about as loud as each other (D7), as gains.
    func testEachGrooveIsTurnedByItsTrim() {
        XCTAssertEqual(DrumGroove.rock.gain, 0.525, accuracy: 0.001, "−5.6 dB")
        XCTAssertEqual(DrumGroove.jazz.gain, 3.508, accuracy: 0.001, "+10.9 dB")
    }

    /// What the bank loads and `scripts/encode-drums.py` ships: eleven sounds, by the cut's names.
    func testTheGroovesPlayElevenSounds() {
        XCTAssertEqual(Set(DrumGroove.allSounds.map(\.fileStem)), [
            "drum_hat_closed_m", "drum_hat_closed_s", "drum_kick_h", "drum_kick_m", "drum_snare_h",
            "drum_ride_m", "drum_ride_h", "drum_ride_s", "drum_hat_foot_m", "drum_xstick_m", "drum_kick_jazz_s"
        ])
    }

    func testAGrooveIsFoundByName() {
        XCTAssertEqual(DrumGroove.named(.jazz), .jazz)
        XCTAssertEqual(DrumGroove.all.map { DrumGroove.named($0.id) }, DrumGroove.all)
    }

    // MARK: - The producer's grooves (ADR 0390)

    func testEveryHitFallsInsideItsGroove() {
        for groove in DrumGroove.all + DrumGroove.sample {
            XCTAssertTrue((1...2).contains(groove.bars), groove.title)
            for hit in groove.hits {
                XCTAssertTrue((0..<groove.beatsPerBar).contains(hit.beat), "\(groove.title), beat \(hit.beat + 1)")
                XCTAssertTrue((0..<groove.bars).contains(hit.bar), "\(groove.title), bar \(hit.bar + 1)")
                switch hit.place {
                case .onBeat, .and: break
                case .thirds(let third): XCTAssertTrue((1...2).contains(third), groove.title)
                case .fourths(let fourth): XCTAssertTrue([1, 3].contains(fourth), groove.title)
                }
            }
        }
    }

    /// The converter reads Rock and Jazz back out of MIDI as they're written here, so a producer's file is read as
    /// carefully (ADR 0390 D5).
    func testTheConverterWritesRockAndJazzAsTheyAre() {
        XCTAssertEqual(written(DrumGroove.sample[0]), written(.rock))
        XCTAssertEqual(written(DrumGroove.sample[1]), written(.jazz))
    }

    func testATwelveEightGrooveAlsoPlaysInFour() throws {
        let shuffle = DrumGroove.sample[2]
        XCTAssertEqual(shuffle.beatsPerBar, 12)
        let inFour = written(try XCTUnwrap(shuffle.hits(beatsPerBar: 4)))
        XCTAssertEqual(inFour.count, 16)
        for hit in ["1 1/3 hat_closed_s", "2 on snare_h", "3 on kick_h"] { XCTAssertTrue(inFour.contains(hit), hit) }
        XCTAssertEqual(written(try XCTUnwrap(shuffle.hits(beatsPerBar: 12))), written(shuffle))
        for beats in [3, 6] { XCTAssertNil(shuffle.hits(beatsPerBar: beats), "\(beats) in a bar") }
    }

    /// Four in a bar has nowhere to put a hit between two of the twelve.
    func testOneThatGoesBetweenTheEighthsStaysInTwelveEight() {
        let shuffle = DrumGroove.sample[2]
        let busier = DrumGroove(id: shuffle.id, title: shuffle.title, detail: "", beatsPerBar: 12,
                                hits: shuffle.hits + [DrumGroove.Hit(2, .and, .snare, .soft)], trimDecibels: 0)
        XCTAssertNil(busier.hits(beatsPerBar: 4))
        XCTAssertNotNil(busier.hits(beatsPerBar: 12))
    }

    func testAWrittenGrooveTakesItsStandInsPlace() {
        let jazz = DrumGroove.sample[1]
        let joined = DrumGroove.joined(written: [jazz], standIns: [.rock, .jazz])
        XCTAssertEqual(joined.map(\.title), ["Jazz", "Rock"])
        XCTAssertEqual(joined.first, jazz, "the producer's, not the stand-in")
    }

    // MARK: - Settings (D9)

    private func defaults(_ name: String) throws -> UserDefaults {
        let suite = "DrumGrooveTests.\(name)"
        UserDefaults().removePersistentDomain(forName: suite)
        addTeardownBlock { UserDefaults().removePersistentDomain(forName: suite) }
        return try XCTUnwrap(UserDefaults(suiteName: suite))
    }

    func testTheDrumsStartOffOnRockAtEightyPercent() throws {
        let settings = GrooveSettings.load(from: try defaults("fresh"))
        XCTAssertEqual(settings, GrooveSettings())
        XCTAssertFalse(settings.isOn)
        XCTAssertEqual(settings.groove, .rock)
        XCTAssertEqual(settings.level, 0.8)
    }

    func testTheSettingsReadBackAsSaved() throws {
        let store = try defaults("saved")
        GrooveSettings(isOn: true, level: 0.35, groove: .jazz).save(to: store)
        XCTAssertEqual(GrooveSettings.load(from: store), GrooveSettings(isOn: true, level: 0.35, groove: .jazz))
    }

    /// ADR 0389 D1: it used to read as Rock, play it, and be written back as Rock.
    func testAGrooveThisBuildHasntGotKeepsItsNameAndRests() throws {
        let store = try defaults("unknown")
        GrooveSettings(isOn: true, level: 0.5, groove: .jazz).save(to: store)
        store.set("samba", forKey: AppSettings.Key.groove)
        let settings = GrooveSettings.load(from: store)
        XCTAssertEqual(settings, GrooveSettings(isOn: true, level: 0.5, groove: DrumGroove.Name("samba")))
        XCTAssertFalse((0...16).contains { DrumGroove.named(settings.groove).fits(beatsPerBar: $0) && $0 > 0 })
        XCTAssertTrue(DrumGroove.named(settings.groove).hits.isEmpty)
        store.removeObject(forKey: AppSettings.Key.groove)
        settings.save(to: store)
        XCTAssertEqual(store.string(forKey: AppSettings.Key.groove), "samba", "written back as it came")
    }

    func testANameThatIsEmptyOrTooLongReadsAsRock() throws {
        let store = try defaults("odd")
        for name in ["", String(repeating: "a", count: 41)] {
            store.set(name, forKey: AppSettings.Key.groove)
            XCTAssertEqual(GrooveSettings.load(from: store).groove, .rock, name)
        }
        XCTAssertNotNil(DrumGroove.Name(rawValue: String(repeating: "a", count: 40)))
    }
}
