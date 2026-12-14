import XCTest
@testable import Pocket

/// **An exercise's click** (ADR 0365): its subdivision and swing, kept beside its beat row in the setup
/// payload, never taken from the drill's Rhythm, and played wherever its click plays. Uninserted models:
/// a payload needs no context.
@MainActor
final class ExerciseClickTests: XCTestCase {

    private let sevenEight = TimeSignature.presets.first { $0.name == "7/8" } ?? .standard

    private func swung(_ subdivision: Subdivision = .eighths, _ swing: Swing = .light) -> Exercise {
        let exercise = Exercise(name: "Shuffle")
        exercise.setClickFeel(subdivision: subdivision, swing: swing)
        return exercise
    }

    // MARK: - D1: the click's, not the drill's

    /// A drill in sixteenths still clicks once a beat: nothing is taken from its Rhythm.
    func testAnExerciseClicksOnceABeatWhateverItsRhythm() {
        let exercise = Exercise(name: "Sixteenths")
        exercise.notesPerBeat = 4
        XCTAssertEqual(exercise.clickSubdivision, .none)
        XCTAssertEqual(exercise.clickSwing, .straight)
        XCTAssertEqual(exercise.clickFeel, ClickFeel(), "the meter's own click: 4/4, its own row, straight")
        XCTAssertNil(exercise.metronomeSetupPayload, "and nothing is stored for it")
    }

    /// The click's subdivision moves nothing about the drill: its rhythm, its measured command and the
    /// rhythm that command is bound to all stay, and the retired column stays unwritten (D6).
    func testTheClicksSubdivisionLeavesTheDrillAlone() {
        let exercise = Exercise(name: "Eighths")
        exercise.notesPerBeat = 2
        exercise.commandTempo = 80
        exercise.commandNotesPerBeat = 2
        exercise.setClickFeel(subdivision: .sixteenths, swing: .hard)

        XCTAssertEqual(exercise.noteRate?.perBeat, 2)
        XCTAssertEqual(exercise.commandTempo, 80)
        XCTAssertEqual(exercise.commandNotesPerBeat, 2)
        XCTAssertEqual(exercise.subdivisionRaw, Subdivision.none.rawValue,
                       "0121's backfill reads this column as the drill's rhythm")
    }

    // MARK: - D6: how it is kept

    func testASubdivisionAndSwingAreKeptBesideTheRow() throws {
        let exercise = swung()
        XCTAssertEqual(exercise.clickSubdivision, .eighths)
        XCTAssertEqual(exercise.clickSwing, .light)
        let setup = try XCTUnwrap(exercise.metronomeSetup)
        XCTAssertNil(setup.beats, "the meter's own row is still not stored")
        XCTAssertEqual(setup.subdivision, .eighths)
        XCTAssertEqual(setup.swing, .light)
    }

    func testNoneAndStraightLeaveNothingBehind() {
        let exercise = swung(.sixteenths, .medium)
        exercise.setClickFeel(subdivision: .none, swing: .straight)
        XCTAssertNil(exercise.metronomeSetupPayload, "back to the default click, nothing is stored")
    }

    /// Swing needs pairs to swing: a swing with triplets under it isn't kept.
    func testASwingTheSubdivisionCantCarryIsNotKept() {
        let exercise = swung(.triplets, .hard)
        XCTAssertEqual(exercise.clickSubdivision, .triplets)
        XCTAssertNil(exercise.metronomeSetup?.swing)
        XCTAssertEqual(exercise.clickSwing, .straight)
    }

    /// The whole click goes in and comes back: the meter in its columns, the row, the grouping, the
    /// subdivision and the swing.
    func testAWholeClickComesBackAsSaved() throws {
        var click = ClickFeel(signature: sevenEight)
        click.setGrouping(try XCTUnwrap(sevenEight.groupings.last))
        click.cycleBeat(at: 1)
        click.setSubdivision(.sixteenths)
        click.setSwing(.medium)

        let exercise = Exercise(name: "Odd")
        exercise.setClick(click)
        XCTAssertEqual(exercise.clickFeel, click)
        XCTAssertEqual(exercise.beatsPerBar, 7)
        XCTAssertEqual(exercise.noteValue, 8)
    }

    /// Every beat off with the eighths between them sounding: the row lands as saved, not refilled.
    func testAnOffbeatsClickComesBackAsSaved() {
        var click = ClickFeel()
        click.setSubdivision(.eighths)
        click.applyPattern(.offbeats)

        let exercise = Exercise(name: "Upbeats")
        exercise.setClick(click)
        XCTAssertEqual(exercise.clickFeel.pattern, .offbeats)
        XCTAssertEqual(exercise.clickFeel, click)
    }

