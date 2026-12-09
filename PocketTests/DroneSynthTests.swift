import XCTest
@testable import Pocket

/// The synthesised drone (ADR 0352): in tune, a loop with no seam, a fifth that is an exact 3:2, and the
/// same loudness whatever the sound or voicing. Pure, so every claim is checked on the samples.
final class DroneSynthTests: XCTestCase {

    private let rate = 44_100.0

    /// The amplitude of the component making exactly `cycles` cycles over `samples`: one bin of a DFT.
    private func amplitude(_ samples: [Float], cycles: Int) -> Double {
        var real = 0.0
        var imaginary = 0.0
        let count = Double(samples.count)
        for (index, sample) in samples.enumerated() {
            let phase = 2 * Double.pi * Double(cycles) * Double(index) / count
            real += Double(sample) * cos(phase)
            imaginary -= Double(sample) * sin(phase)
        }
        return 2 * (real * real + imaginary * imaginary).squareRoot() / count
    }

    private func rms(_ samples: [Float]) -> Double {
        (samples.reduce(0) { $0 + Double($1) * Double($1) } / Double(samples.count)).squareRoot()
    }

    // MARK: - Pitch

    func testPitchesAreEqualTemperedAtA440() {
        XCTAssertEqual(DroneSynth.frequency(pitchClass: 9, octave: 4), 440, accuracy: 1e-9)
        XCTAssertEqual(DroneSynth.frequency(pitchClass: 9, octave: 2), 110, accuracy: 1e-9)
        XCTAssertEqual(DroneSynth.frequency(pitchClass: 4, octave: 2), 82.4069, accuracy: 1e-4, "the guitar's low E")
        XCTAssertEqual(DroneSynth.frequency(pitchClass: 0, octave: 3), 130.8128, accuracy: 1e-4)
        XCTAssertEqual(DroneSynth.frequency(pitchClass: -3, octave: 2), 110, accuracy: 1e-9, "a pitch class wraps")
    }

    func testEveryKeyInBothRegistersIsWithinAHundredthOfACentOnAnEvenNumberOfCycles() {
        for register in DroneRegister.allCases {
            for pitchClass in 0..<12 {
                let target = DroneSynth.frequency(pitchClass: pitchClass, octave: register.octave)
                let (frames, cycles) = DroneSynth.fit(frequency: target, sampleRate: rate)
                let played = Double(cycles) * rate / Double(frames)
                XCTAssertEqual(cycles % 2, 0, "pitch class \(pitchClass): an even root makes a whole fifth")
                XCTAssertLessThan(abs(1_200 * log2(played / target)), 0.01, "pitch class \(pitchClass), \(register)")
                XCTAssertEqual(Double(frames) / rate, DroneSynth.nominalSeconds, accuracy: 0.11)
            }
        }
    }

    func testAPitchReadsAsItsNoteOnTheTunersDetector() throws {
        for (pitchClass, frequency) in [(9, 110.0), (4, 82.4069)] {
            let loop = DroneSynth.loop(pitchClass: pitchClass, register: .low, voicing: .root, sound: .organ,
                                       sampleRate: rate)
            let window = Array(loop.samples[44_100..<(44_100 + 4_096)])
            let heard = try XCTUnwrap(PitchDetector().detect(window, sampleRate: rate))
            XCTAssertLessThan(abs(1_200 * log2(heard / frequency)), 2, "heard \(heard) Hz for \(frequency)")
            XCTAssertLessThan(abs(loop.cents), 0.01)
        }
    }

    // MARK: - The loop

    func testEverySoundAndVoicingJoinsWithoutASeam() {
        // A short loop keeps this quick; the arithmetic is the same at any length.
        for sound in DroneSound.allCases {
            for voicing in DroneVoicing.allCases {
                let recipe = DroneSynth.Recipe(sound: sound, voicing: voicing, rootCycles: 20, loopFrames: 4_000,
                                               sampleRate: rate)
                let samples = DroneSynth.render(recipe, count: 4_500)
                XCTAssertEqual(Array(samples[4_000...]), Array(samples[..<500]),
                               "\(sound) \(voicing): the frame after the loop's last is its first")
            }
        }
    }

    func testAFullLengthLoopJoinsWithoutASeam() {
        let target = DroneSynth.frequency(pitchClass: 9, octave: 2)
        let (frames, cycles) = DroneSynth.fit(frequency: target, sampleRate: rate)
        let recipe = DroneSynth.Recipe(sound: .pad, voicing: .rootFifthOctave, rootCycles: cycles, loopFrames: frames,
                                       sampleRate: rate)
        let samples = DroneSynth.render(recipe, count: frames + 64)
        XCTAssertEqual(Array(samples[frames...]), Array(samples[..<64]))
    }

