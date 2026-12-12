import AVFoundation

/// The recorded keys notes, decoded and held for the audio thread (ADR 0358 D6): Meta Piano's medium
/// strength, 17 notes three semitones apart from C2 to C6, cut by `scripts/cut-sounds.py` (ADR 0357)
/// and shipped as AAC by `scripts/encode-keys.sh`.
///
/// Loaded when Chords is turned on, off the main thread, and let go when it's turned off: decoded they
/// take about 18 MB. Read only through raw pointers once loaded; the memory is freed when the bank is,
/// and `KeysFeed` keeps a bank alive until the audio thread has moved past every note that points
/// into it.
final class KeysBank: @unchecked Sendable {

    /// The notes recorded: MIDI 36 (C2) to 84 (C6), every three semitones.
    static let recorded = Array(stride(from: 36, through: 84, by: 3))

    /// One recorded note, mono.
    struct Sample: @unchecked Sendable {
        let midi: Int
        let samples: UnsafePointer<Float>
        let frames: Int
        let sampleRate: Double
    }

    private(set) var samples: [Sample] = []
    private var storage: [UnsafeMutablePointer<Float>] = []

    private init() {}

    deinit {
        for pointer in storage { pointer.deallocate() }
    }

    /// The file name a recorded note ships as: `keys_eb3_m`.
    static func resourceName(midi: Int) -> String {
        let names = [0: "c", 3: "eb", 6: "fs", 9: "a"]
        return "keys_\(names[midi % 12] ?? "c")\(midi / 12 - 1)_m"
    }

    /// Decode every note from the app's resources. Slow (tens of milliseconds): call it off the main
    /// thread. `nil` if a note is missing or unreadable.
    static func load(bundle: Bundle = .main) -> KeysBank? {
        let bank = KeysBank()
        for midi in recorded {
            guard let url = bundle.url(forResource: resourceName(midi: midi), withExtension: "m4a"),
                  let sample = try? bank.decode(url, midi: midi) else { return nil }
            bank.samples.append(sample)
        }
        return bank
    }

    /// A bank from samples already in memory, for tests: one note per entry, at `sampleRate`.
    static func make(_ notes: [Int: [Float]], sampleRate: Double) -> KeysBank {
        let bank = KeysBank()
        for (midi, values) in notes.sorted(by: { $0.key < $1.key }) {
            bank.samples.append(bank.keep(values, midi: midi, sampleRate: sampleRate))
        }
        return bank
    }

    /// The recorded note nearest `midi` (a semitone or less away when the bank is whole), and the rate to
    /// play it at to land on `midi` at `engineRate`: as a sampler does, faster for higher.
    func sample(for midi: Int, engineRate: Double) -> (sample: Sample, rate: Double)? {
        var best: Sample?
        for candidate in samples {
            guard let current = best else {
                best = candidate
                continue
            }
            let distance = abs(candidate.midi - midi)
            let bestDistance = abs(current.midi - midi)
            if distance < bestDistance || (distance == bestDistance && candidate.midi < current.midi) {
                best = candidate
            }
        }
        guard let best else { return nil }
        let rate = pow(2, Double(midi - best.midi) / 12) * best.sampleRate / engineRate
        return (best, rate)
    }

    private func decode(_ url: URL, midi: Int) throws -> Sample {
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
        let pointer = UnsafeMutablePointer<Float>.allocate(capacity: count)
        pointer.update(from: channels[0], count: count)
        let channelCount = Int(format.channelCount)
        if channelCount > 1 {               // the notes are mono; average a stereo file all the same
            for channel in 1..<channelCount {
                for frame in 0..<count { pointer[frame] += channels[channel][frame] }
            }
            let scale = 1 / Float(channelCount)
            for frame in 0..<count { pointer[frame] *= scale }
        }
        storage.append(pointer)
        return Sample(midi: midi, samples: UnsafePointer(pointer), frames: count, sampleRate: format.sampleRate)
    }

    private func keep(_ values: [Float], midi: Int, sampleRate: Double) -> Sample {
        let pointer = UnsafeMutablePointer<Float>.allocate(capacity: max(1, values.count))
        values.withUnsafeBufferPointer { buffer in
            if let base = buffer.baseAddress { pointer.update(from: base, count: values.count) }
        }
        storage.append(pointer)
        return Sample(midi: midi, samples: UnsafePointer(pointer), frames: values.count, sampleRate: sampleRate)
    }
}
