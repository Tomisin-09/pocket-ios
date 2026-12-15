import Foundation

/// When the chords sound, on the metronome's clock (ADR 0358 D2, D7; ADR 0362): every beat the timeline
/// passes, sounding or not, and the strikes each comp rhythm, or the strokes each strum, places on it.
/// Like the drone's schedule, this only says what plays: `NoteRenderer` plays it on the audio thread.
///
/// **The loop keeps its place.** Bar 1 plays at the first downbeat of a play, or with a count-in, at the
/// downbeat it counts in to (ADR 0360 D1): chords already playing play on through one. Each downbeat moves on a
/// bar and goes round at the end. A change (an edited bar, *Start from*, Bars, the rhythm, the key or the
/// sound) waits for the next downbeat; *Start from* then begins at its first bar, and a loop that
/// has shrunk under the bar playing goes back to bar 1.
///
/// **A keys strike holds until the next**, then its notes are damped over 0.1 s. The guitar's strings each
/// sound until struck again or stopped (`GuitarHand`). An empty bar rests: what is sounding is damped at its
/// downbeat, and nothing is pushed into it, though the next bar's chord may be (Push). Stopping, or turning
/// Chords off, damps what is sounding from the first sample the audio thread hasn't reached.
///
/// **A new sound** comes in at a downbeat once its notes have loaded, and what the other left sounding is
/// damped there.
///
/// **Nothing is placed where the audio thread has been.** A strike due before `Reach.safe` is placed
/// there instead, late rather than lost, and counted (`lateStrikes`), so the phone can show it.
///
/// Pure: the scheduler calls it from its own thread under its lock.
struct ChordSchedule: Sendable {

    /// How long a struck chord takes to die away once the next is struck.
    static let dampSeconds = 0.1
    /// Longer than any recorded note plays, so none is let go while it sounds: the guitar's longest, 8 s,
    /// lasts 8.5 s played a semitone down (ADR 0362 D6); the keys' 6 s, 6.4 s.
    static let ringSeconds = 9.0

    /// One note of a strike, on the click's timeline.
    struct Note: Equatable, Sendable {
        let midi: Int
        let start: Int64
        /// Where its damping begins: `Int64.max` until it is stopped.
        var end: Int64 = .max
        var voice: Voice = .key
        /// Its level against the part's: an up-strum's string is 6 dB down, and Reggae's strokes 9 dB up.
        var gain: Float = 1
        /// How many frames it takes to die away once stopped; `nil` for the keys' 0.1 s.
        var damp: Int64?
    }

    /// What sounds a note.
    enum Voice: Equatable, Sendable {
        case key
        /// A guitar string, 0 the high e to 5 the low E, struck with the medium pick or the hard one.
        case string(Int, hard: Bool)
        /// A string muted under the hand, in one of two takes (ADR 0362 D4).
        case muted(Int, take: Int)
    }

    typealias Reach = DroneSchedule.Reach

    /// A downbeat the chords have passed, for the screen (ADR 0363 D8): where it falls, the bar of the loop it
    /// begins (`nil` while the chords aren't in), and the loop as it then stood.
    struct Downbeat: Equatable, Sendable {
        let sample: Int64
        let bar: Int?
        let loop: ChordLoop
    }

    /// The fill passes a downbeat as much as the look-ahead before it is heard (768 ms asleep): this many cover
    /// that at any tempo the metronome plays, so the one being heard is always among them.
    static let keptDownbeats = 16

