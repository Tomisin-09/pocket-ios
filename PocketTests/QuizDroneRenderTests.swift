import AVFoundation
import XCTest
@testable import Pocket

/// **The organ under a scale** (ADR 0418 D4), in Which scale? and in its guide, rendered offline by the same feeds and
/// renderers as the puzzles' guitar: it comes in with the phrase, holds until the last note has rung, goes on under the
/// next scale without a gap, and lets go for a stop or for a phrase that has none. Then, with the shipped notes, how loud
/// it is under them.
final class QuizDroneRenderTests: XCTestCase {

    private static let rate = 44_100.0
    private static let shipped = GuitarBank.load()

    /// The strings and the organ, asked for the same slices, and a phrase placed as `QuizGuitar.place` places it.
    private struct Rig {
        let strings = NoteRenderer(), organ = DroneRenderer()
        var notes = NotesFeed<QuizGuitarScore>(), drone = DroneFeed()
        var played: [Float] = [], held: [Float] = []

        init(bank: GuitarBank?) {
            notes.begin(QuizGuitarScore(sampleRate: rate), bank: bank, renderer: strings)
            notes.fill(renderer: strings, render: 0, offset: 0, beats: [])
            drone.begin(DroneSchedule(sampleRate: rate, loop: nil, droneOn: false), renderer: organ)
            drone.fill(renderer: organ, render: 0, offset: 0, downbeats: [])
        }

        mutating func render(to frames: Int) {
            while held.count < frames {
                let start = held.count, count = min(441, frames - start)
                played += [Float](repeating: 0, count: count)
                held += [Float](repeating: 0, count: count)
                played.withUnsafeMutableBufferPointer { buffer in
                    guard let base = buffer.baseAddress else { return }
                    _ = strings.render(nodeSample: Int64(start), count: count, into: base + start)
                }
                held.withUnsafeMutableBufferPointer { buffer in
                    guard let base = buffer.baseAddress else { return }
                    _ = organ.render(nodeSample: Int64(start), count: count, into: base + start)
                }
            }
        }

        /// Place `phrase` over `loop`, returning the sample it starts on.
        mutating func play(_ phrase: GuitarPhrase, over loop: DroneLoop?) -> Int {
            var start: Int64 = 0
            notes.fill(renderer: strings, render: 0, offset: 0, beats: [])
            notes.update(renderer: strings, render: 0) { score, reach in
                score.place(phrase, at: reach.safe)
                start = reach.safe
            }
            drone.hold(phrase.drone == nil ? nil : loop, from: start, for: phrase.drone?.seconds ?? 0, renderer: organ)
            return Int(start)
        }

        /// The mix, the organ at the level the guitar has it.
        var mix: [Float] { zip(played, held).map { $0 + $1 * QuizGuitar.droneLevel } }
    }

    /// A steady 1, so what reaches the output is the drone's gain.
    private let steady = DroneLoop(samples: [Float](repeating: 1, count: 441), sampleRate: rate, rootCycles: 2,
                                   targetFrequency: 200)
    private let scale = QuizSound.scaleOverADrone(.dorian, root: 9)
    private func frames(_ seconds: Double) -> Int { Int((seconds * Self.rate).rounded()) }

    // MARK: - When

    func testItComesInWithTheScaleAndHoldsUntilTheLastNoteHasRung() throws {
        var rig = Rig(bank: nil)
        rig.render(to: 4_410)
        let seconds = try XCTUnwrap(scale.drone).seconds
        let start = rig.play(scale, over: steady), end = start + frames(seconds)
        rig.render(to: end + frames(1))
        XCTAssertEqual(rig.held[..<start].max(), 0, "nothing before the phrase")
        XCTAssertEqual(rig.held[start + frames(DroneSchedule.entrySeconds)], 1, accuracy: 1e-3, "in before the climb")
        XCTAssertLessThan(DroneSchedule.entrySeconds, QuizSound.climbAfterDrone)
        XCTAssertEqual(rig.held[start + frames(DroneSchedule.entrySeconds)..<end].min() ?? 0, 1, accuracy: 1e-3)
        XCTAssertEqual(rig.held[end + frames(DroneSchedule.letGoSeconds / 2)], 0.5, accuracy: 0.01, "and then fades")
        XCTAssertEqual(rig.held[(end + frames(DroneSchedule.letGoSeconds) + 1)...].max(), 0)
    }

