import Foundation

/// When a drill's notes sound under its run (ADR 0416): the beats the click's timeline passes, and the slots of the drill
/// that begin in each. Like the chords' schedule, this only says what plays: `NoteRenderer` plays it on the audio thread.
///
/// **In step with the board.** The drill begins on the first beat after the count-in, where the board's walk does, and the
/// beats are counted whether or not the notes sound. So notes turned on part-way through, or whose recordings load late,
/// come in at the next downbeat where the drill has got to.
///
/// **A note lasts as long as it's written**: until the next slot, which lets every string go over 25 ms, or as it's picked
/// where the same string is picked again. A tie holds it on. Stopping, or turning the notes off, damps what's sounding
/// under the hand.
///
/// **Nothing is placed where the audio thread has been.** A note due before `Reach.safe` is left out and counted
/// (`missedNotes`), as a drum's hit is: late, it would land on the note after it. What was sounding is still let go.
///
/// Pure: the scheduler calls it from its own thread under its lock.
struct DrillNotesSchedule: Sendable {

    /// A string sounding, on the click's timeline: the puzzles' and Hear's own note, played as theirs are.
    typealias Note = QuizGuitarScore.Note
    typealias Reach = DroneSchedule.Reach

    let sampleRate: Double
    /// The longest a recorded note sounds, so one that has rung out is let go.
    let ringFrames: Int64
    private(set) var line: DrillLine?
    /// A drill changed while its notes play waits for the next downbeat.
    private var pending: DrillLine??
    private(set) var isOn: Bool
    /// The recordings are loaded: the notes can't come in before.
    private var ready: Bool
    /// The notes have come in.
    private(set) var playing = false
    private var finishing = false
    /// The beat of the run playing, from 0 at the first after the count-in; `nil` before it.
    private(set) var beat: Int?
    private(set) var notes: [Note] = []
    /// Moves on whenever `notes` changes, so the scheduler knows to hand the audio thread a new set.
    private(set) var version = 0
    /// Every note placed this play, and those left out because the audio thread had passed them.
    private(set) var placedNotes = 0
    private(set) var missedNotes = 0

    init(sampleRate: Double, line: DrillLine?, isOn: Bool, ready: Bool,
         ringSeconds: Double = ChordSchedule.ringSeconds) {
        self.sampleRate = sampleRate
        self.line = line
        self.isOn = isOn
        self.ready = ready
        ringFrames = Int64(ringSeconds * sampleRate)
    }

    /// Stopped, and the last damping has been played.
    var finished: Bool { finishing && notes.isEmpty }

    // MARK: - Changes

    /// Another drill, or the same one edited: from the next downbeat, or at once if the notes haven't come in.
    mutating func change(to newLine: DrillLine?) {
        guard playing else {
            line = newLine
            pending = nil
            return
        }
        pending = newLine == line ? nil : .some(newLine)
    }

    /// Off damps what's sounding; on brings the notes in at the next downbeat.
    mutating func setOn(_ isOn: Bool, reach: Reach) {
        guard isOn != self.isOn, !finishing else { return }
        self.isOn = isOn
        if !isOn {
            playing = false
            damp(from: reach.safe)
        }
    }

    /// The tempo has changed part-way through a beat whose notes are placed. Those still to come move with the click, and
    /// so does where each is let go. One that would now be over is left out and counted, as a late one is.
    mutating func retime(_ change: MetronomeTimeline.Retiming, reach: Reach) {
        let before = notes
        notes.removeAll { note in
            note.start > reach.safe && note.end != .max && change.moved(note.end) <= reach.safe
        }
        placedNotes -= before.count - notes.count
        missedNotes += before.count - notes.count
        for index in notes.indices {
            let (start, end) = (notes[index].start, notes[index].end)
            if start > reach.safe { notes[index].start = max(reach.safe, change.moved(start)) }
            if end != .max, end > reach.safe { notes[index].end = max(reach.safe, change.moved(end)) }
        }
        if notes != before { version += 1 }
    }

    /// Stop or pause: what's sounding is damped, and nothing more is picked.
    mutating func finish(reach: Reach) {
        finishing = true
        playing = false
        damp(from: reach.safe)
    }

    // MARK: - The scheduler's fill

    private mutating func take(_ next: MetronomeTimeline.Beat, reach: Reach) {
        guard !next.countsIn else { return }
        let count = (beat ?? -1) + 1
        beat = count
        if next.isDownbeat { downbeat() }
        guard playing, let line else { return }
        for slot in line.steps(inBeat: count) where !slot.step.holds {
            play(slot.step.picks, at: next.sample(ofPart: slot.part, of: line.partsPerBeat, swung: line.takesSwing),
                 reach: reach)
        }
    }

    /// Come in, or take a changed drill, at a downbeat.
    private mutating func downbeat() {
        if let pending {
            line = pending
            self.pending = nil
        }
        if isOn, ready, !finishing { playing = true }
    }

    /// Let go what's sounding, and pick these, each string a few milliseconds after the last.
    private mutating func play(_ picks: [NeckSpot], at due: Int64, reach: Reach) {
        let start = max(due, reach.safe)
        let reaching = { [sampleRate] (order: Int) in
            start + Int64((Double(order) * GuitarStrumming.downGap * sampleRate).rounded())
        }
        for index in notes.indices where notes[index].end == .max {
            let again = picks.firstIndex { $0.string == notes[index].string }
            notes[index].end = max(notes[index].start, reaching(again ?? 0))
            notes[index].damp = GuitarHand.frames(GuitarStrumming.restrikeSeconds, sampleRate)
            version += 1
        }
        guard due >= reach.safe else {
            missedNotes += picks.count
            return
        }
        for (order, spot) in picks.enumerated() {
            guard let midi = GuitarPhrase.midi(spot) else { continue }
            notes.append(Note(string: spot.string, midi: midi, start: reaching(order),
                              share: GuitarPhrase.share(of: picks.count)))
            placedNotes += 1
            version += 1
        }
    }

    /// The hand lands on the strings at `start`: what's sounding dies away under it, and what wasn't yet picked isn't.
    private mutating func damp(from start: Int64) {
        let before = notes
        notes.removeAll { $0.start >= start }
        for index in notes.indices where notes[index].end > start {
            notes[index].end = start
            notes[index].damp = GuitarHand.frames(GuitarStrumming.handStopSeconds, sampleRate)
        }
        if notes != before { version += 1 }
    }
}

extension DrillNotesSchedule: PlayedNotes {

    mutating func becomeReady(with _: GuitarBank) { ready = true }

    /// The beats one fill of the timeline passed, in order; then the notes that have died away are let go.
    mutating func pass(beats: [MetronomeTimeline.Beat], reach: Reach) {
        for beat in beats { take(beat, reach: reach) }
        let before = notes.count
        notes.removeAll { note in
            (note.end != .max && note.end + note.damp <= reach.rendered) || note.start + ringFrames <= reach.rendered
        }
        if notes.count != before { version += 1 }
    }

    /// As Hear plays them (ADR 0381): the medium pick, each brought to a note's loudness.
    func voices(bank: GuitarBank?, engineRate: Double) -> [NoteRenderer.Note] {
        QuizGuitarScore.voices(notes, bank: bank, engineRate: engineRate)
    }
}
