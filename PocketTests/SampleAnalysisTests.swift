import XCTest
@testable import Pocket

/// What the audition path measures in a recording (ADR 0327), against signals whose right answer is
/// known: a hit placed at an exact sample, a level set in decibels, a tone at a set frequency. A real
/// recording can't test a measurement, because nobody knows its true answer.
final class SampleAnalysisTests: XCTestCase {

    private let rate = 44_100.0

    /// A decaying burst, starting at full `peak` on its first sample: a hit with an instant attack.
    private func hit(peak: Float = 0.5, seconds: Double = 0.3, decay: Double = 0.05) -> [Float] {
        (0..<Int(seconds * rate)).map { index in
            let time = Double(index) / rate
            let sign: Float = index % 2 == 0 ? 1 : -1
            return peak * sign * Float(exp(-time / decay))
        }
    }

    /// Six partials of `frequency`, decaying like a plucked string, at `peak`. Three seconds rings the
    /// fundamental down past −60 dB, so the file doesn't end while still sounding.
    private func tone(_ frequency: Double, peak: Float = 0.5, seconds: Double = 3) -> [Float] {
        let raw = (0..<Int(seconds * rate)).map { index -> Double in
            let time = Double(index) / rate
            var sum = 0.0
            for partial in 1...6 {
                let number = Double(partial)
                let phase: Double = 2 * Double.pi * frequency * number * time
                let decay: Double = exp(-time * (1.5 + number))
                sum += sin(phase) / number * decay
            }
            return sum
        }
        let top = raw.map(abs).max() ?? 1
        return raw.map { Float($0 / top) * peak }
    }

    private func silence(_ seconds: Double) -> [Float] { Array(repeating: 0, count: Int(seconds * rate)) }

    // MARK: - Onset

    func testAHitOnItsFirstSampleStartsAtZero() throws {
        let analysis = SampleAnalysis.measure(hit(), sampleRate: rate)
        XCTAssertEqual(try XCTUnwrap(analysis.onset), 0)
        XCTAssertEqual(analysis.checks(expectsPitch: false), [])
    }

    func testFiftyMillisecondsOfSilenceIsReportedAsFiftyMilliseconds() throws {
        let samples = silence(0.05) + hit()
        let analysis = SampleAnalysis.measure(samples, sampleRate: rate)
        XCTAssertEqual(try XCTUnwrap(analysis.onset), 0.05, accuracy: 0.5 / rate)
        let check = try XCTUnwrap(analysis.checks(expectsPitch: false).first)
        guard case .startsLate(let milliseconds) = check else { return XCTFail("\(check)") }
        XCTAssertEqual(milliseconds, 50, accuracy: 0.001)
    }

    /// A quiet room's hiss before the hit isn't the hit, even on a soft take.
    func testANoiseFloorBeforeASoftHitIsNotItsOnset() throws {
        let noise: [Float] = (0..<Int(0.02 * rate)).map { $0 % 2 == 0 ? 0.0005 : -0.0005 }   // −66 dBFS
        let analysis = SampleAnalysis.measure(noise + hit(peak: 0.03), sampleRate: rate)       // −30 dBFS
        XCTAssertEqual(try XCTUnwrap(analysis.onset), 0.02, accuracy: 0.5 / rate)
    }

    /// Lead silence up to the limit is a hit on the beat; past it, a hit late.
    func testLeadSilenceIsFlaggedOnlyPastFiveMilliseconds() {
        let onTime = SampleAnalysis.measure(silence(0.004) + hit(), sampleRate: rate)
        XCTAssertEqual(onTime.checks(expectsPitch: false), [])
        let late = SampleAnalysis.measure(silence(0.006) + hit(), sampleRate: rate)
        XCTAssertEqual(late.checks(expectsPitch: false).count, 1)
    }

    // MARK: - Level

    func testPeakAndLoudnessAreInDecibelsBelowFullScale() {
        let analysis = SampleAnalysis.measure(hit(peak: 0.5), sampleRate: rate)
        XCTAssertEqual(analysis.peakDecibels, -6.02, accuracy: 0.01)
        XCTAssertLessThan(analysis.loudnessDecibels, analysis.peakDecibels)
        let soft = SampleAnalysis.measure(hit(peak: 0.05), sampleRate: rate)
        XCTAssertEqual(analysis.loudnessDecibels - soft.loudnessDecibels, 20, accuracy: 0.01,
                       "ten times the amplitude is twenty decibels")
    }

