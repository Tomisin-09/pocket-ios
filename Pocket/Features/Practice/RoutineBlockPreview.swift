import SwiftData
import SwiftUI

/// What a tapped routine block previews — an exercise or a loop, resolved into the app context,
/// together with **the block itself**. Identifiable so `RoutineDetailView` can drive a
/// `navigationDestination(item:)` push.
///
/// The block rides along because the preview is where its *length* is both stated and decided: a
/// generated block's ramp is fitted to its allotted minutes at run time (ADR 0129 as amended) —
/// without them the preview drew the *authored* staircase while the run played the *fitted* one — and
/// ADR 0130 puts the opt-out from that fit on this same screen, next to the numbers it changes. The
/// unit is resolved into the app context; the block stays the editor's, which is the context that
/// owns writing it back.
enum RoutineBlockPreviewTarget: Identifiable, Hashable {
    case exercise(Exercise, block: RoutineItem)
    case loop(Loop, block: RoutineItem)
    /// A loop block in one of its **ramp-less** modes — ear training (ADR 0104) or improvise (ADR
    /// 0135). No staircase to fit and none to decline, but since ADR 0141 it does carry a length, so
    /// it travels with its block like the other two.
    case rampLess(Loop, mode: LoopRunMode, block: RoutineItem)
    /// A **freeform** exercise block (ADR 0136). Ramp-less for the same reason as the case above, but
    /// an exercise rather than a loop — and the only preview that is *editable*, because a freeform
    /// block's content is the text you'd want to change while looking at it.
    case freeform(Exercise, block: RoutineItem)
    /// A **Puzzles** exercise block (ADR 0380 D5): no tempo, no staircase, and no minutes to fit, since a block
    /// is one round. It previews what a round of it asks.
    case puzzles(Exercise)

    var id: PersistentIdentifier {
        switch self {
        case .exercise(let exercise, _), .freeform(let exercise, _), .puzzles(let exercise):
            return exercise.persistentModelID
        case .loop(let loop, _), .rampLess(let loop, _, _): return loop.persistentModelID
        }
    }
}

/// A **read-only, pre-start preview** of an exercise block (ADR 0071 R4b): shows *what* you'll play
/// (the template content rendered) and *how* (the tempo anchors + the staircase), plus a short
/// command-tempo **audio preview** — so you understand every block from the routine before you start,
/// removing the need for previews mid-session. It is deliberately read-only (no engine, no promote,
/// no Start): it reads the exercise's stored values and composes the same standalone content cards the
/// run screen uses. Deeper tuning stays behind the **Details** button (`ExerciseDetailSheet`).
struct ExerciseBlockPreview: View {
    let exercise: Exercise
    /// Minutes a generated session allotted this block, or `nil` when hand-authored (ADR 0129) — the
    /// staircase and dwell caption below describe the ramp fitted to it, which is the one the run
    /// will play.
    var plannedMinutes: Int?
    /// The block's opt-out from that fit (ADR 0130). Bound to the `RoutineItem`, so toggling it
    /// re-draws the staircase here and re-flows the routine's estimate behind this screen.
    @Binding var usesAuthoredLength: Bool
    /// Whether this block captures a take while it runs (ADR 0179) — bound to the `RoutineItem`, so
    /// flipping it here is what a marked block reads at run time.
    @Binding var recordsTake: Bool
    @Environment(\.modelContext) private var modelContext
    @State private var preview = CommandTempoPreviewPlayer()
    @State private var strumPreview = StrumPatternPreviewPlayer()
    @State private var showingDetail = false
    /// Whether the Practice Settings sheet is showing (ADR 0366) — purely local UI; the edits
    /// themselves write straight to the model (see the actions below).
    @State private var showSettings = false
    /// The open phase row (ADR 0221 D1), whose bars the sheet's staircase lights. Kept here, so the
    /// sheet opens again on the row it closed on (ADR 0366 D5).
    @State private var openPhase: RampPhase? = .command
    /// The reference picture being looked at (ADR 0167 phase 2). This screen reads references and
    /// does not edit them, so it hosts the viewer alone — no pickers, no editor.
    @State private var referenceAttachments: ReferenceAttachmentPresentation?
    /// Where the current run of command edits began, so the warm-up follows command in proportion
    /// without drifting (ADR 0332 D1). Cleared when the warm-up is set by hand.
    @State private var warmupAnchor: WarmupAnchor?

