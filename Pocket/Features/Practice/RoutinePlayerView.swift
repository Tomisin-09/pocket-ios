import SwiftData
import SwiftUI

/// The **routine player** (ADR 0066, slice 3 / ADR 0071): a full-screen host that runs a routine's
/// blocks end-to-end. It is deliberately *thin* — each exercise/loop block is the **real**
/// `ExerciseRunView` / `LoopRunView`, injected with a `RoutineRunContext`, so every training aid
/// (fretboard/strum/chord preview, Practice Settings, the ramp staircase, promote, journal) is kept,
/// not re-implemented. The session logic lives in `RoutineSessionPlayer`; this view swaps the run
/// screen per block (`.id(stage.id)` so each starts fresh), runs the between-blocks rest countdown,
/// and shows the finished summary. On natural completion a block lands on a **Done screen** (manual
/// advance, the default — ADR 0071 R4) unless auto-advance is on; a rest counts down.
///
/// Deliberately **judgement-free (ADR 0070)**: it shows what's playing and how far along the session
/// is, and nothing about *how well*. The player is the judge.
struct RoutinePlayerView: View {
    @Environment(\.dismiss) var dismiss
    @Environment(\.modelContext) var modelContext
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(RootNavigation.self) private var root: RootNavigation?
    /// The routine being run — held so we can stamp `lastPracticed` when the session starts (the
    /// home hub's "recent routines" rail reads it), and so the summary screen can name the session it
    /// writes a journal entry about (ADR 0143). The player itself is a pure conductor over stages.
    let routine: Routine
    @State var player: RoutineSessionPlayer
    /// The just-finished unit block sitting on its **Done screen** (ADR 0071 R4), or `nil`. Set when a
    /// block completes with manual advance (the default); Continue/Finish commits and advances.
    @State var doneStage: RoutineStage?
    /// When the block currently on stage began — the cutoff the Done screen's take row reads
    /// (ADR 0179). Without it the row would offer `recordingsByRecent.first`, which on a unit
    /// practised before is a take from some earlier day: the completion beat would claim you had just
    /// recorded something you recorded last week.
    @State var blockStartedAt: Date?
    /// Whether the Done screen's takes sheet is up (ADR 0179) — the block's own takes, reached from
    /// the "Take saved" row. A `Bool`, deliberately: the stage is already in scope where it's
    /// presented, so there is no model to key a `.sheet(item:)` on.
    @State var showingTakes = false
    /// Whether the tune-up **question** (ADR 0195) is up, holding the session back behind it.
    @State var showingTuneUpPrompt = false
    /// Whether the tuner screen — what answering `Tune up` leads to — has the screen.
    @State var showingTuneUpOffer = false
    /// Whether the question has already been put — once per presentation of the player, never once
    /// per `onAppear`. See `promptTuneUpIfWanted()`.
    @State var tuneUpDecided = false
    /// Whether a routine asks about tuning at all. Bound to the constant and not a literal, because
    /// the value an `@AppStorage` declares is what SwiftUI uses for an unset key and it does not
    /// consult the accessor; the prompt's own `Don't ask again` writes this same binding, so the
    /// Settings row can never disagree with what the player just said here.
    @AppStorage(AppSettings.Key.routineTunerOffer)
    var tuneUpAsk = AppSettings.routineTunerOfferDefault
    /// Whether the between-blocks tuner sheet is up. Reachable from the rest and Done screens, both
    /// of which are silent and both of which the block's run screen has already left.
    @State var showingTuner = false
    /// Whether this run began as a **temporary session** (ADR 0243 D4), so the finish screen offers
    /// *Save as a routine*. Fixed at the start, not read live: after a save the flag is `false`, and
    /// the place the button was is where the line saying it's in Routines goes.
    @State var startedTemporary: Bool
    /// Whether **Leave this routine?** is up (ADR 0272). Every way out on this screen — the ✕ on a block or a rest,
    /// the exit on the Done screen — raises this rather than dismissing, so one alert at the root serves them all.
    /// A tapped reminder isn't on this screen, and asks through `LeaveAlert`.
    @State var confirmingExit = false
    /// The note being written on the finish screen (ADR 0400).
    @State var sessionNote = ""
    /// A block has ended under a sheet with something in it to lose. The routine moves on when the sheet closes.
    @State private var isWaiting = false
    /// *Save as a routine* failed to save (ADR 0318).
    @State var saveFailed = false
    /// The player's own size, which decides whether the routine's blocks stand beside the one playing (ADR 0382 D4).
    @State private var screen = RunScreenSize()
    /// What the block on stage adds under that list.
    @State private var aside = RoutineBlockAside()

