import Foundation

/// The recorded notes the chords play from (ADR 0358 D6, ADR 0362 D6): the keys', the guitar's, or both
/// while a change of sound lands. Made once and never changed, so the audio thread reads it as it is; a
/// sound loaded later comes in a new one.
final class ChordsBank: Sendable {
    let keys: KeysBank?
    let guitar: GuitarBank?

    init(keys: KeysBank?, guitar: GuitarBank?) {
        self.keys = keys
        self.guitar = guitar
    }

    /// The sounds it can play.
    var sounds: Set<ChordSound> {
        var sounds = Set<ChordSound>()
        if keys != nil { sounds.insert(.keys) }
        if guitar != nil { sounds.insert(.guitar) }
        return sounds
    }
}

/// The chords as the keys and the guitar play them (ADR 0358 D7, ADR 0362).
extension ChordSchedule: PlayedNotes {

    /// Each key's share of the mix before the Chords fader: five at once stay clear of clipping.
    static let noteGain: Float = 0.3

    mutating func becomeReady(with bank: ChordsBank) { becomeReady(bank.sounds) }

    /// The schedule's notes, each on the recorded note nearest it.
    func voices(bank: ChordsBank?, engineRate: Double) -> [NoteRenderer.Note] {
        guard let bank else { return [] }
        let keysDamp = dampFrames
        return notes.compactMap { note in
            let played = { (samples: UnsafePointer<Float>, frames: Int, rate: Double, gain: Float) in
                NoteRenderer.Note(samples: samples, frames: frames, rate: rate, start: note.start, end: note.end,
                                  gain: gain * note.gain, damp: note.damp ?? keysDamp)
            }
            switch note.voice {
            case .key:
                return bank.keys?.sample(for: note.midi, engineRate: engineRate).map {
                    played($0.sample.samples, $0.sample.frames, $0.rate, Self.noteGain)
                }
            case let .string(_, hard):
                return bank.guitar?.note(midi: note.midi, hard: hard, engineRate: engineRate).map {
                    played($0.sample.samples, $0.sample.frames, $0.rate, GuitarBank.noteGain)
                }
            case let .muted(_, take):
                return bank.guitar?.muted(midi: note.midi, take: take, engineRate: engineRate).map {
                    played($0.sample.samples, $0.sample.frames, $0.rate, GuitarBank.noteGain * GuitarBank.mutedGain)
                }
            }
        }
    }
}
