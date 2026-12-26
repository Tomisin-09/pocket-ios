import SwiftData
import SwiftUI

// MARK: - Actions

/// The `ExerciseRunView` run-setup behaviour — seed / persist / start plus the tempo + reach clamps
/// (ADR 0057 write-path discipline, ADR 0075 reach override). Split out of `ExerciseRunView.swift`
/// to keep each file under the 400-line cap; the view's edit state is module-internal so this
/// extension can drive it.
extension ExerciseRunView {

    /// Whether the ⓘ sheet's linked songs may be tapped through to their player (ADR 0172).
    ///
    /// The route is offered from a run screen that is **set up but not running, and standing on its
    /// own**. Both halves matter, and each is the guard this file already uses three times over for
    /// affordances of exactly this kind:
    ///
    /// - **Not running.** The player takes the audio session and a keep-awake lease of its own.
    ///   Leaving a live run to it would strand the run rather than end it.
    /// - **Not in a routine.** Inside a session the back chevron belongs to the routine player, and
    ///   there is no stack of this screen's own to push a song onto.
    ///
    /// Where either fails the sheet is handed `nil` and its song rows draw as plain text, exactly as
    /// they did before — a row that looks tappable and isn't is worse than one that never offered.
    var canLeaveForSong: Bool { !isRunning && routineContext == nil }

    /// What the ⓘ sheet is handed for its song rows — the handler, or `nil` to leave them as plain
    /// text. A `guard` returning an explicit closure, not a ternary over a method reference: the
    /// ternary form gives the type-checker nothing to resolve `nil` against, and it fails somewhere
    /// unrelated — first as "ambiguous use of `init`" on the nearest view in the body, then as an
    /// outright "failed to produce diagnostic".
    ///
    /// Mutating `@State` from inside the escaping closure is fine: `State`'s setter is `nonmutating`,
    /// so it writes through the wrapper's own storage rather than through the captured `self`.
    var songTapHandler: ((Song) -> Void)? {
        guard canLeaveForSong else { return nil }
        // Stage and close. The push waits for `onDismiss` — presenting into a dismissing sheet
        // drops it.
        return { song in
            songRoute.stage(song)
            showingDetail = false
        }
    }

    /// The caption under the live BPM — the tempo marking, plus the **rhythm** the drill is played in
    /// when it declares one ("BPM · Allegro · 16ths"). The big number stays the BPM the player set;
    /// this only says what that BPM is counting, which is the fact a bare tempo omits (device pass
    /// 2026-07-29). Lives here rather than in the view body to keep that file under the 400-line cap.
    var liveTempoCaption: String {
        let marking = "BPM · \(engine.tempoMarking.name)"
        guard let noteRate = exercise.noteRate else { return marking }
        return "\(marking) · \(noteRate.compactLabel)"
    }

    /// Seed the editor once. With a measured command, load the saved tempos as-is; without one
    /// (first open), default command to the exercise's current tempo and working to a sensible
    /// floor below it — so the two start apart, not equal (ADR 0045).
    func seedIfNeeded() {
        guard !seeded else { return }
        let range = StandaloneMetronomeEngine.bpmRange
        if exercise.hasMeasuredCommand {
            command = exercise.command
            working = exercise.workingTempo
        } else {
            command = exercise.currentTempo
            working = max(range.lowerBound, TempoStretch.warmupFloorBPM(forCommand: command))
        }
        // On an exercise saved before ADR 0221 the warm-up count is derived from its old stride — the
        // one derivation the planner and the block preview read too, so all three agree.
        shape = exercise.runShape
        targetOverride = exercise.targetTempoOverride
        backoffOverride = exercise.backoffTempoOverride
        // The click as stored (ADR 0365), and the band (ADR 0368). The engine holds them, and the Backing
        // rows' edits, until Start or Save, so the rows, the sheets and the run all read one value.
        engine.setClick(of: exercise)
        engine.setBand(of: exercise)
        // In that meter, before the baseline: the holds Save compares are read in its phrase (ADR 0367 D6).
        refreshPhrase()
        // In a routine, a naturally-finished ramp auto-advances the session (ADR 0071) — and logs the
        // block as a completed unit-run first (ADR 0117), *before* advancing, since advancing tears
        // this screen down. Fires only on the ramp's own completion, never on a manual stop. The
        // standalone path replaces this hook in `armCompletionOffer`, which logs the same way.
        if let routineContext {
            engine.onRampFinished = {
                logCompletedRun()
                routineContext.onFinished()
            }
        }
        seeded = true
        baseline = current
    }