    init(routine: Routine) {
        self.routine = routine
        _player = State(initialValue: RoutineSessionPlayer(routine: routine))
        _startedTemporary = State(initialValue: routine.isTemporary)
    }

    var body: some View {
        NavigationStack {
            // A stack rather than a `Group`, which would hand the list beside it to each phase in turn: this way it is
            // one list from the first block to the last, and keeps its place through the rests.
            ZStack {
                if showingTuneUpOffer {
                    // Ahead of every other phase, because it is the thing that happens before the
                    // session does — and the session has not been started underneath it (ADR 0195).
                    tuneUpOfferView
                } else if showingTuneUpPrompt {
                    // The question itself, drawn on the app's own ground rather than handed to a
                    // system alert. No block is built here — one would start its engine under the
                    // question, which is the one thing the prompt must not do.
                    tuneUpPrompt
                } else if let stage = doneStage {
                    doneView(for: stage)
                } else if player.isFinished {
                    finishedView
                } else if player.state == .resting {
                    restView
                } else if tuneUpDecided, let stage = player.current {
                    // Not before the question is decided. The first frame comes before `onAppear` asks it,
                    // and a block built there ran its auto-start under the question: a drill's Start, and a
                    // Puzzles round's cover, which outlived the block the question then replaced (ADR 0380).
                    stageView(stage)
                }
            }
            // The whole screen, so the list stands at its edge beside a rest too, which is only as wide as its words.
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .safeAreaInset(edge: .trailing, spacing: 0) {
                if let panes, isOnBlockOrRest {
                    RoutineSetList(player: player, panes: panes, aside: aside.content(for: runID))
                }
            }
            .onRunScreenSize { screen = $0 }
            .navigationBarTitleDisplayMode(.inline)
            .background(PocketColor.background.ignoresSafeArea())
        }
        .playsRoutine(routine.uid)
        .onChange(of: isWorkingOverBlock) {
            guard isWaiting, !isWorkingOverBlock else { return }
            isWaiting = false
            finishedBlock()
        }
        // The **session** holds the screen awake, not just whichever block happens to be on it (ADR
        // 0050). The host outlives every block, so the claim spans the gaps a block change opens up —
        // and with the lease reference-counted, a block asserting it too is harmless.
        .keepAwakeDuringPractice()
        .onAppear {
            // The question holds the session back; whichever answer the player gives starts it —
            // immediately, or after the tuner (ADR 0195).
            guard !promptTuneUpIfWanted() else { return }
            beginSession()
        }
        .sheet(isPresented: $showingTuner) { tunerSheet }
        // An alert, not a confirmation dialog (ADR 0272 D4): on iOS 26 a dialog is a popover pointing
        // at whatever it is attached to, and this one has three exits to serve. Centred, its Leave is
        // also not under the finger that just tapped ✕.
        .alert(LeaveQuestion.routine.title, isPresented: $confirmingExit) {
            Button(LeaveQuestion.routine.stay, role: .cancel) {}
            Button(LeaveWarning.leave, role: .destructive) { dismiss() }
        } message: {
            // Everything that would go, a note being written on the Done screen with it (ADR 0400 D5).
            Text(root?.losing ?? LeaveQuestion.routine.losing)
        }
        // A tapped reminder is a way out too, and asks the same thing (ADR 0387). Its own reminder has nothing to
        // open, from the tune-up question to the finish screen.
        .asksBeforeLeaving(player.isInProgress ? .routine : nil, in: routine.uid) { isWaiting = false }
        .onDisappear(perform: player.end)
    }

    /// The two panes, on an iPad on its side (ADR 0382 D4): the block on the left, the routine's blocks on the right.
    private var panes: RunPanes? { screen.panes(at: typeSize) }

    /// Whether a block or a rest has the screen. The tune-up question, a Done screen and the end have it whole.
    private var isOnBlockOrRest: Bool {
        !showingTuneUpOffer && !showingTuneUpPrompt && tuneUpDecided && doneStage == nil && !player.isFinished
    }

