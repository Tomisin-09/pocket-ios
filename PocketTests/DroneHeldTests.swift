import XCTest
@testable import Pocket

/// **A drone held under a phrase** (ADR 0418 D4), where there are no downbeats to come in on: when it starts, what moves
/// as the next phrase holds the same one, and when it's let go. `QuizDroneRenderTests` hears it through the puzzles' feed.
final class DroneHeldTests: XCTestCase {

    private let rate = 44_100.0
    private let entry: Int64 = 17_640, letGo: Int64 = 26_460, exit: Int64 = 5_292

    private func loop() -> DroneLoop {
        DroneLoop(samples: [Float](repeating: 1, count: 441), sampleRate: rate, rootCycles: 2, targetFrequency: 200)
    }

    private var silent: DroneSchedule { DroneSchedule(sampleRate: rate, loop: nil, droneOn: false) }

    func testItSwellsInAsThePhraseStartsAndFadesAsItEnds() {
        var drone = silent
        drone.hold(loop(), from: 1_000, until: 101_000)
        let fades = DroneSchedule.Fades(anchor: 1_000, inStart: 1_000, inFrames: entry, inCurve: .swell,
                                        outStart: 101_000, outFrames: letGo)
        XCTAssertEqual(drone.layers.map(\.fades), [fades])
    }

    func testTheSameOneGoesOnAndOnlyItsEndMoves() {
        var drone = silent
        let held = loop()
        drone.hold(held, from: 1_000, until: 101_000)
        let before = drone.version
        drone.hold(held, from: 50_000, until: 150_000)
        XCTAssertEqual(drone.layers.map(\.fades.inStart), [1_000], "it doesn't come in twice")
        XCTAssertEqual(drone.layers.map(\.fades.outStart), [150_000])
        XCTAssertGreaterThan(drone.version, before, "the audio thread is never told")
        drone.hold(held, from: 60_000, until: 90_000)
        XCTAssertEqual(drone.layers.map(\.fades.outStart), [90_000], "a shorter one after it ends sooner")
    }

    func testAnotherNoteTakesOver() {
        var drone = silent
        drone.hold(loop(), from: 1_000, until: 101_000)
        drone.hold(loop(), from: 50_000, until: 150_000)
        XCTAssertEqual(drone.layers.map(\.fades.outStart), [50_000, 150_000])
        XCTAssertEqual(drone.layers.map(\.fades.inStart), [1_000, 50_000])
        XCTAssertEqual(drone.layers.map(\.fades.outFrames), [exit, letGo])
    }

    /// Already fading, it can't be brought back up without a jump, so another comes in as that one goes.
    func testOneThatsFadingIsLeftToFade() {
        var drone = silent
        let held = loop()
        drone.hold(held, from: 1_000, until: 101_000)
        drone.hold(held, from: 110_000, until: 210_000)
        XCTAssertEqual(drone.layers.map(\.fades.outStart), [101_000, 210_000])
        XCTAssertEqual(drone.layers.map(\.fades.outFrames), [letGo, letGo], "the first goes as it was going")
    }

    func testLetGoItFadesQuicklyAndOneNotYetHeardNeverSounds() {
        var drone = silent
        drone.hold(loop(), from: 1_000, until: 101_000)
        drone.release(from: 50_000)
        XCTAssertEqual(drone.layers.map(\.fades.end), [50_000 + exit])
        drone.release(from: 52_000)
        XCTAssertEqual(drone.layers.map(\.fades.end), [50_000 + exit], "a second stop doesn't hold it longer")

        var early = silent
        early.hold(loop(), from: 1_000, until: 101_000)
        early.release(from: 800)
        XCTAssertTrue(early.layers.isEmpty)
    }
}
