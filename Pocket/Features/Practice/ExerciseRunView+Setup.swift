import SwiftUI

/// `ExerciseRunView` before Start: the shape's card, Practice Settings, the run's staircase and *Save changes*. Out
/// of the view's file for its length.
extension ExerciseRunView {

    /// The exercise's shape in its card. Shape editing lives on the board (ADR 0077), not on the ⓘ reference sheet,
    /// tucked into the card's header. Library-only: in a routine an exercise is tempo-only, so no edit affordance.
    /// Nothing at all for an exercise that plays on the beat dots.
    @ViewBuilder var shapePreview: some View {
        if shapeTitle != nil {
            Group {
                if let pattern = exercise.strumPattern {
                    StrumPatternPreview(pattern: pattern, editShape: editShapeAction)
                } else if let drill = exercise.fretboardDrill {
                    FretboardExercisePreview(drill: drill, editShape: editShapeAction, player: hear)
                } else if let progression = exercise.chordProgression {
                    ChordProgressionPreview(progression: progression, editShape: editShapeAction, player: hear)
                } else if let sheet = exercise.strumChordSheet {
                    StrumChordsPreview(sheet: sheet, editShape: editShapeAction)
                }
            }
            // The card is as tall while the run plays, so Start already knows where the tempo goes.
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { measure.above = $0 }
        }
    }

    /// What the exercise's shape is called, or `nil` for one that plays on the beat dots.
    var shapeTitle: String? { exercise.shapeTitle }

    /// The "Edit shape" action handed to the template preview cards (ADR 0077) — opens the
    /// per-template content editor that used to live on the ⓘ sheet, now surfaced from the board's own
    /// header. `nil` in a routine (an exercise is tempo-only) or for a template with no bespoke editor,
    /// so no edit affordance renders there.
    private var editShapeAction: (() -> Void)? {
        guard routineContext == nil, exercise.template.bespokeEditor != nil else { return nil }
        return {
            takePlayback.stop()
            showingShape = true
            haptic(.light)
        }
    }

    // MARK: - Practice Settings

    /// **Practice Settings**, a row per phase (ADR 0221): the screen's row says its summary, and its
    /// sheet holds the rows (ADR 0366). The edits still live in this view's state until Start or Save
    /// (ADR 0057).
    ///
    /// The command hold it reports as played is read off `routine`, not `shape`, so inside a generated
    /// session it describes the ramp fitted to the block rather than the stored recipe (ADR 0129).
    var practiceSettings: PracticeSettingsPanel {
        PracticeSettingsPanel(
            openPhase: $openPhase, shape: playedShapeBinding,
            startAt: PhaseTempoControl(value: working, onStep: { adjustWorking(by: $0) },
                                       onType: { setWorking($0) }),
            command: PhaseTempoControl(value: command, onStep: { adjustCommand(by: $0) },
                                       onType: { setCommand($0) }),
            reach: reachControl, settleAt: settleAtControl,
            playedDwell: routine.dwellIntervals, inStep: heldPhrase, keepInStep: keepInStepControl,
            tint: PocketColor.practice, onToggle: { haptic(.light) })
    }

    func openSettings() {
        showSettings = true
        haptic(.light)
    }

    // MARK: - The staircase

    /// Whether the screen draws its staircase: stopped, to plan the run, or paused, to see where it got to.
    /// Never while it plays (ADR 0371 D1).
    var showsStairs: Bool { engine.transport != .playing }

    /// The run's staircase: on the screen while stopped or paused (ADR 0371 D1), and pinned in the Practice
    /// Settings sheet (ADR 0366 D2), which lights the open row's phase on its copy. The screen's own never
    /// lights one (D3).
    var stairs: RoutineStairs { chart.stairs }

    /// What the staircase draws, to hand to the routine player's pane while the run is paused.
    var chart: RunChart {
        RunChart(plateaus: routine.plateaus, command: command,
                 currentIndex: isRunning ? engine.currentRampPlateau : nil,
                 lengthLine: RunLength.exercise(routine, beatsPerBar: signature.beats))
    }

    // MARK: - Save changes

    /// True when the setup has unsaved edits — drives the Save Changes button. Both setups are compared with
    /// their holds read in the drill's phrase as it is now, so a hold that reads differently only because the
    /// phrase moved, or a step there and back, isn't an edit (ADR 0367 D6).
    var isDirty: Bool {
        baseline.map { $0.readIn(phrase: phrase) != current.readIn(phrase: phrase) } ?? false
    }

    /// Persist the tuning without starting a run (ADR 0057) — shown only while the setup differs
    /// from what's stored. A subtle filled capsule, distinct from the filled Start pill below.
    /// Leaving still discards *unsaved* edits.
    var saveChangesButton: some View {
        SaveChangesButton(accessibilityLabel: "Save changes to this exercise", action: saveChanges)
    }
}

/// *Save changes* on a run screen: an exercise's and a loop's.
struct SaveChangesButton: View {
    let accessibilityLabel: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label("Save changes", systemImage: "checkmark.circle.fill")
                .font(.futura(.subheadline, weight: .semibold))
                .foregroundStyle(PocketColor.practice)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Capsule().fill(PocketColor.practiceCircleWash))
        }
        .buttonStyle(.plainInSheet)
        .accessibilityLabel(accessibilityLabel)
        .transition(.opacity.combined(with: .move(edge: .top)))
    }
}
