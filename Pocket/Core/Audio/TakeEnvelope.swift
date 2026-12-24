import Foundation

/// A take's waveform and true length, read off its file as a screen opens and never stored: a take is short, and what
/// it holds changes when it's trimmed (ADR 0174).
enum TakeEnvelope {
    /// `nil` when there's no file or it can't be read, which draws as a flat line.
    static func read(_ fileName: String) async -> (duration: TimeInterval, samples: [Double])? {
        await Task.detached(priority: .userInitiated) {
            guard let url = try? RecordingStore.url(for: fileName),
                  let result = try? WaveformExtractor.extract(from: url, buckets: 256) else { return nil }
            return (result.duration, result.amplitudes)
        }.value
    }
}
