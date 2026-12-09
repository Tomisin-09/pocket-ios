import XCTest
@testable import Pocket

/// The drone as the player sets it (ADR 0353 D5–D7): what it starts as, how it's read back, and what
/// its tile says.
final class DroneSettingsTests: XCTestCase {

    private var defaults: UserDefaults!
    private let suite = "DroneSettingsTests"

    override func setUp() {
        super.setUp()
        UserDefaults().removePersistentDomain(forName: suite)
        defaults = UserDefaults(suiteName: suite)
    }

    override func tearDown() {
        UserDefaults().removePersistentDomain(forName: suite)
        defaults = nil
        super.tearDown()
    }

    func testItStartsOffOnOrganRootAndFifthInTheMiddleRegister() {
        let settings = DroneSettings.load(from: defaults)
        XCTAssertEqual(settings, DroneSettings())
        XCTAssertFalse(settings.isOn, "turning it on is the player's choice")
        XCTAssertEqual(settings.sound, .organ)
        XCTAssertEqual(settings.voicing, .rootFifth)
        XCTAssertEqual(settings.register, .middle)
        XCTAssertEqual(settings.keyName, "A")
    }

    func testWhatIsSavedIsReadBack() {
        var settings = DroneSettings()
        settings.isOn = true
        settings.pitchClass = 10
        settings.sound = .pad
        settings.voicing = .rootFifthOctave
        settings.register = .low
        settings.level = 0.35
        settings.save(to: defaults)
        XCTAssertEqual(DroneSettings.load(from: defaults), settings)
    }

    func testASettingItDoesNotKnowFallsBackAloneWithoutTakingTheOthers() {
        var settings = DroneSettings()
        settings.sound = .reed
        settings.register = .low
        settings.save(to: defaults)
        defaults.set("kazoo", forKey: AppSettings.Key.droneSound)
        defaults.set(14, forKey: AppSettings.Key.droneKey)
        defaults.set(3.5, forKey: AppSettings.Key.droneLevel)
        let read = DroneSettings.load(from: defaults)
        XCTAssertEqual(read.sound, .organ)
        XCTAssertEqual(read.pitchClass, 9, "no fifteenth key")
        XCTAssertEqual(read.level, 1, "clamped to full")
        XCTAssertEqual(read.register, .low, "the others are kept")
    }

    func testTheTileSaysTheSoundTheKeyAsItsSpelledAndTheVoice() {
        var settings = DroneSettings()
        settings.pitchClass = 10
        XCTAssertEqual(settings.summary.replacingOccurrences(of: "\u{00A0}", with: " "), "Organ · B♭ · Root + 5th")
        XCTAssertEqual(settings.summary.split(separator: " "), ["Organ", "·", "B♭", "·", "Root\u{00A0}+\u{00A0}5th"],
                       "a line breaks at a dot, never inside a part")
        XCTAssertEqual(DroneSettings.keyName(pitchClass: 6), "F♯")
        XCTAssertEqual(DroneSettings.keyName(pitchClass: 3), "E♭")
    }

    func testOnlyTheKeySoundVoiceAndRegisterMakeANewDrone() {
        var settings = DroneSettings()
        let tone = settings.tone
        settings.isOn = true
        settings.level = 0.2
        XCTAssertEqual(settings.tone, tone, "the switch and the level are heard without a new loop")
        settings.register = .low
        XCTAssertNotEqual(settings.tone, tone)
    }

    func testAClickLevelThatIsMissingIsFull() {
        XCTAssertEqual(AppSettings.resolvedLevel(nil, default: 1), 1)
        XCTAssertEqual(AppSettings.resolvedLevel(NSNumber(value: 0.4), default: 1), 0.4, accuracy: 1e-6)
        XCTAssertEqual(AppSettings.resolvedLevel(NSNumber(value: -2), default: 1), 0)
        XCTAssertEqual(AppSettings.resolvedLevel("loud", default: 0.8), 0.8)
    }
}
