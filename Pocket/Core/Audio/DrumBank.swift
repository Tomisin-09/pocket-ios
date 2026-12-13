import Foundation

/// The drums' recorded hits, decoded and held for the audio thread (ADR 0361 D8): every take of every
/// sound the grooves play, cut by `scripts/cut-sounds.py` (ADR 0357) and shipped as Apple Lossless by
/// `scripts/encode-drums.py`.
///
/// Loaded when the groove is turned on, off the main thread, and let go when it's turned off: decoded
/// they take about 12 MB, most of it the ride's tails. Read only through raw pointers once loaded; the
/// memory is freed when the bank is, and `NotesFeed` keeps a bank alive until the audio thread has moved
/// past every hit that points into it.
final class DrumBank: @unchecked Sendable {

    typealias Recording = DecodedRecordings.Recording

    /// Each sound's takes, in the order they're played.
    private(set) var takes: [DrumSound: [Recording]] = [:]
    private let memory = DecodedRecordings()

    private init() {}

    /// The file a take ships as, its takes counted from 1: `drum_hat_closed_m_1.caf`.
    static func resourceName(_ sound: DrumSound, take: Int) -> String { "\(sound.fileStem)_\(take)" }
    static let fileExtension = "caf"

    /// Decode every take of `sounds` from the app's resources. Slow (tens of milliseconds): call it off
    /// the main thread. `nil` if a sound has no take, or one is unreadable.
    static func load(bundle: Bundle = .main, sounds: Set<DrumSound> = DrumGroove.allSounds) -> DrumBank? {
        let bank = DrumBank()
        for sound in sounds {
            var recordings: [Recording] = []
            while let url = bundle.url(forResource: resourceName(sound, take: recordings.count + 1),
                                       withExtension: fileExtension) {
                guard let recording = try? bank.memory.decode(url) else { return nil }
                recordings.append(recording)
            }
            guard !recordings.isEmpty else { return nil }
            bank.takes[sound] = recordings
        }
        return bank
    }

    /// A bank from samples already in memory, for tests: each sound's takes, at `sampleRate`.
    static func make(_ sounds: [DrumSound: [[Float]]], sampleRate: Double) -> DrumBank {
        let bank = DrumBank()
        for (sound, takes) in sounds {
            bank.takes[sound] = takes.map { bank.memory.keep($0, sampleRate: sampleRate) }
        }
        return bank
    }

    /// The recording a hit plays: its take, going round the takes there are.
    func recording(_ sound: DrumSound, take: Int) -> Recording? {
        guard let list = takes[sound], !list.isEmpty else { return nil }
        return list[((take % list.count) + list.count) % list.count]
    }
}

/// The drums as the audio thread plays them (ADR 0361).
extension DrumSchedule: PlayedNotes {

    /// Each hit read from its take at the recording's own speed, at its groove's trim.
    func voices(bank: DrumBank?, engineRate: Double) -> [NoteRenderer.Note] {
        guard let bank else { return [] }
        return hits.compactMap { hit in
            guard let recording = bank.recording(hit.sound, take: hit.take) else { return nil }
            return NoteRenderer.Note(samples: recording.samples, frames: recording.frames,
                                     rate: recording.sampleRate / engineRate, start: hit.start, end: hit.end,
                                     gain: hit.gain, damp: chokeFrames)
        }
    }
}