    let sampleRate: Double
    /// The longest a recorded note sounds, in the engine's frames, so one that has run out is let go.
    let ringFrames: Int64
    private(set) var loop: ChordLoop
    private var pending: ChordLoop?
    private var pendingRestart = false
    private(set) var chordsOn: Bool
    /// The sounds whose recorded notes are loaded: a sound can't come in before.
    private var loaded: Set<ChordSound>
    /// The sound playing came in at a downbeat with its notes loaded.
    private var heard = false
    private var waiting: Bool
    private var finishing = false
    /// The bar of the loop playing; `nil` until chords come in.
    private(set) var bar: Int?
    /// Counting bars from the drill's first rather than from the chords' (ADR 0369 D9).
    private let inStepWithTheDrill: Bool
    /// The drill's bar at the latest downbeat after the count-in, from 0; `nil` before the first.
    private var drillBar: Int?
    private var fourFour = true
    private var figure: ChordFigure = .onOne
    private var nextFigure: ChordFigure?
    /// This bar's chord came in on the previous bar's *and* of 4, and the next one's has.
    private var anticipated = false
    private var anticipatedNext = false
    /// The last chord's right hand, for the next to move smoothly from (ADR 0358 D3).
    private var upper: [Int]?
    /// The guitar's hands: the chord held, and which take the next muted strum is (ADR 0362 D4).
    private var guitar: GuitarHand
    private var random: SeededRandom
    private(set) var notes: [Note] = []
    /// Moves on whenever `notes` changes, so the scheduler knows to hand the audio thread a new set.
    private(set) var version = 0
    /// Strikes placed later than their beat because the audio thread had passed it.
    private(set) var lateStrikes = 0
    /// How late the latest of them was, in frames.
    private(set) var latestLateness: Int64 = 0
    /// Every strike this play, late or not, for the late ones to be read against.
    private(set) var strikes = 0
    /// The latest downbeats passed, oldest first, at most `keptDownbeats`.
    private(set) var downbeats: [Downbeat] = []

    /// `inStepWithTheDrill`: an exercise's (ADR 0369 D9). The loop's bar is the drill's, counted from the
    /// first downbeat after the count-in, so chords whose notes load late come in on the bar the drill is on.
    init(sampleRate: Double, loop: ChordLoop, chordsOn: Bool, loaded: Set<ChordSound>,
         inStepWithTheDrill: Bool = false,
         ringSeconds: Double = ChordSchedule.ringSeconds, random: SeededRandom = .fresh()) {
        self.inStepWithTheDrill = inStepWithTheDrill
        self.sampleRate = sampleRate
        self.loop = loop
        self.chordsOn = chordsOn
        self.loaded = loaded
        self.random = random
        ringFrames = Int64(ringSeconds * sampleRate)
        waiting = chordsOn
        guitar = GuitarHand(sampleRate: sampleRate)
    }

    /// Every sound's notes loaded, or none.
    init(sampleRate: Double, loop: ChordLoop, chordsOn: Bool, ready: Bool,
         ringSeconds: Double = ChordSchedule.ringSeconds, random: SeededRandom = .fresh()) {
        self.init(sampleRate: sampleRate, loop: loop, chordsOn: chordsOn,
                  loaded: ready ? Set(ChordSound.allCases) : [], ringSeconds: ringSeconds, random: random)
    }

    var dampFrames: Int64 { max(1, Int64((Self.dampSeconds * sampleRate).rounded())) }

    /// The downbeat the listener is in at `position`, the render head less the output latency: the last at or
    /// before it. The card reads this, not `bar`, which moves on as the fill passes a downbeat, ahead of the sound.
    func downbeat(heardAt position: Int64) -> Downbeat? {
        downbeats.last { $0.sample <= position }
    }

    /// Stopped, and the last damping has been played.
    var finished: Bool { finishing && notes.isEmpty }

    // MARK: - Changes

    /// New chords, key, rhythm or sound: heard from the next downbeat, the loop keeping its place.
    /// `restart` (*Start from*) begins them at their first bar.
    mutating func change(to newLoop: ChordLoop, restart: Bool) {
        guard bar != nil else {
            loop = newLoop
            return
        }
        pending = newLoop
        pendingRestart = pendingRestart || restart
    }

