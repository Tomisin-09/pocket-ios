import AVFoundation
import XCTest
@testable import Pocket

/// Decoding a recording the way the audition plays it (ADR 0327), through real files written in each
/// format the session might produce or the app might ship. Each starts its hit at a known sample, so
/// the onset read back says whether decoding moved it: the question AAC's encoder priming raises.
final class SampleFileLoaderTests: XCTestCase {

    private var scratch: URL!

    override func setUpWithError() throws {
        scratch = FileManager.default.temporaryDirectory.appending(path: "loader-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: scratch, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: scratch)
    }

    /// A decaying hit at full `peak` on its first sample, after `leading` seconds of silence.
    private func hit(rate: Double, leading: Double = 0, seconds: Double = 0.4) -> [Float] {
        // A loop with typed parts: as one `map` closure, Xcode 16's compiler timed out type-checking it.
        let silent = Int(leading * rate)
        let count = Int(seconds * rate)
        var samples = [Float](repeating: 0, count: count)
        for index in min(silent, count)..<count {
            let time = Double(index - silent) / rate
            let envelope = Float(exp(-time / 0.04))
            let phase: Double = 2 * Double.pi * 180 * time + Double.pi / 2
            samples[index] = 0.5 * envelope * Float(sin(phase))
        }
        return samples
    }

    private func write(_ samples: [Float], rate: Double, channels: AVAudioChannelCount = 1, name: String,
                       settings: [String: Any]) throws -> URL {
        let url = scratch.appending(path: name)
        let format = try XCTUnwrap(AVAudioFormat(standardFormatWithSampleRate: rate, channels: channels))
        let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count)))
        buffer.frameLength = AVAudioFrameCount(samples.count)
        for channel in 0..<Int(channels) {
            let data = try XCTUnwrap(buffer.floatChannelData?[channel])
            for (index, sample) in samples.enumerated() { data[index] = sample }
        }
        let file = try AVAudioFile(forWriting: url, settings: settings)
        try file.write(from: buffer)
        return url
    }

    private func pcm(rate: Double, channels: Int = 1, bits: Int = 16) -> [String: Any] {
        [AVFormatIDKey: Int(kAudioFormatLinearPCM), AVSampleRateKey: rate, AVNumberOfChannelsKey: channels,
         AVLinearPCMBitDepthKey: bits, AVLinearPCMIsFloatKey: false, AVLinearPCMIsBigEndianKey: false]
    }

    private func onset(_ loaded: SampleFileLoader.Loaded) throws -> Double {
        try XCTUnwrap(SampleAnalysis.measure(loaded.samples, sampleRate: SampleFileLoader.sampleRate).onset)
    }

    // MARK: - The brief's format

    func testABriefWAVLoadsSampleForSampleAndKeepsItsLeadSilence() throws {
        let samples = hit(rate: 44_100, leading: 0.05)
        let loaded = try SampleFileLoader.load(try write(samples, rate: 44_100, name: "snare_m_1.wav",
                                                         settings: pcm(rate: 44_100)))
        XCTAssertEqual(loaded.samples.count, samples.count)
        XCTAssertEqual(try onset(loaded), 0.05, accuracy: 0.5 / 44_100, "nothing trimmed, nothing added")
        XCTAssertEqual(loaded.source.summary, "WAV · 44.1 kHz · 16-bit · mono")
        XCTAssertEqual(loaded.source.briefMismatches, [])
    }

    // MARK: - Other formats

    /// Resampled to 44.1 kHz and folded to mono, the hit still starts on its first sample.
    func testA48KilohertzStereo24BitWAVIsConvertedWithoutMovingTheHit() throws {
        let samples = hit(rate: 48_000, seconds: 3)        // a crash's length: all of it comes through
        let loaded = try SampleFileLoader.load(try write(samples, rate: 48_000, channels: 2, name: "crash_m_1.wav",
                                                         settings: pcm(rate: 48_000, channels: 2, bits: 24)))
        XCTAssertEqual(Double(loaded.samples.count), 3 * 44_100, accuracy: 64)
        XCTAssertLessThan(try onset(loaded), 0.0005)
        XCTAssertEqual(loaded.source.briefMismatches, ["24-bit", "48 kHz", "stereo"])
        let peak = loaded.samples.map(abs).max() ?? 0
        // Not 1.0: two equal channels fold to the level of one. The few percent over 0.5 is the
        // resampler's ringing on a hit that starts at full level from nothing.
        XCTAssertEqual(peak, 0.5, accuracy: 0.05, "two equal channels fold to the same level, not double")
    }

    /// The question the proposed ship format raised: AAC's encoder adds silence at the start of the
    /// stream. Decoded by `AVAudioFile`, a hit on its first sample still has to start within the
    /// limit a hit is heard as on the beat.
    func testAnAACHitStillLandsOnTheBeatOnceDecoded() throws {
        let settings: [String: Any] = [AVFormatIDKey: Int(kAudioFormatMPEG4AAC), AVSampleRateKey: 44_100.0,
                                       AVNumberOfChannelsKey: 1, AVEncoderBitRateKey: 128_000]
        let loaded = try SampleFileLoader.load(try write(hit(rate: 44_100), rate: 44_100, name: "hat_closed_m_1.m4a",
                                                         settings: settings))
        XCTAssertEqual(loaded.source.codec, .aac)
        XCTAssertEqual(loaded.source.container, "M4A")
        XCTAssertLessThan(try onset(loaded), SampleAnalysis.lateOnset)
    }

    func testAnAppleLosslessHitDecodesToTheSameSamples() throws {
        let samples = hit(rate: 44_100)
        let settings: [String: Any] = [AVFormatIDKey: Int(kAudioFormatAppleLossless), AVSampleRateKey: 44_100.0,
                                       AVNumberOfChannelsKey: 1, AVEncoderBitDepthHintKey: 16]
        let loaded = try SampleFileLoader.load(try write(samples, rate: 44_100, name: "hat_closed_m_1.caf",
                                                         settings: settings))
        XCTAssertEqual(loaded.source.codec, .alac)
        XCTAssertEqual(loaded.samples.count, samples.count)
        XCTAssertEqual(try onset(loaded), 0)
        let worst = zip(loaded.samples, samples).map { abs($0 - $1) }.max() ?? 1
        XCTAssertLessThan(worst, 1.0 / 16_384, "lossless, to the 16 bits it was written at")
    }

    func testAFileThatIsNotAudioThrows() throws {
        let url = scratch.appending(path: "notes.wav")
        try Data("not audio".utf8).write(to: url)
        XCTAssertThrowsError(try SampleFileLoader.load(url))
    }
}
