import XCTest
@testable import Pocket

/// The grooves as data (ADR 0361 D1, D7, ADR 0425) and the drums' settings (D9): what they play, in what order, on which
/// kick, their trims, and settings that open as they were left.
final class DrumGrooveTests: XCTestCase {

    /// Beat by beat, what a groove plays: "1 on ride_m", and "bar 2, 1 on ride_m" in its second bar.
    private func written(_ hits: [DrumGroove.Hit]) -> [String] {
        hits.map { hit in
            let place = switch hit.place {
            case .onBeat: "on"
            case .and: "and"
            case .thirds(let thirds): "\(thirds)/3"
            case .fourths(let fourths): "\(fourths)/4"
            case .eighths(let eighths): "\(eighths)/8"
            }
            return (hit.bar == 0 ? "" : "bar \(hit.bar + 1), ")
                + "\(hit.beat + 1) \(place) \(hit.sound.piece.rawValue)_\(hit.sound.strength.rawValue)"
        }.sorted()
    }

    private func written(_ groove: DrumGroove) -> [String] { written(groove.hits) }

    /// The producer's, which every new metronome opens on: two bars, the same but for one kick.
    func testRockIsTheBeatTomisinApproved() {
        let bar = ["1 and hat_closed_m", "1 on hat_closed_h", "1 on kick_m",
                   "2 and hat_closed_m", "2 on hat_closed_h", "2 on snare_h",
                   "3 and hat_closed_m", "3 on hat_closed_h", "3 on kick_m",
                   "4 and hat_closed_m", "4 on hat_closed_h", "4 on snare_h"]
        XCTAssertEqual(written(.named(.rock)), (bar + (bar + ["3 and kick_m"]).map { "bar 2, " + $0 }).sorted())
    }

    func testJazzIsTheSwingTomisinApproved() {
        XCTAssertEqual(written(.jazz), [
            "1 on kick_jazz_s", "1 on ride_m",
            "2 2/3 ride_s", "2 on hat_foot_m", "2 on kick_jazz_s", "2 on ride_h",
            "3 on kick_jazz_s", "3 on ride_m",
            "4 2/3 ride_s", "4 on hat_foot_m", "4 on kick_jazz_s", "4 on ride_h", "4 on xstick_m"
        ])
    }

    /// One kick to a groove (ADR 0357 D4): Big Rusty's, or Virtuosity's own for the jazz ones and the bossa nova.
    func testEachGrooveHasItsOwnKick() {
        let softer = ["jazz", "walking_jazz", "jazz_waltz", "bossa_nova"]
        for groove in DrumGroove.all {
            XCTAssertEqual(Set(groove.sounds.map(\.piece)).intersection([.kick, .kickJazz]),
                           [softer.contains(groove.id.rawValue) ? .kickJazz : .kick], groove.title)
        }
    }

    /// The two AB Composer wrote on drums of his own play on the kit, at the strengths Tomisin heard them at (ADR 0425 D4).
    func testTheBossaNovaAndSangotedoRhythmPlayOnTheKit() {
        func sounds(_ name: DrumGroove.Name) -> [String] { DrumGroove.named(name).sounds.map(\.fileStem).sorted() }
        XCTAssertEqual(sounds(DrumGroove.Name("bossa_nova")),
                       ["drum_kick_jazz_s", "drum_ride_m", "drum_xstick_h", "drum_xstick_m"])
        XCTAssertEqual(sounds(DrumGroove.Name("sangotedo")),
                       ["drum_clap_h", "drum_kick_h", "drum_shaker_h", "drum_shaker_m", "drum_shaker_s",
                        "drum_tom_high_h", "drum_tom_high_m", "drum_tom_low_s"])
    }

    /// Stored in presets, exercises and files people send, so a name never changes.
    func testTheGroovesKeepTheirNames() {
        XCTAssertEqual(DrumGroove.all.map(\.id.rawValue), [
            "rock", "funk", "rnb", "boom_bap", "lofi", "afrobeats", "sangotedo", "bossa_nova", "jazz", "walking_jazz",
            "slow_blues", "shuffle", "molawa", "lekside", "raven", "deco", "ab", "ballad", "jazz_waltz"
        ])
        XCTAssertEqual(DrumGroove.all.filter(\.hasFill).map(\.title), ["Rock", "Boom bap", "Lo-fi"])
        XCTAssertEqual(DrumGroove.all.first { $0.id == .jazz }, .jazz, "Red Moon's own, beside Walking Jazz")
    }

    /// A trim, as the gain its hits are played at.
    func testEachGrooveIsTurnedByItsTrim() {
        XCTAssertEqual(DrumGroove.plainRock.gain, 0.525, accuracy: 0.001, "−5.6 dB")
        XCTAssertEqual(DrumGroove.jazz.gain, 3.508, accuracy: 0.001, "+10.9 dB")
    }

