import XCTest
@testable import Pocket

/// **An exercise's band, as it is kept** (ADR 0368 D5, D7, D10): in the setup payload's `band` key, left
/// out while it's the band a new exercise starts with, never with chords, never silent, its follow switch
/// stored only when off; and the Backing row's words (D2, D12). Uninserted models: a payload needs no
/// context.
final class ExerciseBandTests: XCTestCase {

    /// A band an exercise can keep: every part this slice plays moved off its starting value.
    private func playing() -> BandSetup {
        var drone = DroneSettings()
        drone.isOn = true
        drone.pitchClass = 2
        drone.sound = .reed
        drone.level = 0.5
        let groove = GrooveSettings(isOn: true, level: 0.6, groove: .jazz)
        return BandSetup(clickOn: false, clickLevel: 0.7, drone: drone, groove: groove)
    }

    /// The stored payload's `band` object, as JSON.
    private func storedBand(_ exercise: Exercise) throws -> [String: Any] {
        let data = try XCTUnwrap(exercise.metronomeSetupPayload)
        let payload = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        return try XCTUnwrap(payload["band"] as? [String: Any], "no band in \(payload)")
    }

    // MARK: - Kept (D10)

    func testAnExerciseStartsWithTheClickAloneAndStoresNothingForIt() {
        let exercise = Exercise(name: "Fresh")
        XCTAssertEqual(exercise.band, BandSetup(), "every part off, the click on at full (D6)")
        exercise.setBand(BandSetup())
        XCTAssertNil(exercise.metronomeSetupPayload, "the band a new exercise starts with is left out")

        exercise.setBand(playing())
        exercise.setBand(BandSetup())
        XCTAssertNil(exercise.metronomeSetupPayload, "a band put back to the start is left out again")
    }

    func testABandIsKeptAndReadBack() throws {
        let exercise = Exercise(name: "Drone in D")
        exercise.setBand(playing())
        XCTAssertEqual(exercise.band, playing())
        let band = try storedBand(exercise)
        XCTAssertNotNil(band["drone"])
        XCTAssertNotNil(band["groove"])
        XCTAssertNil((band["drone"] as? [String: Any])?["followsDrill"], "following is the default, so not kept")
    }

    /// The chords stay behind (D7): an exercise can't play them yet, so none are stored, and chords a band
    /// came with are not read back onto the exercise.
    func testAnExerciseKeepsNoChords() throws {
        var band = playing()
        band.chords.isOn = true
        band.chords.loop.setChord(LoopChord(letter: 3, accidental: 1, quality: .min7), atBar: 1)
        let exercise = Exercise(name: "From the metronome")
        exercise.setBand(band)

        XCTAssertNil(try storedBand(exercise)["chords"], "chords were stored on an exercise")
        XCTAssertEqual(exercise.band.chords, ChordsSettings(droneKey: 2))
        XCTAssertFalse(exercise.band.chords.isOn)
        XCTAssertEqual(exercise.band.drone, band.drone, "the drone keeps the key it was saved in")
    }

    /// The follow switch is kept beside the drone's settings, and only when it's off (D10).
    func testTheDrillFollowSwitchIsKeptOnlyWhenOff() throws {
        var band = playing()
        band.drone.followsDrill = false
        let exercise = Exercise(name: "Own key")
        exercise.setBand(band)
        XCTAssertEqual((try storedBand(exercise)["drone"] as? [String: Any])?["followsDrill"] as? Bool, false)
        XCTAssertFalse(exercise.band.drone.followsDrill)
    }

    /// One rule keeps an exercise from saving silence (D5): the click is on unless the drone or the drums
    /// play, so a click off with nothing else on is kept as the click alone, which stores nothing.
    func testAnExerciseNeverKeepsSilence() throws {
        let exercise = Exercise(name: "Quiet")
        exercise.setBand(BandSetup(clickOn: false))
        XCTAssertNil(exercise.metronomeSetupPayload)
        XCTAssertTrue(exercise.band.clickOn)

        var drumsOnly = BandSetup(clickOn: false)
        drumsOnly.groove.isOn = true
        exercise.setBand(drumsOnly)
        XCTAssertFalse(exercise.band.clickOn, "under the drums the click may be off")
    }

