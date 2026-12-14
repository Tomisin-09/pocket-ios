import Foundation

/// One of the four phases of a command-anchored run (ADR 0045), in the order it plays — the rows of
/// the run setup's Practice Settings (ADR 0221 D1) and the captions under its staircase.
enum RampPhase: CaseIterable, Identifiable {
    case warmup, command, reach, backoff

    var id: Self { self }

    /// The row's title. **Back off** everywhere, never "Back-off" or "Back-up" (ADR 0221 D5).
    var title: String {
        switch self {
        case .warmup: return "Warm-up"
        case .command: return "Command"
        case .reach: return "Reach"
        case .backoff: return "Back off"
        }
    }

    /// The caption under the phase's bars in the staircase.
    var caption: String {
        switch self {
        case .warmup: return "warm-up"
        case .command: return "command"
        case .reach: return "reach"
        case .backoff: return "back off"
        }
    }

    /// Whether the player can switch the phase off — every phase but command (ADR 0221 D2).
    var isOptional: Bool { self != .command }
}

/// The run's **shape** as the player sets it phase by phase (ADR 0221): which phases play, how many
/// rungs each draws and how long each holds — everything about a ramp except its tempos.
///
/// Rung counts are stored as **intermediate stops** (`warmupSteps == 0` ⇒ one warm-up rung, the
/// floor), the unit the stored reach and back-off counts always used. The Steps control shows the
/// rungs *drawn*, which `CommandRamp.rungs(steps:from:to:)` works out (D4). Holds are in intervals:
/// one bar on an exercise (ADR 0344; four until then), one pass on a loop. On an exercise whose drill
/// comes round in whole bars they are read, and stepped, in whole times through it (ADR 0367 D5–D6):
/// see `holdStep` and `inPhrases(of:)`.
struct RunShape: Equatable {
    var includeWarmup = true
    var includeReach = true
    var includeBackoff = true
    var warmupSteps = 0
    var reachSteps = 0
    var backoffSteps = 0
    var warmupHold = 1
    /// The command hold — the dwell (ADR 0078).
    var dwell = 4
    var reachHold = 1
    var backoffHold = 1
    /// The longest hold the controls author, in intervals. **Carried by the shape**, not chosen by the
    /// panel, so the loop's run screen and its block preview can't disagree about it: `Loop.runShape`
    /// sets `loopHoldCeiling`, and everything else takes the exercise's.
    var holdCeiling = RunShape.exerciseHoldCeiling
    /// The intervals a hold steps by (ADR 0367 D5). On an exercise whose drill has a **phrase** it is the
    /// phrase, so a 5-bar drill's holds go 5, 10, 15. Otherwise it is one: a bar on an exercise, a pass on a
    /// loop. Carried by the shape, as the ceiling is, and set only by `inPhrases(of:)`, which reads the holds
    /// in whole steps at the same time.
    var holdStep = 1

    /// The longest hold at this step: the most whole steps that fit within `holdCeiling`. That is 1,000 bars
    /// on a 5-bar drill and 994 on a 7-bar one (ADR 0367 D5).
    var steppedCeiling: Int {
        let step = max(1, holdStep)
        return max(step, holdCeiling / step * step)
    }

    /// An exercise's holds: **1…1,000 bars**, stepped by one, shared by every phase (ADR 0221 D3). Was
    /// 0078's 1…12 intervals of four bars — 48 bars, under two minutes at 100 BPM — until ADR 0270
    /// asked for twenty minutes (250 intervals), and counted in fours until ADR 0344 made the interval
    /// one bar, so a hold can be 3, 5 or 7 bars. It is bars, not time: 1,000 bars is twenty minutes at
    /// 200 BPM in 4/4 and longer below it, and the length line under the staircase says what it costs.
    static let exerciseHoldCeiling = 1000
    /// A loop's holds: 1…32 **passes** (ADR 0226 D3). An interval on a loop is one pass, and a short
    /// loop — a one-bar lick — wants far more than twelve of them; the controls it replaced reached 96.
    static let loopHoldCeiling = 32
    /// Every hold's floor.
    static let minimumHold = 1

    /// Whether the phase plays. Command always does.
    func isOn(_ phase: RampPhase) -> Bool {
        switch phase {
        case .warmup: return includeWarmup
        case .command: return true
        case .reach: return includeReach
        case .backoff: return includeBackoff
        }
    }

