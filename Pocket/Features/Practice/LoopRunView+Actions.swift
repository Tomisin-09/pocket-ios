import SwiftUI

// MARK: - Actions

/// The `LoopRunView` run-setup behaviour — seed / persist / start plus the tempo + reach clamps
/// (ADR 0057 write-path discipline, ADR 0075 reach override), in percent-of-original units. Split
/// out of `LoopRunView.swift` to keep each file under the 400-line cap; the view's edit state is
/// module-internal so this extension can drive it.
extension LoopRunView {

    /// Seed the editor once. With a measured command, load the saved speeds as-is; without one,
    /// default command to the loop's start speed and working to a floor below it (so the two start
    /// apart, not equal), mirroring `ExerciseRunView`.
    func seedIfNeeded() {
        guard !seeded else { return }
        command = clampPercent(LoopCommandRamp.percent(loop.command))
        // The warm-up floor sits a step below command (not *at* it) so the ramp has room to climb;
        // a saved speed that's already lower wins (device feedback 2026-07-17). The rule itself lives
        // on `Loop.rampFloor` so the model-level staircase and this one cannot disagree (ADR 0129).
        working = clampPercent(LoopCommandRamp.percent(loop.rampFloor))
        // Restore the saved shape, holds in passes (ADR 0221 D8). A loop not yet saved through the
        // phase rows still stores reps per step; `runShape` folds it into the holds, so the screen
        // shows — and Start plays — exactly what the loop played before.
        shape = loop.runShape
        targetOverride = loop.targetSpeedOverride.map { LoopCommandRamp.percent($0) }
        backoffOverride = loop.backoffSpeedOverride.map { LoopCommandRamp.percent($0) }
        // In a routine, a naturally-finished ramp auto-advances the session (never a manual stop) —
        // and logs the block as a completed unit-run first (ADR 0117), before advancing tears this
        // screen down. The standalone path replaces this hook in `armCompletionOffer`, which logs
        // the same way.
        if let routineContext {
            model.onFinished = {
                logCompletedRun()
                routineContext.onFinished()
            }
        }
        seeded = true
        baseline = current
    }

    /// Write the current setup to the loop — shared by Save Changes and Start so the two write
    /// paths never diverge (ADR 0057). Re-baselines so the Save Changes button hides.
    func persist() {
        loop.speed = Double(working) / 100
        loop.promoteCommand(to: Double(command) / 100)
        // After promoteCommand (which auto-clears a caught-up pin), write the current pin — always
        // above command here, so it survives — or clear it when reset to auto (ADR 0075).
        loop.targetSpeedOverride = targetOverride.map { Double($0) / 100 }
        loop.backoffSpeedOverride = backoffOverride.map { Double($0) / 100 }
        // Writes the holds in passes and retires reps per step (ADR 0221 D8).
        loop.applyRunShape(shape)
        modelContext.saveOrLog()
        baseline = current
    }

    /// Save the tuning without starting a run (ADR 0057). Leaving still discards *unsaved* edits.
    func saveChanges() {
        persist()
        haptic(.medium)
    }

    /// Start tapped: run the visual count-in first — always in a routine (ADR 0071), and for a
    /// standalone run when the Count-in setting is on (device feedback 2026-07-17: loops deserve the
    /// same lead-in exercises get). With the setting off standalone, start immediately.
    func startTapped() {
        takePlayback.stop()   // before the count-in, not over it
        if routineContext != nil || AppSettings.countInEnabled {
            showCountIn = true
            haptic(.light)
        } else {
            commitAndStart()
        }
    }

    /// Auto-start on arrival when the context asks for it (Settings-gated; never the first block) and
    /// the audio is ready — routes through the same count-in as a tapped Start.
    func maybeAutoStart() {
        awaitsAutoStart = false
        if routineContext?.autoStart == true, !isRunning, !model.isLoading, !model.loadFailed {
            showCountIn = true
        }
    }

    /// The count-in reached zero — drop the overlay and begin the run.
    func countInFinished() {
        showCountIn = false
        commitAndStart()
    }

