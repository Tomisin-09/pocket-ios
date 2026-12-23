import SwiftUI

/// `ExerciseRunView` beside itself on an iPad on its side (ADR 0382 D4): on its own, the exercise's notes, takes and
/// settings, and in a routine, what this block adds under the list of blocks.
extension ExerciseRunView {

    /// The two panes, or `nil` in one column.
    var panes: RunPanes? {
        measure.panes(in: routineContext, at: typeSize, hasShape: shapeTitle != nil, hasChordCard: hasChordCard)
    }

    /// The right pane of an exercise on its own. In a routine the player draws its list there.
    @ViewBuilder func sidePane(in panes: RunPanes?) -> some View {
        if let panes, routineContext == nil {
            RunSidePane(panes: panes, entries: exercise.journalByRecent, takes: exercise.recordingsByRecent,
                        isRunning: isRunning, chart: pausedChart, playback: takePlayback, actions: sideActions) {
                PracticeSettingsRow(summary: practiceSettings.summary.header, inCard: true, onOpen: openSettings)
                RunCardDivider()
                backingSection(inCard: true)
                if isDirty, !isRunning { saveChangesButton.padding(.bottom, 12) }
            }
            .animation(.easeInOut(duration: 0.2), value: isDirty)
        }
    }

    /// The staircase while the run is paused: in two panes it stands beside the drill.
    private var pausedChart: RunChart? { engine.transport == .paused ? chart : nil }

    /// What this block adds under the routine's list of blocks (`RoutineBlockAside`).
    var aside: RoutineBlockAside.Words {
        guard routineContext != nil else { return .init() }
        return .init(settings: isRunning ? nil : practiceSettings.summary.header, chart: pausedChart)
    }

    private var sideActions: RunSideActions {
        RunSideActions(writeNote: { showingQuickNote = true; haptic(.light) },
                       openJournal: openJournal, openTakes: openTakes)
    }

    func openJournal() {
        takePlayback.stop()
        showingJournal = true
    }

    func openTakes() {
        takePlayback.stop()   // the sheet has a player of its own
        showingTakes = true
    }
}
