import Foundation

/// A schedule of recorded notes the metronome plays on its beats: the chords' (`ChordSchedule`, ADR 0358,
/// 0362), the drums' (`DrumSchedule`, ADR 0361) and a drill's own (`DrillNotesSchedule`, ADR 0416). Pure;
/// `NotesFeed` runs it against a `NoteRenderer`.
protocol PlayedNotes: Sendable {
    /// The recordings the notes are read from, kept alive while the audio thread may read them.
    associatedtype Bank: AnyObject & Sendable

    /// Moves on whenever the notes change, so the feed knows to hand the audio thread a new set.
    var version: Int { get }
    var sampleRate: Double { get }
    /// `bank` has loaded: a part waiting for its recordings comes in at the next downbeat.
    mutating func becomeReady(with bank: Bank)
    /// The beats one fill of the timeline passed, in order.
    mutating func pass(beats: [MetronomeTimeline.Beat], reach: DroneSchedule.Reach)
    /// The notes as the audio thread plays them, each read from its recording in `bank`.
    func voices(bank: Bank?, engineRate: Double) -> [NoteRenderer.Note]
}

/// The chords' feed (ADR 0358 D7, ADR 0362), the drums' (ADR 0361) and a drill's notes' (ADR 0416).
typealias ChordsFeed = NotesFeed<ChordSchedule>
typealias DrumsFeed = NotesFeed<DrumSchedule>
typealias DrillNotesFeed = NotesFeed<DrillNotesSchedule>

/// What the metronome's scheduler does for a part played from recordings at each fill and each change
/// (ADR 0358 D7), as `DroneFeed` does for the drone, apart from its thread and the click node, so a test
/// can run it against a `NoteRenderer` slice by slice.
///
/// It hands the audio thread the schedule's notes, read from their recordings, whenever they change, and
/// keeps every set of notes, and the bank they point into, until the audio thread has moved past it.
struct NotesFeed<Schedule: PlayedNotes> {

    private(set) var schedule: Schedule?
    /// The recordings the schedule's notes are played from; `nil` until loaded.
    private(set) var bank: Schedule.Bank?
    /// A set of notes handed over, and the bank they point into.
    private struct Kept {
        let version: Int
        let notes: NoteRenderer.Notes
        let bank: Schedule.Bank?
    }

    private var handedOver: [Kept] = []
    private var published: (schedule: Int, bank: ObjectIdentifier?)?

    /// Sets of notes still kept for the audio thread.
    var keptStates: Int { handedOver.count }

    /// A new play stretch: silence, and no clock until the first fill brings one.
    mutating func begin(_ schedule: Schedule, bank: Schedule.Bank?, renderer: NoteRenderer) {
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

    /// The recordings have loaded: a part waiting for them comes in at the next downbeat.
    mutating func setBank(_ newBank: Schedule.Bank, renderer: NoteRenderer, render: Int64) {
        bank = newBank
        update(renderer: renderer, render: render) { schedule, _ in schedule.becomeReady(with: newBank) }
    }

    mutating func update(renderer: NoteRenderer, render: Int64,
                         _ body: (inout Schedule, DroneSchedule.Reach) -> Void) {
        guard var current = schedule else { return }
        renderer.withShared { shared in
            body(&current, Self.reach(shared, render: render))
            publish(current, into: &shared)
        }
        schedule = current
    }

    /// One fill: the beats the timeline passed, and the notes handed over as they now stand.
    mutating func fill(renderer: NoteRenderer, render: Int64, offset: Int64?, beats: [MetronomeTimeline.Beat]) {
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
    static func reach(_ shared: NoteRenderer.Shared, render: Int64) -> DroneSchedule.Reach {
        let slice = Int64(max(shared.latestSlice, DroneFeed.smallestSlice))
        return DroneSchedule.Reach(rendered: shared.renderedThrough ?? render, margin: slice + DroneFeed.marginPadding)
    }

    private mutating func publish(_ schedule: Schedule, into shared: inout NoteRenderer.Shared) {
        let mark = (schedule: schedule.version, bank: bank.map(ObjectIdentifier.init))
        guard published.map({ $0.schedule != mark.schedule || $0.bank != mark.bank }) ?? true else { return }
        published = mark
        let notes = NoteRenderer.Notes(schedule.voices(bank: bank, engineRate: schedule.sampleRate))
        shared.notes = UnsafePointer(notes.pointer)
        shared.count = notes.count
        shared.version += 1
        handedOver.append(Kept(version: shared.version, notes: notes, bank: bank))
    }
}