    /// Write the current setup to the model — shared by Save Changes and Start so the two write
    /// paths never diverge (ADR 0057). Re-baselines so the Save Changes button hides.
    func persist() {
        exercise.workingTempo = working
        exercise.promoteCommand(to: command)          // command; auto-clears a caught-up pin
        // Write the reach pin after promoteCommand (which drops a caught-up one) — always above
        // command here, so it survives — or clear it when reset to auto (ADR 0075).
        exercise.targetTempoOverride = targetOverride
        exercise.rampIntervalUnit = .bars
        // Holds in bars, the interval as one (ADR 0344), read in whole phrases of the drill (ADR 0367 D6):
        // the screen keeps them as saved, so the next change of phrase reads the bars the store has.
        shape = playedShape
        exercise.applyRunShape(shape)
        exercise.backoffTempoOverride = backoffOverride
        exercise.setClick(engine.feel)                // meter, row, grouping, subdivision, swing (ADR 0365)
        exercise.setBand(engine.exerciseBand)         // the click's mix, the drone, the drums (ADR 0368)
        modelContext.saveOrLog()
        baseline = current
    }

    /// Save the tuning without starting a run (ADR 0057). Leaving still discards *unsaved* edits.
    func saveChanges() {
        persist()
        haptic(.medium)
    }

    /// Auto-start on arrival in a routine when the context asks (Settings-gated; never the first
    /// block). An exercise needs no separate visual count-in — `commitAndStart` runs the engine's own
    /// audible metronome count-in (per the Count-in setting), so a routine block gets the same lead-in
    /// as a standalone run instead of a doubled one.
    func maybeAutoStart() {
        if routineContext?.autoStart == true, !isRunning { commitAndStart() }
    }

    /// Persist the edits and hand the routine to this screen's own engine in one tap.
    func commitAndStart() {
        takePlayback.stop()
        hear.stop()
        persist()
        // Stamp the exercise as practised now, so the planner's dueness / warm-up LRU advance
        // (V2 planner Slice 1). Persist() already saved; this rides the next context save.
        exercise.markPracticed()
        modelContext.saveOrLog()
        // Start the practice log's clock (ADR 0117) — consumed by whichever completion hook fires.
        runStartedAt = .now
        // Standalone: arm the post-run completion offer (ADR 0079), capturing the reach being run so
        // the screen's copy/target stay stable even if the returned setup is edited afterward. In a
        // routine the hook is the player's advance (set in `seedIfNeeded`), so leave it untouched.
        if routineContext == nil { armCompletionOffer() }
        // Meter → accents + count-in length (ADR 0052); a rhythm drill's click follows the strum
        // pattern (ADR 0071 R5) unless Settings opts out. Both set before `run(ramp:)` so the grid holds.
        // The click `persist()` just stored: the meter, row, grouping, subdivision and swing (ADR 0365 D4),
        // and the band, which plays under a strum pattern too (ADR 0368 D8).
        engine.setClick(of: exercise)
        engine.setBand(of: exercise)
        engine.setStrumPattern(runStrumPattern)
        // If a take is armed, arm the record session + start capture *before* the engine runs, so its
        // `configureSession()` (guarded) leaves `.playAndRecord` in place rather than flipping mid-run
        // (ADR 0069). The exercise's count-in is the engine's audible metronome, so a speaker take
        // catches a couple of count-in clicks; a headphone take stays clean.
        recorder.beginArmedTake()
        engine.setBandDuck(bandDuck)        // before anything sounds (ADR 0360 D2)
        engine.run(ramp: routine)
        if !isRunning { finishTakeIfNeeded() }  // refused, with a call on (ADR 0405 D8)
        haptic(.medium)
    }

