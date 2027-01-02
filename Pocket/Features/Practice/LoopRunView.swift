import SwiftData
import SwiftUI

/// A **training run** on one song loop (ADR 0046, Phase B): the loop counterpart of
/// `ExerciseRunView`. A loop trains the same command-anchored staircase as an exercise —
/// warm up → dwell → reach → back off — but against its **time-stretched audio**, so the tempos
/// are percent-of-original (`×`) rather than absolute BPM. It owns a `LoopRunModel` (and through it
/// a private `PracticeAudioEngine`), so a Practice loop run is independent of the waveform screen.
/// An unmeasured loop opens with command at its own speed, and Start writes it (ADR 0347).
///
/// Two modes on one screen, mirroring the exercise run:
/// - **Set up** (stopped): shape the run phase by phase — warm-up, command, reach, back off (ADR
///   0221 D8) — in % of original and passes, with the routine drawn as a staircase.
/// - **Running**: the live playback speed (climbing as the ramp steps the audio rate) over the
///   looping region, with pause / resume / stop.
///
/// **Start** commits the edits to the loop (`speed` = working, `promoteCommand` = command, the
/// shape) and hands the engine a `CommandRamp` (percent units, one pass per interval) via
/// `LoopRunModel`. Edits live in local state until Start or Save, so leaving discards them.
struct LoopRunView: View {
    let loop: Loop
    /// Routine-session chrome (progress, Skip, auto-advance) when a block in a routine; `nil` standalone.
    var routineContext: RoutineRunContext?
    /// Full screen over the song player, by *Practice now*: a cover has no Back of its own, so this draws one.
    private let isCover: Bool
    @MadeOnce var model: LoopRunModel
    @Environment(\.modelContext) var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) var typeSize

    // Local edit state (percent of original), seeded on appear, committed only on Start.
    @State var working = 0
    @State var command = 0
    /// Where the current run of command edits began, so the warm-up follows command in proportion
    /// without drifting (ADR 0333 D1, ADR 0332 D1's rule). `nil` until command is first moved; cleared
    /// when the player sets the warm-up by hand, which starts a new proportion.
    @State var warmupAnchor: WarmupAnchor?
    /// The run's shape — which phases play, their rungs and their holds in passes (ADR 0221 D8).
    /// Seeded from the loop, committed on Start / Save like the tempos.
    @State var shape = RunShape()
    /// A manually pinned **reach** (% of original), or `nil` to use the auto-derived reach
    /// (ADR 0075). Seeded from `loop.targetSpeedOverride`, committed on Start / Save. Always kept
    /// above `command`; auto-cleared locally when command is nudged up to it, mirroring the model.
    @State var targetOverride: Int?
    /// A manually pinned **backoff floor** (% of original), or `nil` for the auto derivation (note 6).
    /// Seeded from `loop.backoffSpeedOverride`, committed on Start / Save. Kept below `command`.
    @State var backoffOverride: Int?
    /// Whether the Practice Settings sheet is showing (ADR 0366), as on the exercise run.
    @State var showSettings = false
    /// The open phase row (ADR 0221 D1) — Command to start, the one most often tuned. Kept here, so
    /// the sheet opens again on the row it closed on (ADR 0366 D5).
    @State var openPhase: RampPhase? = .command
    /// Whether the routine count-in overlay is showing (routine mode only) — gates the run start.
    @State var showCountIn = false
    /// The block starts itself and hasn't yet: its audio is still loading (`maybeAutoStart`).
    @State var awaitsAutoStart: Bool
    @State var seeded = false
    /// The practice journal sheet — authoring lives here now (ADR 0058), reachable from the nav bar.
    @State var showingJournal = false
    /// The compact mid-run capture sheet (ADR 0142) — reachable **always**, including while the audio
    /// is running and inside a routine, which is exactly where the full journal is not.
    @State var showingQuickNote = false
    /// The note being written under the loop (ADR 0400). A run that finishes takes it to its Done screen.
    @State var note = ""
    /// The run stopped with words on the note, so its card stays until the next one: to be emptied and written again, and
    /// to say that they're saved.
    @State var keepsNoteCard = false
    /// The Takes sheet — relisten to practice-take recordings (ADR 0069, slice 3).
    @State var showingTakes = false
    /// The setup as last persisted — captured on seed and after each Save, so the Save Changes
    /// button shows only while the edits differ (ADR 0057). Every persisted field — the tempos, the
    /// pins and the shape — is tracked, so editing any of them arms Save Changes.
    @State var baseline: LoopSetupState?
    /// When the current run started, or `nil` when nothing is running — the practice log's clock
    /// (ADR 0117). Stamped on Start and consumed by the natural-completion hook, so a run stopped by
    /// hand never logs: the log records *completed* unit-runs.
    @State var runStartedAt: Date?
    /// Set from `model.onFinished` on natural completion of a standalone run; drives the post-run
    /// completion screen (ADR 0082, loop parity with ADR 0079). Never set in a routine — there the
    /// ramp's completion advances the session instead.
    @State var completion: RunCompletion?
    /// Practice-take recording over this loop (ADR 0069, slice 2) — mic-only capture that rides the
    /// running transport, owned so it can be finalized on run-stop / screen exit.
    @State var recorder = RecordingController()
    /// What lays the screen out on an iPad: its size, and the room its transport leaves (ADR 0382 D4).
    @State var measure = RunScreenMeasure()
    /// Plays the last take from the right pane, on an iPad on its side.
    @State var takePlayback = TakePlayback()

    var current: LoopSetupState {
        LoopSetupState(working: working, command: command, shape: shape,
                       targetOverride: targetOverride, backoffOverride: backoffOverride)
    }
    var isDirty: Bool { baseline.map { $0 != current } ?? false }

    /// Playback-speed bounds as integer percent — `TempoMath`'s axis, so this ceiling moves with the
    /// waveform slider and the automator ramp rather than diverging from them (ADR 0124).
    static let percentRange = TempoMath.percentRange

    init(loop: Loop, routineContext: RoutineRunContext? = nil, isCover: Bool = false) {
        self.loop = loop
        self.routineContext = routineContext
        self.isCover = isCover
        _model = MadeOnce(wrappedValue: LoopRunModel(loop: loop))
        _awaitsAutoStart = State(initialValue: routineContext?.autoStart == true)
    }

    var isRunning: Bool { model.isRunning }
    private var showsReviewBar: Bool {
        PracticeReviewBar.isShown(isRunning: isRunning, inRoutine: routineContext != nil)
    }
    private var title: String { loop.name.isEmpty ? "Loop" : loop.name }

    /// Behind the plan (ADR 0256 D3): every route here meets the same wall, and nothing below is built
    /// until the plan is on.
    var body: some View {
        PlanGated(.loopTrainer) { gatedScreen }
            // Outside the wall, which needs the cover's Back as much.
            .leaveWarningBack(unsaved: routineContext == nil && note.hasWords, losing: LeaveWarning.writing,
                              named: isCover ? "Back to waveform" : nil) { dismiss() }
    }

    @ViewBuilder private var gatedScreen: some View {
        let panes = panes
        // The wrapper is what lets the running note card scroll clear of the keyboard (N5) — the
        // composer is nested two levels down and reaches its scroll container through the environment.
        KeyboardFollowingScroll {
            ScrollView {
                VStack(spacing: RunPanes.spacing) {
                    if isRunning {
                        liveReadout(in: panes)
                        if panes == nil { RecordingStatusView(recorder: recorder) }
                    } else if panes == nil {
                        PracticeSettingsRow(summary: practiceSettings.summary.header, onOpen: openSettings)
                    }
                    // Shown stopped or paused; while it plays the line under the tempo (ADR 0371 D1, D4). In two
                    // panes a paused run's stands beside the tempo, which stays where it is (ADR 0382 D4).
                    if showsStairs, !isRunning || panes == nil {
                        stairs.barHeight(measure.bars(in: panes), largeWords: panes != nil)
                            .runScreenChart(in: panes, measure: $measure)
                    }
                    if panes == nil {
                        if !isRunning, isDirty { saveChangesButton }
                        if isRunning || note.hasWords || keepsNoteCard { runNoteCard }
                        if showsReviewBar {
                            PracticeReviewBar(journalCount: loop.journal.count,
                                              takesCount: loop.recordings.count,
                                              onJournal: openJournal, onTakes: openTakes)
                                .padding(.top, 4)
                        }
                    }
                }
                .runScreenContent(in: panes, measure: $measure, hasChart: showsStairs)
                .animation(.easeInOut(duration: 0.2), value: isDirty)
            }
            // What the screen shows between its navigation bar, or the routine's strip, and its transport: the
            // scroll view's own height, without its insets, which are the window's (`ExerciseRunView`).
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { measure.shown = $0 }
            .scrollDismissesKeyboard(.interactively)
            .scrollBounceBehavior(panes == nil ? .automatic : .basedOnSize)
        }
        .background(PocketColor.background.ignoresSafeArea())
        .sheetTitle(title)
        .toolbar {
            // Capture wherever the review bar's Journal isn't (ADR 0221 D7): while running, and inside
            // a routine, where there was once no way to write anything at all (ADR 0142) — unless the
            // right pane has a field for it.
            if !showsReviewBar, panes == nil || routineContext != nil {
                ToolbarItem(placement: .topBarTrailing) {
                    QuickJournalButton(isPresented: $showingQuickNote)
                }
            }
        }
        .routineSessionChrome(routineContext)
        .keepsNote($note, of: .loop(loop), as: .note, when: routineContext != nil)
        .safeAreaInset(edge: .bottom) { transport }
        .runScreenSide(in: panes, measure: $measure) { sidePane(in: panes) }
        .magicTapPlays(startOrPause)     // outside the buttons and the pane, to be heard from them too
        .reportsAside(aside, to: routineContext, openSettings: openSettings, save: saveChanges)
        .overlay { if showCountIn { RoutineCountInOverlay(onComplete: countInFinished) } }
        .keepAwakeDuringPractice()   // Settings V1 (ADR 0050)
        .onAppear { seedIfNeeded(); armIfBlockRecords() }
        .task { await model.loadIfNeeded(); maybeAutoStart() }
        .onChange(of: isRunning) { _, running in
            // Fires *after* the engine has already stopped and released the shared session, so this
            // finalises a take on the far side of that release. Safe only because `RecordingController`
            // holds a lease of its own while recording — don't "fix" it by reordering, there is
            // nothing here to reorder.
            if !running { finishTakeIfNeeded() }   // run stopped ⇒ never leave a take recording
            keepsNoteCard = !running && note.hasWords
        }
        .onChange(of: recorder.backingGain) { _, gain in model.setSongDuck(gain) }
        .onDisappear { finishTakeIfNeeded(); model.stop(); takePlayback.stop() }
        .endsTakeOnInterruption(finishTakeIfNeeded)
        .reportsUnsavedTake(recorder)
        .sheet(isPresented: $showingJournal) {
            JournalSheet(owner: .loop(loop))
        }
        // Presented over a live run on purpose: nothing here pauses the audio (ADR 0142).
        .sheet(isPresented: $showingQuickNote) {
            QuickJournalSheet(owner: .loop(loop))
        }
        .sheet(isPresented: $showingTakes) {
            TakesSheet(owner: .loop(loop, .trainer), onDelete: deleteTake)
        }
        .sheet(isPresented: $showSettings) {
            PracticeSettingsSheet(panel: practiceSettings, stairs: stairs)
        }
        .fullScreenCover(item: $completion) { finished in
            // Reuse the routine block's Done screen for a standalone loop finish (ADR 0082, mirroring
            // ADR 0079 for exercises) — completion beat + optional rating + note + the editable
            // command revision, minus the "Up next" card (nothing follows a solo run). Both
            // directions are passed; the rating tap picks between them (ADR 0134). It opens blank: the
            // rating describes this run, and the loop keeps none (ADR 0359 D5).
            RoutineBlockDoneView(title: title,
                                 initialMastery: nil,
                                 anchors: completionAnchors(finished),
                                 companions: loop.doneCompanions, unit: .percent,
                                 isLast: true, upNext: nil, note: note) { mastery, note, kind, change in
                commitCompletion(mastery: mastery, note: note, kind: kind, change: change)
            }
        }
    }

    // What the screen shows while the loop plays and before Start is in `LoopRunView+Readout.swift`, the right pane of
    // two in `+Panes` and the bottom transport in `+Transport`: this file's struct body is
    // at the 250-line cap CI's `--strict` lint enforces.
}

#Preview("Loop run") {
    let loop = Loop(name: "Chorus solo", start: 0.2, end: 0.4, speed: 0.7, repeats: 0)
    loop.commandTempo = 0.85
    return NavigationStack { LoopRunView(loop: loop) }
        .preferredColorScheme(.dark)
}

// An 11-inch iPad on its side (ADR 0382 D4): two panes, the speed and the step chart on the left.
#Preview("Loop run — iPad on its side") {
    let loop = Loop(name: "Chorus solo", start: 0.2, end: 0.4, speed: 0.7, repeats: 0)
    loop.commandTempo = 0.85
    return NavigationStack { LoopRunView(loop: loop) }
        .frame(width: 1194, height: 834)
        .preferredColorScheme(.dark)
}