    /// One scale tapped after another: the organ under them never dips, and holds for the last one's length.
    func testItHoldsAsOneScaleFollowsAnother() throws {
        var rig = Rig(bank: nil)
        let first = rig.play(scale, over: steady)
        rig.render(to: first + frames(2))
        let second = rig.play(QuizSound.scaleOverADrone(.lydian, root: 9), over: steady)
        rig.render(to: first + frames(3))
        let third = rig.play(scale, over: steady), end = third + frames(try XCTUnwrap(scale.drone).seconds)
        rig.render(to: end + frames(1))
        XCTAssertGreaterThan(third, second)
        let held = rig.held[first + frames(DroneSchedule.entrySeconds)..<end]
        XCTAssertEqual(held.min() ?? 0, 1, accuracy: 1e-3, "it dipped")
        XCTAssertEqual(held.max() ?? 0, 1, accuracy: 1e-3, "two at once")
        XCTAssertEqual(rig.held[(end + frames(DroneSchedule.letGoSeconds) + 1)...].max(), 0)
    }

    /// Make the mode's scale and then its mode (ADR 0418 D7): one organ under both, with no dip between them.
    func testItHoldsUnderAScaleAndThenItsMode() throws {
        var rig = Rig(bank: nil)
        let both = QuizSound.scale(.naturalMinor, thenMode: .dorian, root: 9)
        let start = rig.play(both, over: steady), end = start + frames(try XCTUnwrap(both.drone).seconds)
        rig.render(to: end + frames(1))
        let held = rig.held[start + frames(DroneSchedule.entrySeconds)..<end]
        XCTAssertGreaterThan(held.count, frames(both.lastPick), "it's over before the mode is")
        XCTAssertEqual(held.min() ?? 0, 1, accuracy: 1e-3, "it dipped")
        XCTAssertEqual(held.max() ?? 0, 1, accuracy: 1e-3, "two at once")
        XCTAssertEqual(rig.held[(end + frames(DroneSchedule.letGoSeconds) + 1)...].max(), 0)
    }

    /// Tapped as it fades, it comes back in, on what's left of the last one.
    func testItComesBackAsItFades() throws {
        var rig = Rig(bank: nil)
        let first = rig.play(scale, over: steady), end = first + frames(try XCTUnwrap(scale.drone).seconds)
        rig.render(to: end + frames(0.3))
        let second = rig.play(scale, over: steady)
        rig.render(to: second + frames(1))
        XCTAssertEqual(rig.held[second + frames(0.9)], 1, accuracy: 1e-3)
        XCTAssertLessThanOrEqual(rig.held.max() ?? 0, 1.001)
    }

    func testAStopLetsItGoAndSoDoesAPhraseWithNone() {
        for stops in [true, false] {
            var rig = Rig(bank: nil)
            let start = rig.play(scale, over: steady)
            rig.render(to: start + frames(1))
            let gone: Int
            if stops {
                var from: Int64 = 0
                rig.drone.update(renderer: rig.organ, render: 0) { drone, reach in
                    drone.release(from: reach.safe)
                    from = reach.safe
                }
                gone = Int(from) + frames(DroneSchedule.exitSeconds)
            } else {
                gone = rig.play(.note(NeckSpot(string: 3, fret: 7)), over: nil) + frames(DroneSchedule.exitSeconds)
            }
            rig.render(to: gone + frames(1))
            XCTAssertEqual(rig.held[gone - frames(DroneSchedule.exitSeconds) - 1], 1, accuracy: 1e-3)
            XCTAssertEqual(rig.held[(gone + 1)...].max(), 0, stops ? "a stop" : "a note alone")
        }
    }