    func testTheFifthIsAnExactThreeToTwoWithNothingLeakingEitherSide() {
        let loop = DroneSynth.loop(pitchClass: 9, register: .low, voicing: .rootFifth, sound: .organ, sampleRate: rate)
        let fifth = loop.rootCycles * 3 / 2
        XCTAssertEqual(fifth * 2, loop.rootCycles * 3, "the fifth's cycles are exactly 3/2 of the root's")
        let heard = amplitude(loop.samples, cycles: fifth)
        XCTAssertGreaterThan(heard, 0.01)
        // A tempered fifth (2^(7/12) of the root) falls between two bins and spills into both.
        XCTAssertLessThan(amplitude(loop.samples, cycles: fifth - 1), heard * 1e-4)
        XCTAssertLessThan(amplitude(loop.samples, cycles: fifth + 1), heard * 1e-4)
    }

    func testTheOctaveIsTheOneAbove() {
        let tones = DroneVoicing.rootFifthOctave.tones
        XCTAssertEqual(tones.map { $0.numerator }, [1, 3, 2])
        XCTAssertEqual(tones.map { $0.denominator }, [1, 2, 1])
        XCTAssertEqual(DroneVoicing.root.tones.count, 1)
        XCTAssertEqual(DroneVoicing.rootFifth.tones.count, 2)
    }

    func testADetunedCopyMovesAtLeastOneWholeCycle() {
        XCTAssertEqual(DroneSynth.detuned(660, cents: 0), 660)
        XCTAssertEqual(DroneSynth.detuned(660, cents: 8), 663)
        XCTAssertEqual(DroneSynth.detuned(660, cents: -8), 657)
        XCTAssertEqual(DroneSynth.detuned(20, cents: 8), 21, "too few cycles to move by rounding still moves one")
        XCTAssertEqual(DroneSynth.detuned(20, cents: -8), 19)
    }

    func testNoHarmonicIsWrittenAtOrAboveTheHighestPartial() {
        // 3 kHz: its 3rd harmonic (9 kHz) is in, its 4th (12 kHz) is not.
        let table = Array(DroneSynth.wavetable(sound: .reed, frequency: 3_000, sampleRate: rate).dropLast())
            .map(Float.init)
        XCTAssertGreaterThan(amplitude(table, cycles: 3), 0.01)
        XCTAssertLessThan(amplitude(table, cycles: 4), 1e-9)
    }

    // MARK: - Loudness

    func testEverySoundComesToTheSameLoudnessUnderTheCeiling() {
        // A2 for each sound, and the loop whose peak stands highest above its loudness of all 216 (the
        // pad's F2 with the octave, 4.4 times), which still mustn't be held down by the ceiling.
        let loops = DroneSound.allCases.map { ($0, 9) } + [(DroneSound.pad, 5)]
        for (sound, pitchClass) in loops {
            let loop = DroneSynth.loop(pitchClass: pitchClass, register: .low, voicing: .rootFifthOctave,
                                       sound: sound, sampleRate: rate)
            let peak = loop.samples.map { abs(Double($0)) }.max() ?? 0
            XCTAssertLessThanOrEqual(peak, DroneSynth.peakCeiling + 1e-6, "\(sound) \(pitchClass)")
            XCTAssertEqual(rms(loop.samples), DroneSynth.targetRMS, accuracy: 0.0005, "\(sound) \(pitchClass)")
        }
    }

    func testTheCeilingIsWhatTheLoudestClickLeaves() {
        XCTAssertEqual(DroneSynth.peakCeiling + ClickTimbre.loudestPeakAmplitude, 1, accuracy: 1e-12)
    }

    func testNormalisingBringsASineToTheTargetAndASpikeToTheCeiling() {
        var sine = (0..<4_410).map { Float(sin(2 * Double.pi * 10 * Double($0) / 4_410)) }
        DroneSynth.normalise(&sine)
        XCTAssertEqual(rms(sine), DroneSynth.targetRMS, accuracy: 1e-4)

        var spike = [Float](repeating: 0.01, count: 1_000)
        spike[500] = 1
        DroneSynth.normalise(&spike)
        XCTAssertEqual(Double(spike[500]), DroneSynth.peakCeiling, accuracy: 1e-6, "the peak stops at the ceiling")
        XCTAssertLessThan(rms(spike), DroneSynth.targetRMS)

        var silence = [Float](repeating: 0, count: 10)
        DroneSynth.normalise(&silence)
        XCTAssertEqual(silence, [Float](repeating: 0, count: 10))
    }
}
