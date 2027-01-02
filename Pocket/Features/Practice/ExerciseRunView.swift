import SwiftData
import SwiftUI

/// A **training run** on one exercise (ADR 0046, Phase A): the screen reached by tapping a unit in
/// Practice. It **owns its own `StandaloneMetronomeEngine`**, so a drill here never disturbs the
/// metronome screen. Two modes: **set up** (stopped) shapes the run phase by phase — warm-up, command,
/// reach, back off (ADR 0221) — drawn as a staircase; **running** shows the live BPM and the
/// beat/template surface. **Start** commits the edits and hands the engine a `CommandRamp`
/// (`engine.run(ramp:)`); edits are held in local state until then, so leaving discards. Promotion is
/// no longer a pre-run button — a run that finishes *naturally* lands on a post-run completion screen
/// that offers to move command up to the reach (ADR 0079).
struct ExerciseRunView: View {
    let exercise: Exercise
    /// Routine-session chrome (progress, Skip, auto-advance) when a block in a routine; `nil` standalone.
    var routineContext: RoutineRunContext?
    /// Plays the exercise's band with its click (ADR 0368), in a routine as on its own.
    @MadeOnce var engine = StandaloneMetronomeEngine(band: .exercise)
    @Environment(\.modelContext) var modelContext
    @Environment(\.dynamicTypeSize) var typeSize
    /// The global note-caption preference (set from the exercise editors) — read so the live board
    /// captions notes the same way the creation preview did.
    @AppStorage("fretboardLabelMode") private var storedLabelMode = FretLabelMode.none.rawValue
    var labelMode: FretLabelMode { FretLabelMode(rawValue: storedLabelMode) ?? .none }

    // Local edit state — seeded from the exercise on appear, committed only on Start.
    @State var working = 0
    @State var command = 0
    /// Where the current run of command edits began, so the warm-up follows command in proportion
    /// without drifting (ADR 0332 D1). `nil` until command is first moved; cleared when the player
    /// sets the warm-up by hand, which starts a new proportion.
    @State var warmupAnchor: WarmupAnchor?
    /// The run's shape — which phases play, their rungs and their holds (ADR 0221). Seeded from the
    /// exercise, committed on Start / Save like the tempos. The holds are bars, read in whole phrases of
    /// the drill wherever they show or play (`playedShape`, ADR 0367 D6).
    @State var shape = RunShape()
    /// The drill's phrase in the meter this screen holds (ADR 0367 D4), or `nil` when it doesn't come round in
    /// whole bars. Kept rather than worked out on every read: measuring a drill means expanding it, and the
    /// rows, the staircase and Save each read it several times a draw. Set on seeding, and again whenever
    /// `phraseSource` changes. What the holds step by, the band's chords included, is `phrase` (ADR 0369 D4).
    @State var drillPhrase: Int?
    /// A manually pinned **reach** (BPM), or `nil` to use the auto-derived reach (ADR 0075). Seeded
    /// from `exercise.targetTempoOverride`, committed on Start / Save. Always kept above `command`;
    /// auto-cleared locally when command is nudged up to it, mirroring the model.
    @State var targetOverride: Int?
    /// A manually pinned **backoff floor** (BPM), or `nil` to use the auto derivation (note 6).
    /// Seeded from `exercise.backoffTempoOverride`, committed on Start / Save. Kept below `command`.
    @State var backoffOverride: Int?
    /// Whether the Practice Settings sheet is showing (ADR 0366).
    @State var showSettings = false
    /// The open phase row (ADR 0221 D1) — Command to start, the one most often tuned. Kept here, so
    /// the sheet opens again on the row it closed on (ADR 0366 D5).
    @State var openPhase: RampPhase? = .command
    /// Whether the Backing row's sheet is showing (ADR 0368 D2, D3): set up, outside a routine.
    @State var showingBacking = false
    @State var seeded = false
    /// The practice journal sheet — authoring lives here now (ADR 0058), reachable from the nav bar.
    @State var showingJournal = false
    /// The compact mid-run capture sheet (ADR 0142) — reachable **always**, including while the ramp
    /// is running and inside a routine, which is exactly where the full journal is not.
    @State var showingQuickNote = false
    /// The Takes sheet — relisten to practice-take recordings (ADR 0069).
    @State var showingTakes = false
    /// Practice-take recording over this exercise (ADR 0069) — mic-only capture armed before the run.
    @State var recorder = RecordingController()
    /// The exercise detail/reference sheet (V1 feedback #2) — an ⓘ in the nav bar opens it.
    @State var showingDetail = false
    @State var songRoute = LinkedSongRoute()
    /// The content/shape editor sheet (ADR 0077) — an "Edit shape" button on the board opens it.
    /// Library-only: in a routine an exercise is tempo-only, so the button is never shown there.
    @State var showingShape = false
    /// The setup as it was last persisted — captured on seed and after each Save, so the Save
    /// Changes button shows only while the current edits differ from what's stored (ADR 0057).
    @State var baseline: ExerciseSetupState?
    /// When the current run started, or `nil` when nothing is running — the practice log's clock
    /// (ADR 0117). Stamped on Start and consumed by the natural-completion hook, so a run stopped by
    /// hand simply never logs: the log records *completed* unit-runs, and an aborted one has no honest
    /// length to claim.
    @State var runStartedAt: Date?
    /// A just-finished **standalone** run awaiting the post-run promote offer (ADR 0079), or `nil`.
    /// Set from `onRampFinished` on natural completion; drives the completion screen. Never set in a
    /// routine — there the player's Done screen carries the offer instead (ADR 0079 §7).
    @State var completion: RunCompletion?
    /// What lays the screen out on an iPad: its size, and the room its transport leaves (ADR 0382 D4).
    @State var measure = RunScreenMeasure()
    /// Plays the last take from the right pane, on an iPad on its side.
    @State var takePlayback = TakePlayback()
    /// What the shape card's **Hear** plays through (ADR 0414 D3). It makes its engine on the first tap.
    @State var hear = HearPlayer()

