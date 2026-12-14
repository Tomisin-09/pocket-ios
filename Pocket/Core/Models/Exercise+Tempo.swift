import Foundation

/// `Exercise`'s **tempo model** — the working / command / reach / backoff anchors, the derivations
/// between them, and the `CommandRamp` a run is launched from (ADR 0045/0046/0075). Split out of
/// `Exercise.swift` to keep each file under the 400-line cap; these are the model's own computed
/// accessors, not a separate concern, so they stay on the type rather than moving to a helper.
extension Exercise {

    /// The warm-up **floor** — the comfortable tempo a session's ramp begins from (ADR
    /// 0045). A clarity alias over the `currentTempo` storage (kept for migration); new
    /// code should prefer this name.
    var workingTempo: Int {
        get { currentTempo }
        set { currentTempo = newValue }
    }

    /// The **effective** command tempo: the measured `commandTempo` once promoted, else the
    /// working tempo (ADR 0045) — an un-promoted exercise's command is taken as where it's
    /// currently practised, so the reach still computes and the UI degrades to the old
    /// light model gracefully.
    var command: Int { commandTempo ?? currentTempo }

    /// Whether a command tempo has been measured/promoted yet (vs falling back to working).
    var hasMeasuredCommand: Bool { commandTempo != nil }

    /// The floor the ramp actually climbs **from** (ADR 0129 sub-decision 1).
    ///
    /// `workingTempo` is a straight alias over `currentTempo`, so an exercise with no promoted command
    /// has **working == command** — and `CommandRamp` then emits neither a warm-up (`command > working`
    /// is false) nor a backoff (the derived backoff lands *on* command, which isn't below it).
    ///
    /// The bug this fixes is a **disagreement**, not an absence. `ExerciseRunView.seedIfNeeded` already
    /// seeds its editor from `TempoStretch.warmupFloorBPM` "so the two start apart, not equal (ADR
    /// 0045)", so a *run* has always climbed properly. This property — the model-level ramp the planner
    /// estimates from — did not, so `SessionEstimate` priced a 59-second flat hold where the screen
    /// actually plays a ~112-second staircase. Deriving the same floor here makes the model describe
    /// what the run performs.
    ///
    /// **Derived, never stored** — it vanishes the moment a real command is promoted, so nothing already
    /// authored is rewritten and there is no migration to owe.
    var rampFloor: Int {
        hasMeasuredCommand ? workingTempo : TempoStretch.warmupFloorBPM(forCommand: command)
    }

    /// The reach derived from the current `command` (ADR 0045): proportional + clamped, the step
    /// sized by how fast the notes go (ADR 0332 D2). The **auto** value, kept pure so a reset-to-auto
    /// affordance can fall back to it. Read `reachTempo` for the effective reach.
    var derivedTarget: Int { autoReach(forCommand: command) }

    /// The auto reach above `tempo` in this drill's rhythm (ADR 0332 D2). A run screen holding an
    /// unsaved command asks with that command, so the reach it shows is the one a save would derive.
    func autoReach(forCommand tempo: Int) -> Int {
        TempoStretch.targetBPM(forCommand: tempo, notesPerBeat: reachNotesPerBeat)
    }

    /// The notes a beat the reach step is sized by: the drill's own rhythm, or one a beat when it
    /// states none (a chord drill), the same count `notesPerMinute(atBPM:)` makes.
    var reachNotesPerBeat: Int { (noteRate ?? .quarters).perBeat }

    /// The **effective** reach (BPM): the pinned `targetTempoOverride` when set, else the auto
    /// `derivedTarget` (ADR 0075). Every surface that renders "the goal" reads this so a pin
    /// shows through. Mirrors `Loop.targetSpeed`.
    var reachTempo: Int { targetTempoOverride ?? derivedTarget }

    /// Whether the reach is a manual pin vs the auto derivation — gates the reset-to-auto affordance.
    var hasTargetOverride: Bool { targetTempoOverride != nil }

    /// The **auto** backoff floor derived from the current command / reach / working (user-testing
    /// note 6) — the fallback for reset-to-auto. Read `backoffTempo` for the effective value.
    /// Takes `rampFloor`, not `workingTempo`, so the backoff shown on a surface can never disagree with
    /// the one `ramp` actually plays (ADR 0129 sub-decision 1).
    var derivedBackoff: Int {
        TempoStretch.backoffBPM(command: command, target: reachTempo, floor: rampFloor)
    }

