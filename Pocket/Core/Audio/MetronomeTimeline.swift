import Foundation

/// The shape and sound of one bar of the standalone metronome's click (ADR 0325): how many ticks make
/// a beat, what each beat sounds as, how the beats group, the swing, and an armed strum pattern's
/// slots. One value, so a change to it is either the **same shape** (a beat tap, a pattern, swing: it
/// applies at once) or a **new shape** (a meter, a subdivision or a grouping: it waits for the next
/// downbeat, ADR 0326 D3). Nothing here reads the engine or `UserDefaults`.
struct ClickGrid: Equatable, Sendable {
    /// Sub-ticks per beat: the subdivision's, or an armed strum pattern's slot resolution.
    var ticksPerBeat: Int
    /// What each beat of the bar sounds as, downbeat first; `nil` is a beat that doesn't sound.
    var beatLevels: [ClickLevel?]
    /// An armed strum pattern's per-slot levels (ADR 0071 R5), wrapping; empty when none is armed.
    var strumLevels: [ClickLevel?] = []
    /// How the bar's beats group (ADR 0326). It sounds only through the row's accents, but it is part
    /// of the bar's shape: the agreed rule is that a new grouping waits for the downbeat.
    var grouping: [Int] = []
    /// Where the second tick of each pair lands, as a fraction of the pair (ADR 0326); 0.5 is straight.
    var swing = 0.5

    var beatsPerBar: Int { max(1, beatLevels.count) }
    var ticksPerBar: Int { max(1, ticksPerBeat) * beatsPerBar }

    /// Whether `other` lays its bar out the same way, so swapping one for the other mid-bar can't move
    /// a downbeat or regroup a bar under way.
    func hasSameShape(as other: ClickGrid) -> Bool {
        max(1, ticksPerBeat) == max(1, other.ticksPerBeat) && beatsPerBar == other.beatsPerBar
            && grouping == other.grouping
    }

    /// Whether ticks pair up for swing: an even number to a beat (Eighths, Sixteenths), swung, and no
    /// strum pattern armed (a strum's slots are its own rhythm).
    var swings: Bool { swing > 0.5 && strumLevels.isEmpty && max(1, ticksPerBeat) % 2 == 0 }

    /// How far after its straight place tick `index` sounds, in ticks: the second of each pair moves
    /// by `(swing − 0.5) × 2`, and the first stays on the grid, so every beat stays where it was.
    func swingDelay(forTick index: Int) -> Double {
        guard swings, index % 2 != 0 else { return 0 }
        return (swing - 0.5) * 2
    }

    /// The plain 4/4 click: an accented downbeat, three beats.
    static let standard = ClickGrid(ticksPerBeat: 1, beatLevels: [.accent, .beat, .beat, .beat])
}

/// The standalone metronome's **sample grid** (ADR 0325): where every tick sounds and how, as a pure
/// value. The scheduler holds one behind a lock and fills it from its own thread; the engine writes
/// tempo, grid and flags into it from the main thread. Everything that used to happen inside the
/// engine's main-thread `tick()` to decide *when* and *how* a click sounds happens here, so it can run
/// off the main thread and be unit-tested without audio.
///
/// **A change never takes back a queued click.** `AVAudioPlayerNode` can only cancel everything it
/// holds, which would cut off a ringing cymbal or chord, so nothing here flushes. A tempo change
/// splices at the last queued tick (`MetronomeGrid.reanchoredOrigin`, ADR 0047). A new grid shape
/// starts a new **segment** at the next downbeat. Clicks already queued play as queued, so the
/// look-ahead is kept short.
struct MetronomeTimeline: Sendable {

    /// One click to hand to the voice.
    struct Event: Equatable, Sendable {
        let sampleTime: Int64
        let level: ClickLevel
    }

