#if DEBUG
import Foundation

/// How a recording was delivered, read off the file before it is decoded (ADR 0327), set against
/// what the recording brief asks for: WAV, 44.1 kHz, 16-bit, mono.
///
/// Pure: the loader reads the values off `AVAudioFile` and hands them here, so the comparison and the
/// wording are unit-tested without a file.
struct SampleSourceFormat: Equatable, Sendable {

    enum Codec: Equatable, Sendable {
        /// Uncompressed, at this many bits.
        case pcm(bits: Int)
        case aac
        case alac
        case other(String)

        var label: String {
            switch self {
            case .pcm(let bits): "\(bits)-bit"
            case .aac: "AAC"
            case .alac: "Apple Lossless"
            case .other(let name): name
            }
        }
    }

    /// The file's extension, upper-cased: *WAV*, *M4A*, *CAF*.
    let container: String
    let codec: Codec
    let sampleRate: Double
    let channels: Int

    static let briefSampleRate = 44_100.0

    /// *WAV · 44.1 kHz · 16-bit · mono*.
    var summary: String {
        [container, Self.rateLabel(sampleRate), codec.label, channelLabel].joined(separator: " · ")
    }

    /// The ways this differs from the brief's delivery format, worded as they'd be fixed:
    /// *48 kHz*, *24-bit*, *stereo*, *AAC*. Empty when it is exactly what the brief asks for.
    var briefMismatches: [String] {
        var found: [String] = []
        if container != "WAV" { found.append(container) }
        switch codec {
        case .pcm(let bits) where bits != 16: found.append("\(bits)-bit")
        case .pcm: break
        default: found.append(codec.label)
        }
        if abs(sampleRate - Self.briefSampleRate) > 0.5 { found.append(Self.rateLabel(sampleRate)) }
        if channels != 1 { found.append(channelLabel) }
        return found
    }

    private var channelLabel: String {
        switch channels {
        case 1: "mono"
        case 2: "stereo"
        default: "\(channels) channels"
        }
    }

    static func rateLabel(_ rate: Double) -> String {
        let kilohertz = rate / 1000
        let rounded = (kilohertz * 10).rounded() / 10
        let text = rounded == rounded.rounded() ? String(Int(rounded)) : String(format: "%.1f", rounded)
        return "\(text) kHz"
    }
}
#endif