    /// The **effective** backoff floor (BPM): the pinned `backoffTempoOverride` when set, else the
    /// auto `derivedBackoff` (note 6). Mirrors `reachTempo`.
    var backoffTempo: Int { backoffTempoOverride ?? derivedBackoff }

    /// Whether the backoff is a manual pin vs the auto derivation — gates the reset-to-auto affordance.
    var hasBackoffOverride: Bool { backoffTempoOverride != nil }

    /// The warm-up's intermediate-stop count (ADR 0221 D4) — the stored `rampWarmupSteps`, or, on an
    /// exercise saved before that field existed, the count its old `rampStepBPM` stride implied.
    ///
    /// That derivation is the one the run screen always seeded its stepper with, so the exercise
    /// shows the setting it showed before, and now plays it: the stride walk it replaced rounded
    /// rungs in and out (51 → 61 set to 6 played ten). The first save writes the count, and from then
    /// on the stride is never read.
    var warmupSteps: Int {
        rampWarmupSteps.map { max(0, $0) }
            ?? CommandRamp.intermediateSteps(working: rampFloor, command: command, stepBPM: rampStepBPM)
    }

    /// The tempo a run of this exercise **summits** at: the reach when Reach is on, and command itself
    /// when it's off, because a run that never went above command has nothing to raise to (ADR 0221
    /// D6). The completion offer's raise reads this, and `CommandOffer.canRaise` turns "the summit is
    /// command" into no raise row at all.
    var summitTempo: Int { includeReach ? reachTempo : command }

    /// The run's shape as stored (ADR 0221) — which phases play, how many rungs each draws, how long
    /// each holds. What the run setup seeds from and what `applyRunShape(_:)` writes back.
    ///
    /// Every hold is in **bars** (ADR 0344). An exercise not yet saved since then stores its holds in
    /// intervals of `rampIntervalCount` bars — four, on every drill — so they are multiplied out here:
    /// a dwell of 4 reads as 16 bars, a rung of 1 as 4. The drill plays exactly what it played before
    /// and shows it in bars. After `applyRunShape(_:)` the multiplier is `1` and this is the identity —
    /// the loop's fold (ADR 0221 D8), made for an exercise.
    ///
    /// These are the holds **as stored**. What plays reads them in whole phrases of the drill
    /// (`playedShape`, ADR 0367 D6); the run screen reads them in the phrase of the meter it holds.
    var runShape: RunShape {
        let bars = max(1, rampIntervalCount)
        return RunShape(includeWarmup: includeWarmup, includeReach: includeReach,
                        includeBackoff: includeBackoff,
                        warmupSteps: warmupSteps, reachSteps: max(0, rampReachSteps),
                        backoffSteps: max(0, rampBackoffSteps),
                        warmupHold: max(1, rampWarmupHold) * bars,
                        dwell: max(1, dwellIntervals) * bars,
                        reachHold: max(1, rampReachHold) * bars,
                        backoffHold: max(1, rampBackoffHold) * bars)
    }

    /// Store a run's shape — the one write path for the run screen's Save and Start (ADR 0057) and the
    /// block preview's live edits. Writing the warm-up **count** is what retires the old stride: from
    /// here on `warmupSteps` reads the count, and `rampStepBPM` is never read again (ADR 0221 D4).
    /// Writing the holds in bars with `rampIntervalCount` as `1` retires the four-bar interval the
    /// same way: from here on nothing multiplies them (ADR 0344 D2). Both callers pass a shape already
    /// read in whole phrases, so a save writes the holds as they played (ADR 0367 D6).
    func applyRunShape(_ shape: RunShape) {
        includeWarmup = shape.includeWarmup
        includeReach = shape.includeReach
        includeBackoff = shape.includeBackoff
        rampWarmupSteps = max(0, shape.warmupSteps)
        rampReachSteps = max(0, shape.reachSteps)
        rampBackoffSteps = max(0, shape.backoffSteps)
        rampWarmupHold = max(1, shape.warmupHold)
        dwellIntervals = max(1, shape.dwell)
        rampReachHold = max(1, shape.reachHold)
        rampBackoffHold = max(1, shape.backoffHold)
        rampIntervalCount = 1
    }