    /// Switch an optional phase on or off. Command can't be switched off, so this ignores it.
    mutating func setOn(_ phase: RampPhase, _ isOn: Bool) {
        switch phase {
        case .warmup: includeWarmup = isOn
        case .command: break
        case .reach: includeReach = isOn
        case .backoff: includeBackoff = isOn
        }
    }

    /// Whether the run is command alone — every optional phase switched off.
    var isCommandOnly: Bool { !includeWarmup && !includeReach && !includeBackoff }

    /// The phase's hold, in intervals: each rung's for the optional phases, the dwell for command.
    func hold(_ phase: RampPhase) -> Int {
        switch phase {
        case .warmup: return warmupHold
        case .command: return dwell
        case .reach: return reachHold
        case .backoff: return backoffHold
        }
    }

    /// Set a hold, clamped between one step and `steppedCeiling` — except that a hold **already above**
    /// the ceiling keeps its value as its own ceiling, so a step down walks it down one at a time and a
    /// step up does nothing. Only a loop can hold one: folding its old reps per step into the holds
    /// (ADR 0221 D8) multiplies them out, and 8 reps × a dwell of 12 is 96 passes. Snapping that to the
    /// ceiling on the first tap would change what the loop plays because a button was touched.
    mutating func setHold(_ phase: RampPhase, _ value: Int) {
        let ceiling = max(steppedCeiling, hold(phase))
        let floor = max(Self.minimumHold, holdStep)
        storeHold(phase, min(ceiling, max(floor, value)))
    }

    /// Move a hold by `delta` steps, the − and + of its row: a phrase at a time on a drill that has one
    /// (ADR 0367 D5), otherwise a bar or a pass.
    mutating func stepHold(_ phase: RampPhase, by delta: Int) {
        setHold(phase, hold(phase) + delta * max(1, holdStep))
    }

    /// This shape with its holds **read in whole phrases** of `phrase` bars (ADR 0367 D6). Each hold becomes
    /// the nearest whole number of phrases: a half rounds up, one phrase at least, and no more than fit the
    /// ceiling. From then on each step is a phrase (D5).
    ///
    /// The holds are still bars, so when the phrase changes the same bars are read again in the new one. A
    /// drill with no phrase, or a phrase of one bar, steps by the bar as before (ADR 0344), and so does a
    /// phrase longer than the ceiling, which no hold could play even once. Reading a shape twice in the same
    /// phrase changes nothing.
    func inPhrases(of phrase: Int?) -> RunShape {
        var read = self
        read.holdStep = 1
        guard let phrase, phrase > 1, phrase <= holdCeiling else { return read }
        read.holdStep = phrase
        for phase in RampPhase.allCases {
            read.storeHold(phase, Self.wholePhrases(hold(phase), phrase: phrase, ceiling: read.steppedCeiling))
        }
        return read
    }

    /// `bars` as the nearest whole number of `phrase`-bar phrases, in bars (ADR 0367 D6): a half rounds up,
    /// one phrase at least and `ceiling` at most. 16 bars on a 5-bar drill is 15, 4 is 5, and 10 on a 4-bar
    /// drill is 12.
    static func wholePhrases(_ bars: Int, phrase: Int, ceiling: Int) -> Int {
        let phrase = max(1, phrase)
        let nearest = (2 * max(0, bars) + phrase) / (2 * phrase)
        return min(ceiling, max(1, nearest) * phrase)
    }

    private mutating func storeHold(_ phase: RampPhase, _ value: Int) {
        switch phase {
        case .warmup: warmupHold = value
        case .command: dwell = value
        case .reach: reachHold = value
        case .backoff: backoffHold = value
        }
    }

    /// The phase's stored intermediate-stop count, or `nil` for command, which is always one plateau.
    func steps(_ phase: RampPhase) -> Int? {
        switch phase {
        case .warmup: return warmupSteps
        case .command: return nil
        case .reach: return reachSteps
        case .backoff: return backoffSteps
        }
    }

    /// Set the phase's count from the number of **rungs** the player asked to draw.
    mutating func setRungs(_ phase: RampPhase, _ rungs: Int) {
        let stops = max(0, rungs - 1)
        switch phase {
        case .warmup: warmupSteps = stops
        case .command: break
        case .reach: reachSteps = stops
        case .backoff: backoffSteps = stops
        }
    }
}

