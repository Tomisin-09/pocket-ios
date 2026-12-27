import XCTest
@testable import Pocket

/// **An exercise's band, as it is kept** (ADR 0368 D5, D7, D10): in the setup payload's `band` key, left
/// out while it's the band a new exercise starts with, its chords with it (ADR 0369 D10), never silent, its
/// follow switches stored only when off; and the Backing row's words (D2, D12, 0369 D6). Uninserted models: a payload
/// needs no context.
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
        XCTAssertEqual(exercise.band, .exerciseStart, "every part off, the click on at full (D6)")
        exercise.setBand(BandSetup())
        XCTAssertNil(exercise.metronomeSetupPayload, "the band a new exercise starts with is left out")

        exercise.setBand(playing())
        exercise.setBand(BandSetup())
        XCTAssertNil(exercise.metronomeSetupPayload, "a band put back to the start is left out again")
    }

    func testABandIsKeptAndReadBack() throws {
        let exercise = Exercise(name: "Drone in D")
        exercise.setBand(playing())
        XCTAssertEqual(exercise.band, playing().forExercise(beatsPerBar: 4))
        let band = try storedBand(exercise)
        XCTAssertNotNil(band["drone"])
        XCTAssertNotNil(band["groove"])
        XCTAssertNil((band["drone"] as? [String: Any])?["followsDrill"], "following is the default, so not kept")
    }

    /// An exercise keeps its chords (ADR 0369 D10): on, the level and the loop, with *Follow the drill's
    /// chords* kept only when it's off.
    func testAnExerciseKeepsItsChordsAndFollowOnlyWhenOff() throws {
        var band = playing()
        band.chords.isOn = true
        band.chords.loop.setChord(LoopChord(letter: 3, accidental: 1, quality: .min7), atBar: 1)
        let exercise = Exercise(name: "From the metronome")
        exercise.setBand(band)

        let kept = try XCTUnwrap(try storedBand(exercise)["chords"] as? [String: Any], "no chords were stored")
        XCTAssertNil(kept["followsDrill"], "following is the default, so not kept")
        XCTAssertEqual(exercise.band.chords, band.chords)
        XCTAssertEqual(exercise.band.drone, band.forExercise(beatsPerBar: 4).drone,
                       "the drone keeps the key it was saved in")

        band.chords.followsDrill = false
        exercise.setBand(band)
        let own = try XCTUnwrap(try storedBand(exercise)["chords"] as? [String: Any])
        XCTAssertEqual(own["followsDrill"] as? Bool, false)
        XCTAssertFalse(exercise.band.chords.followsDrill, "Follow off didn't read back")
    }

    /// Chords on are a part playing (ADR 0369 D7): the click can be kept off under them alone.
    func testTheClickCanBeKeptOffUnderTheChordsAlone() {
        var band = BandSetup(clickOn: false)
        band.chords.isOn = true
        XCTAssertTrue(band.clickCanGoOff(beatsPerBar: 4))
        XCTAssertFalse(band.forExercise(beatsPerBar: 4).clickOn)
        band.chords.isOn = false
        XCTAssertTrue(band.forExercise(beatsPerBar: 4).clickOn, "an exercise kept silence")
    }

    /// The drill's own notes (ADR 0416) are kept beside the rest, only once they've been changed, and a level left out
    /// or out of range is held.
    func testTheDrillsNotesAreKeptOnceTheyreChanged() throws {
        let exercise = scale()
        exercise.setBand(playing())
        XCTAssertNil(try storedBand(exercise)["notes"], "notes nobody turned on were stored")

        var band = playing()
        band.notes = NotesSettings(isOn: true, level: 0.5)
        exercise.setBand(band)
        let kept = try XCTUnwrap(try storedBand(exercise)["notes"] as? [String: Any], "no notes were stored")
        XCTAssertEqual(kept["on"] as? Bool, true)
        XCTAssertEqual(kept["level"] as? Double, 0.5)
        XCTAssertEqual(exercise.band.notes, band.notes)

        let read = { (json: String) in try JSONDecoder().decode(BandSetup.self, from: Data(json.utf8)).notes }
        XCTAssertEqual(try read(#"{"notes":{"on":true}}"#), NotesSettings(isOn: true))
        XCTAssertEqual(try read(#"{"notes":{"on":true,"level":7}}"#), NotesSettings(isOn: true, level: 1))
        XCTAssertEqual(try read(#"{"notes":"loud"}"#), NotesSettings())
    }

    /// Notes the drill has count as a part playing (ADR 0416 D5), and notes it hasn't don't: on the bass there are
    /// none, so an exercise kept with them alone would be silent.
    func testTheClickCanBeKeptOffUnderTheDrillsNotesWhereItHasThem() {
        var band = BandSetup(clickOn: false)
        band.notes.isOn = true
        let guitar = scale()
        guitar.setBand(band)
        XCTAssertFalse(guitar.band.clickOn, "the drill's notes play, so the click may be off")

        guitar.instrument = .bass
        guitar.setFretboardContent(.scale(.eMinorPentatonicBass))
        XCTAssertTrue(guitar.band.clickOn, "moved to the bass, it plays nothing")
        XCTAssertTrue(guitar.band.notes.isOn, "and it forgot the switch")

        let picking = Exercise(name: "Chords", template: .chords)
        picking.setBand(band)
        XCTAssertTrue(picking.band.clickOn, "a chord drill has no notes of its own")
    }

    private func scale() -> Exercise {
        let exercise = Exercise(name: "A minor pentatonic", template: .scales)
        exercise.setFretboardContent(.scale(.aMinorPentatonic))
        return exercise
    }

    /// Drums that rest aren't playing (ADR 0389 D3): in a meter their groove isn't in, the click is kept on.
    func testAnExerciseNeverKeepsSilenceWhereItsDrumsRest() {
        var band = BandSetup(clickOn: false)
        band.groove.isOn = true
        let exercise = Exercise(name: "Waltz")
        exercise.setBand(band)
        XCTAssertFalse(exercise.band.clickOn, "Rock plays in 4/4, so the click may be off")
        exercise.beatsPerBar = 3
        XCTAssertTrue(exercise.band.clickOn, "Rock rests in 3/4, and so would the exercise")
        exercise.beatsPerBar = 4
        band.groove.groove = DrumGroove.Name("samba")
        exercise.setBand(band)
        XCTAssertTrue(exercise.band.clickOn, "a groove this build hasn't got never plays")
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
        XCTAssertEqual(exercise.band, playing().forExercise(beatsPerBar: 4), "a click write lost the band")
    }

    /// A band kept by a build before this one, its chords on, is left as it is by a save or a Start that
    /// changed nothing, and its chords now play (ADR 0369). An edit here still lands.
    func testABandFromALaterBuildIsLeftAsItIsWhenNothingChanged() throws {
        var later = playing()
        later.chords.isOn = true
        var setup = MetronomeSetup()
        setup.band = later
        let exercise = Exercise(name: "From a later build")
        exercise.metronomeSetupPayload = MetronomeSetup.payload(setup, over: nil)
        let stored = exercise.metronomeSetupPayload
        XCTAssertTrue(exercise.band.chords.isOn, "an exercise's chords weren't read")

        exercise.setBand(exercise.band)
        XCTAssertEqual(exercise.metronomeSetupPayload, stored, "a write that changed nothing rewrote the band")

        var edited = exercise.band
        edited.drone.pitchClass = 7
        exercise.setBand(edited)
        XCTAssertEqual(exercise.band, edited.forExercise(beatsPerBar: 4), "an edit didn't land")
    }

    /// An exercise's drone follows the drill, never the chords (D4, ADR 0369 D1): stored beside chords in
    /// another key, it reads back in its own, where a metronome preset's following drone would take theirs.
    func testAnExercisesDroneKeepsItsOwnKeyBesideChordsInAnother() {
        var band = BandSetup()
        band.drone.isOn = true
        band.drone.pitchClass = 4
        band.chords.isOn = true
        band.chords.loop.setKey(9, preference: .sharps)
        let exercise = Exercise(name: "Own keys")
        exercise.setBand(band)
        XCTAssertFalse(exercise.band.drone.followsChords, "an exercise's drone was kept following the chords")
        XCTAssertEqual(exercise.band.drone.pitchClass, 4, "the drone took the chords' key")
        XCTAssertEqual(exercise.band.chords.loop.key, 9)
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

    /// The chords, named after the drone as the metronome's tile names them, or as the drill's (ADR 0369 D6).
    func testTheBackingRowNamesTheChords() {
        var band = BandSetup()
        band.chords.isOn = true
        band.drone.isOn = true
        band.groove.isOn = true
        let minors = [5, 1, 5, 2].map { LoopChord(letter: $0, quality: .minor) }
        band.chords.loop = ChordLoop(chords: minors, key: 9, rhythm: .twoFeel)
        XCTAssertEqual(line(band), "4/4 · Drone A · Am–Dm–Am–Em · Rock")
        XCTAssertEqual(spoken(band),
                       "Time signature 4/4, subdivision None, drone in A, chords Am, Dm, Am, Em, Rock groove")
        XCTAssertEqual(BackingWords.line(ClickFeel(), playsStrumPattern: false, band: band, droneKey: 9,
                                         chords: .drills), "4/4 · Drone A · The drill's chords · Rock")
        XCTAssertTrue(BackingWords.spoken(ClickFeel(), playsStrumPattern: false, band: band, droneKey: 9,
                                          chords: .drills).contains("drone in A, the drill's chords, Rock groove"))
        band.chords.isOn = false
        XCTAssertEqual(line(band), "4/4 · Drone A · Rock", "chords that are off were named")
    }

    /// The drill's own notes come last, as their page does (ADR 0416 D1).
    func testTheBackingRowSaysTheDrillsNotesPlay() {
        var band = BandSetup()
        band.chords.isOn = true
        band.groove.isOn = true
        XCTAssertEqual(BackingWords.line(ClickFeel(), playsStrumPattern: false, band: band, droneKey: 9,
                                         chords: .drills, playsNotes: true),
                       "4/4 · The drill's chords · Rock · The drill's notes")
        XCTAssertTrue(BackingWords.spoken(ClickFeel(), playsStrumPattern: false, band: band, droneKey: 9,
                                          playsNotes: true).hasSuffix("Rock groove, the drill's notes"))
        XCTAssertFalse(line(band).contains("notes"), "notes that are off were named")
    }

    /// The click goes off only under the drone or the drums (D5), and the row says so first.
    func testTheBackingRowSaysWhenTheClickIsOff() {
        var band = BandSetup()
        band.drone.isOn = true
        XCTAssertEqual(line(band, clickOn: false), "Click off · 4/4 · Drone A")
        XCTAssertEqual(spoken(band, clickOn: false), "Click off, Time signature 4/4, subdivision None, drone in A")
    }
}