    /// Stopped before it has come in, it never does.
    func testStoppedAtOnceItIsNeverHeard() {
        var rig = Rig(bank: nil)
        _ = rig.play(scale, over: steady)
        rig.drone.update(renderer: rig.organ, render: 0) { drone, reach in drone.release(from: reach.safe) }
        rig.render(to: frames(2))
        XCTAssertEqual(rig.held.max(), 0)
    }

    // MARK: - How loud

    /// The loudest 400 ms, as `DrumRenderTests` measures the band.
    private func loudest(_ samples: [Float]) -> Double {
        let squares = DrumRenderTests.kWeighted(samples, rate: Self.rate).map { $0 * $0 }
        let block = frames(0.4)
        var best = 0.0
        for start in stride(from: 0, through: squares.count - block, by: 882) {
            best = max(best, squares[start..<start + block].reduce(0, +) / Double(block))
        }
        return -0.691 + 10 * log10(best + 1e-20)
    }

    /// Under the notes, well clear of them, still there, and never near clipping: the seven on A, as the guide plays them,
    /// and one on each of the other roots the puzzle asks on.
    func testItSitsUnderTheScaleInEveryKey() throws {
        let bank = try XCTUnwrap(Self.shipped), guides = QuizGuideShapes.root
        let asked = ScaleSet.toHear.scales.map { (scale: $0, root: guides) }
            + WhichScaleQuestion.roots.filter { $0 != guides }.map { (scale: GuitarScale.dorian, root: $0) }
        XCTAssertEqual(asked.count, 18)
        for (scale, root) in asked {
            var rig = Rig(bank: bank)
            let start = rig.play(QuizSound.scaleOverADrone(scale, root: root), over: QuizGuitar.organ(holding: root))
            rig.render(to: start + frames(3.2))      // the last note is picked at 2.6 s
            let under = loudest(rig.played) - loudest(rig.held.map { $0 * QuizGuitar.droneLevel })
            let name = "\(scale.displayName) on \(root)"
            XCTAssertEqual(under, 8, accuracy: 1.5, "\(name): the organ is \(under) LU under the notes")
            let peak = rig.mix.map(abs).max() ?? 0
            XCTAssertLessThan(peak, 0.89, "\(name) peaks at \(20 * log10(peak)) dBFS")
        }
    }

    /// On the scale's first note or an octave under it, whatever the root: over the scale, it would cover it.
    func testItIsNeverOverTheScale() throws {
        for root in WhichScaleQuestion.roots {
            let first = try XCTUnwrap(QuizSound.scaleOverADrone(.major, root: root).picks.first)
            let note = try XCTUnwrap(GuitarPhrase.midi(first.spot))
            let organ = 69 + 12 * log2(QuizGuitar.organ(holding: root).targetFrequency / 440)
            XCTAssertEqual(organ, Double(note) - (organ < Double(note) - 1 ? 12 : 0), accuracy: 0.01, "on \(root)")
        }
    }

    /// The root alone, in the middle register: A3, and nothing between it and its octaves that Locrian's ♭5 could clash
    /// with.
    func testItHoldsTheRootAlone() {
        let organ = QuizGuitar.organ(holding: 9), samples = Array(organ.samples)
        XCTAssertEqual(organ.targetFrequency, 220, accuracy: 0.5)
        func strength(_ frequency: Double) -> Double {
            var real = 0.0, imaginary = 0.0
            for (index, sample) in samples.enumerated() {
                let angle = 2 * Double.pi * frequency * Double(index) / Self.rate
                real += Double(sample) * cos(angle)
                imaginary += Double(sample) * sin(angle)
            }
            return (real * real + imaginary * imaginary).squareRoot() / Double(samples.count)
        }
        XCTAssertGreaterThan(strength(220), 100 * strength(329.63), "there's a 5th in it")
    }
}
