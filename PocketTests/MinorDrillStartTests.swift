import XCTest
@testable import Pocket

/// **A minor drill's own chords start minor** (ADR 0369 D1): i–iv–i–v in place of I–V–vi–IV while the exercise
/// keeps no chords of its own, kept once they're changed, and a loop picked from *Start from* kept as picked.
/// Which drills read as minor: the minor third above the root, and not the major. Engines on the simulator's
/// audio, never started.
@MainActor
final class MinorDrillStartTests: XCTestCase {

    private func scale(_ scale: GuitarScale, root: Int = 9) -> Exercise {
        let exercise = Exercise(name: "Scale", template: .scales)
        exercise.setFretboardContent(.scale(ScaleRun(scale: scale, rootPitchClass: root, octaves: 1,
                                                     notesPerBeat: 2)))
        return exercise
    }

    private func arpeggio(_ quality: ArpeggioQuality) -> Exercise {
        let exercise = Exercise(name: "Arpeggio", template: .arpeggios)
        exercise.setFretboardContent(.arpeggio(ArpeggioRun(quality: quality, rootPitchClass: 2)))
        return exercise
    }

    private func names(_ loop: ChordLoop) -> [String?] { loop.bars.map(\.name) }

    // MARK: - Which drills read as minor

    func testAMinorThirdAndNotTheMajorReadsAsMinor() {
        for minor in [GuitarScale.minorPentatonic, .naturalMinor, .blues, .dorian, .harmonicMinor] {
            XCTAssertTrue(scale(minor).drillReadsAsMinor, "\(minor) doesn't read as minor")
        }
        for major in [GuitarScale.major, .majorPentatonic, .mixolydian, .lydian] {
            XCTAssertFalse(scale(major).drillReadsAsMinor, "\(major) reads as minor")
        }
        for both in [GuitarScale.diminishedHalfWhole, .altered] {
            XCTAssertFalse(scale(both).drillReadsAsMinor, "\(both) has both thirds and reads as minor")
        }
        XCTAssertTrue(arpeggio(.minorSeventh).drillReadsAsMinor)
        XCTAssertFalse(arpeggio(.dominantSeventh).drillReadsAsMinor)
    }

    func testADrillWithNoRootIsntMinor() {
        let picking = Exercise(name: "Picking", template: .picking)
        picking.setFretboardContent(.run(FretboardRun(fingers: [1, 2, 3, 4], baseFret: 1, fromString: 0,
                                                      toString: 5)))
        XCTAssertNil(picking.drillKey)
        XCTAssertFalse(picking.drillReadsAsMinor)
    }

    // MARK: - The loop it starts on

    /// In E, not the drone's A, so the chords kept are in another key than the ones heard.
    func testAMinorDrillStartsOnIIvIvAndKeepsNothing() throws {
        let exercise = scale(.minorPentatonic, root: 4)
        let engine = StandaloneMetronomeEngine(band: .exercise)
        engine.setBand(of: exercise)
        let chords = try XCTUnwrap(engine.chords)

        XCTAssertEqual(names(chords.playedLoop), ["Em", "Am", "Em", "Bm"])
        XCTAssertEqual(engine.exerciseBand, .exerciseStart, "opening a minor drill armed Save")
        engine.setBand(of: exercise)
        XCTAssertEqual(names(chords.playedLoop), ["Em", "Am", "Em", "Bm"], "put on again, as Start does")
        XCTAssertEqual(engine.exerciseBand, .exerciseStart, "Start kept chords nobody changed")
    }

    func testAMajorDrillStillStartsOnIVviIV() throws {
        let engine = StandaloneMetronomeEngine(band: .exercise)
        engine.setBand(of: scale(.major, root: 7))
        XCTAssertEqual(names(try XCTUnwrap(engine.chords).playedLoop), ["G", "D", "Em", "C"])
    }

    /// Moved to a major scale before anything was changed, the start goes with it.
    func testTheStartFollowsTheDrillUntilChanged() throws {
        let exercise = scale(.minorPentatonic)
        let engine = StandaloneMetronomeEngine(band: .exercise)
        engine.setBand(of: exercise)
        exercise.setFretboardContent(.scale(ScaleRun(scale: .major, rootPitchClass: 9, octaves: 1, notesPerBeat: 2)))
        engine.followDrill(of: exercise)
        XCTAssertEqual(names(try XCTUnwrap(engine.chords).playedLoop), ["A", "E", "F♯m", "D"])
        XCTAssertEqual(engine.exerciseBand, .exerciseStart)
    }

    /// A chord picked over the minor start changes what is heard and is kept, the rest of the start with it.
    func testTheMinorStartIsKeptOnceChanged() throws {
        let exercise = scale(.minorPentatonic)
        let engine = StandaloneMetronomeEngine(band: .exercise)
        engine.setBand(of: exercise)
        let chords = try XCTUnwrap(engine.chords)

        chords.change { $0.loop.setChord(LoopChord(letter: 3), atBar: 3) }
        XCTAssertEqual(names(chords.playedLoop), ["Am", "Dm", "Am", "F"], "the chord picked isn't the one heard")
        exercise.setBand(engine.exerciseBand)

        let again = StandaloneMetronomeEngine(band: .exercise)
        again.setBand(of: exercise)
        XCTAssertEqual(names(try XCTUnwrap(again.chords).playedLoop), ["Am", "Dm", "Am", "F"])
    }

    /// I–V–vi–IV picked from *Start from* on a minor drill is the player's, not taken for the start.
    func testAMajorLoopPickedOnAMinorDrillIsKept() throws {
        let exercise = scale(.minorPentatonic)
        let engine = StandaloneMetronomeEngine(band: .exercise)
        engine.setBand(of: exercise)
        let chords = try XCTUnwrap(engine.chords)

        chords.change(restart: true) { settings in
            _ = settings.loop.fill(from: ChordLoop.standardSteps, tonic: nil)
            settings.isOn = true
        }
        XCTAssertEqual(names(chords.playedLoop), ["A", "E", "F♯m", "D"])
        exercise.setBand(engine.exerciseBand)

        let again = StandaloneMetronomeEngine(band: .exercise)
        again.setBand(of: exercise)
        XCTAssertEqual(names(try XCTUnwrap(again.chords).playedLoop), ["A", "E", "F♯m", "D"])
    }
}