    /// Where the listener is: the render head minus the output latency, read against the grid.
    struct Heard: Equatable, Sendable {
        /// Beats since the play stretch began. Never reset by a tempo, meter or subdivision change.
        let beat: Int
        /// The beat's place in its bar (0 is the downbeat), in the meter that was sounding.
        let beatInBar: Int
        /// The bar the withdrawal cycle is on (ADR 0132 §7), or `nil` with no cycle running.
        let drillBar: Int?
        /// The tick's place in its beat (0 is the beat itself), so the dots between beats can light
        /// when their tick sounds (ADR 0326). Read with swing, so a swung tick lights when it sounds.
        let tickInBeat: Int
        /// Bars since the play stretch began, counted across meter changes: what the playing view's
        /// title counts (ADR 0363 D3).
        var bar = 0
        /// The heard bar's length in beats, in the meter that was sounding (ADR 0363 D8).
        var beatsPerBar = 4
    }

    /// A stretch of grid with one shape. Ticks are counted from the segment's own tick 0, which is
    /// always a downbeat, so every bar boundary is a multiple of `grid.ticksPerBar`.
    private struct Segment: Sendable {
        var grid: ClickGrid
        var bpm: Int
        /// Sample at which tick 0 sounds; `nil` until the node has rendered.
        var origin: Int64?
        /// Index of the last tick handed to the voice.
        var scheduledThrough = -1
        /// Beats since the play stretch began, at tick 0.
        var firstBeat = 0
        /// Bars since the play stretch began, at tick 0, which is always a downbeat.
        var firstBar = 0
        /// ADR 0132 §8's cycle origin, in this segment's ticks. A new segment starts without one, so
        /// a meter or subdivision change restarts the cycle full, as a re-anchor always did.
        var drillOriginTick: Int?

        func framesPerTick(sampleRate: Double) -> Double {
            60.0 / Double(max(1, bpm)) * sampleRate / Double(max(1, grid.ticksPerBeat))
        }
    }

    let sampleRate: Double
    private var current: Segment
    /// The segment a boundary just closed, kept until the listener has heard past the boundary, so
    /// the last beats of the old meter still light the right dot.
    private var previous: Segment?
    /// A new shape waiting for the next downbeat.
    private(set) var pendingGrid: ClickGrid?
    /// The withdrawal in force, exclusions applied (ADR 0132 §4).
    var withdrawal: ClickWithdrawal = .off
    /// A count-in is sounding: a strum pattern waits and the meter's pulse plays (ADR 0071 R5 · 0052).
    var countingIn = false
    /// The beats a count-in plays, counted from the play stretch's first, as `Heard.beat` counts them:
    /// the drone and the chords don't come in on one (ADR 0360 D1). `nil` with no count-in.
    var countInBeats: Range<Int>?
    /// The click is turned off: none of it is queued but a count-in's beats (ADR 0423).
    var clickIsOff = false

    init(sampleRate: Double, bpm: Int, grid: ClickGrid) {
        self.sampleRate = sampleRate
        current = Segment(grid: grid, bpm: bpm)
    }

    var bpm: Int { current.bpm }
    var grid: ClickGrid { current.grid }
    var origin: Int64? { current.origin }
    var scheduledThrough: Int { current.scheduledThrough }
    var drillOriginTick: Int? {
        get { current.drillOriginTick }
        set { current.drillOriginTick = newValue }
    }

    // MARK: - Writes from the engine

    /// A fresh play stretch (start or resume): beat 0 is placed on the next fill, ahead of the render
    /// head, and a waiting shape takes over now since there is no bar to finish.
    mutating func restart() {
        current = Segment(grid: pendingGrid ?? current.grid, bpm: current.bpm)
        pendingGrid = nil
        previous = nil
    }

    /// Change the tempo without moving the click being heard: the last queued tick keeps its sample
    /// and the next one lands a new interval after it, so the bar carries on (ADR 0047). Says what moved, for
    /// notes already placed between the clicks to come; `nil` with nothing queued yet.
    @discardableResult
    mutating func setTempo(_ bpm: Int) -> Retiming? {
        let bpm = max(1, bpm)
        guard bpm != current.bpm else { return nil }
        let old = current.framesPerTick(sampleRate: sampleRate)
        current.bpm = bpm
        let last = current.scheduledThrough
        guard let origin = current.origin, last >= 0 else { return nil }
        let new = current.framesPerTick(sampleRate: sampleRate)
        current.origin = MetronomeGrid.reanchoredOrigin(origin: origin, scheduledThrough: last,
                                                        oldSubInterval: old, newSubInterval: new)
        let anchor = origin + MetronomeGrid.frames(last, interval: old)
        let swung = Int64((current.grid.swingDelay(forTick: last) * old).rounded())
        return Retiming(anchor: anchor, queuedThrough: anchor + swung, ratio: new / old)
    }

