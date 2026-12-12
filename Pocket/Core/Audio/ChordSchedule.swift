import Foundation

/// When the keys strike, on the metronome's clock (ADR 0358 D2, D7): every beat the timeline passes,
/// sounding or not, and the strikes each rhythm places on it. Like the drone's schedule, this only says
/// what plays: `NoteRenderer` plays it on the audio thread.
///
/// **The loop keeps its place.** Bar 1 plays at the first downbeat of a play, or with a count-in, at the
/// downbeat it counts in to (ADR 0360 D1): chords already playing play on through one. Each downbeat moves on a
/// bar and goes round at the end. A change (an edited bar, *Start from*, Bars, the rhythm or the key)
/// waits for the next downbeat; *Start from* then begins at its first bar, and a loop that
/// has shrunk under the bar playing goes back to bar 1.
///
/// **A strike holds until the next**, then its notes are damped over 0.1 s. An empty bar rests: what is
/// sounding is damped at its downbeat, and nothing is pushed into it, though the next bar's chord may
/// be (Push). Stopping, or turning Chords off, damps what is sounding from the first sample the audio
/// thread hasn't reached.
///
/// **Nothing is placed where the audio thread has been.** A strike due before `Reach.safe` is placed
/// there instead, late rather than lost, and counted (`lateStrikes`), so the phone can show it.
///
/// Pure: the scheduler calls it from its own thread under its lock.
struct ChordSchedule: Sendable {

    /// How long a struck chord takes to die away once the next is struck.
    static let dampSeconds = 0.1

    /// One note of a strike, on the click's timeline.
    struct Note: Equatable, Sendable {
        let midi: Int
        let start: Int64
        /// Where its damping begins: `Int64.max` until the next strike.
        var end: Int64 = .max
    }

    typealias Reach = DroneSchedule.Reach

    let sampleRate: Double
    /// The longest a recorded note sounds, in the engine's frames, so one that has run out is let go.
    let ringFrames: Int64
    private(set) var loop: ChordLoop
    private var pending: ChordLoop?
    private var pendingRestart = false
    private(set) var chordsOn: Bool
    /// The recorded notes are loaded: chords can't come in before.
    private var ready: Bool
    private var waiting: Bool
    private var finishing = false
    /// The bar of the loop playing; `nil` until chords come in.
    private(set) var bar: Int?
    private var fourFour = true
    private var figure: ChordFigure = .onOne
    private var nextFigure: ChordFigure?
    /// This bar's chord came in on the previous bar's *and* of 4, and the next one's has.
    private var anticipated = false
    private var anticipatedNext = false
    /// The last chord's right hand, for the next to move smoothly from (ADR 0358 D3).
    private var upper: [Int]?
    private var random: SeededRandom
    private(set) var notes: [Note] = []
    /// Moves on whenever `notes` changes, so the scheduler knows to hand the audio thread a new set.
    private(set) var version = 0
    /// Strikes placed later than their beat because the audio thread had passed it.
    private(set) var lateStrikes = 0
    /// Every strike this play, late or not, for the late ones to be read against.
    private(set) var strikes = 0

    init(sampleRate: Double, loop: ChordLoop, chordsOn: Bool, ready: Bool, ringSeconds: Double = 7,
         random: SeededRandom = .fresh()) {
        self.sampleRate = sampleRate
        self.loop = loop
        self.chordsOn = chordsOn
        self.ready = ready
        self.random = random
        ringFrames = Int64(ringSeconds * sampleRate)
        waiting = chordsOn
    }

    var dampFrames: Int64 { max(1, Int64((Self.dampSeconds * sampleRate).rounded())) }

    /// Stopped, and the last damping has been played.
    var finished: Bool { finishing && notes.isEmpty }

    // MARK: - Changes

    /// New chords, key or rhythm: heard from the next downbeat, the loop keeping its place. `restart`
    /// (*Start from*) begins them at their first bar.
    mutating func change(to newLoop: ChordLoop, restart: Bool) {
        guard bar != nil else {
            loop = newLoop
            return
        }
        pending = newLoop
        pendingRestart = pendingRestart || restart
    }

    /// The recorded notes are ready: waiting chords come in at the next downbeat.
    mutating func becomeReady() { ready = true }

    /// Off damps what is sounding; on brings the chords in at the next downbeat, from bar 1.
    mutating func setChordsOn(_ isOn: Bool, reach: Reach) {
        guard isOn != chordsOn, !finishing else { return }
        chordsOn = isOn
        waiting = isOn
        if !isOn {
            bar = nil
            damp(from: reach.safe)
        }
    }

