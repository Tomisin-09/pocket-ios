#if DEBUG
import AVFoundation

/// Reads a recording into what `SampleVoice` plays (ADR 0327): mono samples at 44.1 kHz, decoded by
/// `AVAudioFile` the way any bundled sound would be, and the file's own format alongside.
///
/// Nothing is trimmed, normalised or nudged. The audition's measurements are taken on exactly these
/// samples, so a delay the decoder adds (an AAC file's encoder priming, a resampler's latency) shows
/// up in the numbers and is heard against the click, rather than being hidden by a fix nobody chose.
enum SampleFileLoader {

    static let sampleRate = 44_100.0

    struct Loaded: Sendable {
        let samples: [Float]
        let source: SampleSourceFormat
    }

    enum Failure: LocalizedError {
        case unreadable(String)

        var errorDescription: String? {
            switch self {
            case .unreadable(let reason): reason
            }
        }
    }

    static func load(_ url: URL) throws -> Loaded {
        let file = try AVAudioFile(forReading: url)
        let source = sourceFormat(of: file, url: url)
        let format = file.processingFormat
        let frames = AVAudioFrameCount(max(0, file.length))
        guard frames > 0, let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames) else {
            throw Failure.unreadable("The file has no audio.")
        }
        try file.read(into: buffer)
        let mono = downmix(buffer)
        return Loaded(samples: try resample(mono, from: format.sampleRate), source: source)
    }

    // MARK: - Format

    private static func sourceFormat(of file: AVAudioFile, url: URL) -> SampleSourceFormat {
        let description = file.fileFormat.streamDescription.pointee
        let codec: SampleSourceFormat.Codec
        switch description.mFormatID {
        case kAudioFormatLinearPCM: codec = .pcm(bits: Int(description.mBitsPerChannel))
        case kAudioFormatMPEG4AAC: codec = .aac
        case kAudioFormatAppleLossless: codec = .alac
        default: codec = .other(fourCharacterCode(description.mFormatID))
        }
        return SampleSourceFormat(container: url.pathExtension.uppercased(), codec: codec,
                                  sampleRate: file.fileFormat.sampleRate,
                                  channels: Int(file.fileFormat.channelCount))
    }

    private static func fourCharacterCode(_ code: AudioFormatID) -> String {
        let bytes = [24, 16, 8, 0].map { UInt8((code >> UInt32($0)) & 0xFF) }
        return String(bytes: bytes, encoding: .ascii)?.trimmingCharacters(in: .whitespaces) ?? "\(code)"
    }

    // MARK: - Conversion

    /// The channels averaged, so a stereo file plays at the level it was recorded at in each.
    private static func downmix(_ buffer: AVAudioPCMBuffer) -> [Float] {
        let frames = Int(buffer.frameLength)
        let channels = Int(buffer.format.channelCount)
        guard let data = buffer.floatChannelData, channels > 0 else { return [] }
        if channels == 1 { return Array(UnsafeBufferPointer(start: data[0], count: frames)) }
        var mono = [Float](repeating: 0, count: frames)
        for channel in 0..<channels {
            let samples = data[channel]
            for frame in 0..<frames { mono[frame] += samples[frame] }
        }
        let scale = 1 / Float(channels)
        return mono.map { $0 * scale }
    }

    /// Mono samples at `rate`, converted to `sampleRate` with the converter primed, so the conversion
    /// starts the sound where the file does.
    static func resample(_ samples: [Float], from rate: Double) throws -> [Float] {
        guard abs(rate - sampleRate) > 0.5, !samples.isEmpty else { return samples }
        guard let input = SampleVoice.buffer(from: samples, sampleRate: rate),
              let outputFormat = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1),
              let converter = AVAudioConverter(from: input.format, to: outputFormat) else {
            throw Failure.unreadable("Couldn't convert from \(SampleSourceFormat.rateLabel(rate)).")
        }
        converter.sampleRateConverterQuality = AVAudioQuality.max.rawValue
        let capacity = AVAudioFrameCount((Double(samples.count) * sampleRate / rate).rounded(.up)) + 1_024
        guard let output = AVAudioPCMBuffer(pcmFormat: outputFormat, frameCapacity: capacity) else {
            throw Failure.unreadable("Couldn't convert from \(SampleSourceFormat.rateLabel(rate)).")
        }
        let feed = InputFeed(input)
        var error: NSError?
        let status = converter.convert(to: output, error: &error) { _, outStatus in
            feed.next(outStatus)
        }
        if status == .error {
            throw Failure.unreadable(error?.localizedDescription ?? "Couldn't convert the sample rate.")
        }
        guard let channel = output.floatChannelData?[0] else { return [] }
        return Array(UnsafeBufferPointer(start: channel, count: Int(output.frameLength)))
    }

    /// Hands the converter the whole input once, then says it has ended. A class, because the
    /// converter's input block is escaping and may be called more than once.
    private final class InputFeed: @unchecked Sendable {
        private var buffer: AVAudioPCMBuffer?
        init(_ buffer: AVAudioPCMBuffer) { self.buffer = buffer }

        func next(_ status: UnsafeMutablePointer<AVAudioConverterInputStatus>) -> AVAudioBuffer? {
            guard let buffer else {
                status.pointee = .endOfStream
                return nil
            }
            self.buffer = nil
            status.pointee = .haveData
            return buffer
        }
    }
}
#endif