    /// Wire `onRampFinished` to raise the post-run completion screen for a standalone run (ADR 0079).
    /// Fires only when the ramp runs its full course, never on a manual stop. The summit and command
    /// are snapshotted now so the offer is stable regardless of later edits.
    ///
    /// With Reach off the run never went above command, so the summit **is** command and the screen
    /// offers no raise (ADR 0221 D6) — `CommandOffer.canRaise` reads that as nothing to raise to.
    private func armCompletionOffer() {
        let summitedReach = shape.includeReach ? reach : command
        let summitedCommand = command
        engine.onRampFinished = {
            logCompletedRun()
            completion = RunCompletion(reach: summitedReach, command: summitedCommand)
        }
    }

    /// Append this run to the **practice log** (ADR 0117) — one row per completed unit-run, at the
    /// natural-completion seam shared by a standalone run and a routine block.
    ///
    /// The logged tempo is **command**, not the summited reach: command is the tempo the drill is
    /// consolidated at and the one a promote moves, so it is what the per-exercise trajectory should
    /// trace. It is read before the Done screen's optional promote lands, so the row records the tempo
    /// that was actually played rather than the one the player agreed to next.
    ///
    /// The rhythm comes from the **command's** note rate where the exercise binds one (ADR 0121) —
    /// the label describes the measurement — falling back to the drill's current rate. Without it a
    /// trajectory would read a rhythm change as progress that never happened. Purely factual: no part
    /// of this says how well anything was played (ADR 0070).
    func logCompletedRun() {
        guard let startedAt = runStartedAt else { return }
        runStartedAt = nil
        PracticeLogWriter.log(kind: .exercise,
                              startedAt: startedAt,
                              unitUID: exercise.uid,
                              routineUID: routineContext?.routineUID,
                              tempoBPM: command,
                              notesPerBeat: (exercise.commandNoteRate ?? exercise.noteRate)?.perBeat,
                              unitLabel: exercise.name,
                              into: modelContext)
    }

    /// The tempo anchors the standalone completion screen sizes its revision offer from (ADR 0079,
    /// widened by ADR 0134). The reach/command are the run's own snapshot, so later edits can't
    /// retroactively change what was offered; the settle target is `derivedBackoff` — the tempo this
    /// run's tail actually played, minutes ago (§3).
    func completionAnchors(_ finished: RunCompletion) -> CommandOffer.Anchors {
        let range = StandaloneMetronomeEngine.bpmRange
        return .init(command: finished.command,
                     floor: range.lowerBound, ceiling: range.upperBound,
                     raiseTarget: CommandOffer.raisedCommand(reach: finished.reach,
                                                             ceiling: range.upperBound),
                     settleTarget: exercise.derivedBackoff)
    }