    func testThreeSamplesAtFullScaleAreClippedAndTwoAreNot() {
        var samples = hit(peak: 0.9)
        samples[10] = 1
        samples[11] = -1
        XCTAssertEqual(SampleAnalysis.measure(samples, sampleRate: rate).checks(expectsPitch: false), [])
        samples[12] = 1
        XCTAssertEqual(SampleAnalysis.measure(samples, sampleRate: rate).checks(expectsPitch: false),
                       [.clipped(samples: 3)])
    }

    func testASilentFileMeasuresNothingAndSaysSo() {
        let analysis = SampleAnalysis.measure(silence(0.5), sampleRate: rate)
        XCTAssertNil(analysis.onset)
        XCTAssertNil(analysis.ring)
        XCTAssertEqual(analysis.checks(expectsPitch: true), [.silent])
        XCTAssertEqual(SampleAnalysis.measure([], sampleRate: rate).checks(expectsPitch: false), [.silent])
    }

    // MARK: - Length

    /// A 50 ms decay falls 60 dB in about 345 ms (60 dB is a factor of 1000; e^(−t/0.05) = 0.001).
    func testRingIsHowLongTheSoundStaysWithinSixtyDecibelsOfItsPeak() throws {
        let analysis = SampleAnalysis.measure(silence(0.1) + hit(seconds: 1, decay: 0.05) + silence(0.5),
                                              sampleRate: rate)
        XCTAssertEqual(analysis.duration, 1.6, accuracy: 0.001)
        XCTAssertEqual(try XCTUnwrap(analysis.ring), 0.345, accuracy: SampleAnalysis.block)
    }

    func testAFileCutWhileStillSoundingEndsAbruptly() throws {
        let cut = SampleAnalysis.measure(hit(seconds: 0.1, decay: 0.2), sampleRate: rate)
        let check = try XCTUnwrap(cut.checks(expectsPitch: false).first)
        guard case .endsAbruptly(let level) = check else { return XCTFail("\(check)") }
        XCTAssertGreaterThan(level, SampleAnalysis.abruptTail)
        let faded = SampleAnalysis.measure(hit(seconds: 1, decay: 0.05), sampleRate: rate)
        XCTAssertEqual(faded.checks(expectsPitch: false), [])
    }

    // MARK: - Pitch

    func testANoteInTuneReadsWithinACentOfItsName() throws {
        let analysis = SampleAnalysis.measure(tone(196.0), sampleRate: rate, expectedFrequency: 196.0)
        XCTAssertEqual(try XCTUnwrap(analysis.pitch), 196.0, accuracy: 0.12)
        XCTAssertEqual(try XCTUnwrap(analysis.cents), 0, accuracy: 1)
        XCTAssertEqual(analysis.checks(expectsPitch: true), [])
    }

    func testANoteFifteenCentsSharpIsOutOfTune() throws {
        let sharp = 329.63 * pow(2, 15.0 / 1200)
        let analysis = SampleAnalysis.measure(tone(sharp), sampleRate: rate, expectedFrequency: 329.63)
        XCTAssertEqual(try XCTUnwrap(analysis.cents), 15, accuracy: 1)
        let check = try XCTUnwrap(analysis.checks(expectsPitch: true).first)
        guard case .outOfTune(let cents) = check else { return XCTFail("\(check)") }
        XCTAssertEqual(cents, 15, accuracy: 1)
    }

    /// The low E is where a pitch reading struggles most: its period is longest and its harmonics
    /// strongest.
    func testTheLowEReadsAsItself() throws {
        let analysis = SampleAnalysis.measure(tone(82.41), sampleRate: rate, expectedFrequency: 82.41)
        XCTAssertEqual(try XCTUnwrap(analysis.cents), 0, accuracy: 2)
    }

    func testANoteTooShortToReadSaysItFoundNoPitch() {
        let analysis = SampleAnalysis.measure(tone(196.0, seconds: 0.3), sampleRate: rate, expectedFrequency: 196.0)
        XCTAssertNil(analysis.pitch)
        XCTAssertEqual(analysis.checks(expectsPitch: true).last, .pitchNotFound)
    }

    func testADrumIsNotAskedForAPitch() {
        let analysis = SampleAnalysis.measure(hit(), sampleRate: rate)
        XCTAssertNil(analysis.pitch)
        XCTAssertFalse(analysis.checks(expectsPitch: false).contains(.pitchNotFound))
    }
}
