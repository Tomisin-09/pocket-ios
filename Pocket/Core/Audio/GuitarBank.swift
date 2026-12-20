import Foundation

/// The recorded guitar notes, decoded and held for the audio thread (ADR 0362 D6): Meta Steel Guitar's
/// medium and hard picks, 13 notes three semitones apart from E2 to E5, each recorded on one string, cut
/// by `scripts/cut-sounds.py` (ADR 0357) and shipped as AAC by `scripts/encode-guitar.py`. A note on any
/// string is played from the nearest, a semitone or less away, as the keys are: Tomisin heard it as good
/// as every string recorded at five frets. Above E5 a note played alone carries on up the high e to C6,
/// from three more recorded with the medium pick alone (ADR 0381). The two takes of a muted string are
/// made from the medium notes as they load: each note's first 120 ms, choked (D4). No rhythm the page
/// offers mutes yet (D7).
///
/// Loaded when the guitar plays the chords, a puzzle or Hear, off the main thread, and let go with them:
/// decoded they take about 35 MB, each note ringing up to 8 s. Read only through raw pointers once loaded; the memory is
/// freed when the bank is, and `NotesFeed` keeps a bank alive until the audio thread has moved past every
/// note that points into it.
final class GuitarBank: @unchecked Sendable {

    /// The notes recorded with both picks: MIDI 40 (E2) to 76 (E5), every three semitones. No chord shape
    /// reaches past F5.
    static let recorded = Array(stride(from: 40, through: 76, by: 3))
    /// Three more with the medium pick alone, the one a note alone plays with (ADR 0381): G5, B♭5 and C6, the
    /// high e's 15th, 18th and 20th frets. Meta recorded the high e no higher.
    static let mediumOnly = [79, 82, 84]

    /// Each string's share of the mix before the Chords fader.
    static let noteGain: Float = 0.3
    /// A muted string's level against a struck one's, so a muted strum sits 6 dB under a medium
    /// down-strum, as Tomisin chose (D4).
    static let mutedGain: Float = 6.1
    /// How fast each take of a muted string is choked: the second a millisecond slower.
    static let chokeSeconds = [0.011, 0.012]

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

    private(set) var medium: [Sample] = []
    private(set) var hard: [Sample] = []
    /// Each medium note's muted takes, take by take.
    private(set) var muted: [[Sample]] = []
    private let memory = DecodedRecordings()

    private init() {}

    /// The file name a recorded note ships as: `guitar_e2_m`, E2 with the medium pick.
    static func resourceName(midi: Int, hard: Bool) -> String {
        let names = [0: "c", 1: "cs", 4: "e", 7: "g", 10: "bb"]
        return "guitar_\(names[midi % 12] ?? "e")\(midi / 12 - 1)_\(hard ? "h" : "m")"
    }

    /// Decode every note from the app's resources. Slow: call it off the main thread. `nil` if a note is
    /// missing or unreadable.
    static func load(bundle: Bundle = .main) -> GuitarBank? {
        let bank = GuitarBank()
        for midi in recorded + mediumOnly {
            for hard in recorded.contains(midi) ? [false, true] : [false] {
                guard let url = bundle.url(forResource: resourceName(midi: midi, hard: hard), withExtension: "m4a"),
                      let recording = try? bank.memory.decode(url) else { return nil }
                let sample = Sample(midi: midi, recording)
                if hard { bank.hard.append(sample) } else { bank.medium.append(sample) }
            }
        }
        bank.makeMuted()
        return bank
    }

    /// A note given to `make`: the note and its recording.
    struct Given {
        let midi: Int
        let values: [Float]
    }

    /// A bank from samples already in memory, for tests: the same values for both picks unless `hard` is
    /// given.
    static func make(_ notes: [Given], hard: [Given]? = nil, sampleRate: Double) -> GuitarBank {
        let bank = GuitarBank()
        let kept = { (note: Given) in
            Sample(midi: note.midi, bank.memory.keep(note.values, sampleRate: sampleRate))
        }
        bank.medium = notes.map(kept)
        bank.hard = (hard ?? notes).map(kept)
        bank.makeMuted()
        return bank
    }

    /// Each medium note's first 120 ms, falling away exponentially at each take's choke.
    private func makeMuted() {
        muted = Self.chokeSeconds.map { choke in
            medium.map { note in
                let count = min(note.frames, Int(GuitarStrumming.mutedSeconds * note.sampleRate))
                let fall = choke * note.sampleRate
                let values = (0..<count).map { note.samples[$0] * Float(exp(-Double($0) / fall)) }
                return Sample(midi: note.midi, memory.keep(values, sampleRate: note.sampleRate))
            }
        }
    }

    /// The recorded note to play `midi` from, whichever string it sounds on, and the rate to play it at to
    /// land on `midi` at `engineRate`: the nearest, the lower of two as near.
    func note(midi: Int, hard: Bool, engineRate: Double) -> (sample: Sample, rate: Double)? {
        Self.nearest(in: hard ? self.hard : medium, midi: midi, engineRate: engineRate)
    }

    /// The same for a muted string, in take `take`.
    func muted(midi: Int, take: Int, engineRate: Double) -> (sample: Sample, rate: Double)? {
        guard muted.indices.contains(take) else { return nil }
        return Self.nearest(in: muted[take], midi: midi, engineRate: engineRate)
    }

    private static func nearest(in samples: [Sample], midi: Int,
                                engineRate: Double) -> (sample: Sample, rate: Double)? {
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
        return (best, pow(2, Double(midi - best.midi) / 12) * best.sampleRate / engineRate)
    }
}