    /// Which run of which block is on stage. Each run screen is keyed on the block **and** the rep, so a multi-rep
    /// block restarts the drill from scratch on every rep rather than SwiftUI reusing the finished one (ADR 0076).
    private var runID: String {
        player.current.map { "\($0.id.uuidString)-rep\(player.currentRep)" } ?? ""
    }

    /// Begin the session: run the first block, and stamp the routine as practised. One call because
    /// the two belong together — a routine that has begun is a routine that has been practised —
    /// and because the tune-up offer (ADR 0195) has to be able to defer both.
    func beginSession() {
        player.start()
        markPracticed()
    }

    /// Stamp the routine as practised *now* — for the home hub's "recent routines" rail. Only when
    /// there's something to play (an empty/all-orphaned routine lands straight on the "Nothing to
    /// play" summary, which isn't a practice). Setting the property dirties the model; save so the
    /// rail reflects it even if the app is backgrounded before the next autosave.
    private func markPracticed() {
        guard !player.stages.isEmpty else { return }
        routine.lastPracticed = .now
        modelContext.saveOrLog()
    }

    /// A block ended. A sheet opened over it is the block's and goes when the block does, so with something in one to
    /// lose, the routine waits for it to close (ADR 0400 D4). *Done* never waits: nothing can be over it.
    private func blockEnded() {
        if isWorkingOverBlock { isWaiting = true } else { finishedBlock() }
    }

    private var isWorkingOverBlock: Bool { root?.isWorking(over: routine.uid) ?? false }

    /// A block finished on its own. On a **multi-rep** block with reps left, it runs the next rep
    /// straight away — reps are back-to-back, so no Done gate between them (ADR 0076). On the **last**
    /// rep: with manual advance (the default) it lands on the **Done screen** for that unit; with
    /// auto-advance on it moves straight on. Skip bypasses all of this. Only units with a journal
    /// (exercise/loop) show Done — a song has no journal/mastery, so it advances without an empty gate
    /// (and in the default loop mode a song never finishes on its own anyway; a Skip moves it on).
    private func finishedBlock() {
        if player.hasMoreReps {
            player.advance()      // next rep of the same block — the run screen restarts on its new id
        } else if !AppSettings.routineAutoAdvance, let stage = player.current,
                  !stage.kind.isRampLess, owner(for: stage) != nil {
            // A ramp-less block never shows a Done screen — there's nothing to grade or promote on an
            // ear (ADR 0104) or improvise (ADR 0135) block; its own Done button, or its planned length
            // running out (ADR 0141), *is* the completion, so advance straight on.
            doneStage = stage
        } else {
            player.advance()
        }
    }

    /// Build the "Up next" descriptor from the next **unit** stage (rests skipped), or `nil` when only
    /// rests / nothing remain. Keeps `RoutineBlockDoneView` SwiftData-free.
    func upNextDescriptor() -> RoutineBlockDoneView.UpNext? {
        guard let next = player.nextUnitStage(after: player.currentIndex) else { return nil }
        return RoutineBlockDoneView.UpNext(title: next.title, detail: next.detailLine, symbol: next.symbolName)
    }

    func owner(for stage: RoutineStage) -> JournalOwner? {
        if let exercise = stage.exercise { return .exercise(exercise) }
        if let loop = stage.loop { return .loop(loop) }
        return nil
    }

    /// What the Done screen's rating opens on: an exercise's own, and blank for a loop, which keeps
    /// none, so its card asks afresh every run (ADR 0359 D5).
    func mastery(for stage: RoutineStage) -> Int? {
        stage.exercise?.mastery
    }

    /// The `RoutineRunContext` handed to each run screen — the progress strip's position, whether
    /// this block auto-starts, skip, the natural-completion hook, and exit. Rebuilt each render; all
    /// closures target the stable player, so it's safe for a run screen to wire `onFinished` once.
    private var context: RoutineRunContext {
        RoutineRunContext(stageIndex: player.currentIndex,
                          stageCount: player.stageCount,
                          autoStart: player.shouldAutoStart(at: player.currentIndex),
                          canGoBack: player.canGoBack, routineUID: routine.uid,
                          repLabel: player.repLabel,
                          plannedMinutes: player.current?.plannedMinutes,
                          recordsTake: player.current?.recordsTake ?? false,
                          panes: panes, aside: aside, runID: runID,
                          onBack: { player.back(); haptic(.light) },
                          onSkip: { player.skip(); haptic(.light) },
                          onFinished: { blockEnded() },
                          onExit: { confirmingExit = true })   // asks first (ADR 0272)
    }