    /// The strum pattern to audition, if this is a strumming or strum-&-chords drill (R5). Other
    /// templates have no strum rhythm, so they fall back to the plain command-tempo click.
    private var strumPattern: StrumPattern? {
        exercise.strumPattern ?? exercise.strumChordSheet?.strumPattern
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                if let pattern = exercise.strumPattern { StrumPatternPreview(pattern: pattern) }
                if let drill = exercise.fretboardDrill { FretboardExercisePreview(drill: drill) }
                if let progression = exercise.chordProgression {
                    ChordProgressionPreview(progression: progression)
                }
                if let sheet = exercise.strumChordSheet { StrumChordsPreview(sheet: sheet) }

                PracticeSettingsRow(summary: settingsPanel.summary.header, onOpen: openSettings)
                stairs
                if plannedMinutes != nil {
                    BlockLengthControl(usesAuthoredLength: $usesAuthoredLength,
                                       runMinutes: runMinutes, authoredMinutes: authoredMinutes,
                                       tint: PocketColor.practice)
                }
                // Unconditional, unlike the length control above — that one only speaks when a
                // session sized the block, but any block is worth hearing back (ADR 0179).
                BlockRecordControl(recordsTake: $recordsTake, tint: PocketColor.practice)
                // Read-only here (ADR 0167): checking what is in a session without starting it is a
                // reading moment, so the preview shows the sources and sends editing to Details.
                ReferencesCard(owner: exercise, accent: PocketColor.practice,
                               presenting: $referenceAttachments)
                if let strumPattern {
                    PreviewAudioButton(isPlaying: strumPreview.isPlaying,
                                       idleTitle: "Hear the strum") {
                        strumPreview.toggle(pattern: strumPattern, signature: signature,
                                            beats: exercise.beatStates, grouping: exercise.beatGrouping,
                                            bpm: exercise.command)
                    }
                } else {
                    PreviewAudioButton(isPlaying: preview.isPlaying,
                                       idleTitle: "Hear command tempo") {
                        preview.toggle(bpm: exercise.command, exercise: exercise)
                    }
                }
            }
            .padding(24)
            .readableWidth()
        }
        .background(PocketColor.background.ignoresSafeArea())
        // At the root, not on the card inside the `ScrollView` — the rule `ReferenceLinkEditing`
        // records, applied to the one presentation this read-only screen offers.
        .referenceAttachmentViewing($referenceAttachments)
        .navigationTitle(exercise.name.isEmpty ? "Exercise" : exercise.name)
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { preview.stop(); strumPreview.stop() }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showingDetail = true; haptic(.light) } label: {
                    Image(systemName: "info.circle")
                }
                .tint(PocketColor.practice)
                .accessibilityLabel("Exercise details")
            }
        }
        .sheet(isPresented: $showingDetail) { ExerciseDetailSheet(exercise: exercise) }
        .sheet(isPresented: $showSettings) {
            PracticeSettingsSheet(panel: settingsPanel, stairs: stairs)
        }
    }

    // MARK: - Practice Settings (ADR 0366): a row on the screen, the rows in a sheet

    /// The phase rows, wired to the model rather than to local edit state: this surface has no Start to
    /// commit on, so every edit writes through and saves (ADR 0077 §3). The command hold it reports as
    /// played is read off `effectiveRamp`, so in a generated session it describes the ramp fitted to the
    /// block (ADR 0129).
    private var settingsPanel: PracticeSettingsPanel {
        PracticeSettingsPanel(
            openPhase: $openPhase, shape: shapeBinding,
            startAt: startAtControl, command: commandControl, reach: reachControl,
            settleAt: settleAtControl, playedDwell: effectiveRamp.dwellIntervals,
            inStep: exercise.heldPhrase, tint: PocketColor.practice, onToggle: { haptic(.light) })
    }

    /// The block's staircase: on the screen, and pinned in the sheet, which lights the open row's phase
    /// on its copy (ADR 0366 D2, D3).
    private var stairs: RoutineStairs {
        RoutineStairs(plateaus: effectiveRamp.plateaus, command: effectiveRamp.command,
                      tint: PocketColor.practice,
                      lengthLine: RunLength.exercise(effectiveRamp, beatsPerBar: exercise.beatsPerBar))
    }

    private func openSettings() {
        showSettings = true
        haptic(.light)
    }

    private var signature: TimeSignature {
        TimeSignature.forStored(beats: exercise.beatsPerBar, noteValue: exercise.noteValue,
                                accentBeats: exercise.accentBeats)
    }

    /// The staircase this block will actually run — the stored recipe, fitted to the block's allotted
    /// minutes when it has any (ADR 0129) and the player hasn't declined the fit (ADR 0130). The same
    /// expression `ExerciseRunView` hands the engine, so the preview and the run cannot disagree.
    /// Never written back.
    private var effectiveRamp: CommandRamp {
        guard !usesAuthoredLength, let plannedMinutes else { return exercise.ramp }
        return SessionEstimate.fitted(exercise.ramp, toMinutes: plannedMinutes,
                                      beatsPerBar: exercise.beatsPerBar, phrase: exercise.phrase)
    }

    /// Minutes this block takes as things stand — priced off the staircase above, so the note can
    /// never quote a length the drawing contradicts (ADR 0130).
    private var runMinutes: Int {
        SessionEstimate.minutes(forRamp: effectiveRamp, beatsPerBar: exercise.beatsPerBar)
    }

    /// Minutes the exercise's own stored recipe takes — the "your saved setting" half of the note.
    private var authoredMinutes: Int {
        SessionEstimate.minutes(forRamp: exercise.ramp, beatsPerBar: exercise.beatsPerBar)
    }

    // MARK: - Tempo + step edits (ADR 0077)
    //
    // Unlike the run screen — which holds edits in local state and commits on Start — the preview has
    // no Start to defer to, so each edit writes straight to the model through the canonical setters
    // (`promoteCommand`, `targetTempoOverride`, the ramp-shape fields) and saves. Steppers stay pure
    // (no haptic — `StepperButton` owns the hold-repeat feedback); typed setters carry the commit haptic.

    /// Move the warm-up floor — shown as `rampFloor`, the floor the staircase actually climbs from.
    /// On an **un-measured** exercise `workingTempo` aliases command, so writing the floor alone would
    /// drag command down with it; command is pinned where it reads first, as the loop preview does and
    /// as the run screen's own save does (ADR 0129 sub-decision 1).
    private func stepWorking(by delta: Int) {
        commit { moveFloor(to: exercise.rampFloor + delta) }
    }
    private func setWorking(_ value: Int) {
        commit { moveFloor(to: value) }; haptic(.light)
    }
    private func moveFloor(to value: Int) {
        if !exercise.hasMeasuredCommand { exercise.promoteCommand(to: exercise.command) }
        exercise.workingTempo = clampWorking(value)
        warmupAnchor = nil
    }
    private func stepCommand(by delta: Int) {
        commit { carryCommand(to: exercise.command + delta) }
    }
    private func setCommand(_ value: Int) {
        commit { carryCommand(to: value) }; haptic(.light)
    }
    /// Command moves and the warm-up follows in proportion, from where this run of edits began (ADR
    /// 0332 D1). Each step saves, so without the anchor the floor would be re-rounded from the last
    /// saved step and drift into a fixed gap.
    private func carryCommand(to value: Int) {
        let anchor = warmupAnchor ?? exercise.warmupAnchor
        warmupAnchor = anchor
        exercise.promoteCommandCarryingWarmup(to: clampCommand(value), from: anchor)
    }
    private func stepReach(by delta: Int) { commit { pinReach(exercise.reachTempo + delta) } }
    private func setReach(_ value: Int) { commit { pinReach(value) }; haptic(.light) }
    private func resetReach() { commit { exercise.targetTempoOverride = nil }; haptic(.light) }

    private func stepBackoff(by delta: Int) { commit { pinBackoff(exercise.backoffTempo + delta) } }
    private func setBackoff(_ value: Int) { commit { pinBackoff(value) }; haptic(.light) }
    private func resetBackoff() { commit { exercise.backoffTempoOverride = nil }; haptic(.light) }

    /// Working stays in range and never above command (it's the warm-up floor below the owned tempo).
    private func clampWorking(_ value: Int) -> Int {
        min(exercise.command, max(StandaloneMetronomeEngine.bpmRange.lowerBound, value))
    }

    /// Command stays in range — the warm-up follows it down, so it no longer stops there (ADR 0332
    /// D1); a reach the new command has caught up to is dropped inside `promoteCommand` (ADR 0075).
    private func clampCommand(_ value: Int) -> Int {
        let range = StandaloneMetronomeEngine.bpmRange
        return min(range.upperBound, max(range.lowerBound, value))
    }

    // MARK: - The tempo controls — built outside `body`
    //
    // A reset closure chosen by a ternary inside the body's one long expression gives the type-checker
    // too much to solve, and it fails as "ambiguous use of `init`" on the `ScrollView` — the trap
    // `ExerciseRunView.songTapHandler` records. Typed properties settle it.

    private var startAtControl: PhaseTempoControl {
        PhaseTempoControl(value: exercise.rampFloor, onStep: { stepWorking(by: $0) },
                          onType: { setWorking($0) })
    }

    private var commandControl: PhaseTempoControl {
        PhaseTempoControl(value: exercise.command, onStep: { stepCommand(by: $0) },
                          onType: { setCommand($0) })
    }

    private var reachControl: PhaseTempoControl {
        var control = PhaseTempoControl(value: exercise.reachTempo, onStep: { stepReach(by: $0) },
                                        onType: { setReach($0) })
        if exercise.hasTargetOverride { control.onReset = { resetReach() } }
        return control
    }

    private var settleAtControl: PhaseTempoControl {
        var control = PhaseTempoControl(value: exercise.backoffTempo, onStep: { stepBackoff(by: $0) },
                                        onType: { setBackoff($0) })
        if exercise.hasBackoffOverride { control.onReset = { resetBackoff() } }
        return control
    }

    // MARK: - The run's shape — model-backed for `PracticeSettingsPanel`

    /// The phase switches, rungs and holds (ADR 0221), read from and written straight back to the
    /// model. A write stores the warm-up **count**, which retires the old stride for this exercise. The
    /// holds are read in whole phrases of the drill (ADR 0367 D6), so the first edit writes every hold as
    /// it plays.
    private var shapeBinding: Binding<RunShape> {
        Binding(get: { exercise.playedShape },
                set: { newValue in commit { exercise.applyRunShape(newValue) } })
    }

    /// Pin the reach strictly above command; landing back on the auto derivation clears the pin.
    private func pinReach(_ value: Int) {
        let upper = StandaloneMetronomeEngine.bpmRange.upperBound
        let clamped = min(upper, max(exercise.command + 1, value))
        exercise.targetTempoOverride = (clamped == exercise.derivedTarget) ? nil : clamped
    }

    /// Pin the back-off strictly below command (note 6); landing on the auto derivation clears the pin.
    private func pinBackoff(_ value: Int) {
        let lower = StandaloneMetronomeEngine.bpmRange.lowerBound
        let clamped = max(lower, min(exercise.command - 1, value))
        exercise.backoffTempoOverride = (clamped == exercise.derivedBackoff) ? nil : clamped
    }

    /// Apply a model mutation and persist it — the preview edits are live, not deferred.
    private func commit(_ change: () -> Void) {
        change()
        modelContext.saveOrLog()
    }
}