    /// Hand over the grid the engine's settings describe. While stopped or paused it applies now.
    /// Playing, the same shape (a beat tap, a strum's levels) applies to the next unqueued tick and a
    /// new shape waits for the next downbeat. Idempotent, so the engine can send it every tick.
    mutating func setGrid(_ grid: ClickGrid, playing: Bool) {
        guard playing else {
            current.grid = grid
            pendingGrid = nil
            return
        }
        if grid.hasSameShape(as: current.grid) {
            current.grid = grid
            pendingGrid = nil
        } else if grid != pendingGrid {
            pendingGrid = grid
        }
    }

    // MARK: - The scheduler's fill

    /// Every tick whose sample falls inside the look-ahead, in order, with its level. A waiting shape
    /// takes over at the first unqueued downbeat. The first fill after a restart places tick 0
    /// `leadFrames` ahead of the render head.
    mutating func fill(renderSample: Int64, horizonFrames: Int64, leadFrames: Int64) -> [Event] {
        fillBars(renderSample: renderSample, horizonFrames: horizonFrames, leadFrames: leadFrames).clicks
    }

    /// One look-ahead: the clicks to queue, and every beat passed.
    struct Fill: Equatable, Sendable {
        var clicks: [Event] = []
        /// Every beat passed, sounding or not, for the chords and the drums (ADR 0358 D2, D7; 0361).
        var beats: [Beat] = []

        /// Each downbeat passed, **whether or not it clicks**: a downbeat turned off in the beat row, or
        /// dropped by click withdrawal, is still where the bar begins, and the band keeps to it (ADR 0353
        /// D6).
        var downbeatBeats: [Beat] { beats.filter(\.isDownbeat) }
        /// Where each of them falls.
        var downbeats: [Int64] { downbeatBeats.map(\.sample) }
    }

    /// One beat as the band reads it: where it falls in the bar, where its *and* falls, how long it is,
    /// and what click withdrawal does to its bar.
    struct Beat: Equatable, Sendable {
        let sample: Int64
        /// 0 is the downbeat.
        let indexInBar: Int
        let beatsPerBar: Int
        /// Halfway to the next beat, swung as the click's eighths are: on a click in eighths the *and*
        /// is a tick and takes its swing; on sixteenths it is the beat's third sixteenth, which swing
        /// leaves where it is; on quarters and triplets it is halfway, straight. Placed at the tempo of
        /// the moment, so a tempo change before it arrives moves it by a fraction of that change.
        let andSample: Int64
        /// One of the count-in's beats (`countInBeats`): nothing that isn't playing yet comes in on it.
        var countsIn = false
        /// The beat's length in frames, at the tempo of the moment: where a triplet's notes fall
        /// (ADR 0361 D2).
        var framesPerBeat: Double = 0
        /// What click withdrawal leaves of the beat's bar (ADR 0132): the drums thin with the click
        /// (ADR 0361 D4). `.full` with no withdrawal running.
        var withdrawal: ClickWithdrawal.Level = .full
        /// The click's ticks to a beat, and where the second of each pair of them lands (0.5 when it doesn't swing):
        /// where it plays sixteenths, a groove's land on them (ADR 0390 D2).
        var ticksPerBeat = 1
        var swing = 0.5

        var isDownbeat: Bool { indexInBar == 0 }
    }

    /// `fill`, with every beat as well as the clicks.
    mutating func fillBars(renderSample: Int64, horizonFrames: Int64, leadFrames: Int64) -> Fill {
        if current.origin == nil { current.origin = renderSample + leadFrames }
        var fill = Fill()
        while let origin = current.origin {
            let next = current.scheduledThrough + 1
            let perTick = current.framesPerTick(sampleRate: sampleRate)
            let sample = origin + MetronomeGrid.frames(next, interval: perTick)
                + Int64((current.grid.swingDelay(forTick: next) * perTick).rounded())
            guard sample <= renderSample + horizonFrames else { break }
            if let pending = pendingGrid, next % current.grid.ticksPerBar == 0 {
                beginSegment(grid: pending, atTick: next, sample: sample)
                continue
            }
            // The click's level first: it captures the withdrawal cycle's origin, which the beat reads.
            let level = level(forTick: next, ticksPerBeat: current.grid.ticksPerBeat)
            if next % max(1, current.grid.ticksPerBeat) == 0 {
                fill.beats.append(beat(atTick: next, sample: sample, origin: origin, perTick: perTick))
            }
            if let level, isClicked(next) {
                fill.clicks.append(Event(sampleTime: sample, level: level))
            }
            current.scheduledThrough = next
        }
        return fill
    }