/// The tempos a run's phases span — the half of a setup `RunShape` leaves out. Kept apart from the
/// shape because they are edited differently: a pin can be reset to auto, and command is clamped
/// against the floor.
struct RampTempos: Equatable {
    /// The warm-up floor — **Start at** on screen (ADR 0221 D5).
    var working: Int
    var command: Int
    var reach: Int
    var backoff: Int

    /// Where the back-off descends from: the reach when the run summits, else command itself.
    func summit(in shape: RunShape) -> Int {
        shape.includeReach && reach > command ? reach : command
    }

    /// The tempos a phase's rungs climb or descend between, for the rung limit (ADR 0221 D4).
    func span(of phase: RampPhase, in shape: RunShape) -> (from: Int, to: Int) {
        switch phase {
        case .warmup: return (working, command)
        case .command: return (command, command)
        case .reach: return (command, reach)
        case .backoff: return (summit(in: shape), backoff)
        }
    }

    /// Whether the phase has room to draw anything: a floor below command, a reach above it, a back
    /// off below it. Command always does.
    func hasRoom(for phase: RampPhase) -> Bool {
        switch phase {
        case .warmup: return command > working
        case .command: return true
        case .reach: return reach > command
        case .backoff: return backoff < command
        }
    }

    /// The rungs the phase draws at its stored count, clamped to its gap — the number its Steps
    /// control shows, which is always the number drawn (ADR 0221 D4).
    func rungs(of phase: RampPhase, in shape: RunShape) -> Int {
        guard let steps = shape.steps(phase) else { return 1 }
        let span = span(of: phase, in: shape)
        return CommandRamp.rungs(steps: steps, from: span.from, to: span.to)
    }

    /// The most rungs the phase can draw: seven, or the gap when that is smaller.
    func maxRungs(of phase: RampPhase, in shape: RunShape) -> Int {
        let span = span(of: phase, in: shape)
        return CommandRamp.rungs(steps: CommandRamp.maxRungs, from: span.from, to: span.to)
    }
}

extension CommandRamp {

    /// A ramp from a setup's tempos and shape. `backoffOverride` is passed separately because the ramp
    /// derives an unpinned back off itself, from the reach and floor it was given.
    init(tempos: RampTempos, shape: RunShape, backoffOverride: Int?,
         intervalCount: Int, unit: MetronomeIntervalUnit) {
        self.init(working: tempos.working, command: tempos.command, target: tempos.reach,
                  warmupSteps: max(0, shape.warmupSteps), intervalCount: intervalCount, unit: unit,
                  dwellIntervals: max(1, shape.dwell), includeBackoff: shape.includeBackoff,
                  reachSteps: max(0, shape.reachSteps), backoffSteps: max(0, shape.backoffSteps),
                  backoffOverride: backoffOverride,
                  includeWarmup: shape.includeWarmup, includeReach: shape.includeReach,
                  warmupHold: max(1, shape.warmupHold), reachHold: max(1, shape.reachHold),
                  backoffHold: max(1, shape.backoffHold))
    }

    /// Which bars each phase drew: a contiguous index range into `plateaus` per phase, and no entry
    /// for a phase that drew nothing. The staircase captions its phases and lights an open row's
    /// bars (ADR 0221 D1) from this.
    ///
    /// Recovered from the bars rather than carried on them, so it works on any ramp, fitted or not.
    /// The command plateau is the one **at** command — unique, since the warm-up climbs below it, the
    /// reach above and the back off below — falling back to the widest bar if none is. The summit is
    /// the highest bar; everything between command and the summit is reach, everything after it back
    /// off. With Reach off the highest bar is command itself, so there is no reach group.
    static func phaseRanges(of plateaus: [Plateau], command: Int) -> [RampPhase: Range<Int>] {
        guard !plateaus.isEmpty else { return [:] }
        let dwell = plateaus.firstIndex { $0.bpm == command }
            ?? plateaus.indices.max { plateaus[$0].intervals < plateaus[$1].intervals } ?? 0
        let summit = max(dwell, plateaus.indices.max { plateaus[$0].bpm < plateaus[$1].bpm } ?? dwell)
        var ranges: [RampPhase: Range<Int>] = [.command: dwell..<(dwell + 1)]
        if dwell > 0 { ranges[.warmup] = 0..<dwell }
        if summit > dwell { ranges[.reach] = (dwell + 1)..<(summit + 1) }
        if summit < plateaus.count - 1 { ranges[.backoff] = (summit + 1)..<plateaus.count }
        return ranges
    }
}
