import XCTest
@testable import Pocket

/// **The band as a preset keeps it** (ADR 0364 D1, D2, D9): read back whole, and field by field when a
/// field is missing, unreadable or out of range; the click alone a preset with no band loads as (D4); and
/// what counts as a part's change for *Update* (D7).
final class BandSetupTests: XCTestCase {

    /// A band that is nothing's default: every part moved off its starting value.
    private func unusual() -> BandSetup {
        var drone = DroneSettings()
        drone.isOn = true
        drone.pitchClass = 2
        drone.sound = .reed
        drone.voicing = .rootFifthOctave
        drone.register = .low
        drone.level = 0.5
        drone.followsChords = false
        var chords = ChordsSettings(droneKey: 7)
        chords.isOn = true
        chords.level = 0.25
        chords.loop.setChord(LoopChord(letter: 3, accidental: 1, quality: .min7), atBar: 1)
        chords.loop.setChord(nil, atBar: 2)
        chords.loop.sound = .guitar
        chords.loop.rhythm = .charleston
        let groove = GrooveSettings(isOn: true, level: 0.6, groove: .jazz, fills: true)
        return BandSetup(clickOn: false, clickLevel: 0.75, drone: drone, chords: chords, groove: groove)
    }

    private func decode(_ json: String) throws -> BandSetup {
        try JSONDecoder().decode(BandSetup.self, from: Data(json.utf8))
    }