    /// The persistable setup as it stands now — what Start / Save would write. Its holds are the bars as
    /// they stand; a save writes them read in whole phrases of the drill (ADR 0367 D6).
    var current: ExerciseSetupState {
        ExerciseSetupState(working: working, command: command, shape: shape, click: engine.feel,
                           band: engine.exerciseBand, targetOverride: targetOverride,
                           backoffOverride: backoffOverride)
    }

    /// The **auto** reach derived from the (local) command — proportional + clamped (ADR 0045), the
    /// step sized by the drill's note speed (ADR 0332 D2); the fallback for reset-to-auto.
    var autoReach: Int { exercise.autoReach(forCommand: command) }

    /// The **effective** reach: a pinned override when set, else the auto reach (ADR 0075). Read by
    /// the run-setup extension to snapshot the reach for the post-run promote offer (ADR 0079).
    var reach: Int { targetOverride ?? autoReach }

    var isRunning: Bool { engine.transport != .stopped }

    /// Whether a sheet is up over the shape's card.
    private var isCovered: Bool {
        showingShape || showingBacking || showSettings || showingDetail || showingJournal || showingQuickNote
            || showingTakes
    }

    /// What the exercise is called, on the screen and off it.
    private var shownName: String { exercise.name.isEmpty ? "Exercise" : exercise.name }

    /// Whether the review bar shows — and so, inverted, whether the quick-note pencil does (ADR 0221 D7).
    private var showsReviewBar: Bool {
        PracticeReviewBar.isShown(isRunning: isRunning, inRoutine: routineContext != nil)
    }

