import AVFoundation

/// Recordings decoded into memory for the audio thread (ADR 0358 D6, 0361 D8): mono, read only through
/// raw pointers once decoded, and freed when this is. The keys' bank and the drums' each hold one, and
/// `NotesFeed` keeps a bank alive until the audio thread has moved past every note that points into it.
final class DecodedRecordings: @unchecked Sendable {

    /// One recording, mono.
    struct Recording: @unchecked Sendable {
        let samples: UnsafePointer<Float>
        let frames: Int
        let sampleRate: Double
    }

    private var storage: [UnsafeMutablePointer<Float>] = []

    deinit {
        for pointer in storage { pointer.deallocate() }
    }

    /// Decode a file, averaging its channels if it has more than one. Slow: call it off the main thread.
    func decode(_ url: URL) throws -> Recording {
        let file = try AVAudioFile(forReading: url)
        let format = file.processingFormat
        let frames = AVAudioFrameCount(max(0, file.length))
        guard frames > 0, let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        try file.read(into: buffer)
        guard let channels = buffer.floatChannelData, format.channelCount > 0 else {
            throw CocoaError(.fileReadCorruptFile)
        }
        let count = Int(buffer.frameLength)
        let pointer = UnsafeMutablePointer<Float>.allocate(capacity: max(1, count))
        pointer.update(from: channels[0], count: count)
        let channelCount = Int(format.channelCount)
        if channelCount > 1 {               // the recordings are mono; average a stereo file all the same
            for channel in 1..<channelCount {
                for frame in 0..<count { pointer[frame] += channels[channel][frame] }
            }
            let scale = 1 / Float(channelCount)
            for frame in 0..<count { pointer[frame] *= scale }
        }
        storage.append(pointer)
        return Recording(samples: UnsafePointer(pointer), frames: count, sampleRate: format.sampleRate)
    }

    /// A recording from samples already in memory, for tests.
    func keep(_ values: [Float], sampleRate: Double) -> Recording {
        let pointer = UnsafeMutablePointer<Float>.allocate(capacity: max(1, values.count))
        values.withUnsafeBufferPointer { buffer in
            if let base = buffer.baseAddress { pointer.update(from: base, count: values.count) }
        }
        storage.append(pointer)
        return Recording(samples: UnsafePointer(pointer), frames: values.count, sampleRate: sampleRate)
    }
}
