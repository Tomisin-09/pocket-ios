import SwiftUI

/// `LoopRunView` beside itself on an iPad on its side (ADR 0382 D4), as `ExerciseRunView+Panes.swift` is for an
/// exercise: on its own, the loop's notes, takes and settings, and in a routine, what this block adds under the list
/// of blocks.
extension LoopRunView {

    /// The two panes, or `nil` in one column. A loop has no board: its speed and its staircase have the left one.
    var panes: RunPanes? { measure.panes(in: routineContext, at: typeSize, hasShape: false) }

    /// The right pane of a loop on its own. In a routine the player draws its list there.
    @ViewBuilder func sidePane(in panes: RunPanes?) -> some View {
        if let panes, routineContext == nil {
            RunSidePane(panes: panes, entries: loop.journalByRecent, takes: loop.recordingsByRecent,
                        isRunning: isRunning, chart: pausedChart, playback: takePlayback, actions: sideActions) {
                PracticeSettingsRow(summary: practiceSettings.summary.header, inCard: true, onOpen: openSettings)
                if isDirty, !isRunning { saveChangesButton.padding(.bottom, 12) }
            }
            .animation(.easeInOut(duration: 0.2), value: isDirty)
        }
    }

    /// The staircase while the run is paused: in two panes it stands beside the speed.
    private var pausedChart: RunChart? { model.transport == .paused ? chart : nil }

    /// What this block adds under the routine's list of blocks (`RoutineBlockAside`).
    var aside: RoutineBlockAside.Words {
        guard routineContext != nil else { return .init() }
        let isStopped = !isRunning && !isStarting
        return .init(settings: isStopped ? practiceSettings.summary.header : nil,
                     canSave: isStopped && isDirty, chart: pausedChart)
    }

    /// On its way to playing, so it has no settings to open: the loop would start behind their sheet. The count-in
    /// covers only this screen, and the list beside it stays in reach.
    private var isStarting: Bool { showCountIn || awaitsAutoStart }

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