    /// What the bank loads and `scripts/encode-drums.py` ships: 27 sounds, by the cut's names.
    func testTheSoundsTheGroovesPlay() {
        let kit = "hat_closed_h hat_closed_m hat_closed_s hat_foot_m ride_h ride_m ride_s shaker_h shaker_m shaker_s "
            + "clap_h clap_m clap_s snare_h snare_m snare_s xstick_h xstick_m tom_high_h tom_high_m tom_low_m "
            + "tom_low_s kick_h kick_m kick_s kick_jazz_m kick_jazz_s"
        XCTAssertEqual(DrumGroove.allSounds.map(\.fileStem).sorted(),
                       kit.split(separator: " ").map { "drum_\($0)" }.sorted())
    }

    func testAGrooveIsFoundByName() {
        XCTAssertEqual(DrumGroove.named(.jazz), .jazz)
        XCTAssertEqual(DrumGroove.all.map { DrumGroove.named($0.id) }, DrumGroove.all)
    }

    // MARK: - The producer's grooves (ADR 0390)

    func testEveryHitFallsInsideItsGroove() {
        for groove in DrumGroove.all + DrumGroove.sample {
            XCTAssertTrue((1...2).contains(groove.bars), groove.title)
            XCTAssertTrue(groove.fill.allSatisfy { $0.bar == 0 }, "\(groove.title): a fill is one bar")
            for hit in groove.hits + groove.fill {
                XCTAssertTrue((0..<groove.beatsPerBar).contains(hit.beat), "\(groove.title), beat \(hit.beat + 1)")
                XCTAssertTrue((0..<groove.bars).contains(hit.bar), "\(groove.title), bar \(hit.bar + 1)")
                switch hit.place {
                case .onBeat, .and: break
                case .thirds(let third): XCTAssertTrue((1...2).contains(third), groove.title)
                case .fourths(let fourth): XCTAssertTrue([1, 3].contains(fourth), groove.title)
                case .eighths(let eighth): XCTAssertTrue([1, 3, 5, 7].contains(eighth), groove.title)
                }
            }
        }
    }

    /// The converter reads Rock and Jazz back out of MIDI as they're written here, so a producer's file is read as
    /// carefully (ADR 0390 D5).
    func testTheConverterWritesRockAndJazzAsTheyAre() {
        XCTAssertEqual(written(DrumGroove.sample[0]), written(.plainRock))
        XCTAssertEqual(written(DrumGroove.sample[1]), written(.jazz))
    }

    /// Thirty-seconds, toms and a fill, as the converter writes them (ADR 0425 D3, D5, ADR 0426).
    func testTheConverterWritesThirtySecondsAndAFill() {
        let quick = DrumGroove.sample[4]
        XCTAssertEqual(written(quick.hits.filter { $0.sound.piece == .kick }), [
            "1 1/8 kick_s", "1 on kick_m", "3 3/8 kick_s", "3 5/8 kick_s", "3 and kick_m", "4 7/8 kick_s"
        ])
        XCTAssertEqual(written(quick.fill), [
            "1 and snare_m", "1 on snare_h", "2 and tom_high_m", "2 on tom_high_h",
            "3 3/4 tom_low_m", "3 on tom_low_h", "4 on kick_m"
        ])
        XCTAssertTrue(quick.sounds.contains(DrumSound(.tomLow, .medium)), "a fill's sounds are loaded too")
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
        var filled = shuffle
        filled.fill = [DrumGroove.Hit(2, .and, .snare, .soft)]
        XCTAssertNil(filled.hits(beatsPerBar: 4), "nor for one of its fill's")
    }

    /// A fill goes where its groove goes, and falls the same way (ADR 0426 D5).
    func testAFillPlaysInTheMetersItsGroovePlaysIn() throws {
        var shuffle = DrumGroove.sample[2]
        XCTAssertNil(shuffle.fill(beatsPerBar: 12), "it has none")
        shuffle.fill = [DrumGroove.Hit(0, .onBeat, .tomHigh, .hard), DrumGroove.Hit(11, .onBeat, .tomLow, .medium)]
        XCTAssertEqual(written(try XCTUnwrap(shuffle.fill(beatsPerBar: 12))), ["1 on tom_high_h", "12 on tom_low_m"])
        XCTAssertEqual(written(try XCTUnwrap(shuffle.fill(beatsPerBar: 4))), ["1 on tom_high_h", "4 2/3 tom_low_m"])
        XCTAssertNil(shuffle.fill(beatsPerBar: 3))
        XCTAssertNil(DrumGroove(id: .rock, title: "", detail: "", beatsPerBar: 4, hits: [], trimDecibels: 0,
                                fill: shuffle.fill).fill(beatsPerBar: 4), "nothing to fill in for")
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
        XCTAssertFalse(settings.fills, "off until it's turned on (ADR 0426 D4)")
        XCTAssertEqual(settings.groove, .rock)
        XCTAssertEqual(settings.level, 0.8)
    }

    func testTheSettingsReadBackAsSaved() throws {
        let store = try defaults("saved")
        let kept = GrooveSettings(isOn: true, level: 0.35, groove: .jazz, fills: true)
        kept.save(to: store)
        XCTAssertEqual(GrooveSettings.load(from: store), kept)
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