    /// The recorded notes of `sounds` are ready: chords waiting for them come in at the next downbeat.
    mutating func becomeReady(_ sounds: Set<ChordSound> = Set(ChordSound.allCases)) { loaded.formUnion(sounds) }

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
        let keysDamp = dampFrames
        notes.removeAll { note in
            (note.end != .max && note.end + (note.damp ?? keysDamp) <= reach.rendered)
                || note.start + ringFrames <= reach.rendered
        }
        if notes.count != before { version += 1 }
    }

    private mutating func take(_ beat: MetronomeTimeline.Beat, reach: Reach) {
        if beat.isDownbeat {
            downbeat(beat, reach: reach)
            downbeats.append(Downbeat(sample: beat.sample, bar: bar, loop: loop))
            if downbeats.count > Self.keptDownbeats { downbeats.removeFirst(downbeats.count - Self.keptDownbeats) }
        }
        guard let bar, chordsOn, !finishing, heard, loop.bars.indices.contains(bar) else { return }
        let onBeat = 2 * beat.indexInBar
        // The chord of this beat: a split bar's second from its beat on (ADR 0372 D1).
        let playing = loop.bars[bar]
        let changes = playing.split?.beat == beat.indexInBar && playing.split?.chord != playing.chord
        if let chord = playing.chord(atBeat: beat.indexInBar) {
            if fourFour, let pattern = loop.strum {
                strum(chord, pattern, beat: beat, reach: reach)
            } else {
                var places = figure.strikes
                if figure.anticipates, !anticipated { places.insert(0, at: 0) }   // nothing came before: on 1
                // Every change is struck, whatever the comp (ADR 0372 D4).
                if changes, !places.contains(onBeat) { strike(chord, at: beat.sample, hard: true, reach: reach) }
                for eighth in places where eighth == onBeat || eighth == onBeat + 1 {
                    // The strike that brings the bar's chord in is the guitar's harder one, as is a change's.
                    strike(chord, at: eighth == onBeat ? beat.sample : beat.andSample,
                           hard: (eighth == places.first && !anticipated) || (changes && eighth == onBeat),
                           reach: reach)
                }
            }
        } else if beat.isDownbeat || changes {
            hold(until: max(beat.sample, reach.safe))           // an empty bar, or half of one: the chords rest
        }
        if fourFour, onBeat + 1 == ChordFigure.anticipation, nextFigure?.anticipates == true,
           let next = nextChord(after: bar) {
            strike(next, at: beat.andSample, hard: true, reach: reach)
            anticipatedNext = true
        }
    }

    /// A strum's strokes on this beat and its *and*: an accented one with the hard pick, the rest the medium.
    /// The bar's first is not picked harder, as a comp's is: in Down-up it stood out, and the up-strum an
    /// eighth later cut it short (ADR 0362 D4).
    private mutating func strum(_ chord: LoopChord, _ pattern: StrumPattern, beat: MetronomeTimeline.Beat,
                                reach: Reach) {
        let onBeat = 2 * beat.indexInBar
        for slot in [onBeat, onBeat + 1] where pattern.slots.indices.contains(slot) {
            let onAnd = slot != onBeat
            guard let stroke = GuitarStrumming.stroke(pattern.slots[slot], onAnd: onAnd) else { continue }
            play(stroke, chord, at: onAnd ? beat.andSample : beat.sample,
                 hard: pattern.slots[slot].accented, reach: reach)
        }
    }

    private mutating func downbeat(_ beat: MetronomeTimeline.Beat, reach: Reach) {
        fourFour = beat.beatsPerBar == 4
        if !beat.countsIn { drillBar = (drillBar ?? -1) + 1 }
        let wasAnticipated = anticipatedNext
        anticipatedNext = false
        guard let current = bar else {
            guard waiting, chordsOn, loaded.contains((pending ?? loop).sound), !finishing, !beat.countsIn,
                  beat.sample >= reach.safe else { return }
            waiting = false
            adoptPending()
            bar = inStepWithTheDrill ? (drillBar ?? 0) % max(1, loop.bars.count) : 0
            heard = true
            upper = nil
            guitar = GuitarHand(sampleRate: sampleRate)
            anticipated = false
            figure = drawFigure()
            nextFigure = drawFigure()
            return
        }
        let restart = pendingRestart
        let compBefore = loop.comp
        let soundBefore = loop.sound
        adoptPending()
        bar = barAfter(current, in: loop, restart: restart, drillBar: drillBar)
        if loop.sound != soundBefore {
            hold(until: max(beat.sample, reach.safe))           // the other sound stops where this one starts
            upper = nil
            guitar = GuitarHand(sampleRate: sampleRate)
        }
        heard = loaded.contains(loop.sound)
        anticipated = wasAnticipated
        if wasAnticipated {
            figure = .push
        } else if loop.comp == compBefore, let drawn = nextFigure {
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

    /// The comp figure for a bar; a strum's bar, in any meter but 4/4, plays On 1.
    private mutating func drawFigure() -> ChordFigure {
        loop.comp?.figure(fourFour: fourFour, random: &random) ?? .onOne
    }

    /// A comp strike: the keys' chord, or the guitar's down-strum.
    private mutating func strike(_ chord: LoopChord, at sample: Int64, hard: Bool, reach: Reach) {
        guard loop.sound == .keys else {
            play(.strumDown, chord, at: sample, hard: hard, reach: reach)
            return
        }
        let placed = placed(sample, reach: reach)
        hold(until: placed)
        let voiced = KeysVoicing.notes(root: chord.pitchClass, quality: chord.quality, after: upper)
        upper = voiced.upper
        for midi in [voiced.bass] + voiced.upper { notes.append(Note(midi: midi, start: placed)) }
        version += 1
    }

    /// One stroke of the guitar's.
    private mutating func play(_ stroke: GuitarStroke, _ chord: LoopChord, at sample: Int64, hard: Bool,
                               reach: Reach) {
        let placed = placed(sample, reach: reach)
        let before = notes.count
        guitar.play(stroke, chord, at: placed, hard: hard, notes: &notes)
        let level = loop.guitarRhythm.level                  // Reggae's, turned up
        for index in before..<notes.count { notes[index].gain *= level }
        version += 1
    }

    /// Where a strike due at `sample` goes: there, or where the audio thread hasn't reached, counted late.
    private mutating func placed(_ sample: Int64, reach: Reach) -> Int64 {
        let placed = max(sample, reach.safe)
        strikes += 1
        if placed > sample {
            lateStrikes += 1
            latestLateness = placed - sample
        }
        return placed
    }

    /// What is sounding holds until `sample`, then is damped: the keys over 0.1 s, a string under the hand.
    private mutating func hold(until sample: Int64) {
        var changed = false
        for index in notes.indices where notes[index].end == .max && notes[index].start < sample {
            notes[index].end = sample
            if notes[index].voice != .key { notes[index].damp = GuitarHand.frames(GuitarStrumming.handStopSeconds,
                                                                                  sampleRate) }
            changed = true
        }
        if changed { version += 1 }
    }

    private mutating func damp(from start: Int64) {
        let before = notes
        notes.removeAll { $0.start >= start }          // due, but not yet heard
        for index in notes.indices where notes[index].end > start {
            notes[index].end = start
            if notes[index].voice != .key { notes[index].damp = GuitarHand.frames(GuitarStrumming.handStopSeconds,
                                                                                  sampleRate) }
        }
        if notes != before { version += 1 }
    }
}

// MARK: - Which bar comes next

private extension ChordSchedule {
    /// The first chord of the bar after `bar`, as it will be once a waiting change comes in; `nil` if it's
    /// empty.
    func nextChord(after bar: Int) -> LoopChord? {
        let source = pending ?? loop
        let restart = pending != nil && pendingRestart
        return source.bars[barAfter(bar, in: source, restart: restart, drillBar: drillBar.map { $0 + 1 })].chord
    }

    /// The bar of `source` a downbeat after `current` plays: the drill's bar in step with it (ADR 0369 D9),
    /// otherwise the next, or the first after *Start from* or once the loop has run out.
    func barAfter(_ current: Int, in source: ChordLoop, restart: Bool, drillBar: Int?) -> Int {
        let count = max(1, source.bars.count)
        if inStepWithTheDrill, let drillBar { return drillBar % count }
        let next = restart ? 0 : current + 1
        return next >= count ? 0 : next
    }
}