    /// Whether a tick that sounds is queued, or `clickIsOff` keeps it back.
    private func isClicked(_ tick: Int) -> Bool {
        !clickIsOff || countInBeats?.contains(current.firstBeat + tick / max(1, current.grid.ticksPerBeat)) == true
    }

    /// The first beat of the play stretch still to be filled.
    var nextBeat: Int {
        let perBeat = max(1, current.grid.ticksPerBeat)
        return current.firstBeat + (current.scheduledThrough + perBeat) / perBeat
    }

    private func beat(atTick tick: Int, sample: Int64, origin: Int64, perTick: Double) -> Beat {
        let grid = current.grid
        let perBeat = max(1, grid.ticksPerBeat)
        let and: Int64
        if perBeat % 2 == 0 {
            let andTick = tick + perBeat / 2
            and = origin + MetronomeGrid.frames(andTick, interval: perTick)
                + Int64((grid.swingDelay(forTick: andTick) * perTick).rounded())
        } else {
            and = origin + Int64(((Double(tick) + Double(perBeat) / 2) * perTick).rounded())
        }
        let counted = current.firstBeat + tick / perBeat
        return Beat(sample: sample, indexInBar: (tick / perBeat) % grid.beatsPerBar,
                    beatsPerBar: grid.beatsPerBar, andSample: and, countsIn: countInBeats?.contains(counted) ?? false,
                    framesPerBeat: perTick * Double(perBeat), withdrawal: withdrawalLevel(forTick: tick),
                    ticksPerBeat: perBeat, swing: grid.swings ? grid.swing : 0.5)
    }

    /// The withdrawal level of the bar `tick` is in, as `level(forTick:)` decided it: `.full` with no
    /// withdrawal running, or before its cycle has an origin.
    private func withdrawalLevel(forTick tick: Int) -> ClickWithdrawal.Level {
        guard withdrawal != .off, let origin = current.drillOriginTick else { return .full }
        let bar = ClickWithdrawal.barIndex(forTick: tick, originTick: origin, ticksPerBeat: current.grid.ticksPerBeat,
                                           beatsPerBar: current.grid.beatsPerBar)
        return withdrawal.level(atBar: bar)
    }

    /// Close the current segment at `tick` (a downbeat) and open one with the new shape there.
    private mutating func beginSegment(grid: ClickGrid, atTick tick: Int, sample: Int64) {
        pendingGrid = nil
        guard tick > 0 else {
            current.grid = grid            // nothing queued yet: just take the new shape
            return
        }
        previous = current
        current = Segment(grid: grid, bpm: current.bpm, origin: sample,
                          firstBeat: current.firstBeat + tick / max(1, current.grid.ticksPerBeat),
                          firstBar: current.firstBar + tick / current.grid.ticksPerBar)
    }

    // MARK: - How a tick sounds

