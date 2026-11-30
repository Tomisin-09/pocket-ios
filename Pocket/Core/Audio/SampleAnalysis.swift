#if DEBUG
import Foundation

/// What the audition path measures in a recording (ADR 0327), from its samples as they will play:
/// mono, at the voice's rate, after decoding. Pure, so every threshold is unit-tested against a signal
/// whose right answer is known.
///
/// Each number answers a question the recording brief raises:
/// - **onset**: is the file trimmed tight to the attack? Silence before it is a hit that lands late.
/// - **peak** and **loudness**: are the soft, medium and hard takes apart, and is anything clipped?
/// - **ring**: how long does it sound, which is what trimming a held note would cut.
/// - **tail**: does the file fade out or stop while still sounding, which is a click at its end?
/// - **pitch**: is a note in tune with the name it carries?
///
/// It measures and says what it found. It never grades a performance (ADR 0070): these are checks on
/// a file, the way a level meter is.
struct SampleAnalysis: Equatable, Sendable {

    /// Where the attack starts: the first sample within `onsetBelowPeak` decibels of the file's peak.
    /// An attack rises from nothing to its peak in a millisecond or two, so the exact threshold moves
    /// the answer by far less than an ear can hear, while staying above a quiet room's noise.
    static let onsetBelowPeak = 24.0
    /// The window after the onset that `loudness` is the RMS of: the body of a hit.
    static let loudnessWindow = 0.05
    /// How far under the peak a sound has to fall to have stopped ringing.
    static let ringBelowPeak = 60.0
    /// The block the ring and the tail are read in.
    static let block = 0.01
    /// A sample this close to full scale counts as clipped.
    static let clipLevel: Float = 0.999
    /// The quietest peak treated as sound. Below it the file is silent and nothing else is measured.
    static let silenceDecibels = -90.0

    /// Seconds.
    let duration: Double
    /// Seconds of silence before the attack, or `nil` for a silent file.
    let onset: Double?
    /// dBFS.
    let peakDecibels: Double
    /// dBFS, the RMS of the `loudnessWindow` from the onset.
    let loudnessDecibels: Double
    /// Seconds from the onset until the sound last sits within `ringBelowPeak` of the peak.
    let ring: Double?
    /// The last `block`'s peak, in decibels relative to the file's peak.
    let tailDecibels: Double
    /// Samples at or above `clipLevel`.
    let clippedSamples: Int
    /// The measured fundamental, for a file named as a note.
    let pitch: Double?
    /// How far `pitch` sits from the note's name, in cents.
    let cents: Double?

    /// Measure `samples` at `sampleRate`. `expectedFrequency` is the note the file is named as, if any:
    /// the pitch search is held to a few semitones either side of it, so a strong harmonic can't be
    /// read as the note an octave up.
    static func measure(_ samples: [Float], sampleRate: Double, expectedFrequency: Double? = nil) -> SampleAnalysis {
        let duration = sampleRate > 0 ? Double(samples.count) / sampleRate : 0
        let peak = samples.reduce(Float(0)) { max($0, abs($1)) }
        let peakDecibels = decibels(Double(peak))
        let clipped = samples.reduce(0) { $0 + (abs($1) >= clipLevel ? 1 : 0) }
        guard sampleRate > 0, peakDecibels > silenceDecibels else {
            return SampleAnalysis(duration: duration, onset: nil, peakDecibels: peakDecibels,
                                  loudnessDecibels: peakDecibels, ring: nil, tailDecibels: 0,
                                  clippedSamples: clipped, pitch: nil, cents: nil)
        }
        let threshold = peak * Float(amplitude(-onsetBelowPeak))
        let onsetIndex = samples.firstIndex { abs($0) >= threshold } ?? 0
        let blockFrames = max(1, Int((block * sampleRate).rounded()))
        var pitch: Double?
        var cents: Double?
        if let expectedFrequency,
           let found = measurePitch(samples, from: onsetIndex, sampleRate: sampleRate, near: expectedFrequency) {
            pitch = found
            cents = 1200 * log2(found / expectedFrequency)
        }
        return SampleAnalysis(
            duration: duration,
            onset: Double(onsetIndex) / sampleRate,
            peakDecibels: peakDecibels,
            loudnessDecibels: rmsDecibels(samples, from: onsetIndex,
                                          count: Int(loudnessWindow * sampleRate)),
            ring: ringLength(samples, onsetIndex: onsetIndex, peak: peak, blockFrames: blockFrames,
                             sampleRate: sampleRate),
            tailDecibels: tail(samples, peak: peak, blockFrames: blockFrames),
            clippedSamples: clipped,
            pitch: pitch,
            cents: cents)
    }