    /// Persist the edits to the loop and start the run in one tap.
    func commitAndStart() {
        persist()
        // Standalone: arm the post-run completion offer (ADR 0082, mirroring ADR 0079), capturing the
        // reach being run so the screen's copy/target stay stable even if the setup is edited after. In
        // a routine the hook is the player's advance (set in `seedIfNeeded`), so leave it untouched.
        if routineContext == nil { armCompletionOffer() }
        // Start the practice log's clock (ADR 0117) — consumed by whichever completion hook fires.
        runStartedAt = .now
        // If a take is armed, begin capture **before** playback starts, so the session flips to
        // `.playAndRecord` with no audio in flight (no mid-play glitch — device feedback 2026-07-17).
        // The count-in has already run, so the take is the playing only, not the lead-in.
        recorder.beginArmedTake()
        model.setSongDuck(recorder.backingGain)     // before anything sounds (ADR 0414 D1)
        model.start(ramp: routine)
        haptic(.medium)
    }

    /// Wire `model.onFinished` to raise the post-run completion screen for a standalone run (ADR 0082).
    /// Fires only when the ramp runs its full course (dwell → summit → back off), never on a manual
    /// stop. The summit/command (percent of original) are snapshotted now so the offer stays stable
    /// regardless of later edits.
    ///
    /// With Reach off the run never went above command, so the summit **is** command and the screen
    /// offers no raise (ADR 0221 D6) — `CommandOffer.canRaise` reads that as nothing to raise to.
    private func armCompletionOffer() {
        let summitedReach = shape.includeReach ? reach : command
        let summitedCommand = command
        model.onFinished = {
            logCompletedRun()
            completion = RunCompletion(reach: summitedReach, command: summitedCommand)
        }
    }

    /// Append this run to the **practice log** (ADR 0117) — one row per completed unit-run, at the
    /// natural-completion seam shared by a standalone run and a routine block.
    ///
    /// A loop's tempo is a **percent of original** (ADR 0082), never a BPM, so it lands in
    /// `tempoPercent` and the BPM field stays empty; the two are never both set. As on the exercise
    /// side the logged value is **command** — the speed the loop is owned at — read before the Done
    /// screen's optional promote, so the row records what was played, not what was agreed to next.
    func logCompletedRun() {
        guard let startedAt = runStartedAt else { return }
        runStartedAt = nil
        PracticeLogWriter.log(kind: .loop,
                              startedAt: startedAt,
                              unitUID: loop.uid,
                              routineUID: routineContext?.routineUID,
                              tempoPercent: command,
                              songSourceID: loop.song?.sourceID,
                              unitLabel: loop.name,
                              into: modelContext)
    }

    /// The tempo anchors the standalone completion screen sizes its revision offer from (ADR 0082,
    /// mirroring ADR 0079 / 0134). Percent-of-original throughout — a loop's command is a percent, so
    /// every value here reads "90%", never a BPM. The settle target is `loop.backoffPercent`, derived
    /// in the same percent domain `CommandRamp` works in so the offer and the tail cannot disagree.
    func completionAnchors(_ finished: RunCompletion) -> CommandOffer.Anchors {
        .init(command: finished.command,
              floor: Self.percentRange.lowerBound, ceiling: Self.percentRange.upperBound,
              raiseTarget: CommandOffer.raisedCommand(reach: finished.reach,
                                                      ceiling: Self.percentRange.upperBound),
              settleTarget: loop.backoffPercent)
    }

    /// Commit the post-run completion screen (ADR 0082) — the same `RoutineBlockDoneView` a routine
    /// block finishes on, reused for a standalone loop run: an optional rating of the run, an optional
    /// journal note, and the opt-in tempo card, committed together in the one Finish. Each may be a
    /// no-op (no rating, empty note, card off). The rating leans the card and is kept on the note; the
    /// loop keeps none of its own (ADR 0359 D5). When on, `change` carries the chosen
    /// command, warm-up and reach (ADR 0333 D3) — already clamped by the screen's steppers — so command
    /// moves there carrying the warm-up, and a caught-up reach pin drops. Everything lands through the
    /// single write path (`persist`, ADR 0057); there's no following Start, so this *is* the commit.
    func commitCompletion(mastery: Int?, note: String, kind: EntryKind, change: TempoChange?) {
        // The note before the revision, so it keeps the run as played (ADR 0348).
        _ = JournalWriter.add(to: .loop(loop), text: note, kind: kind,
                              commandMove: change?.revision, runRating: mastery, into: modelContext)
        self.note = ""      // the words the run had, which this screen opened on
        keepsNoteCard = false
        switch change?.revision {
        case .raise(let percent):
            // Through the local setup state, as on the exercise screen: `persist()` re-derives the
            // model from these `@State` percents (ADR 0057). The warm-up rises with command, in
            // proportion (ADR 0333 D1).
            carryCommand(to: percent)
        case .settle(let percent):
            // The warm-up comes down with command, in proportion, and a caught-up backoff pin drops,
            // or the tail would vanish (ADR 0134 §6).
            carryCommand(to: percent)
            backoffOverride = CommandOffer.survivingBackoffPin(backoffOverride, command: percent)
        case .none:
            break
        }
        // Then the card's own rows (ADR 0333 D3): a warm-up it showed, and a reach set by hand.
        if let warmup = change?.warmup { working = clampWorking(warmup); warmupAnchor = nil }
        if let reach = change?.reach { pinReach(reach) }
        persist()
        haptic(.light)
        completion = nil
    }