    /// The command-anchored **training routine** this exercise prescribes (ADR 0045/0046):
    /// warm up from the working floor to the owned command, dwell there, summit briefly at the
    /// derived reach, then back off below command — each phase with its own switch and hold (ADR
    /// 0221). The single pure seam Practice launches a run from — `engine.run(ramp:)` drives this
    /// `CommandRamp` directly instead of routing through the automator setters. Built entirely from
    /// the saved **native** recipe. Pure and UI-free, so the plateau math stays unit-tested per
    /// AGENTS.md. An interval of **one**, because `runShape` has already multiplied the stored holds
    /// out to bars (ADR 0344 D2). The holds are read in whole phrases of the drill (`playedShape`, ADR
    /// 0367 D6), so every tempo change lands where the drill starts again.
    var ramp: CommandRamp {
        CommandRamp(tempos: RampTempos(working: rampFloor, command: command, reach: reachTempo,
                                       backoff: backoffTempo),
                    shape: playedShape, backoffOverride: backoffTempoOverride,
                    intervalCount: 1, unit: rampIntervalUnit)
    }

    /// Promote a newly-owned tempo to `command` (ADR 0045 / 0075). The auto reach is derived, so
    /// promotion is a single write — but a **pinned** reach (`targetTempoOverride`) that the new
    /// command has caught up to is auto-cleared (a reach must stay above command), reverting to the
    /// auto value. No longer writes the vestigial `targetTempo` (ADR 0075).
    func promoteCommand(to tempo: Int) {
        moveCommand(to: tempo)   // sets aside a rating the move leaves behind (ADR 0250)
        // Bind the achievement to the rhythm it was just measured in (ADR 0121). Every promote runs
        // through here, so the binding can't be forgotten at a call site; `nil` when the drill states
        // no rhythm, which is the honest record of "measured, rhythm unstated".
        commandNotesPerBeat = noteRate?.perBeat
        if let pinned = targetTempoOverride, pinned <= command { targetTempoOverride = nil }
    }

    /// The tempos a warm-up that follows command is worked out from (ADR 0332 D1): the floor the
    /// ramp actually climbs from, and command. `rampFloor`, not `workingTempo`: on an un-measured drill
    /// the stored working *is* command, and the run climbs from a derived floor below it (ADR 0129).
    var warmupAnchor: WarmupAnchor { WarmupAnchor(working: rampFloor, command: command) }

    /// **Move command and carry the warm-up with it, in proportion** (ADR 0332 D1): `promoteCommand`,
    /// then the floor at the same fraction of the new command as it was of the old.
    ///
    /// `anchor` is where a run of step-by-step edits began, held by the screen making them, so the
    /// floor doesn't drift into a fixed gap by re-rounding at every step (`WarmupAnchor`). `nil`
    /// anchors at the tempos as they stand, which is right for a one-off move like the Done screen's
    /// raise. Not used by the run screen's `persist()`, which writes a floor its own steppers have
    /// already carried.
    func promoteCommandCarryingWarmup(to tempo: Int, from anchor: WarmupAnchor? = nil) {
        let floor = (anchor ?? warmupAnchor)
            .floor(forCommand: tempo, lowest: StandaloneMetronomeEngine.bpmRange.lowerBound)
        promoteCommand(to: tempo)
        workingTempo = floor
    }

