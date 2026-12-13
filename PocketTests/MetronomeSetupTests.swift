import XCTest
@testable import Pocket

/// The metronome setup (ADR 0325): the beat row kept apart from the meter, in one stored value that
/// survives builds that don't know all of it. Uninserted models: no context is needed for a payload.
final class MetronomeSetupTests: XCTestCase {

    private let sixEight = TimeSignature.presets.first { $0.name == "6/8" } ?? .standard
    private let threeFour = TimeSignature.presets.first { $0.name == "3/4" } ?? .standard

    private func object(_ data: Data?) -> [String: JSONValue]? {
        guard case let .object(value)? = JSONValue.decoding(data) else { return nil }
        return value
    }

    // MARK: - Exercises saved before 0325

    func testAnExerciseWithNoSetupPlaysItsMetersOwnAccents() {
        let exercise = Exercise(name: "Jig", beatsPerBar: 6, noteValue: 8, accentBeats: [0])
        XCTAssertNil(exercise.metronomeSetup)
        XCTAssertEqual(exercise.beatStates, [.accent, .beat, .beat, .accent, .beat, .beat],
                       "the preset's accents, exactly as forStored has always played them")
    }

    func testSavingAnUneditedMeterStoresNothing() {
        let exercise = Exercise(name: "Waltz")
        exercise.setMeter(threeFour)
        XCTAssertEqual(exercise.beatsPerBar, 3)
        XCTAssertEqual(exercise.accentBeats, [0])
        XCTAssertNil(exercise.metronomeSetupPayload, "a row that is the meter's own isn't stored")
    }

    // MARK: - The row and the meter

    func testAnEditedRowKeepsTheMetersName() {
        let exercise = Exercise(name: "Jig")
        let row: [BeatState] = [.accent, .ghost, .ghost, .beat, .ghost, .off]
        exercise.setMeter(sixEight, beats: row)
        XCTAssertEqual(exercise.timeSignature.name, "6/8")
        XCTAssertEqual(exercise.timeSignature.context, sixEight.context)
        XCTAssertEqual(exercise.beatStates, row)
    }

    func testSavingTheSameMeterKeepsAnEditedRow() {
        let exercise = Exercise(name: "Jig")
        let row: [BeatState] = [.accent, .off, .beat, .accent, .off, .beat]
        exercise.setMeter(sixEight, beats: row)
        exercise.setMeter(sixEight)           // what a run's Save does
        XCTAssertEqual(exercise.beatStates, row)
    }

    func testANewMeterStartsFromItsOwnRow() {
        let exercise = Exercise(name: "Jig")
        exercise.setMeter(sixEight, beats: [.accent, .off, .beat, .accent, .off, .beat])
        exercise.setMeter(threeFour)
        XCTAssertEqual(exercise.beatStates, [.accent, .beat, .beat])
        XCTAssertNil(exercise.metronomeSetup?.beats)
    }

    func testARowThatDoesntFitTheMeterIsNotUsed() {
        let setup = MetronomeSetup(beats: [.accent, .off])
        XCTAssertEqual(setup.beatStates(for: threeFour), [.accent, .beat, .beat])
    }

    /// `accentBeats` keeps telling a build without the setup where the accents are.
    func testAccentBeatsAreWrittenFromTheRow() {
        let exercise = Exercise(name: "Jig")
        exercise.setMeter(sixEight, beats: [.beat, .ghost, .accent, .beat, .accent, .off])
        XCTAssertEqual(exercise.accentBeats, [2, 4])
        exercise.setMeter(sixEight, beats: [.beat, .ghost, .beat, .beat, .off, .off])
        XCTAssertEqual(exercise.accentBeats, [0], "never empty: a row with no accent still names a downbeat")
    }

    // MARK: - One stored value, built to outlive this build

    func testAMissingKeyDecodes() {
        XCTAssertEqual(MetronomeSetup.decoding(Data("{}".utf8)), MetronomeSetup())
    }

