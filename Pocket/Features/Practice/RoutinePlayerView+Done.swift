import SwiftUI

/// The routine player's **post-block Done screen** (ADR 0071 R4) — the surface itself, the two
/// command-revision offers it carries (ADR 0079 §7, ADR 0134), and the single commit that lands
/// mastery, the note and an accepted revision together.
///
/// Split out of `RoutinePlayerView.swift` when ADR 0134 gave the offer a second direction and the
/// host reached the 400-line cap CI's `--strict` lint enforces. A seam rather than an arbitrary cut:
/// everything here is the completion beat, and nothing else in the player touches it.
extension RoutinePlayerView {

    /// Commit the Done screen's optional mastery self-rating, inline note, and opt-in command revision
    /// in **one** action (the P3 lesson — no competing "Add entry" button), then advance. Mastery
    /// writes to the unit; the note writes a `JournalWriter` entry (which snapshots the unit's
    /// context); an accepted revision moves an exercise's command up to its reach or down toward its
    /// backoff. Each may be a no-op — an unchanged rating, an empty note, and an un-flipped toggle all
    /// commit nothing.
    func commitDone(_ stage: RoutineStage, mastery: Int?, note: String, kind: EntryKind,
                    revision: CommandOffer.Revision?) {
        if let owner = owner(for: stage) {
            // Three steps, in this order. The rating first, stamped at the command the block just ran
            // at (ADR 0169); an untouched row writes nothing (`rateMastery`'s own guard, ADR 0250).
            rate(owner, mastery: mastery)
            // Then the note, **before** the revision, so its snapshot is the run as played — the
            // rating just given and the tempo it was given at — not the tempo an accepted raise moves
            // to, by which point the rating has been set aside (ADR 0250). The standalone run
            // screens already commit in this order.
            _ = JournalWriter.add(to: owner, text: note, kind: kind, into: modelContext)
            // The revision last. An accepted raise moves the command off the rating just given, which
            // sets it aside: the drill reads unrated at its new tempo, "Last rated…" at the old one.
            revise(owner, with: revision)
            modelContext.saveOrLog()
        }
        doneStage = nil
        haptic(.light)
        player.advance()
    }

    /// Write the Done screen's rating to the unit it rates. Only a unit owner carries one.
    private func rate(_ owner: JournalOwner, mastery: Int?) {
        switch owner {
        case .exercise(let exercise): exercise.rateMastery(mastery)
        case .loop(let loop): loop.rateMastery(mastery)
        case .session, .standalone, .metronome: break
        }
    }

    /// Land an accepted revision through the model's own setter.
    private func revise(_ owner: JournalOwner, with revision: CommandOffer.Revision?) {
        switch owner {
        case .exercise(let exercise):
            // The chosen value is already clamped by the Done screen's stepper. Both setters carry
            // their own invariants — a raise lifts the warm-up in proportion (ADR 0332 D1) and drops
            // a caught-up reach pin; `settleCommand` lowers the warm-up in proportion and drops a
            // caught-up backoff pin (ADR 0134 §6).
            switch revision {
            case .raise(let tempo): exercise.promoteCommandCarryingWarmup(to: tempo)
            case .settle(let tempo): exercise.settleCommand(to: tempo)
            case .none: break
            }
        case .loop(let loop):
            // Loops by symmetry (ADR 0134 §8), differing only in unit: the screen works in whole
            // percent and the model in `×`, the same conversion the standalone screen makes.
            //
            // **No `speed` pull-down on a settle**, unlike the exercise floor. `LoopRunView`
            // lowers its local `working` because that is `@State` its own steppers keep at or
            // below command; the *model* needs nothing, because `Loop.rampFloor` is
            // `min(command - measuredWarmupGap, speed)` and so forces its own gap. A loop's
            // warm-up cannot invert the way an exercise's can (ADR 0134 §8, `Loop.settleCommand`).
            switch revision {
            case .raise(let percent): loop.promoteCommand(to: Double(percent) / 100)
            case .settle(let percent): loop.settleCommand(to: Double(percent) / 100)
            case .none: break
            }
        case .session, .standalone, .metronome:
            // All three unreachable: `owner(for:)` only ever builds a unit owner from a stage. A
            // session owner belongs to the whole sitting and is written from the summary screen
            // (ADR 0143); a standalone owner is never built from a stage at all, since a stage is
            // exactly the unit a standalone note declines to have (ADR 0155); and a metronome
            // owner exists only on the free-play screen, which no routine runs through (ADR
            // 0160). None has a mastery or a command to revise — so the note is all there is to
            // write.
            break
        }
    }