// MARK: - Shared preview pieces

/// The tempo/speed anchor line on a loop block's preview: "working → command · reach", in % of
/// original. Internal, not private, because the loop previews live in the `+Loop` split.
struct PreviewTempoReadout: View {
    let anchors: String
    /// The reach, or `nil` when the run has none (ADR 0221 D6) — the caption then states the unit alone.
    let reach: String?
    let unit: String

    var body: some View {
        VStack(spacing: 4) {
            Text(anchors)
                .font(.pocketMono(.title3))
                .foregroundStyle(PocketColor.textPrimary)
            Text(reach.map { "reach \($0) · \(unit)" } ?? unit)
                .font(.futura(.caption))
                .foregroundStyle(PocketColor.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }
}

/// The pill audio-preview button shared by both previews — an audition, not a run (ADR 0070).
/// Internal for the same reason as `PreviewTempoReadout`.
struct PreviewAudioButton: View {
    let isPlaying: Bool
    let idleTitle: String
    let action: () -> Void

    var body: some View {
        Button {
            action()
            haptic(.light)
        } label: {
            Label(isPlaying ? "Stop preview" : idleTitle,
                  systemImage: isPlaying ? "stop.fill" : "speaker.wave.2.fill")
                .font(.futura(.body, weight: .semibold))
                .foregroundStyle(PocketColor.practice)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity)
                .background(PocketColor.practice.opacity(0.14), in: Capsule())
        }
    }
}