    private func encoded(_ band: BandSetup) throws -> [String: Any] {
        try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(band)) as? [String: Any])
    }

    // MARK: - Read back

    func testABandReadsBackAsItWasKept() throws {
        let band = unusual()
        XCTAssertEqual(try JSONDecoder().decode(BandSetup.self, from: JSONEncoder().encode(band)), band)
    }

    func testAPartMissingFromTheStoreReadsAsItsDefault() throws {
        let band = try decode(#"{"groove":{"on":true,"level":0.6,"name":"jazz"}}"#)
        XCTAssertEqual(band.groove, GrooveSettings(isOn: true, level: 0.6, groove: .jazz))
        XCTAssertTrue(band.clickOn, "the click is on unless a preset says otherwise")
        XCTAssertEqual(band.clickLevel, 1)
        XCTAssertEqual(band.drone, DroneSettings())
        XCTAssertEqual(band.chords, ChordsSettings(droneKey: DroneSettings().pitchClass),
                       "the starting I–V–vi–IV in the drone's key")
    }

    /// Fills is kept only when it's on (ADR 0426 D4), so a band saved before there were any reads back as it was.
    func testFillsIsKeptOnlyWhenOn() throws {
        var band = BandSetup()
        XCTAssertNil((try encoded(band)["groove"] as? [String: Any])?["fills"])
        XCTAssertFalse(try decode(#"{"groove":{"on":true,"level":0.6,"name":"rock"}}"#).groove.fills)
        band.groove.fills = true
        XCTAssertEqual((try encoded(band)["groove"] as? [String: Any])?["fills"] as? Bool, true)
        XCTAssertTrue(try decode(#"{"groove":{"name":"rock","fills":true}}"#).groove.fills)
        XCTAssertFalse(try decode(#"{"groove":{"name":"rock","fills":"often"}}"#).groove.fills, "unreadable is off")
    }

    /// One field a later build wrote in another shape loses that field, never its neighbours.
    func testAFieldThatCantBeReadLosesOnlyItself() throws {
        var object = try encoded(unusual())
        var drone = try XCTUnwrap(object["drone"] as? [String: Any])
        drone["key"] = "D"
        drone["sound"] = "theremin"
        object["drone"] = drone
        var groove = try XCTUnwrap(object["groove"] as? [String: Any])
        groove["name"] = "samba"
        groove["level"] = "loud"
        object["groove"] = groove
        let band = try JSONDecoder().decode(BandSetup.self, from: JSONSerialization.data(withJSONObject: object))

        XCTAssertEqual(band.drone.pitchClass, DroneSettings().pitchClass, "a key that isn't a number is the default")
        XCTAssertEqual(band.drone.sound, .organ, "a sound this build doesn't know is the default")
        XCTAssertEqual(band.drone.voicing, .rootFifthOctave, "…and the drone's other settings are kept")
        XCTAssertEqual(band.drone.level, 0.5)
        XCTAssertEqual(band.groove.groove, DrumGroove.Name("samba"), "a groove this build hasn't got keeps its name")
        let again = try JSONSerialization.jsonObject(with: JSONEncoder().encode(band)) as? [String: Any]
        XCTAssertEqual((again?["groove"] as? [String: Any])?["name"] as? String, "samba", "and goes back as it came")
        XCTAssertEqual(band.groove.level, GrooveSettings.defaultLevel)
        XCTAssertTrue(band.groove.isOn)
        XCTAssertEqual(band.chords, unusual().chords, "the other parts are untouched")
        XCTAssertFalse(band.clickOn)
    }

    func testAPartThatIsntAnObjectReadsAsItsDefault() throws {
        let band = try decode(#"{"click":5,"chords":[1,2]}"#)
        XCTAssertTrue(band.clickOn)
        XCTAssertEqual(band.clickLevel, 1)
        XCTAssertEqual(band.chords, ChordsSettings(droneKey: DroneSettings().pitchClass))
    }

    // MARK: - Held where it is read (D9, ADR 0356 D7)

    func testLevelsAndKeysAreHeldToWhatTheirControlsCanSet() throws {
        let band = try decode(#"""
        {"click":{"on":true,"level":7},
         "drone":{"on":true,"key":15,"level":-2,"followsChords":false},
         "groove":{"on":true,"level":1.5,"name":"rock"}}
        """#)
        XCTAssertEqual(band.clickLevel, 1)
        XCTAssertEqual(band.drone.level, 0)
        XCTAssertEqual(band.groove.level, 1)
        XCTAssertEqual(band.drone.pitchClass, DroneSettings().pitchClass, "a key past the twelve is the default")
    }

    func testALoopIsHeldToItsSixtyFourBarsAndOneWithNoBarsIsTheStartingOne() throws {
        let chord = #"{"letter":0,"accidental":0,"quality":"major"}"#
        let long = "[" + Array(repeating: chord, count: 100).joined(separator: ",") + "]"
        let held = try decode(#"{"chords":{"on":true,"level":0.8,"loop":{"bars":"# + long + #","key":0}}}"#)
        XCTAssertEqual(held.chords.loop.bars.count, ChordLoop.mostBars)
        XCTAssertTrue(held.chords.isOn)

        let empty = try decode(#"{"chords":{"on":true,"level":0.8,"loop":{"bars":[],"key":0}}}"#)
        XCTAssertEqual(empty.chords.loop, ChordsSettings(droneKey: DroneSettings().pitchClass).loop)
        XCTAssertTrue(empty.chords.isOn, "an unreadable loop loses the loop, not the switch")
    }

    /// The engine keeps a following drone on the chords' key (ADR 0358 D5), so a stored band does too.
    func testADroneThatFollowsTheChordsIsReadInTheirKey() throws {
        var band = unusual()
        band.drone.followsChords = true
        band.drone.pitchClass = 2
        band.chords.loop.key = 7
        let read = try JSONDecoder().decode(BandSetup.self, from: JSONEncoder().encode(band))
        XCTAssertEqual(read.drone.pitchClass, 7)
    }

    // MARK: - The click alone (D4)

    func testTheClickAloneTurnsEveryOtherPartOffAndLeavesTheirSettings() {
        let band = unusual()
        let alone = BandSetup.clickAlone(over: band)
        XCTAssertTrue(alone.clickOn)
        XCTAssertFalse(alone.drone.isOn)
        XCTAssertFalse(alone.chords.isOn)
        XCTAssertFalse(alone.groove.isOn)
        XCTAssertEqual(alone.clickLevel, band.clickLevel, "the levels stay")
        XCTAssertEqual(alone.drone.pitchClass, band.drone.pitchClass, "and so do the parts' settings")
        XCTAssertEqual(alone.chords.loop, band.chords.loop, "and the bars")
        XCTAssertEqual(alone.groove.groove, band.groove.groove)
    }

    // MARK: - What changed (D7)

    func testAPartChangesWithItsSwitchOrSettingsAndALevelIsTheMix() {
        let kept = unusual()
        XCTAssertEqual(kept.partsChanged(from: kept), [])
        XCTAssertFalse(kept.levelsDiffer(from: kept))

        var moved = kept
        moved.groove.groove = .rock
        moved.clickOn = true
        moved.drone.register = .middle
        XCTAssertEqual(moved.partsChanged(from: kept), [.click, .drone, .groove], "in the Mix page's order")
        XCTAssertFalse(moved.levelsDiffer(from: kept))

        var louder = kept
        louder.chords.level = 0.9
        XCTAssertEqual(louder.partsChanged(from: kept), [], "a level isn't a part's setting")
        XCTAssertTrue(louder.levelsDiffer(from: kept))

        // Jazz has no fill, so its switch isn't on the page and nobody hears it: that isn't a change to offer.
        var unheard = kept
        unheard.groove.fills.toggle()
        XCTAssertEqual(unheard.partsChanged(from: kept), [])
        var rock = kept
        rock.groove.groove = .rock
        var filled = rock
        filled.groove.fills.toggle()
        XCTAssertEqual(filled.partsChanged(from: rock), [.groove], "Rock has one")

        var rewritten = kept
        rewritten.chords.loop.setChord(nil, atBar: 0)
        XCTAssertEqual(rewritten.partsChanged(from: kept), [.chords], "a bar is")
    }
}
