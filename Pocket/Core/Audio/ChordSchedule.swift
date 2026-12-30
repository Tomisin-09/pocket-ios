import Foundation

/// When the chords sound, on the metronome's clock (ADR 0358 D2, D7; ADR 0362; ADR 0431): every beat the timeline
/// passes, sounding or not, and the strikes the rhythm places on it, for the keys or the guitar to play.
/// Like the drone's schedule, this only says what plays: `NoteRenderer` plays it on the audio thread.
///
/// **The loop keeps its place.** Bar 1 plays at the first downbeat of a play, or with a count-in, at the
/// downbeat it counts in to (ADR 0360 D1): chords already playing play on through one. Each downbeat moves on a
/// bar and goes round at the end. A change (an edited bar, *Start from*, Bars, the rhythm, the key or the
/// sound) waits for the next downbeat; *Start from* then begins at its first bar, and a loop that
/// has shrunk under the bar playing goes back to bar 1.
///
/// **A strike sounds until something stops it, or for as long as its rhythm says.** What stops what is each sound's own
/// (`KeysHands`, `GuitarHand`). An empty bar rests: what is sounding is damped at its
/// downbeat, and nothing is pushed into it, though the next bar's chord may be (Push). Stopping, or turning
/// Chords off, damps what is sounding from the first sample the audio thread hasn't reached.
///
/// **Between the beats they land with the drums** (ADR 0431 D4), or with the click's own swing while none play.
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
        /// Its level against a note of a whole chord: an up-strum's string is 6 dB down, one played alone 4.8 dB up.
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
    private var beatsPerBar = 4
    private var figure: ChordFigure = .onOne
    private var nextFigure: ChordFigure?
    /// This bar's chord came in on the previous bar's *and* of 4, and the next one's has.
    private var anticipated = false
    private var anticipatedNext = false
    /// Where the music is, for Bossa's two bars: counted as the drums count, so both fall the same way round.
    private var phrase = DrumPhrase()
    private var keys = KeysHands()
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
            var counted = beat
            counted.chords = bar.map { MetronomeTimeline.ChordsBar(index: $0, count: loop.bars.count) }
            phrase.count(counted, afterAFill: false)
        }
        guard let bar, chordsOn, !finishing, heard, loop.bars.indices.contains(bar) else { return }
        // The chord of this beat: a split bar's second from its beat on (ADR 0372 D1).
        let playing = loop.bars[bar]
        let under = playing.span(ofChordAtBeat: beat.indexInBar, beatsPerBar: beatsPerBar)
        let written = loop.strikes(beatsPerBar: beatsPerBar, bar: phrase.bar)
        if let chord = playing.chord(atBeat: beat.indexInBar), written?.isEmpty != true {
            for strike in written.map({ strikes(of: $0, on: beat.indexInBar, under: under) })
                ?? comped(on: beat.indexInBar, under: under) { play(strike, chord, on: beat, reach: reach) }
        } else if beat.indexInBar == under.lowerBound {
            hold(until: max(beat.sample, reach.safe))           // an empty bar, or half of one: the chords rest
        }
        if beatsPerBar == 4, ChordFigure.anticipation / 2 == beat.indexInBar, nextFigure?.anticipates == true,
           let next = nextChord(after: bar) {
            play(ChordStrike(Double(ChordFigure.anticipation) / 2, .strumDown, loud: loop.sound == .guitar), next,
                 on: beat, reach: reach)
            anticipatedNext = true
        }
    }

    /// The strikes of a bar the rhythm writes that fall on `beat`, with its chord lasting `under`. A strum, or the player's
    /// own, keeps its place in a split bar, and a chord it has nothing under is struck once, where it comes in. A pattern
    /// begins again with the second chord, which is then heard on its own bass (ADR 0431 D2).
    private func strikes(of written: [ChordStrike], on beat: Int, under: Range<Int>) -> [ChordStrike] {
        if loop.picked.pattern != nil { return written.filter { $0.beat == beat - under.lowerBound } }
        guard written.contains(where: { under.contains($0.beat) }) else {
            guard beat == under.lowerBound else { return [] }
            var alone = ChordStrike(Double(beat), .strumDown)
            alone.gain = min(1, written.first?.gain ?? 1)       // Up-strums are turned up, and a down-strum never is.
            return [alone]
        }
        return written.filter { $0.beat == beat }
    }

    /// The figure's strikes on `beat`. The one that brings the bar's chord in is the guitar's harder one, as is a change's,
    /// and every change is struck, whatever the figure (ADR 0372 D4). The keys play them all alike.
    private func comped(on beat: Int, under: Range<Int>) -> [ChordStrike] {
        var places = figure.strikes(beatsPerBar: beatsPerBar)
        if figure.anticipates, !anticipated { places.insert(0, at: 0) }   // nothing came before: on 1
        let first = anticipated ? nil : places.first
        let changes = beat > 0 && beat == under.lowerBound
        if changes, !places.contains(2 * beat) { places.append(2 * beat) }
        return places.filter { $0 / 2 == beat }.sorted().map { place in
            ChordStrike(Double(place) / 2, .strumDown,
                        loud: loop.sound == .guitar && (place == first || (changes && place == 2 * beat)))
        }
    }

    private mutating func downbeat(_ beat: MetronomeTimeline.Beat, reach: Reach) {
        let sameMeter = beatsPerBar == beat.beatsPerBar
        beatsPerBar = beat.beatsPerBar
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
            freshHands()
            anticipated = false
            figure = drawFigure()
            nextFigure = drawFigure()
            return
        }
        let restart = pendingRestart
        let before = loop
        adoptPending()
        bar = barAfter(current, in: loop, restart: restart, drillBar: drillBar)
        if loop.sound != before.sound {
            hold(until: max(beat.sample, reach.safe))           // the other sound stops where this one starts
            freshHands()
        }
        heard = loaded.contains(loop.sound)
        anticipated = wasAnticipated
        if wasAnticipated {
            figure = .push
        } else if loop.picked == before.picked, sameMeter, let drawn = nextFigure {
            figure = drawn
        } else {
            figure = drawFigure()
        }
        nextFigure = drawFigure()
    }

    private mutating func freshHands() {
        keys = KeysHands()
        guitar = GuitarHand(sampleRate: sampleRate)
    }

    private mutating func adoptPending() {
        if let pending { loop = pending }
        pending = nil
        pendingRestart = false
    }

    /// The figure for a bar, which only a rhythm that writes none of its own plays.
    private mutating func drawFigure() -> ChordFigure {
        loop.picked.figure(beatsPerBar: beatsPerBar, random: &random)
    }

    /// One strike by whichever sound plays them, on `beat` or as far after it as the strike says.
    private mutating func play(_ strike: ChordStrike, _ chord: LoopChord, on beat: MetronomeTimeline.Beat,
                               reach: Reach) {
        let placed = placed(beat.sample(ofFourth: strike.fourth), reach: reach)
        switch loop.sound {
        case .keys: keys.play(strike, chord, at: placed, framesPerBeat: beat.framesPerBeat, notes: &notes)
        case .guitar: guitar.play(strike, chord, at: placed, framesPerBeat: beat.framesPerBeat, notes: &notes)
        }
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
        let before = notes
        for index in notes.indices where notes[index].end > sample && notes[index].start < sample {
            notes[index].end = sample
            if notes[index].voice != .key { notes[index].damp = GuitarHand.frames(GuitarStrumming.handStopSeconds,
                                                                                  sampleRate) }
        }
        if notes != before { version += 1 }
    }

    private mutating func damp(from start: Int64) {
        let before = notes.count
        notes.removeAll { $0.start >= start }          // due, but not yet heard
        if notes.count != before { version += 1 }
        hold(until: start)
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