    // Pure clamps — `StepperButton` owns the ±/hold-repeat haptics, so these must not fire their own.
    func adjustWorking(by delta: Int) { working = clampWorking(working + delta); warmupAnchor = nil }
    func adjustCommand(by delta: Int) { carryCommand(to: command + delta) }

    /// Working stays in range and never above command (the floor sits below the owned speed). Setting
    /// it by hand starts a new proportion for command to carry.
    func setWorking(_ value: Int) {
        working = clampWorking(value)
        warmupAnchor = nil
        haptic(.light)
    }

    /// Command stays in range and the warm-up follows it; a pinned reach that command has caught up to
    /// is dropped (the reach re-derives above the new command), mirroring the model auto-clear.
    func setCommand(_ value: Int) {
        carryCommand(to: value)
        haptic(.light)
    }

    /// Move the held command and carry the warm-up with it in proportion (ADR 0333 D1), worked out
    /// from where this run of edits began (`warmupAnchor`), so stepping doesn't drift into a fixed gap.
    /// Command no longer stops at the warm-up, because the warm-up follows it down. The one path every
    /// command edit on this screen takes, the Done screen's included.
    func carryCommand(to value: Int) {
        let anchor = warmupAnchor ?? WarmupAnchor(working: working, command: command)
        warmupAnchor = anchor
        command = clampPercent(value)
        working = loop.followingFloorPercent(forCommand: command, from: anchor)
        clearOverrideIfCaughtUp()
    }

    /// Working stays in range and never above command.
    func clampWorking(_ value: Int) -> Int {
        min(command, max(Self.percentRange.lowerBound, value))
    }

    /// Pin the reach to a nudged value (no haptic — `StepperButton` owns it). Clamped **above**
    /// command; landing exactly on the auto value clears the pin so the caption reverts to "auto".
    func adjustReach(by delta: Int) { pinReach((targetOverride ?? autoReach) + delta) }

    /// Pin the reach to a typed value (ADR 0075) — same clamp, with the type-commit haptic.
    func setReach(_ value: Int) { pinReach(value); haptic(.light) }

    /// Clear the pin — the reach falls back to the auto derivation above the current command.
    func resetReach() { targetOverride = nil; haptic(.light) }

    func pinReach(_ value: Int) {
        let clamped = min(Self.percentRange.upperBound, max(command + 1, value))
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
        let clamped = max(Self.percentRange.lowerBound, min(command - 1, value))
        backoffOverride = (clamped == autoBackoff) ? nil : clamped
    }

    /// Drop a pinned reach once command has risen to meet or pass it — a reach must stay above
    /// command (ADR 0075); the auto reach then takes over above the new command.
    func clearOverrideIfCaughtUp() {
        if let pin = targetOverride, pin <= command { targetOverride = nil }
    }

    func clampPercent(_ value: Int) -> Int {
        min(Self.percentRange.upperBound, max(Self.percentRange.lowerBound, value))
    }
}

/// Snapshot of the loop run-setup fields that persist — the two tempos (working + command %), the
/// shape and the two pins — compared against the live values to decide whether the Save Changes
/// button shows (ADR 0057). Every persisted field is tracked, so editing the shape alone still arms
/// Save Changes.
struct LoopSetupState: Equatable {
    var working: Int
    var command: Int
    /// The phase switches, rungs and holds (ADR 0221 D8) — any change to them arms the Save button.
    var shape: RunShape
    /// The pinned reach (% of original) or `nil` for the auto derivation — editing it arms Save (ADR 0075).
    var targetOverride: Int?
    /// The pinned backoff floor (% of original) or `nil` for the auto derivation — editing it arms Save.
    var backoffOverride: Int?
}