    /// The level for a tick of the current segment, or `nil` to schedule nothing. The precedence is
    /// `count-in > warning > withdrawal > strum pattern > meter` (ADR 0132 §4; the warning's audible
    /// half is deferred). Withdrawal and a strum pattern are never both active (an armed pattern
    /// excludes withdrawal), so that edge is exclusive rather than ordered. Captures the withdrawal
    /// cycle's origin on the first eligible tick, and drops it the moment withdrawal stops applying.
    mutating func level(forTick tick: Int, ticksPerBeat: Int) -> ClickLevel? {
        switch withdrawalVerdict(forTick: tick, ticksPerBeat: ticksPerBeat) {
        case .silent: return nil
        // The row's own downbeat (ADR 0326 D5): withdrawal only ever takes clicks away, so a downbeat
        // the player turned off stays off and a ghosted one stays soft. A row without one is the
        // pre-0326 grid, an accent.
        case .downbeat:
            guard let downbeat = current.grid.beatLevels.first else { return .accent }
            return downbeat
        case .unchanged: break
        }
        let strum = current.grid.strumLevels
        if !strum.isEmpty, !countingIn {
            return strum[((tick % strum.count) + strum.count) % strum.count]
        }
        let perBeat = max(1, ticksPerBeat)
        guard tick % perBeat == 0 else { return .subdivision }
        let beats = current.grid.beatLevels
        guard !beats.isEmpty else { return .beat }
        let beat = tick / perBeat
        return beats[((beat % beats.count) + beats.count) % beats.count]
    }

    private mutating func withdrawalVerdict(forTick tick: Int,
                                            ticksPerBeat: Int) -> ClickWithdrawal.TickVerdict {
        guard withdrawal != .off else {
            current.drillOriginTick = nil
            return .unchanged
        }
        let origin = current.drillOriginTick ?? captureDrillOrigin(eligibleAt: tick, ticksPerBeat: ticksPerBeat)
        return withdrawal.verdict(forTick: tick, originTick: origin, ticksPerBeat: ticksPerBeat,
                                  beatsPerBar: current.grid.beatsPerBar)
    }

    /// Capture the tick the withdrawal cycle counts bar 0 from: the next downbeat at or after `tick`
    /// (ADR 0132 §8).
    @discardableResult
    mutating func captureDrillOrigin(eligibleAt tick: Int, ticksPerBeat: Int) -> Int {
        let origin = ClickWithdrawal.originTick(eligibleAt: tick, ticksPerBeat: ticksPerBeat,
                                                beatsPerBar: current.grid.beatsPerBar)
        current.drillOriginTick = origin
        return origin
    }

    // MARK: - What the listener hears

    /// The beat at the render head minus the output latency, so the lit dot lands on the click you
    /// hear rather than leading it. `nil` before the first beat sounds. Reads the closed segment while
    /// the listener hasn't yet reached the boundary the scheduler has already crossed.
    func heard(renderSample: Int64, latencyFrames: Int64) -> Heard? {
        let position = renderSample - latencyFrames
        if let heard = heard(at: position, in: current) { return heard }
        return previous.flatMap { heard(at: position, in: $0) }
    }

    private func heard(at position: Int64, in segment: Segment) -> Heard? {
        guard let origin = segment.origin else { return nil }
        let perTick = segment.framesPerTick(sampleRate: sampleRate)
        let ticksPerBeat = max(1, segment.grid.ticksPerBeat)
        let perBeat = perTick * Double(ticksPerBeat)
        let offset = Double(position - origin)
        guard perBeat > 0, offset >= -perBeat * 1e-6 else { return nil }
        let beat = max(0, Int(floor(offset / perBeat + 1e-9)))
        let drillBar = segment.drillOriginTick.map {
            ClickWithdrawal.barIndex(forTick: beat * ticksPerBeat, originTick: $0,
                                     ticksPerBeat: ticksPerBeat, beatsPerBar: segment.grid.beatsPerBar)
        }
        return Heard(beat: segment.firstBeat + beat, beatInBar: beat % segment.grid.beatsPerBar,
                     drillBar: drillBar,
                     tickInBeat: tick(at: max(0, offset), perTick: perTick, grid: segment.grid) % ticksPerBeat,
                     bar: segment.firstBar + beat / segment.grid.beatsPerBar, beatsPerBar: segment.grid.beatsPerBar)
    }

    /// The tick sounding `offset` frames into a segment. Swung, the second of each pair begins where
    /// it sounds, not halfway through the pair.
    private func tick(at offset: Double, perTick: Double, grid: ClickGrid) -> Int {
        guard perTick > 0 else { return 0 }
        guard grid.swings else { return Int(floor(offset / perTick + 1e-9)) }
        let pair = floor(offset / (perTick * 2) + 1e-9)
        let into = offset - pair * perTick * 2
        return Int(pair) * 2 + (into + 1e-9 >= grid.swing * perTick * 2 ? 1 : 0)
    }
}