    /// Written over what's there: the click's subdivision and keys this build doesn't know survive a band
    /// write, and the band survives a click write.
    func testABandWriteKeepsTheClickAndWhatThisBuildDoesntKnow() throws {
        let exercise = Exercise(name: "Layers")
        exercise.metronomeSetupPayload = Data(#"{"subdivision":"triplets","laterBuild":{"x":1}}"#.utf8)
        exercise.setBand(playing())
        XCTAssertEqual(exercise.clickSubdivision, .triplets)
        let payload = try XCTUnwrap(JSONSerialization.jsonObject(with: XCTUnwrap(exercise.metronomeSetupPayload))
            as? [String: Any])
        XCTAssertNotNil(payload["laterBuild"], "a key this build doesn't know was lost")

        exercise.setClickFeel(subdivision: .eighths, swing: .light)
        XCTAssertEqual(exercise.band, playing(), "a click write lost the band")
    }

    /// A band a later build kept, with chords this build doesn't play on an exercise, is left as it is by a
    /// save or a Start that changed nothing: the run here plays it without them, and the store keeps them
    /// for the build that does. An edit here still lands.
    func testABandFromALaterBuildIsLeftAsItIsWhenNothingChanged() throws {
        var later = playing()
        later.chords.isOn = true
        var setup = MetronomeSetup()
        setup.band = later
        let exercise = Exercise(name: "From a later build")
        exercise.metronomeSetupPayload = MetronomeSetup.payload(setup, over: nil)
        let stored = exercise.metronomeSetupPayload
        XCTAssertFalse(exercise.band.chords.isOn, "this build played an exercise's chords")

        exercise.setBand(exercise.band)
        XCTAssertEqual(exercise.metronomeSetupPayload, stored, "a write that changed nothing rewrote the band")

        var edited = exercise.band
        edited.drone.pitchClass = 7
        exercise.setBand(edited)
        XCTAssertEqual(exercise.band, edited.forExercise, "an edit didn't land")
    }

    /// Read leniently (D10): a follow switch this build can't read is on, and takes nothing else with it.
    func testAnUnreadableFollowSwitchReadsAsFollowing() throws {
        let band = try JSONDecoder().decode(BandSetup.self,
                                            from: Data(#"{"drone":{"on":true,"key":4,"followsDrill":"no"}}"#.utf8))
        XCTAssertTrue(band.drone.followsDrill)
        XCTAssertTrue(band.drone.isOn)
        XCTAssertEqual(band.drone.pitchClass, 4)
    }

    /// A preset's band leaves out chords that are the starting ones in its drone's key, and reads back
    /// exactly as it was, whether the drone follows them or not.
    func testStartingChordsAreLeftOutAndReadBackTheSame() throws {
        for follows in [true, false] {
            var drone = DroneSettings()
            drone.pitchClass = 2
            drone.followsChords = follows
            let band = BandSetup(drone: drone)
            let data = try JSONEncoder().encode(band)
            let object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
            XCTAssertNil(object["chords"], "starting chords were written (follows: \(follows))")
            XCTAssertEqual(try JSONDecoder().decode(BandSetup.self, from: data), band)
        }
    }

    // MARK: - The drone's key (D4)

    func testTheDronePlaysTheDrillsKeyWhileItFollowsIt() {
        var drone = DroneSettings()
        drone.pitchClass = 9
        XCTAssertEqual(drone.key(drillKey: 0), 0, "following: the drill's key")
        XCTAssertEqual(drone.key(drillKey: nil), 9, "a drill with no root: its own")
        drone.followsDrill = false
        XCTAssertEqual(drone.key(drillKey: 0), 9, "not following: its own")
        XCTAssertEqual(drone.tone(inKey: 0).pitchClass, 0)
        XCTAssertEqual(drone.tone, drone.tone(inKey: 9))
    }

    // MARK: - The row's words (D2, D12)

    private func line(_ band: BandSetup, key: Int = 9, click: ClickFeel = ClickFeel(),
                      clickOn: Bool = true) -> String {
        BackingWords.line(click, clickOn: clickOn, playsStrumPattern: false, band: band, droneKey: key)
    }

    private func spoken(_ band: BandSetup, clickOn: Bool = true) -> String {
        BackingWords.spoken(ClickFeel(), clickOn: clickOn, playsStrumPattern: false, band: band, droneKey: 9)
    }

    /// After the click, the Backing row names what plays, by what it plays, and nothing that's off.
    func testTheBackingRowSaysWhatPlays() throws {
        var band = BandSetup()
        XCTAssertEqual(line(band), "4/4", "a part that's off was named")
        XCTAssertEqual(spoken(band), "Time signature 4/4, subdivision None", "a part that's off was spoken")

        band.drone.isOn = true
        XCTAssertEqual(line(band), "4/4 · Drone A")
        XCTAssertEqual(line(band, key: 10), "4/4 · Drone B♭", "spelt as the key grid")
        band.groove.isOn = true
        XCTAssertEqual(line(band), "4/4 · Drone A · Rock")
        XCTAssertEqual(spoken(band), "Time signature 4/4, subdivision None, drone in A, Rock groove")
        band.drone.isOn = false
        band.groove.groove = .jazz
        XCTAssertEqual(line(band), "4/4 · Jazz")

        var waltz = ClickFeel()
        waltz.setSignature(try XCTUnwrap(TimeSignature.presets.first { $0.name == "3/4" }))
        XCTAssertEqual(line(band, click: waltz), "3/4 · Drums rest",
                       "the row claims drums the meter has no groove for")
    }

    /// The click goes off only under the drone or the drums (D5), and the row says so first.
    func testTheBackingRowSaysWhenTheClickIsOff() {
        var band = BandSetup()
        band.drone.isOn = true
        XCTAssertEqual(line(band, clickOn: false), "Click off · 4/4 · Drone A")
        XCTAssertEqual(spoken(band, clickOn: false), "Click off, Time signature 4/4, subdivision None, drone in A")
    }
}
