import SwiftUI

/// `ExerciseRunView`'s **ramp derivations** — the backoff floor and the
/// `CommandRamp` the staircase preview draws and `engine.run(ramp:)` plays. Split out of
/// `ExerciseRunView` to keep that file under the 400-line cap, and grouped because they are one
/// concern: turning the screen's live edit state into the staircase.
///
/// These read the view's `@State` rather than the `Exercise`, deliberately — edits are held locally
/// until Start or Save (ADR 0057), so the preview must reflect what is on screen, not what is stored.
extension ExerciseRunView {

    /// The **auto** backoff floor for the current tempos — the reset-to-auto fallback (note 6).
    var autoBackoff: Int { TempoStretch.backoffBPM(command: command, target: reach, floor: working) }

    /// The **effective** backoff floor: a pinned override when set, else the auto value (note 6).
    var backoff: Int { backoffOverride ?? autoBackoff }

    /// The Reach row's tempo — carrying **Reset to auto** only while it's pinned. Built here, typed,
    /// rather than as a ternary in the panel call, which the type-checker can't resolve inside `body`
    /// (see `songTapHandler`).
    var reachControl: PhaseTempoControl {
        var control = PhaseTempoControl(value: reach, onStep: { adjustReach(by: $0) },
                                        onType: { setReach($0) })
        if targetOverride != nil { control.onReset = { resetReach() } }
        return control
    }

    /// The Back off row's **Settle at**, with its reset while pinned — as `reachControl`.
    var settleAtControl: PhaseTempoControl {
        var control = PhaseTempoControl(value: backoff, onStep: { adjustBackoff(by: $0) },
                                        onType: { setBackoff($0) })
        if backoffOverride != nil { control.onReset = { resetBackoff() } }
        return control
    }

    /// The routine the current edits describe — the staircase preview and the exact `CommandRamp`
    /// handed to `engine.run(ramp:)` on Start.
    ///
    /// Inside a **generated** session the block's allotted minutes win: the ramp is fitted to the slot
    /// (ADR 0129) by stretching the command dwell, so a block that says five minutes takes five. The
    /// fit lands here rather than in the player so the staircase the player *sees* is the staircase
    /// they will *hear* — one expression, both consumers. Standalone runs and hand-authored routines
    /// carry no planned minutes and are completely unaffected.
    ///
    /// Nothing is written back: `persist()` saves the edit state (`shape`), never this fitted value, so
    /// running a generated session cannot rewrite the exercise's authored recipe (sub-decision 3).
    ///
    /// The holds are the screen's, read in whole phrases of the drill (`playedShape`, ADR 0367 D6), and the
    /// fit moves the dwell in whole phrases too (D7), so what the rows show is what the run plays.
    var routine: CommandRamp {
        let authored = CommandRamp(tempos: RampTempos(working: working, command: command,
                                                      reach: reach, backoff: backoff),
                                   shape: playedShape, backoffOverride: backoffOverride,
                                   intervalCount: 1, unit: .bars)   // holds are in bars (ADR 0344)
        guard let planned = routineContext?.plannedMinutes else { return authored }
        return SessionEstimate.fitted(authored, toMinutes: planned, beatsPerBar: signature.beats,
                                      phrase: phrase)
    }

    /// What the screen's `phrase` is worked out from: the drill as stored, the meter this screen holds and
    /// the instrument. When any of them changes, so may the phrase.
    var phraseSource: PhraseSource {
        PhraseSource(payload: exercise.templatePayload, beatsPerBar: signature.beats,
                     instrument: exercise.instrument)
    }

    /// Work the drill's phrase out again, in the meter this screen holds (ADR 0367 D4): Start writes that
    /// meter before the run plays (ADR 0365 D3), so it is the bar the holds go by.
    func refreshPhrase() {
        drillPhrase = exercise.drillPhrase(beatsPerBar: signature.beats)
    }

    /// What the holds step by (ADR 0369 D4): the drill's phrase, with the band's chords as the sheet has them
    /// while they play a loop of the drill's own and keep in step with it. Read off the engine, so a change of
    /// bars or of the switch is in the rows at once.
    var heldPhrase: HeldPhrase { HeldPhrase(drill: drillPhrase, chords: engine.chords?.barsInStep) }

    /// The bars the holds step by (`heldPhrase`), or `nil` to step by the bar.
    var phrase: Int? { heldPhrase.bars }

    /// *Keep in step with the chords* under Practice Settings' rows (ADR 0369 D4): while the band plays a loop
    /// of the drill's own, outside a routine, where the band isn't changed.
    var keepInStepControl: KeepInStepControl? {
        guard routineContext == nil, let chords = engine.chords, chords.settings.isOn,
              !chords.followsDrillChords else { return nil }
        return KeepInStepControl(isOn: chords.settings.keepsInStep, drill: drillPhrase,
                                 chords: chords.playedLoop.bars.count) { keeps in
            chords.change { $0.keepsInStep = keeps }
            haptic(.light)
        }
    }

    /// The screen's shape with its holds read in whole phrases (ADR 0367 D6): what the rows show, the
    /// staircase draws and Start or Save writes. `shape` keeps the bars as they were seeded or last set, so a
    /// change of phrase reads the same bars again.
    var playedShape: RunShape { shape.inPhrases(of: phrase) }

    /// The rows' view of the shape: read in whole phrases, and set back as the rows leave it, in whole
    /// phrases already (ADR 0367 D5).
    var playedShapeBinding: Binding<RunShape> {
        Binding(get: { playedShape }, set: { shape = $0 })
    }
}

/// What a run screen's phrase is worked out from (ADR 0367 D4): the drill's payload, the meter and the
/// instrument. The screen keeps the phrase and works it out again only when one of these changes.
struct PhraseSource: Equatable {
    let payload: Data?
    let beatsPerBar: Int
    let instrument: Instrument
}