    /// Stop or pause: what is sounding is damped, and nothing more is struck.
    mutating func finish(reach: Reach) {
        finishing = true
        waiting = false
        damp(from: reach.safe)
    }

    // MARK: - The scheduler's fill

    /// The beats one fill of the timeline passed, in order; then the notes that have died away are let go.
    mutating func pass(beats: [MetronomeTimeline.Beat], reach: Reach) {
        for beat in beats { take(beat, reach: reach) }
        let before = notes.count
        let damp = dampFrames
        notes.removeAll { note in
            (note.end != .max && note.end + damp <= reach.rendered) || note.start + ringFrames <= reach.rendered
        }
        if notes.count != before { version += 1 }
    }

    private mutating func take(_ beat: MetronomeTimeline.Beat, reach: Reach) {
        if beat.isDownbeat { downbeat(beat, reach: reach) }
        guard let bar, chordsOn, !finishing, loop.bars.indices.contains(bar) else { return }
        let onBeat = 2 * beat.indexInBar
        if let chord = loop.bars[bar] {
            var places = figure.strikes
            if figure.anticipates, !anticipated { places.insert(0, at: 0) }   // nothing came before: on 1
            for eighth in places where eighth == onBeat || eighth == onBeat + 1 {
                strike(chord, at: eighth == onBeat ? beat.sample : beat.andSample, reach: reach)
            }
        } else if beat.isDownbeat {
            hold(until: max(beat.sample, reach.safe))           // an empty bar: the keys rest
        }
        if fourFour, onBeat + 1 == ChordFigure.anticipation, nextFigure?.anticipates == true,
           let next = nextChord(after: bar) {
            strike(next, at: beat.andSample, reach: reach)
            anticipatedNext = true
        }
    }

    private mutating func downbeat(_ beat: MetronomeTimeline.Beat, reach: Reach) {
        fourFour = beat.beatsPerBar == 4
        let wasAnticipated = anticipatedNext
        anticipatedNext = false
        guard let current = bar else {
            guard waiting, chordsOn, ready, !finishing, !beat.countsIn, beat.sample >= reach.safe else { return }
            waiting = false
            adoptPending()
            bar = 0
            upper = nil
            anticipated = false
            figure = drawFigure()
            nextFigure = drawFigure()
            return
        }
        let restart = pendingRestart
        let rhythmBefore = loop.rhythm
        adoptPending()
        var next = restart ? 0 : current + 1
        if next >= loop.bars.count { next = 0 }
        bar = next
        anticipated = wasAnticipated
        if wasAnticipated {
            figure = .push
        } else if loop.rhythm == rhythmBefore, let drawn = nextFigure {
            figure = fourFour ? drawn : .onOne
        } else {
            figure = drawFigure()
        }
        nextFigure = drawFigure()
    }

    private mutating func adoptPending() {
        if let pending { loop = pending }
        pending = nil
        pendingRestart = false
    }

    private mutating func drawFigure() -> ChordFigure {
        loop.rhythm.figure(fourFour: fourFour, random: &random)
    }

    /// The chord of the bar after `bar`, as it will be once a waiting change comes in; `nil` if it's empty.
    private func nextChord(after bar: Int) -> LoopChord? {
        let source = pending ?? loop
        var next = pending != nil && pendingRestart ? 0 : bar + 1
        if next >= source.bars.count { next = 0 }
        return source.bars[next]
    }

    private mutating func strike(_ chord: LoopChord, at sample: Int64, reach: Reach) {
        let placed = max(sample, reach.safe)
        strikes += 1
        if placed > sample { lateStrikes += 1 }
        hold(until: placed)
        let voiced = KeysVoicing.notes(root: chord.pitchClass, quality: chord.quality, after: upper)
        upper = voiced.upper
        for midi in [voiced.bass] + voiced.upper { notes.append(Note(midi: midi, start: placed)) }
        version += 1
    }

    /// What is sounding holds until `sample`, then is damped.
    private mutating func hold(until sample: Int64) {
        var changed = false
        for index in notes.indices where notes[index].end == .max && notes[index].start < sample {
            notes[index].end = sample
            changed = true
        }
        if changed { version += 1 }
    }

    private mutating func damp(from start: Int64) {
        let before = notes
        notes.removeAll { $0.start >= start }          // due, but not yet heard
        for index in notes.indices where notes[index].end > start { notes[index].end = start }
        if notes != before { version += 1 }
    }
}