    /// Commit the post-run completion screen (ADR 0079, ADR 0134) — the same `RoutineBlockDoneView` a
    /// routine block finishes on, reused for a standalone run: an optional mastery self-rating, an
    /// optional journal note, and the opt-in tempo card, committed together in the one Finish. Each
    /// may be a no-op (unchanged rating, empty note, card off). When accepted, `change` carries the
    /// chosen command *and* its direction, and the warm-up and reach the card showed (ADR 0333 D3) —
    /// already clamped by the screen's steppers; everything goes through the single write path
    /// (`persist`, ADR 0057) — there's no following Start, so this *is* the commit.
    func commitCompletion(mastery: Int?, note: String, kind: EntryKind, change: TempoChange?) {
        // Stamped before the revision lands: `commitAndStart` already persisted this run's command,
        // so the rating records the tempo actually played, and the `persist()` below moves the
        // command off it when a raise was accepted (ADR 0169).
        exercise.rateMastery(mastery)
        // The note keeps the move it was written with (ADR 0348), beside the tempo it was played at.
        _ = JournalWriter.add(to: .exercise(exercise), text: note, kind: kind,
                              commandMove: change?.revision, into: modelContext)
        switch change?.revision {
        case .raise(let tempo):
            carryCommand(to: tempo)                   // the warm-up rises with it (ADR 0332 D1)
        case .settle(let tempo):
            // Through the **local** setup state, not `exercise.settleCommand`: `persist()` rewrites
            // `workingTempo` and re-promotes from these `@State` values (ADR 0057), so a direct model
            // write would be clobbered a line later. The two invariant rules are the shared pure ones
            // either way (ADR 0134 §6) — the floor comes down with command, in proportion (ADR 0332
            // D1), and a caught-up backoff pin drops, or `CommandRamp` silently loses its warm-up and
            // its tail.
            carryCommand(to: tempo)
            backoffOverride = CommandOffer.survivingBackoffPin(backoffOverride, command: command)
        case .none:
            break
        }
        // Then the card's own rows (ADR 0333 D3): the warm-up it showed, which is the carried one
        // unless the player set it, and a reach set by hand.
        if let warmup = change?.warmup { working = clampWorking(warmup); warmupAnchor = nil }
        if let reach = change?.reach { pinReach(reach) }
        persist()
        haptic(.light)
        completion = nil
    }

    /// The strum pattern the run should sound — a rhythm drill's pattern, unless the user turned off
    /// "Strumming click follows the pattern" (Settings); `nil` ⇒ a standard metronome click.
    var runStrumPattern: StrumPattern? {
        guard AppSettings.strumClickFollowsPattern else { return nil }
        return exercise.strumPattern ?? exercise.strumChordSheet?.strumPattern
    }

    // Steps are pure (`StepperButton` owns the ±/hold-repeat haptics); the typed setters keep their
    // own single haptic. Both clamp through the shared helpers below.
    func adjustWorking(by delta: Int) { working = clampWorking(working + delta); warmupAnchor = nil }
    func adjustCommand(by delta: Int) { carryCommand(to: command + delta) }
    func setWorking(_ value: Int) {
        working = clampWorking(value); warmupAnchor = nil; haptic(.light)
    }
    func setCommand(_ value: Int) { carryCommand(to: value); haptic(.light) }

    /// Move the held command and carry the warm-up with it in proportion (ADR 0332 D1), worked out
    /// from where this run of edits began (`warmupAnchor`), so stepping doesn't drift into a fixed
    /// gap. The one path every command edit on this screen takes, the Done screen's included.
    func carryCommand(to value: Int) {
        let anchor = warmupAnchor ?? WarmupAnchor(working: working, command: command)
        warmupAnchor = anchor
        command = clampCommand(value)
        working = anchor.floor(forCommand: command,
                               lowest: StandaloneMetronomeEngine.bpmRange.lowerBound)
        clearOverrideIfCaughtUp()
    }

    /// Pin the reach to a nudged value (no haptic — `StepperButton` owns it). Clamped **above**
    /// command; landing exactly on the auto value clears the pin so the caption reverts to "auto".
    func adjustReach(by delta: Int) { pinReach((targetOverride ?? autoReach) + delta) }

    /// Pin the reach to a typed value (ADR 0075) — same clamp, with the type-commit haptic.
    func setReach(_ value: Int) { pinReach(value); haptic(.light) }

    /// Clear the pin — the reach falls back to the auto derivation above the current command.
    func resetReach() { targetOverride = nil; haptic(.light) }