    /// **Settle** command down to a tempo the player owns cleanly (ADR 0134) — the mirror of
    /// `promoteCommand`, and the reason both live on the model rather than at a call site.
    ///
    /// Three things have to happen alongside the assignment, and each fails *silently* if a caller
    /// forgets it:
    ///
    /// 1. **The warm-up floor comes down too, in proportion** (ADR 0332 D1, which widened ADR 0134's
    ///    rule). `rampFloor` returns `workingTempo` raw once a command is measured, and
    ///    `CommandRamp.plateaus` emits a warm-up only while `command > working`, so a floor left where
    ///    it was could sit at or above the settled command and the ramp would open *at* command with
    ///    no climb, and no error. Carrying it in proportion keeps it below. (`Loop` needs no such
    ///    step: its `rampFloor` forces its own gap and cannot invert.)
    /// 2. **A caught-up backoff pin is cleared.** `plateaus` appends the tail only while
    ///    `backoff < command`, so a pin at or above the new command deletes the backoff outright.
    ///    Clearing reverts to the derived value — the same shape, and the same reason, as
    ///    `promoteCommand`'s reach-pin clear (ADR 0075).
    /// 3. **The rhythm is re-bound.** A settled command is still a measurement, taken in this run's
    ///    rhythm (ADR 0121). `nil` when the drill states no rhythm — the honest record of "measured,
    ///    rhythm unstated".
    ///
    /// A pinned **reach** is deliberately left alone: it was above the old command and is still above
    /// the new one, so the invariant holds and clearing it would throw away a goal the player set.
    /// The two invariant rules are pure and shared, not this method's (`WarmupAnchor`, and
    /// `CommandOffer.survivingBackoffPin`): the run screens hold their setup in `@State` and commit
    /// through `persist()` (ADR 0057), so they cannot route a settle through here — they apply the
    /// same two rules to their local state instead. Sharing the pure helpers is what keeps the two
    /// paths from drifting.
    func settleCommand(to tempo: Int) {
        // Worked out before the move: the anchor is the floor and command as they stood.
        let floor = warmupAnchor.floor(forCommand: tempo,
                                       lowest: StandaloneMetronomeEngine.bpmRange.lowerBound)
        moveCommand(to: tempo)   // sets aside a rating the move leaves behind (ADR 0250)
        workingTempo = floor
        backoffTempoOverride = CommandOffer.survivingBackoffPin(backoffTempoOverride, command: tempo)
        commandNotesPerBeat = noteRate?.perBeat
    }

    /// **Land the Done screen's tempo card** (ADR 0333 D3): command first, through the setter its
    /// direction needs, then the card's warm-up and a reach set by hand.
    ///
    /// Both command setters carry their own invariants — a raise lifts the warm-up in proportion (ADR
    /// 0332 D1) and drops a caught-up reach pin; a settle lowers the warm-up in proportion and drops a
    /// caught-up backoff pin (ADR 0134 §6). The card's warm-up then overwrites the carried one, which
    /// it equals unless the player set it. The routine player lands through here; the standalone run
    /// screen applies the same steps to its own `@State` (ADR 0057).
    func apply(_ change: TempoChange) {
        switch change.revision {
        case .raise(let tempo): promoteCommandCarryingWarmup(to: tempo)
        case .settle(let tempo): settleCommand(to: tempo)
        case .none: break
        }
        if let warmup = change.warmup { setWarmup(warmup) }
        if let reach = change.reach { setReach(reach) }
    }

    /// Set the warm-up floor by hand (ADR 0333 D3). On an un-measured exercise `workingTempo` aliases
    /// command, so command is pinned where it reads first, or writing the floor would drag it down too
    /// — the block preview's rule.
    func setWarmup(_ tempo: Int) {
        if !hasMeasuredCommand { promoteCommand(to: command) }
        workingTempo = tempo
    }

    /// Set the reach by hand (ADR 0333 D3): a pin, kept above command, or no pin when it lands on the
    /// auto reach, as the run screen's reach row does (ADR 0075).
    func setReach(_ tempo: Int) {
        let value = max(command + 1, tempo)
        targetTempoOverride = value == derivedTarget ? nil : value
    }

    /// The Done screen's warm-up and reach for this exercise (ADR 0333 D3). A row hides for a phase the
    /// run doesn't play.
    var doneCompanions: CompanionTempos {
        CompanionTempos(warmup: includeWarmup ? rampFloor : nil,
                        reach: includeReach ? reachTempo : nil,
                        reachPin: targetTempoOverride,
                        reachRule: .notesPerBeat(reachNotesPerBeat),
                        warmupGap: 0)
    }

    /// Whether the routine steps every N **bars** or every N **seconds** — typed view over
    /// `rampIntervalUnitRaw`.
    var rampIntervalUnit: MetronomeIntervalUnit {
        get { MetronomeIntervalUnit(rawValue: rampIntervalUnitRaw) ?? .bars }
        set { rampIntervalUnitRaw = newValue.rawValue }
    }

    /// The time signature as a display string ("4/4", "6/8").
    var timeSignatureLabel: String { "\(beatsPerBar)/\(noteValue)" }

    /// The Italian tempo marking for the current working tempo (ADR 0043, slice 1) —
    /// "Andante", "Allegro", … Pure derived from `currentTempo`.
    var tempoMarking: TempoMarking { TempoMarking.marking(forBPM: Double(currentTempo)) }
}
