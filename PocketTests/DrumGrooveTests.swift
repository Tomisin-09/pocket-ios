import XCTest
@testable import Pocket

/// The grooves as data (ADR 0361 D1, D7) and the drums' settings (D9): what each stand-in plays, the
/// kick each one names, their trims, and settings that open as they were left.
final class DrumGrooveTests: XCTestCase {

    /// Beat by beat, what a groove plays: "1 on ride_m".
    private func written(_ groove: DrumGroove) -> [String] {
        groove.hits.map { hit in
            let place = switch hit.place {
            case .onBeat: "on"
            case .and: "and"
            case .thirds(let thirds): "\(thirds)/3"
            }
            return "\(hit.beat + 1) \(place) \(hit.sound.piece.rawValue)_\(hit.sound.strength.rawValue)"
        }.sorted()
    }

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