    /// A later build's keys survive a click written by this one.
    func testKeysThisBuildDoesntKnowSurviveAClickWrite() {
        let exercise = Exercise(name: "Later")
        exercise.metronomeSetupPayload = Data(#"{"drone":{"on":true},"subdivision":"triplets"}"#.utf8)
        var click = exercise.clickFeel
        click.setSubdivision(.sixteenths)
        exercise.setClick(click)

        guard case let .object(stored)? = JSONValue.decoding(exercise.metronomeSetupPayload) else {
            return XCTFail("no payload")
        }
        XCTAssertNotNil(stored["drone"], "a key this build doesn't know is kept")
        XCTAssertEqual(exercise.clickSubdivision, .sixteenths)
    }

    /// A shared file's drill arrives with its subdivision and swing (ADR 0356's holds keep them).
    func testAReceivedDrillKeepsItsSubdivisionAndSwing() {
        var record = ArchiveFixture.exercise(uid: UUID())
        record.metronomeSetup = .object(["subdivision": .string("sixteenths"), "swing": .string("medium")])
        let drill = ReceivedRoutineBuilder.exercise(from: record)
        XCTAssertEqual(drill.clickSubdivision, .sixteenths)
        XCTAssertEqual(drill.clickSwing, .medium)
    }

    // MARK: - D4: wherever it plays

    func testTheEngineTakesTheWholeClick() {
        let exercise = swung()
        let engine = StandaloneMetronomeEngine()
        engine.setClick(of: exercise)
        XCTAssertEqual(engine.feel, exercise.clickFeel)
        XCTAssertEqual(engine.subdivision, .eighths)
        XCTAssertEqual(engine.swing, .light)
        XCTAssertEqual(engine.currentTicksPerBeat, 2)
        XCTAssertTrue(engine.clickGrid.swings)
    }

    /// On a strum drill whose click plays its pattern, the pattern is the click: its slots, and no
    /// swing. What is stored stays (D4).
    func testAStrumPatternIsTheClick() {
        let exercise = swung(.sixteenths, .light)
        let engine = StandaloneMetronomeEngine()
        engine.setClick(of: exercise)
        XCTAssertEqual(engine.currentTicksPerBeat, 4, "the sixteenths, before the pattern")
        XCTAssertTrue(engine.clickGrid.swings)

        engine.setStrumPattern(.folk)
        XCTAssertEqual(StrumPattern.folk.slotsPerBeat, 2, "a grid the sixteenths can't be mistaken for")
        XCTAssertEqual(engine.currentTicksPerBeat, 2)
        XCTAssertFalse(engine.clickGrid.swings)
        XCTAssertEqual(exercise.clickSubdivision, .sixteenths)
    }

    /// A routine block's preview plays the click a run would (0071 R4).
    func testABlockPreviewPlaysTheExercisesClick() {
        let exercise = swung(.triplets, .straight)
        let preview = CommandTempoPreviewPlayer()
        preview.arm(bpm: 96, exercise: exercise)
        XCTAssertEqual(preview.engine.feel, exercise.clickFeel)
        XCTAssertEqual(preview.engine.bpm, 96)
        XCTAssertFalse(preview.isPlaying, "arming doesn't start it")
    }

    // MARK: - D8: what the row says

    /// The Backing row (ADR 0368 D2) leads with the click, as its Click row said it.
    func testTheBackingRowSaysTheMeterAndWhatDiffersFromIt() {
        XCTAssertEqual(BackingWords.line(ClickFeel(), playsStrumPattern: false), "4/4")
        let click = swung().clickFeel
        XCTAssertEqual(BackingWords.line(click, playsStrumPattern: false), "4/4 · ♫ · Swing light")
        XCTAssertEqual(BackingWords.spoken(click, playsStrumPattern: false),
                       "Time signature 4/4, subdivision Eighths, swing Light")
    }

    func testAStrumDrillsRowSaysItPlaysThePattern() {
        let click = swung().clickFeel
        XCTAssertEqual(BackingWords.line(click, playsStrumPattern: true), "4/4 · Plays the strum pattern")
        XCTAssertEqual(BackingWords.spoken(click, playsStrumPattern: true),
                       "Time signature 4/4, plays the strum pattern")
    }
}
