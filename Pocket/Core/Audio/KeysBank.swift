import Foundation

/// The recorded keys notes, decoded and held for the audio thread (ADR 0358 D6): Meta Piano's medium
/// strength, 17 notes three semitones apart from C2 to C6, cut by `scripts/cut-sounds.py` (ADR 0357)
/// and shipped as AAC by `scripts/encode-keys.py`.
///
/// Loaded when Chords is turned on, off the main thread, and let go when it's turned off: decoded they
/// take about 18 MB. Read only through raw pointers once loaded; the memory is freed when the bank is,
/// and `NotesFeed` keeps a bank alive until the audio thread has moved past every note that points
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

        init(midi: Int, _ recording: DecodedRecordings.Recording) {
            self.midi = midi
            samples = recording.samples
            frames = recording.frames
            sampleRate = recording.sampleRate
        }
    }

    private(set) var samples: [Sample] = []
    private let memory = DecodedRecordings()

    private init() {}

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
                  let recording = try? bank.memory.decode(url) else { return nil }
            bank.samples.append(Sample(midi: midi, recording))
        }
        return bank
    }

    /// A bank from samples already in memory, for tests: one note per entry, at `sampleRate`.
    static func make(_ notes: [Int: [Float]], sampleRate: Double) -> KeysBank {
        let bank = KeysBank()
        for (midi, values) in notes.sorted(by: { $0.key < $1.key }) {
            bank.samples.append(Sample(midi: midi, bank.memory.keep(values, sampleRate: sampleRate)))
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
}

/// The chords as the keys play them (ADR 0358 D7).
extension ChordSchedule: PlayedNotes {

    /// Each note's share of the mix before the Chords fader: five at once stay clear of clipping.
    static let noteGain: Float = 0.3

    /// The schedule's notes, each on the recorded note nearest it.
    func voices(bank: KeysBank?, engineRate: Double) -> [NoteRenderer.Note] {
        guard let bank else { return [] }
        return notes.compactMap { note in
            guard let (sample, rate) = bank.sample(for: note.midi, engineRate: engineRate) else { return nil }
            return NoteRenderer.Note(samples: sample.samples, frames: sample.frames, rate: rate,
                                     start: note.start, end: note.end, gain: Self.noteGain)
        }
    }
}