    func testABeatStateThisBuildDoesntKnowReadsAsABeat() {
        let setup = MetronomeSetup.decoding(Data(#"{"beats":["accent","flam","off"]}"#.utf8))
        XCTAssertEqual(setup?.beats, [.accent, .beat, .off])
    }

    /// A later build's drone must not be lost because this build changed the beats.
    func testFieldsThisBuildDoesntKnowSurviveAWrite() {
        let exercise = Exercise(name: "Jig")
        exercise.metronomeSetupPayload = Data(#"{"beats":["accent","beat","beat"],"drone":{"key":7}}"#.utf8)
        exercise.setMeter(sixEight, beats: [.accent, .off, .beat, .accent, .off, .beat])

        let stored = object(exercise.metronomeSetupPayload)
        XCTAssertEqual(stored?["drone"], .object(["key": .integer(7)]))
        let row = ["accent", "off", "beat", "accent", "off", "beat"].map(JSONValue.string)
        XCTAssertEqual(stored?["beats"], .array(row))
    }

    func testClearingTheRowKeepsWhatElseIsThere() {
        let exercise = Exercise(name: "Waltz", beatsPerBar: 3)
        exercise.metronomeSetupPayload = Data(#"{"beats":["accent","off","off"],"drone":{"key":7}}"#.utf8)
        exercise.setMeter(threeFour, beats: nil)

        let stored = object(exercise.metronomeSetupPayload)
        XCTAssertNil(stored?["beats"], "the row this build owns is cleared")
        XCTAssertEqual(stored?["drone"], .object(["key": .integer(7)]), "…and the drone it doesn't is kept")
    }

    // MARK: - The grouping (ADR 0326)

    private let sevenEight = TimeSignature.presets.first { $0.name == "7/8" } ?? .standard

    func testAGroupingIsStoredOnlyWhenItIsntTheMetersOwn() {
        let exercise = Exercise(name: "Seven")
        exercise.setMeter(sevenEight, beats: nil, grouping: [4, 3])
        XCTAssertNil(exercise.metronomeSetupPayload, "4+3 is how 7/8 already sounds")

        exercise.setMeter(sevenEight, beats: BeatPattern.all.row(grouping: [2, 2, 3]), grouping: [2, 2, 3])
        XCTAssertEqual(object(exercise.metronomeSetupPayload)?["grouping"],
                       .array([.integer(2), .integer(2), .integer(3)]))
        XCTAssertEqual(exercise.beatGrouping, [2, 2, 3])
        XCTAssertEqual(exercise.accentBeats, [0, 2, 4])
    }

    func testSavingTheSameMeterKeepsTheGrouping() {
        let exercise = Exercise(name: "Seven")
        exercise.setMeter(sevenEight, beats: nil, grouping: [3, 2, 2])
        exercise.setMeter(sevenEight)          // what a run's Save does
        XCTAssertEqual(exercise.beatGrouping, [3, 2, 2])

        exercise.setMeter(threeFour)
        XCTAssertEqual(exercise.beatGrouping, [3], "a new meter starts from its own")
        XCTAssertNil(exercise.metronomeSetupPayload)
    }

    /// A build without the setup can change the meter's columns under it; the grouping is checked
    /// against the meter, so 2+2+3 is not read into a bar of five.
    func testAGroupingThatNoLongerFitsTheMeterIsNotUsed() {
        let exercise = Exercise(name: "Five", beatsPerBar: 5, noteValue: 4)
        exercise.metronomeSetupPayload = Data(#"{"grouping":[2,2,3]}"#.utf8)
        XCTAssertEqual(exercise.beatGrouping, [3, 2])
    }

    func testAGroupingOfAnotherShapeLosesOnlyTheGrouping() {
        let setup = MetronomeSetup.decoding(Data(#"{"beats":["accent","off","beat"],"grouping":"2+1"}"#.utf8))
        XCTAssertEqual(setup?.beats, [.accent, .off, .beat], "the row survives")
        XCTAssertNil(setup?.grouping)
    }

    // MARK: - Where an exercise goes, its row goes

    func testADuplicateCarriesTheSetup() {
        let exercise = Exercise(name: "Jig")
        exercise.setMeter(sixEight, beats: [.accent, .off, .beat, .accent, .off, .beat])
        XCTAssertEqual(exercise.duplicated(named: "Jig 2").metronomeSetupPayload, exercise.metronomeSetupPayload)
    }

    func testAnArchiveRecordCarriesTheSetupAndAnOlderOneHasNone() throws {
        var record = ArchiveFixture.exercise(uid: UUID())
        record.metronomeSetup = .object(["beats": .array([.string("accent"), .string("ghost")])])
        let decoded = try JSONDecoder().decode(ExerciseRecord.self, from: JSONEncoder().encode(record))
        XCTAssertEqual(decoded.metronomeSetup, record.metronomeSetup)

        record.metronomeSetup = nil
        let older = try JSONEncoder().encode(record)
        XCTAssertFalse(String(bytes: older, encoding: .utf8)?.contains("metronomeSetup") ?? true,
                       "an exercise with no setup writes no key, so the file is what an older build wrote")
        XCTAssertNil(try JSONDecoder().decode(ExerciseRecord.self, from: older).metronomeSetup)
    }

    @MainActor
    func testAReceivedDrillKeepsItsRow() {
        var record = ArchiveFixture.exercise(uid: UUID())
        record.beatsPerBar = 3
        record.noteValue = 4
        record.metronomeSetup = .object(["beats": .array([.string("accent"), .string("off"), .string("ghost")])])
        let drill = ReceivedRoutineBuilder.exercise(from: record)
        XCTAssertEqual(drill.beatStates, [.accent, .off, .ghost])
    }

    // MARK: - The feel and the band (ADR 0364 D3, D9)

    func testTheFeelAndTheBandReadBack() {
        var drone = DroneSettings()
        drone.isOn = true
        drone.followsChords = false
        drone.pitchClass = 9
        let setup = MetronomeSetup(beats: [.accent, .off, .beat], subdivision: .eighths, swing: .medium,
                                   band: BandSetup(clickOn: false, clickLevel: 0.5, drone: drone))
        XCTAssertEqual(MetronomeSetup.decoding(MetronomeSetup.payload(setup, over: nil)), setup)
    }

    func testNoSubdivisionAndStraightStoreNothing() {
        let setup = MetronomeSetup(subdivision: Subdivision.none, swing: .straight)
        XCTAssertTrue(setup.isEmpty)
        XCTAssertNil(MetronomeSetup.payload(setup, over: nil), "the default feel writes no key, as before 0364")

        let read = MetronomeSetup.decoding(Data(#"{"subdivision":"","swing":"straight"}"#.utf8))
        XCTAssertNil(read?.subdivision)
        XCTAssertNil(read?.swing)
    }

    /// A field a later build wrote in another shape loses that field, never the row beside it.
    func testAFeelOrABandThisBuildCantReadLosesOnlyItself() {
        let odd = MetronomeSetup.decoding(Data(
            #"{"beats":["accent","off","beat"],"subdivision":"quintuplets","swing":7,"band":"loud"}"#.utf8))
        XCTAssertEqual(odd?.beats, [.accent, .off, .beat], "the row survives")
        XCTAssertNil(odd?.subdivision)
        XCTAssertNil(odd?.swing)
        XCTAssertNil(odd?.band, "a band that can't be read at all is none, so the preset loads as the click alone")

        let kept = MetronomeSetup.decoding(Data(#"{"subdivision":"sixteenths","swing":"hard","band":[1,2]}"#.utf8))
        XCTAssertEqual(kept?.subdivision, .sixteenths)
        XCTAssertEqual(kept?.swing, .hard)
        XCTAssertNil(kept?.band)
    }

    /// An exercise's meter write replaces its row and grouping only: a feel and a band already in the
    /// payload, as an exercise's Backing section will put there, stay.
    func testAnExercisesMeterWriteKeepsTheFeelAndTheBand() throws {
        let exercise = Exercise(name: "Jig", beatsPerBar: 6, noteValue: 8)
        let band = BandSetup(clickOn: false)
        exercise.metronomeSetupPayload = MetronomeSetup.payload(MetronomeSetup(subdivision: .triplets, band: band),
                                                                over: nil)
        exercise.setMeter(sixEight, beats: [.accent, .off, .beat, .accent, .off, .beat])

        let stored = try XCTUnwrap(exercise.metronomeSetup)
        XCTAssertEqual(stored.beats, [.accent, .off, .beat, .accent, .off, .beat])
        XCTAssertEqual(stored.subdivision, .triplets)
        XCTAssertEqual(stored.band, band)
    }
}
