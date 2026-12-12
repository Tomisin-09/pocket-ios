import Foundation

/// What the metronome's scheduler does for the keys at each fill and each change (ADR 0358 D7), as
/// `DroneFeed` does for the drone, apart from its thread and the click node, so a test can run it
/// against a `KeysRenderer` slice by slice.
///
/// It hands the audio thread the schedule's notes, mapped onto the recorded ones, whenever they change,
/// and keeps every set of notes, and the bank they point into, until the audio thread has moved past it.
struct KeysFeed {

    /// Each note's share of the mix before the Chords fader: five at once stay clear of clipping.
    static let noteGain: Float = 0.3

    private(set) var schedule: ChordSchedule?
    /// The recorded notes the schedule's notes are played from; `nil` until loaded.
    private(set) var bank: KeysBank?
    /// A set of notes handed over, and the bank they point into.
    private struct Kept {
        let version: Int
        let notes: KeysRenderer.Notes
        let bank: KeysBank?
    }

    private var handedOver: [Kept] = []
    private var published: (schedule: Int, bank: ObjectIdentifier?)?

    /// Sets of notes still kept for the audio thread.
    var keptStates: Int { handedOver.count }

    /// A new play stretch: silence, and no clock until the first fill brings one.
    mutating func begin(_ schedule: ChordSchedule, bank: KeysBank?, renderer: KeysRenderer) {
        self.schedule = schedule
        self.bank = bank
        published = nil
        renderer.withShared { shared in
            shared.notes = nil
            shared.count = 0
            shared.offset = nil
            shared.renderedThrough = nil
            shared.latestSlice = 0
            shared.version += 1
        }
    }

    /// The scheduler has stopped. The audio thread goes on with what it was last handed, so a damping
    /// already handed over plays out.
    mutating func end() {
        schedule = nil
    }

    /// The recorded notes have loaded: chords waiting for them come in at the next downbeat.
    mutating func setBank(_ newBank: KeysBank, renderer: KeysRenderer, render: Int64) {
        bank = newBank
        update(renderer: renderer, render: render) { schedule, _ in schedule.becomeReady() }
    }

    mutating func update(renderer: KeysRenderer, render: Int64,
                         _ body: (inout ChordSchedule, ChordSchedule.Reach) -> Void) {
        guard var current = schedule else { return }
        renderer.withShared { shared in
            body(&current, Self.reach(shared, render: render))
            publish(current, into: &shared)
        }
        schedule = current
    }

    /// One fill: the beats the timeline passed, and the notes handed over as they now stand.
    mutating func fill(renderer: KeysRenderer, render: Int64, offset: Int64?, beats: [MetronomeTimeline.Beat]) {
        guard var current = schedule else { return }
        renderer.withShared { shared in
            if shared.offset == nil { shared.offset = offset }
            current.pass(beats: beats, reach: Self.reach(shared, render: render))
            publish(current, into: &shared)
            handedOver.removeAll { $0.version < shared.renderedVersion }
        }
        schedule = current
    }

    /// The same margin as the drone's: the latest slice, never less than `DroneFeed.smallestSlice`.
    static func reach(_ shared: KeysRenderer.Shared, render: Int64) -> ChordSchedule.Reach {
        let slice = Int64(max(shared.latestSlice, DroneFeed.smallestSlice))
        return ChordSchedule.Reach(rendered: shared.renderedThrough ?? render, margin: slice + DroneFeed.marginPadding)
    }

    private mutating func publish(_ schedule: ChordSchedule, into shared: inout KeysRenderer.Shared) {
        let mark = (schedule: schedule.version, bank: bank.map(ObjectIdentifier.init))
        guard published.map({ $0.schedule != mark.schedule || $0.bank != mark.bank }) ?? true else { return }
        published = mark
        let notes = KeysRenderer.Notes(Self.voices(schedule, bank: bank, engineRate: schedule.sampleRate))
        shared.notes = UnsafePointer(notes.pointer)
        shared.count = notes.count
        shared.version += 1
        handedOver.append(Kept(version: shared.version, notes: notes, bank: bank))
    }

    /// The schedule's notes, each on the recorded note nearest it.
    static func voices(_ schedule: ChordSchedule, bank: KeysBank?, engineRate: Double) -> [KeysRenderer.Note] {
        guard let bank else { return [] }
        return schedule.notes.compactMap { note in
            guard let (sample, rate) = bank.sample(for: note.midi, engineRate: engineRate) else { return nil }
            return KeysRenderer.Note(samples: sample.samples, frames: sample.frames, rate: rate,
                                     start: note.start, end: note.end, gain: noteGain)
        }
    }
}