    var body: some View {
        let panes = panes
        ScrollView {
            VStack(spacing: RunPanes.spacing) {
                if isRunning {
                    liveReadout(in: panes)
                    if panes == nil { RecordingStatusView(recorder: recorder) }
                } else {
                    shapePreview
                    // Practice Settings in every context: a row that opens its sheet (ADR 0366). In a routine it's
                    // the *ramp shape* you tune — tempo + steps; the library-only affordances (promote, Save,
                    // journal, meter) still drop out below (ADR 0077). In two panes the rows stand beside the drill.
                    if panes == nil {
                        PracticeSettingsRow(summary: practiceSettings.summary.header, onOpen: openSettings)
                        // What plays under the drill (ADR 0365 D2): edited here, played as saved in a routine.
                        if routineContext == nil { backingSection() }
                    }
                }
                // The staircase plans a run: shown stopped or paused, under the tempo; while it plays the line
                // and the step marks say what it does next and how far it has come (ADR 0371 D1, D7). In two panes
                // a paused run's stands beside the drill, and the tempo stays where it is (ADR 0382 D4).
                if showsStairs, !isRunning || panes == nil {
                    stairs.barHeight(measure.bars(in: panes), largeWords: panes != nil)
                        .runScreenChart(in: panes, measure: $measure)
                }
                if panes == nil {
                    if !isRunning, routineContext == nil, isDirty { saveChangesButton }
                    if showsReviewBar {
                        PracticeReviewBar(journalCount: exercise.journal.count,
                                          takesCount: exercise.recordings.count,
                                          onJournal: openJournal, onTakes: openTakes)
                            .padding(.top, 4)
                    }
                }
            }
            .runScreenContent(in: panes, measure: $measure, hasChart: showsStairs)
            .animation(.easeInOut(duration: 0.2), value: isDirty)
        }
        .scrollsPastItsButtons()
        // What the screen shows between its navigation bar, or the routine's strip, and its transport: the scroll
        // view's own height. It is laid out between them, and the insets it reports are the window's, so taking
        // them off as well took the navigation bar and the transport off twice (iPadOS 26.5 and 18.5, 2026-12-22).
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { measure.shown = $0 }
        .scrollDismissesKeyboard(.interactively)
        .scrollBounceBehavior(panes == nil ? .automatic : .basedOnSize)
        .background(PocketColor.background.ignoresSafeArea())
        .sheetTitle(shownName)
        // The lock screen says which exercise the click is for (ADR 0402), and a new name as it's typed.
        .onChange(of: shownName, initial: true) { engine.nameOnLockScreen(shownName) }
        .toolbar {
            // Capture wherever the review bar's Journal isn't (ADR 0221 D7) — a running drill and a
            // routine block, where most notes are owed (ADR 0142) — unless the right pane has a field for it.
            if !showsReviewBar, panes == nil || routineContext != nil {
                ToolbarItem(placement: .topBarTrailing) {
                    QuickJournalButton(isPresented: $showingQuickNote)
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button { showingDetail = true; haptic(.light) } label: {
                    Image(systemName: "info.circle")
                }
                .tint(PocketColor.practice)
                .accessibilityLabel("Exercise details")
            }
        }
        .routineSessionChrome(routineContext)
        .linkedSongPlayer($songRoute)
        .safeAreaInset(edge: .bottom) { transport }
        .runScreenSide(in: panes, measure: $measure) { sidePane(in: panes) }
        .magicTapPlays(startOrPause)     // outside the buttons and the pane, to be heard from them too
        .reportsAside(aside, to: routineContext, openSettings: openSettings, save: saveChanges)
        .keepAwakeDuringPractice()   // Settings V1 (ADR 0050)
        // Arm **before** `maybeAutoStart()`, never after — see `armIfBlockRecords()`.
        .onAppear { seedIfNeeded(); armIfBlockRecords(); maybeAutoStart() }
        // A redrawn drill, a new meter or rhythm, or a rest picked changes the phrase (ADR 0367 D6), and a
        // drill moved to another key takes a following drone with it (ADR 0368 D4).
        .onChange(of: phraseSource) {
            refreshPhrase()
            engine.followDrill(of: exercise)
        }
        // A take through a speaker turns the drone down (ADR 0360 D2, 0368 D8).
        .onChange(of: bandDuck) { _, duck in engine.setBandDuck(duck) }
        .onChange(of: isRunning) { _, running in
            // Runs after the engine stopped and released the shared session — see the twin comment in
            // `LoopRunView`. `RecordingController`'s own lease is what keeps the take alive across it.
            if !running { finishTakeIfNeeded() }   // run stopped ⇒ never leave a take recording
        }
        .onDisappear { finishTakeIfNeeded(); engine.stop(); takePlayback.stop() }
        .hearTakesTurns(hear, with: takePlayback, isCovered: isCovered)
        .endsTakeOnInterruption(finishTakeIfNeeded)
        .reportsUnsavedTake(recorder)
        .sheet(isPresented: $showingJournal) {
            JournalSheet(owner: .exercise(exercise))
        }
        // Presented over a live run on purpose: nothing here pauses the engine (ADR 0142).
        .sheet(isPresented: $showingQuickNote) {
            QuickJournalSheet(owner: .exercise(exercise))
        }
        .sheet(isPresented: $showingTakes) {
            TakesSheet(owner: .exercise(exercise), onDelete: deleteTake)
        }
        .sheet(isPresented: $showingDetail, onDismiss: { songRoute.promote() },
               content: { ExerciseDetailSheet(exercise: exercise, onOpenSong: songTapHandler) })
        .sheet(isPresented: $showingShape) {
            ExerciseShapeSheet(exercise: exercise)
        }
        .sheet(isPresented: $showingBacking) { backingSheet }
        .sheet(isPresented: $showSettings) {
            PracticeSettingsSheet(panel: practiceSettings, stairs: stairs)
        }
        .fullScreenCover(item: $completion) { finished in
            // Reuse the routine block's Done screen for a standalone finish (ADR 0079) — the same
            // completion beat + optional mastery + note + the editable command revision, minus the
            // "Up next" card (nothing follows a solo run). One integrated surface, not a bespoke
            // second one. Both directions are passed; the mastery tap picks between them (ADR 0134).
            RoutineBlockDoneView(title: shownName,
                                 initialMastery: exercise.mastery,
                                 anchors: completionAnchors(finished),
                                 companions: exercise.doneCompanions,
                                 isLast: true, upNext: nil) { mastery, note, kind, change in
                commitCompletion(mastery: mastery, note: note, kind: kind, change: change)
            }
        }
    }

    // What the screen shows before Start is in `ExerciseRunView+Setup.swift`, what it shows while a run plays in
    // `+Playing`, the right pane of two in `+Panes` and the bottom transport in `+Transport`: this file is at the
    // 400-line cap CI's `--strict` lint enforces.
}

#Preview("Exercise run") {
    NavigationStack {
        ExerciseRunView(exercise: Exercise(name: "Alternating picking",
                                           currentTempo: 70, commandTempo: 96))
    }
    .preferredColorScheme(.dark)
}

// An 11-inch iPad both ways up (ADR 0382 D4): two panes on its side, and one column upright. The screen reads the
// size it's given, so a frame is enough.
#Preview("Exercise run — iPad on its side") {
    NavigationStack {
        ExerciseRunView(exercise: Exercise(name: "Alternating picking", currentTempo: 70, commandTempo: 96))
    }
    .frame(width: 1194, height: 834)
    .preferredColorScheme(.dark)
}

#Preview("Exercise run — iPad upright") {
    NavigationStack {
        ExerciseRunView(exercise: Exercise(name: "Alternating picking", currentTempo: 70, commandTempo: 96))
    }
    .frame(width: 834, height: 1194)
    .preferredColorScheme(.dark)
}
