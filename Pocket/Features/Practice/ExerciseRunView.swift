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
    @State var engine = StandaloneMetronomeEngine(band: .exercise)
    @Environment(\.modelContext) var modelContext
    /// The global note-caption preference (set from the exercise editors) — read so the live board
    /// captions notes the same way the creation preview did.
    @AppStorage("fretboardLabelMode") private var storedLabelMode = FretLabelMode.none.rawValue
    private var labelMode: FretLabelMode { FretLabelMode(rawValue: storedLabelMode) ?? .none }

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
    /// What sizes an iPad's step chart: the screen, and the room it has left (ADR 0382 D4).
    @State private var stairsMeasure = RunStairsMeasure()

    /// The persistable setup as it stands now — what Start / Save would write. Its holds are the bars as
    /// they stand; a save writes them read in whole phrases of the drill (ADR 0367 D6).
    var current: ExerciseSetupState {
        ExerciseSetupState(working: working, command: command, shape: shape, click: engine.feel,
                           band: engine.exerciseBand, targetOverride: targetOverride,
                           backoffOverride: backoffOverride)
    }

    /// True when the setup has unsaved edits — drives the Save Changes button. Both setups are compared with
    /// their holds read in the drill's phrase as it is now, so a hold that reads differently only because the
    /// phrase moved, or a step there and back, isn't an edit (ADR 0367 D6).
    private var isDirty: Bool {
        baseline.map { $0.readIn(phrase: phrase) != current.readIn(phrase: phrase) } ?? false
    }

    /// The **auto** reach derived from the (local) command — proportional + clamped (ADR 0045), the
    /// step sized by the drill's note speed (ADR 0332 D2); the fallback for reset-to-auto.
    var autoReach: Int { exercise.autoReach(forCommand: command) }

    /// The **effective** reach: a pinned override when set, else the auto reach (ADR 0075). Read by
    /// the run-setup extension to snapshot the reach for the post-run promote offer (ADR 0079).
    var reach: Int { targetOverride ?? autoReach }

    var isRunning: Bool { engine.transport != .stopped }

    /// Whether the screen draws its staircase: stopped, to plan the run, or paused, to see where it got to.
    /// Never while it plays (ADR 0371 D1).
    private var showsStairs: Bool { engine.transport != .playing }

    /// Whether the review bar shows — and so, inverted, whether the quick-note pencil does (ADR 0221 D7).
    private var showsReviewBar: Bool {
        PracticeReviewBar.isShown(isRunning: isRunning, inRoutine: routineContext != nil)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                if isRunning {
                    liveReadout
                    RecordingStatusView(recorder: recorder)
                } else {
                    // Shape editing lives on the board now (ADR 0077), not on the ⓘ reference sheet —
                    // tucked into each preview card's header. Library-only: in a routine an exercise
                    // is tempo-only, so no edit affordance (the closure stays `nil`).
                    if let pattern = exercise.strumPattern {
                        StrumPatternPreview(pattern: pattern, editShape: editShapeAction)
                    }
                    if let drill = exercise.fretboardDrill {
                        FretboardExercisePreview(drill: drill, editShape: editShapeAction)
                    }
                    if let progression = exercise.chordProgression {
                        ChordProgressionPreview(progression: progression, editShape: editShapeAction)
                    }
                    if let sheet = exercise.strumChordSheet {
                        StrumChordsPreview(sheet: sheet, editShape: editShapeAction)
                    }
                    // Practice Settings in every context: a row that opens its sheet (ADR 0366). In a
                    // routine it's the *ramp shape* you tune — tempo + steps; the library-only
                    // affordances (promote, Save, journal, meter) still drop out below (ADR 0077).
                    PracticeSettingsRow(summary: practiceSettings.summary.header, onOpen: openSettings)
                    // What plays under the drill (ADR 0365 D2): edited here, played as saved in a routine.
                    if routineContext == nil { backingSection }
                }
                // The staircase plans a run: shown stopped or paused, under the tempo; while it plays the line
                // and the step marks say what it does next and how far it has come (ADR 0371 D1, D7).
                if showsStairs {
                    stairs.barHeight(stairsMeasure.bars)
                }
                if !isRunning, routineContext == nil, isDirty { saveChangesButton }
                if showsReviewBar {
                    PracticeReviewBar(journalCount: exercise.journal.count,
                                      takesCount: exercise.recordings.count,
                                      onJournal: { showingJournal = true },
                                      onTakes: { showingTakes = true })
                        .padding(.top, 4)
                }
            }
            .padding(24)
            .animation(.easeInOut(duration: 0.2), value: isDirty)
            // With the chart in it, the room the chart has; without, it says nothing about the chart.
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
                if showsStairs { stairsMeasure.laidOut(content: height) }
            }
        }
        // What the screen shows between its navigation bar, or the routine's strip, and its transport: the scroll
        // view's own height. It is laid out between them, and the insets it reports are the window's, so taking
        // them off as well took the navigation bar and the transport off twice (iPadOS 26.5 and 18.5, 2026-12-22).
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { stairsMeasure.shown = $0 }
        .scrollDismissesKeyboard(.interactively)
        .background(PocketColor.background.ignoresSafeArea())
        .navigationTitle(exercise.name.isEmpty ? "Exercise" : exercise.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // Capture wherever the review bar's Journal isn't (ADR 0221 D7) — a running drill and a
            // routine block, where most notes are owed (ADR 0142).
            if !showsReviewBar {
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
        // Read, not laid out: the screen under the navigation bar, transport and all.
        .onGeometryChange(for: CGSize.self) { $0.size } action: { stairsMeasure.screen = $0 }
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
        .onDisappear { finishTakeIfNeeded(); engine.stop() }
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
            RoutineBlockDoneView(title: exercise.name.isEmpty ? "Exercise" : exercise.name,
                                 initialMastery: exercise.mastery,
                                 anchors: completionAnchors(finished),
                                 companions: exercise.doneCompanions,
                                 isLast: true, upNext: nil) { mastery, note, kind, change in
                commitCompletion(mastery: mastery, note: note, kind: kind, change: change)
            }
        }
    }

    // MARK: - Live readout (running)

    /// Playing or paused: the chord card, the board, then the tempo under it (ADR 0371 D5, as amended).
    private var liveReadout: some View {
        VStack(spacing: 18) {
            // The chord the band plays now and the next, above the board as row 6 drew it (ADR 0369 D5).
            if let chords = engine.chords, chords.settings.isOn {
                RunChordCardView(engine: engine, chords: chords)
            }
            ExerciseTemplateSurface(engine: engine, exercise: exercise, labelMode: labelMode)
            liveTempo
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
    }

    /// The tempo under the board at the metronome's size, its caption, the line and the step marks (ADR 0371).
    /// The count-in's countdown holds the same place at the same size, so nothing moves when the climb begins.
    @ViewBuilder private var liveTempo: some View {
        if let countdown = engine.automatorCountdown {
            // Count-in before the climb engages (ADR 0052) — the beat dots keep flashing above.
            VStack(spacing: 2) {
                RunTempoFigure("\(countdown)", tint: PocketColor.practice)
                Text("Counting in")
                    .font(.futura(.caption))
                    .foregroundStyle(PocketColor.textSecondary)
            }
        } else {
            VStack(spacing: 2) {
                RunTempoFigure("\(engine.bpm)")
                Text(liveTempoCaption)
                    .font(.futura(.caption))
                    .foregroundStyle(PocketColor.textSecondary)
                // What the ramp does next, and the tempo-change warning in its window (ADR 0371 D2, ADR
                // 0131). Its own view so the per-tick read doesn't re-render the drill surface.
                RunRampLine(engine: engine)
                    .padding(.top, 6)
                // How far through the run, while it plays; paused, the staircase under this says it (D1, D7).
                if !showsStairs {
                    RunEngineStepMarks(engine: engine)
                        .padding(.top, 12)
                }
            }
        }
    }

    // MARK: - Setup (stopped)

    /// **Practice Settings**, a row per phase (ADR 0221): the screen's row says its summary, and its
    /// sheet holds the rows (ADR 0366). The edits still live in this view's state until Start or Save
    /// (ADR 0057).
    ///
    /// The command hold it reports as played is read off `routine`, not `shape`, so inside a generated
    /// session it describes the ramp fitted to the block rather than the stored recipe (ADR 0129).
    private var practiceSettings: PracticeSettingsPanel {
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

    private func openSettings() {
        showSettings = true
        haptic(.light)
    }

    /// The run's staircase: on the screen while stopped or paused (ADR 0371 D1), and pinned in the Practice
    /// Settings sheet (ADR 0366 D2), which lights the open row's phase on its copy. The screen's own never
    /// lights one (D3).
    private var stairs: RoutineStairs {
        RoutineStairs(plateaus: routine.plateaus, command: command, tint: PocketColor.practice,
                      currentIndex: isRunning ? engine.currentRampPlateau : nil,
                      lengthLine: RunLength.exercise(routine, beatsPerBar: signature.beats))
    }

    /// The "Edit shape" action handed to the template preview cards (ADR 0077) — opens the
    /// per-template content editor that used to live on the ⓘ sheet, now surfaced from the board's own
    /// header. `nil` in a routine (an exercise is tempo-only) or for a template with no bespoke editor,
    /// so no edit affordance renders there.
    private var editShapeAction: (() -> Void)? {
        guard routineContext == nil, exercise.template.bespokeEditor != nil else { return nil }
        return {
            showingShape = true
            haptic(.light)
        }
    }

    /// Persist the tuning without starting a run (ADR 0057) — shown only while the setup differs
    /// from what's stored. A subtle filled capsule, distinct from the filled Start pill below.
    /// Leaving still discards *unsaved* edits.
    private var saveChangesButton: some View {
        Button(action: saveChanges) {
            Label("Save changes", systemImage: "checkmark.circle.fill")
                .font(.futura(.subheadline, weight: .semibold))
                .foregroundStyle(PocketColor.practice)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Capsule().fill(PocketColor.practiceCircleWash))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Save changes to this exercise")
        .transition(.opacity.combined(with: .move(edge: .top)))
    }

    // The bottom transport lives in `ExerciseRunView+Transport.swift` — this file is at the
    // 400-line cap CI's `--strict` lint enforces.
}

#Preview("Exercise run") {
    NavigationStack {
        ExerciseRunView(exercise: Exercise(name: "Alternating picking",
                                           currentTempo: 70, commandTempo: 96))
    }
    .preferredColorScheme(.dark)
}

// An 11-inch iPad both ways up (ADR 0382 D4): the step chart in proportion to its width upright, and on its
// side as tall as its share of the screen's height, or the room it has left. The screen reads the size it's
// given, so a frame is enough.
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