    func pinReach(_ value: Int) {
        let upper = StandaloneMetronomeEngine.bpmRange.upperBound
        let clamped = min(upper, max(command + 1, value))
        targetOverride = (clamped == autoReach) ? nil : clamped
    }

    /// Pin the backoff floor to a nudged value (no haptic — `StepperButton` owns it). Clamped
    /// **below** command; landing exactly on the auto value clears the pin (user-testing note 6).
    func adjustBackoff(by delta: Int) { pinBackoff((backoffOverride ?? autoBackoff) + delta) }

    /// Pin the backoff floor to a typed value (note 6) — same clamp, with the type-commit haptic.
    func setBackoff(_ value: Int) { pinBackoff(value); haptic(.light) }

    /// Clear the pin — the backoff falls back to the auto derivation below the current command.
    func resetBackoff() { backoffOverride = nil; haptic(.light) }

    func pinBackoff(_ value: Int) {
        let lower = StandaloneMetronomeEngine.bpmRange.lowerBound
        let clamped = max(lower, min(command - 1, value))
        backoffOverride = (clamped == autoBackoff) ? nil : clamped
    }

    /// Drop a pinned reach once command has risen to meet or pass it — a reach must stay above
    /// command (ADR 0075); the auto reach then takes over above the new command.
    func clearOverrideIfCaughtUp() {
        if let pin = targetOverride, pin <= command { targetOverride = nil }
    }

    /// Working stays in range and never above command (the floor sits below the owned tempo).
    func clampWorking(_ value: Int) -> Int {
        min(command, max(StandaloneMetronomeEngine.bpmRange.lowerBound, value))
    }

    /// Command stays in range; the reach re-derives automatically. It no longer stops at the warm-up,
    /// because the warm-up follows it down (ADR 0332 D1).
    func clampCommand(_ value: Int) -> Int {
        let range = StandaloneMetronomeEngine.bpmRange
        return min(range.upperBound, max(range.lowerBound, value))
    }
}

/// A just-finished standalone run awaiting the post-run promote offer (ADR 0079). Snapshotted at the
/// moment the ramp completes so the copy/target stay stable even if the returned setup is edited.
/// `Identifiable` so it drives a `fullScreenCover(item:)`.
struct RunCompletion: Identifiable, Equatable {
    let id = UUID()
    /// The tempo the run summited — the promote's default target. Command itself when the run had
    /// no reach (ADR 0221 D6), which leaves nothing to raise.
    let reach: Int
    /// The command the run held — the floor the editable promote value sits above, and what the
    /// "anything to promote?" gate compares against (ADR 0079 §5).
    let command: Int
}

/// Snapshot of the run-setup fields Start / Save persist — compared against the live values to
/// decide whether the Save Changes button shows (ADR 0057). Pure UI state, not a domain type.
struct ExerciseSetupState: Equatable {
    var working: Int
    var command: Int
    /// The phase switches, rungs and holds (ADR 0221) — any change to them arms the Save button.
    var shape: RunShape
    /// The click: the meter, row, grouping, subdivision and swing (ADR 0365 D3) — any edit arms Save.
    var click: ClickFeel
    /// The band as the exercise keeps it (ADR 0368 D6): the click's switch and level, the drone (its own
    /// key, not the drill's it follows) and the drums. Any edit arms Save; the drill moving doesn't.
    var band: BandSetup
    /// The pinned reach (BPM) or `nil` for the auto derivation — editing it arms Save (ADR 0075).
    var targetOverride: Int?
    /// The pinned backoff floor (BPM) or `nil` for the auto derivation — editing it arms Save (note 6).
    var backoffOverride: Int?
}

extension ExerciseSetupState {
    /// This setup with its holds read in whole phrases of `phrase` (ADR 0367 D6), as the Save button compares
    /// two setups.
    func readIn(phrase: Int?) -> ExerciseSetupState {
        var read = self
        read.shape = shape.inPhrases(of: phrase)
        return read
    }
}