    @ViewBuilder
    func doneView(for stage: RoutineStage) -> some View {
        let offer = revisionOffer(for: stage)
        // Resolved **in the body**, which is the point: reading the relationship here establishes
        // SwiftData observation on it, so the row appears even when the run screen's `.onDisappear`
        // finalises the take *after* this screen first renders. That ordering is real — the Done
        // screen replaces the run screen, so the teardown that saves the take happens on the far
        // side of the first render.
        let take = takeFromThisBlock(stage)
        RoutineBlockDoneView(title: stage.title,
                             initialMastery: mastery(for: stage),
                             anchors: offer?.anchors, unit: offer?.unit ?? .bpm,
                             isLast: player.upNext == nil,
                             upNext: upNextDescriptor(),
                             savedTake: take.map { .init(durationLabel: $0.durationLabel) },
                             onPlayTake: take == nil ? nil : { showingTakes = true },
                             onContinue: { mastery, note, kind, revision in
                                 commitDone(stage, mastery: mastery, note: note,
                                            kind: kind, revision: revision)
                             })
        // Presented by a plain `Bool`, never `.sheet(item:)` on a model — that self-dismisses when
        // the identity churns (ADR 0090). The stage is already in hand from the enclosing view.
        .sheet(isPresented: $showingTakes) {
            if let owner = takeOwner(for: stage) {
                TakesSheet(owner: owner, onDelete: deleteTake)
            }
        }
        // The Done screen sits outside the per-block session chrome, so give it its own way out —
        // Continue advances, but a player mid-routine needs to be able to leave from here too. It asks
        // first, as the ✕ on a block does (ADR 0272): the rating and note here aren't kept yet.
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button { confirmingExit = true } label: {
                    Image(systemName: "chevron.left")
                }
                .tint(PocketColor.textSecondary)
                .accessibilityLabel("Exit routine")
            }
            // The other silent surface between two blocks, and the one most players actually sit on
            // — manual advance is the default (ADR 0071 R4), so this is where the pause is (ADR 0195).
            ToolbarItem(placement: .topBarTrailing) { tuneUpButton }
        }
    }

    /// The take **this run** captured, or `nil` (ADR 0179). The cutoff is what makes it this run's:
    /// a unit practised before already holds takes, and the newest of those is a recording from some
    /// earlier day. `RoutineTakeLookup` holds the rule, pure and tested.
    func takeFromThisBlock(_ stage: RoutineStage) -> Recording? {
        guard stage.recordsTake, let owner = takeOwner(for: stage) else { return nil }
        return RoutineTakeLookup.take(from: owner.recordingsByRecent, since: blockStartedAt)
    }

    /// This stage's take owner — the same polymorphic routing `RecordingController` uses, so the
    /// sheet lists exactly the takes the block wrote. A song stage has no recorder (ADR 0179 D6) and
    /// a rest has no unit, so both are `nil`.
    ///
    /// A loop's mode comes from the **payload**, never `stage.loop`, which answers for all three
    /// modes alike (ADR 0265). Only the list reads this today, and it ignores the mode, but an owner
    /// that names the wrong mode is the bug waiting for the next caller to attach with it.
    func takeOwner(for stage: RoutineStage) -> RecordingOwner? {
        switch stage.payload {
        case .exercise(let exercise): .exercise(exercise)
        case .loop(let loop): .loop(loop, .trainer)
        case .earLoop(let loop): .loop(loop, .ear)
        case .improviseLoop(let loop): .loop(loop, .improvise)
        case .song, .rest: nil
        }
    }

    /// Delete a take from the sheet — the file and the row (ADR 0069 retention), mirroring the run
    /// screens' own `deleteTake`.
    func deleteTake(_ take: Recording) {
        try? RecordingStore.delete(fileName: take.fileName)
        modelContext.delete(take)
        modelContext.saveOrLog()
    }

    /// The tempo anchors the Done screen sizes its revision offer from **and the unit they read in**
    /// (ADR 0079 §7, ADR 0134), or `nil` for a unit that carries no offer at all.
    ///
    /// One function returning both because they cannot be allowed to disagree: anchors in percent
    /// rendered as BPM would offer to move a loop to "85", which is a number from a different axis.
    ///
    /// Read live from the model rather than snapshotted: unlike a standalone run there is no
    /// completion value to preserve, and the block has already finished.
    ///
    /// **Exhaustive over `payload`, deliberately not keyed on `stage.loop`** — that accessor returns
    /// the loop for ear and improvise blocks too, and neither has a command tempo to move: they are
    /// ramp-less, a jam is not run at a speed you own. `finishedBlock` already keeps them off this
    /// screen via `kind.isRampLess`, but naming them here means the rule survives that gate moving.
    func revisionOffer(for stage: RoutineStage)
        -> (anchors: CommandOffer.Anchors, unit: TempoUnit)? {
        switch stage.payload {
        case .exercise(let exercise):
            let range = StandaloneMetronomeEngine.bpmRange
            return (.init(command: exercise.command,
                          floor: range.lowerBound, ceiling: range.upperBound,
                          // The summit, not the reach: a block run with Reach off never went
                          // above command, so there is nothing to raise to (ADR 0221 D6).
                          raiseTarget: CommandOffer.raisedCommand(reach: exercise.summitTempo,
                                                                  ceiling: range.upperBound),
                          settleTarget: exercise.derivedBackoff),
                    .bpm)
        case .loop(let loop):
            // Percent-of-original throughout (ADR 0082). `backoffPercent` is already derived in the
            // integer-percent domain `CommandRamp` computes the tail in, so the offer and the ramp
            // the run just played cannot drift by a percent (ADR 0134 §3/§8).
            // The summit, not the reach: a block run with Reach off never went above command, so
            // there is nothing to raise to (ADR 0221 D6).
            let range = TempoMath.percentRange
            let reach = LoopCommandRamp.percent(loop.summitSpeed)
            return (.init(command: LoopCommandRamp.percent(loop.command),
                          floor: range.lowerBound, ceiling: range.upperBound,
                          raiseTarget: CommandOffer.raisedCommand(reach: reach,
                                                                  ceiling: range.upperBound),
                          settleTarget: loop.backoffPercent),
                    .percent)
        case .earLoop, .improviseLoop, .song, .rest:
            return nil
        }
    }
}