    // MARK: - Unit block → the real run screen

    @ViewBuilder
    private func stageView(_ stage: RoutineStage) -> some View {
        Group {
            switch stage.payload {
            case .exercise(let exercise):
                ExerciseRunScreen(exercise: exercise, routineContext: context).id(runID)
            case .loop(let loop):
                LoopRunView(loop: loop, routineContext: context).id(runID)
            case .earLoop(let loop):
                EarLoopRunView(loop: loop, routineContext: context).id(runID)
            case .improviseLoop(let loop):
                ImproviseLoopRunView(loop: loop, routineContext: context).id(runID)
            case .song(let song):
                SongPlayAlongView(song: song, routineContext: context).id(runID)
            case .rest:
                EmptyView()   // rests never reach here — the conductor is in `.resting`
            }
        }
        // Stamped on the **host**, not the run screen, because the screen is torn down before the
        // Done screen reads it. `initial: true` covers the first block, whose id never changes.
        .onChange(of: runID, initial: true) { _, _ in blockStartedAt = .now }
    }

    // MARK: - Rest

    private var restView: some View {
        VStack(spacing: 24) {
            Spacer()
            VStack(spacing: 6) {
                Text("\(player.restRemaining)")
                    .font(.pocketMono(.largeTitle))
                    .foregroundStyle(PocketColor.practice)
                    .contentTransition(.numericText())
                Text("Breathe — next block starts automatically")
                    .font(.futura(.footnote))
                    .foregroundStyle(PocketColor.textSecondary)
                    .multilineTextAlignment(.center)
            }
            if let next = player.upNext {
                VStack(spacing: 4) {
                    Text("Up next")
                        .font(.futura(.caption, weight: .semibold))
                        .foregroundStyle(PocketColor.textSecondary)
                        .textCase(.uppercase)
                    Text(next.title)
                        .font(.futura(.headline))
                        .foregroundStyle(PocketColor.textPrimary)
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, 20).padding(.vertical, 14)
                .background(RoundedRectangle(cornerRadius: 12).fill(PocketColor.practiceCircleWash))
            }
            Spacer()
        }
        .padding(24)
        .navigationTitle("Rest")
        .routineSessionChrome(context)
        // A rest is the moment a tune-up costs nothing — the countdown is silent and the block
        // before it has already been torn down (ADR 0195 D3).
        .toolbar { ToolbarItem(placement: .topBarTrailing) { tuneUpButton } }
        // Kept, though the host now claims it for the whole session: a rest is a practice surface in
        // its own right, and the claim is reference-counted so asserting it twice costs nothing.
        .keepAwakeDuringPractice()   // ADR 0050
    }

    // MARK: - Finished
    //
    // The summary screen lives in `RoutinePlayerView+Finished.swift` — it grew a session journal
    // composer (ADR 0143) and this file is against the 400-line cap.
}

/// Scaffold for the previews below. Shared rather than pasted twice, because the point of the pair
/// is that the *same* screen is checked in both appearances — the design brief's rule that a colour
/// is verified light and dark, never assumed from one.
@MainActor
private func previewRoutinePlayer() -> some View {
    // swiftlint:disable:next force_try
    let container = try! ModelContainer(
        for: Routine.self, RoutineItem.self, Exercise.self, Song.self, Loop.self, PracticeRun.self,
        configurations: .init(isStoredInMemoryOnly: true))
    let drill = Exercise(name: "Alternating picking", currentTempo: 70, commandTempo: 96)
    container.mainContext.insert(drill)
    let routine = Routine(name: "Morning warm-up")
    routine.items = [RoutineItem.item(drill, kind: .warmup, order: 0),
                     RoutineItem.rest(order: 1),
                     RoutineItem.item(drill, order: 2)]
    container.mainContext.insert(routine)
    container.mainContext.saveOrLog()
    return RoutinePlayerView(routine: routine)
        .modelContainer(container)
}

// Both open on the **tune-up question** (ADR 0195 D7), since `Ask to tune up` defaults on — answer
// `Not now` in the canvas to walk on into the blocks.
#Preview("Routine player · dark") {
    previewRoutinePlayer().preferredColorScheme(.dark)
}

#Preview("Routine player · light") {
    previewRoutinePlayer().preferredColorScheme(.light)
}