    // MARK: - Checks

    /// What's worth a second look, in the order a row lists them.
    enum Check: Equatable, Sendable {
        case silent
        case startsLate(milliseconds: Double)
        case clipped(samples: Int)
        case endsAbruptly(decibels: Double)
        case outOfTune(cents: Double)
        case pitchNotFound
    }

    /// Lead silence past this is heard as a hit dragging behind the click.
    static let lateOnset = 0.005
    /// A last block louder than this, relative to the peak, ends in a click.
    static let abruptTail = -40.0
    /// The brief asks for clipping to be avoided; a stray sample or two at full scale is not clipping.
    static let clippedRun = 3
    /// The brief asks for tuning to A = 440 twice a session; past this a note is out.
    static let tuningTolerance = 10.0

    func checks(expectsPitch: Bool) -> [Check] {
        guard let onset else { return [.silent] }
        var found: [Check] = []
        if onset > Self.lateOnset { found.append(.startsLate(milliseconds: onset * 1000)) }
        if clippedSamples >= Self.clippedRun { found.append(.clipped(samples: clippedSamples)) }
        if tailDecibels > Self.abruptTail { found.append(.endsAbruptly(decibels: tailDecibels)) }
        if expectsPitch {
            if let cents {
                if abs(cents) > Self.tuningTolerance { found.append(.outOfTune(cents: cents)) }
            } else {
                found.append(.pitchNotFound)
            }
        }
        return found
    }

    // MARK: - Measures

    static func decibels(_ amplitude: Double) -> Double {
        amplitude > 0 ? 20 * log10(amplitude) : -.infinity
    }

    static func amplitude(_ decibels: Double) -> Double { pow(10, decibels / 20) }

    private static func rmsDecibels(_ samples: [Float], from start: Int, count: Int) -> Double {
        let end = min(samples.count, start + max(1, count))
        guard end > start else { return -.infinity }
        var sum = 0.0
        for index in start..<end { sum += Double(samples[index]) * Double(samples[index]) }
        return decibels((sum / Double(end - start)).squareRoot())
    }

    /// From the onset to the end of the last block whose peak is within `ringBelowPeak` of the file's.
    private static func ringLength(_ samples: [Float], onsetIndex: Int, peak: Float, blockFrames: Int,
                                   sampleRate: Double) -> Double {
        let floor = peak * Float(amplitude(-ringBelowPeak))
        var lastLoud = onsetIndex
        var start = onsetIndex
        while start < samples.count {
            let end = min(samples.count, start + blockFrames)
            if samples[start..<end].contains(where: { abs($0) >= floor }) { lastLoud = end }
            start = end
        }
        return Double(lastLoud - onsetIndex) / sampleRate
    }

    private static func tail(_ samples: [Float], peak: Float, blockFrames: Int) -> Double {
        let last = samples.suffix(blockFrames).reduce(Float(0)) { max($0, abs($1)) }
        return decibels(Double(last)) - decibels(Double(peak))
    }

    /// The fundamental a quarter of a second in, once a plucked string's sharp attack has settled,
    /// over about 190 ms. `nil` when the file is too short or the reading isn't clear.
    private static func measurePitch(_ samples: [Float], from onsetIndex: Int, sampleRate: Double,
                                     near expected: Double) -> Double? {
        let start = onsetIndex + Int(0.25 * sampleRate)
        let length = 8_192
        guard start + length <= samples.count else { return nil }
        var detector = PitchDetector()
        detector.minFrequency = expected * pow(2, -4.0 / 12)
        detector.maxFrequency = expected * pow(2, 4.0 / 12)
        detector.silenceThreshold = 0.0005
        return detector.detect(Array(samples[start..<(start + length)]), sampleRate: sampleRate)
    }
}
#endif
