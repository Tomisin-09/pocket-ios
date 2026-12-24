import SwiftUI

/// What `LoopRunView` shows in its drill's place: the speed while the loop plays, and before Start the run's
/// staircase and what shapes it. Out of the view's file for its length.
extension LoopRunView {

    // MARK: - Playing

    /// The speed at the metronome's size, as the exercise's tempo is (ADR 0371 D4, D5), what it counts, the pass, the
    /// line and the step marks. In two panes a loop has no board, so it stands in the middle of the pane, larger
    /// (ADR 0382 D4).
    func liveReadout(in panes: RunPanes?) -> some View {
        VStack(spacing: 18) {
            VStack(spacing: 2) {
                RunTempoFigure("\(model.currentPercent)%")
                RunTempoWords("of original tempo")
                RunTempoWords("loop \(model.elapsedReps + 1)", style: .caption2, tint: PocketColor.practice)
                    .contentTransition(.numericText())
                // What the ramp does next, in passes and % of original (ADR 0371 D4).
                if let words = RunRampWords.of(routine, elapsedBars: Double(model.elapsedReps), passes: true) {
                    RampLineText(words: words).padding(.top, 6)
                }
                // How far through the run, while it plays; paused, the staircase says it (D1, D7). In two panes the
                // staircase shows beside it, and the marks stay: Pause moves nothing here.
                if model.transport == .playing || panes != nil,
                   let marks = RunStepMarks(steps: routine.plateaus.count, current: model.currentPlateau(in: routine)) {
                    RunStepMarksRow(marks: marks).padding(.top, 12)
                }
            }
            if model.isLoading {
                ProgressView().tint(PocketColor.practice)
            }
        }
        .frame(minHeight: panes?.lowerHeight)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Playing at \(model.currentPercent) percent of original tempo")
    }

    /// Inline capture **while the loop is playing** (ADR 0142). The trainer's running screen is one
    /// number, a caption and a staircase — there is room here, and the note you want is usually the
    /// one you'd otherwise lose between this pass and the Done screen. The sheet stays available in
    /// the nav bar for the drills whose running screen has no room (a fretboard board, a chord grid).
    ///
    /// One column only: in two panes the notes stand beside the loop, with a field of their own.
    var runNoteCard: some View {
        JournalNoteComposer(owner: .loop(loop), kind: .note,
                            header: "Note this run",
                            placeholder: "What's working, what's fighting back?",
                            style: .card, draft: $note)
    }

    // MARK: - Setup (stopped)

    /// **Practice Settings**, a row per phase in % of original and passes (ADR 0221 D8) — the exercise
    /// run's rows and sheet (ADR 0366 D6), so the two can't word a phase differently. The edits still
    /// live in this view's state until Start or Save (ADR 0057).
    ///
    /// The command hold it reports as played is read off `routine`, not `shape`, so inside a generated
    /// session it describes the ramp fitted to the block rather than the stored recipe (ADR 0129).
    var practiceSettings: PracticeSettingsPanel {
        PracticeSettingsPanel(
            openPhase: $openPhase, shape: $shape,
            startAt: PhaseTempoControl(value: working, onStep: { adjustWorking(by: $0) },
                                       onType: { setWorking($0) }),
            command: PhaseTempoControl(value: command, onStep: { adjustCommand(by: $0) },
                                       onType: { setCommand($0) }),
            reach: reachControl, settleAt: settleAtControl,
            playedDwell: routine.dwellIntervals,
            tempoUnit: .percent, holdUnit: .passes,
            unitsPerInterval: LoopCommandRamp.passesPerInterval,
            tint: PocketColor.practice, onToggle: { haptic(.light) })
    }

    func openSettings() {
        showSettings = true
        haptic(.light)
    }

    /// Whether the screen draws its staircase: stopped, to plan the run, or paused, to see where it got to.
    /// Never while it plays (ADR 0371 D1).
    var showsStairs: Bool { model.transport != .playing }

    /// The run's staircase in % of original: on the screen while stopped or paused (ADR 0371 D1), and pinned
    /// in the Practice Settings sheet, which lights the open row's phase on its copy (ADR 0366 D2, D3).
    var stairs: RoutineStairs { chart.stairs }

    /// What the staircase draws, to hand to the right pane while the run is paused.
    var chart: RunChart {
        RunChart(plateaus: routine.plateaus, command: routine.command, unit: .percent,
                 currentIndex: model.currentPlateau(in: routine),
                 lengthLine: RunLength.loop(routine, regionSeconds: loop.regionSeconds))
    }

    /// Persist the tuning without starting a run (ADR 0057) — shown only while the setup differs
    /// from what's stored. A subtle filled capsule, distinct from the outlined Promote and the
    /// filled Start pill. Leaving still discards *unsaved* edits.
    var saveChangesButton: some View {
        SaveChangesButton(accessibilityLabel: "Save changes to this loop", action: saveChanges)
    }
}
