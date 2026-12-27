import XCTest
@testable import Pocket

/// **A drill's notes on a run that's really playing** (ADR 0416): handed to the audio thread, moved by a change of tempo and let
/// go at a pause; and where the drill begins, after a count-in and after a pause. Real engines: skipped, not failed, on a
/// host whose audio output never renders.
@MainActor
final class DrillNotesLiveTests: XCTestCase {

    private var engine: StandaloneMetronomeEngine?

    override func tearDown() async throws {
        engine?.stop()
        engine = nil
    }

    /// The notes the audio thread has been handed: when each starts, and where it's let go.
    private func handedOver(_ engine: StandaloneMetronomeEngine) -> [(start: Int64, end: Int64)] {
        engine.notes?.voice.renderer.withShared { shared in
            guard let notes = shared.notes else { return [] }
            return (0..<shared.count).map { (notes[$0].start, notes[$0].end) }
        } ?? []
    }

    /// How far the audio thread has played the notes.
    private func rendered(_ engine: StandaloneMetronomeEngine) -> Int64 {
        engine.notes?.voice.renderer.withShared { $0.renderedThrough } ?? 0
    }

    /// Eight sixteenths at `bpm`, playing, with their first beat handed over.
    private func playing(at bpm: Int) async throws -> StandaloneMetronomeEngine {
        let exercise = Exercise(name: "Eight frets", template: .picking)
        let drill = FretboardDrill(notesPerBeat: 4, notes: (0..<8).map { FretNote(string: 5, fret: $0) })
        exercise.setFretboardContent(.custom(drill))
        exercise.setBand(BandSetup(notes: NotesSettings(isOn: true)))
        let engine = StandaloneMetronomeEngine(band: .exercise)
        self.engine = engine
        engine.setBand(of: exercise)
        let notes = try XCTUnwrap(engine.notes)
        for _ in 0..<200 where !notes.isLoaded { try await Task.sleep(for: .milliseconds(50)) }
        XCTAssertTrue(notes.isLoaded, "the guitar never loaded")
        engine.setBPM(bpm)
        engine.start()
        for _ in 0..<100 where engine.scheduler.withTimeline({ $0.scheduledThrough }) < 0 {
            try await Task.sleep(for: .milliseconds(20))
        }
        guard engine.scheduler.withTimeline({ $0.scheduledThrough }) >= 0 else {
            throw XCTSkip("the click node never rendered on this host, so nothing can be queued")
        }
        return engine
    }

    /// With the click's first beat come its four notes. A pause lets go the one sounding, and the rest are never picked.
    func testTheyRideTheClickAndAPauseLetsThemGo() async throws {
        let engine = try await playing(at: 30)
        let first = handedOver(engine)
        XCTAssertEqual(first.count, 4, "the first beat's notes never reached the audio thread")
        let sounds = try XCTUnwrap(first.map(\.start).min())
        for _ in 0..<250 where rendered(engine) <= sounds { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertGreaterThan(rendered(engine), sounds, "the first note never sounded")
        engine.pause()
        let left = handedOver(engine)
        XCTAssertFalse(left.isEmpty, "it was cut off, not let go")
        XCTAssertLessThan(left.count, 4, "the rest of the beat plays on under Pause")
        XCTAssertTrue(left.allSatisfy { $0.end != .max }, "a note rings on under Pause")
    }

    /// A new tempo reaches the notes already placed, as it does the clicks still to come.
    func testATempoChangeMovesTheBeatItComesIn() async throws {
        let engine = try await playing(at: 30)
        engine.setBPM(45)
        let starts = handedOver(engine).map(\.start).sorted()
        guard starts.count == 4 else { return XCTFail("\(starts.count) notes placed, not the beat's four") }
        let sampleRate = engine.scheduler.withTimeline { $0.sampleRate }
        // The last two, most of a second after the change: a slow machine can already have played the first.
        XCTAssertEqual(Double(starts[3] - starts[2]) / sampleRate, 60.0 / 45 / 4, accuracy: 0.001)
    }

    /// The drill begins on the beat the count-in counts in to, which is known before it's heard, so nothing on the main thread
    /// can put it off. After a pause it begins with the click's first beat, and a count-in paused part-way counts in again.
    func testTheDrillBeginsWhereTheCountInEndsAndAgainAfterAPause() async throws {
        let kept = UserDefaults.standard.object(forKey: AppSettings.Key.countInEnabled)
        defer { UserDefaults.standard.set(kept, forKey: AppSettings.Key.countInEnabled) }
        UserDefaults.standard.set(true, forKey: AppSettings.Key.countInEnabled)
        let engine = StandaloneMetronomeEngine(band: .exercise)
        self.engine = engine
        engine.run(ramp: CommandRamp(working: 60, command: 90, target: 96, warmupSteps: 2, intervalCount: 4,
                                     unit: .bars, dwellIntervals: 4, includeBackoff: true))
        guard engine.transport == .playing else { throw XCTSkip("no audio on this host") }
        let countIn = 4 * AppSettings.countInBars
        XCTAssertEqual(engine.stage.originBeat, countIn)
        for _ in 0..<150 where engine.currentBeat < 0 { try await Task.sleep(for: .milliseconds(20)) }
        guard engine.scheduler.withTimeline({ $0.scheduledThrough }) >= 0 else {
            throw XCTSkip("the click node never rendered on this host, so nothing can be heard")
        }
        XCTAssertTrue((0..<countIn).contains(engine.currentBeat), "beat \(engine.currentBeat) of the count-in")
        XCTAssertNil(engine.drillBeat, "lit through the count-in")

        engine.pause()
        engine.resume()
        XCTAssertEqual(engine.stage.originBeat, countIn, "it was paused part-way through the count-in")

        engine.automatorCountingIn = false              // as the engine leaves it once the count-in is over
        engine.pause()
        engine.resume()
        XCTAssertEqual(engine.stage.originBeat, 0, "the board would stand still for the count-in's length")

        // A ramp started while the metronome plays, and paused in its count-in.
        engine.countInStartBeat = 17
        engine.automatorCountingIn = true
        engine.pause()
        engine.resume()
        XCTAssertEqual(engine.countInBeats, 0..<countIn, "it would count in for seventeen beats more")
    }
}
