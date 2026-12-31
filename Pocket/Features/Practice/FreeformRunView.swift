import SwiftData
import SwiftUI

/// A run on a **freeform block** (ADR 0136) — the practice Pocket doesn't model: sight-reading,
/// transcribing, a piece worked by hand, a teacher's assignment. The screen is the player's own
/// instructions and a clock, and nothing else. There is no click, no board, no ramp and no tempo
/// (F3), because most of what belongs in one has no BPM at all.
///
/// **Ear training's shape, plus the screen ear training omits** (F4). Like `EarLoopRunView` there is
/// no transport and no natural end, so the clock starts on **appearance** and an explicit **Done** is
/// a genuine completion rather than a hand-stop — the player deciding they're finished *is* the end
/// of the run. Unlike an ear block it does show `RoutineBlockDoneView`, because a freeform block has
/// a self-rating and that rating is the entire tracking payoff: it is what `DueScore` reads to bring
/// the block back round (F5) and what ADR 0134's command offer leans on. That screen is reached the
/// ordinary way — a freeform block's stage kind is `.exercise`, which is not ramp-less, so
/// `RoutinePlayerView` gates it in without a special case.
///
/// **A take is this block's evidence** (ADR 0069 amendment). A freeform block has no ramp, no command
/// and no tempo trajectory, so a recording is the only record of what was actually played — which is
/// why the routine gate other run screens keep (`routineContext == nil`) is lifted here. Having no
/// Start, it records from a **direct toggle** rather than a pre-run arm.
///
/// Nothing here grades the playing (F8 / ADR 0070). The app holds the block; the player fills it.
struct FreeformRunView: View {
    let exercise: Exercise
    /// Routine-session chrome (progress, Skip, auto-advance) when a block in a routine; `nil`
    /// standalone. A freeform block is a real library unit (F6), so both hosts are real.
    var routineContext: RoutineRunContext?

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    /// This screen's own click (ADR 0136 F3's parked follow-up). Owned per-screen like every other run
    /// surface, so a freeform block never disturbs the standalone metronome. It runs **free** — no
    /// ramp is ever engaged — because the tempo here is a pulse, not a target (see `Exercise.clickBPM`).
    @MadeOnce private var metronome = StandaloneMetronomeEngine()

    /// When this block began (ADR 0117). No Start to hang it on, so it starts on appearance — the
    /// same clock `EarLoopRunView` keeps.
    @State private var startedAt: Date?
    /// Practice takes against this block (ADR 0069 amendment). Driven by a **direct toggle**, not the
    /// pre-run arm every other surface uses — there is no Start here to arm against.
    @State private var recorder = RecordingController()
    /// The practice journal sheet (ADR 0058) — a freeform block has a journal like any other exercise.
    @State private var showingJournal = false
    /// The detail sheet, which is also where the instructions are edited after creation.
    @State private var showingDetail = false
    /// Relisten to this block's takes. A freeform block never opens `ExerciseRunView`, so its
    /// `PracticeReviewBar` isn't on the path — without this the takes exist only in the Journal tab.
    @State private var showingTakes = false
    /// The note being written (ADR 0400). Done keeps it, in a routine or out of one.
    @State private var note = ""

    var body: some View {
        // The wrapper is what lets the note card scroll clear of the keyboard (N5) — the composer
        // reaches its scroll container through the environment.
        KeyboardFollowingScroll {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    instructions
                    elapsedReadout
                    runControls
                    RecordingStatusView(recorder: recorder)
                    recordHint
                    noteCard
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
            }
            .scrollsPastItsButtons()
            .readableRows(inset: 0)
            .scrollDismissesKeyboard(.interactively)
        }
        .background(PocketColor.background)
        .navigationTitle(shownName)
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: shownName) { $metronome?.nameOnLockScreen(shownName) }     // renamed while it clicks
        // Switched off in *Edit instructions*, or it would click on with its button gone.
        .onChange(of: exercise.playsFreeformClick) { if !exercise.playsFreeformClick { $metronome?.stop() } }
        .routineSessionChrome(routineContext)
        .toolbar { toolbarItems }
        .leaveWarningBack(unsaved: routineContext == nil && note.hasWords, losing: LeaveWarning.writing) { dismiss() }
        .keepsNote($note, of: .exercise(exercise), as: .note, when: routineContext != nil)
        .onAppear {
            if startedAt == nil { startedAt = .now }
            startClickIfWanted()
        }
        // The take is the outermost resource: finished first, and its held session released last —
        // releasing before the click stops would flip the category under a running metronome.
        .onDisappear {
            recorder.finishIfRecording(owner: .exercise(exercise), context: modelContext)
            $metronome?.stop()      // the `$`: a block with no click never made one
            recorder.releaseRecordSession()
        }
        // On an interruption, the take only: the held session stays, because the click plays on and
        // releasing would flip the category under it.
        .reportsUnsavedTake(recorder)
        .endsTakeOnInterruption {
            recorder.finishIfRecording(owner: .exercise(exercise), context: modelContext)
        }
        // ADR 0050 — and this screen needs it more than most: a freeform block is *prose you read
        // while practising*, so the phone can sit untouched for the whole block.
        .keepAwakeDuringPractice()
        // A freeform block takes a planned length like any other ramp-less block (ADR 0141). No audio
        // means no phrase to protect, so it finishes at the planned moment rather than waiting for a
        // cycle to come round; open-ended outside a routine, as everywhere else. Its Done shares the
        // bar (ADR 0271) and, unlike an ear block's, is there standalone too: here it closes the screen.
        .rampLessBlockLength(plannedMinutes: routineContext?.plannedMinutes,
                             cycleSeconds: { 0 },
                             isPlaying: { false },
                             done: BlockDone(title: routineContext?.finishTitle ?? "Done",
                                             accessibilityLabel: "Done with this block"),
                             onFinish: finish)
        // The sheet writes and saves its own entries (ADR 0318), so presenting it bare is all a host does.
        .sheet(isPresented: $showingJournal) {
            JournalSheet(owner: .exercise(exercise))
        }
        .sheet(isPresented: $showingDetail) {
            ExerciseDetailSheet(exercise: exercise)
        }
        .sheet(isPresented: $showingTakes) {
            TakesSheet(owner: .exercise(exercise), onDelete: deleteTake)
        }
    }

    /// What the block is called, on its bar and, while it clicks, on the lock screen (ADR 0402).
    private var shownName: String { exercise.name.isEmpty ? "Your own practice" : exercise.name }

    // MARK: - Content

    /// The player's own words, given the whole screen. Deliberately plain and generously sized: this
    /// is something to *read while practising*, at arm's length, not a caption.
    private var instructions: some View {
        Text(exercise.notes.isEmpty ? "No instructions on this block yet." : exercise.notes)
            .font(.futura(.title3))
            .foregroundStyle(exercise.notes.isEmpty
                             ? PocketColor.textSecondary : PocketColor.textPrimary)
            .lineSpacing(6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityLabel(exercise.notes.isEmpty
                                ? "No instructions on this block yet"
                                : "Instructions: \(exercise.notes)")
    }

    /// Elapsed time, and nothing more. No target, no progress bar, no "you're behind" — the block has
    /// no length the app is entitled to hold the player to, and in a routine the planned length is
    /// already reported in the block's bottom bar, beside Done.
    private var elapsedReadout: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            Text(elapsedLabel(at: context.date))
                .font(.pocketMono(.callout))
                .foregroundStyle(PocketColor.textSecondary)
                .monospacedDigit()
                .accessibilityLabel("\(elapsedLabel(at: context.date)) on this block")
        }
    }

    private func elapsedLabel(at now: Date) -> String {
        let seconds = max(0, Int(now.timeIntervalSince(startedAt ?? now)))
        return String(format: "%d:%02d elapsed", seconds / 60, seconds % 60)
    }

    /// Inline capture (ADR 0142). A freeform block is prose and a clock, so there is more room here
    /// than on any other run screen — and the practice it holds (transcribing, sight-reading, a
    /// teacher's assignment) is the practice most likely to produce something worth writing down.
    /// The block's own Journal history stays behind the ⋯ menu; this is the write half only.
    private var noteCard: some View {
        JournalNoteComposer(owner: .exercise(exercise), kind: .note,
                            header: "Note what happened",
                            placeholder: "What did you get through? What stayed hard?",
                            style: .card, draft: $note)
            .padding(.top, 4)
    }

    /// Start the click if this block asked for one. Deliberately *not* a transport the player drives:
    /// a freeform block has no Start (F4), so if it ticks, it ticks from arrival — same as the loop
    /// playing from arrival on an ear block. Or from the toggle, for one switched on in *Edit instructions* since.
    private func startClickIfWanted() {
        guard exercise.playsFreeformClick else { return }
        // Before the click, never after: holding the record-capable session open here means the
        // take toggle changes no category with audio in flight, which is the audible glitch ADR
        // 0069 slice 2 chose the arm grammar to avoid. Only when this block ticks — with nothing
        // sounding the flip is free, and the session stays `.playback` as ADR 0069 §3 prefers.
        recorder.holdRecordSession()
        metronome.setBPM(exercise.clickBPM)
        metronome.setClick(of: exercise)   // its meter, row, grouping, subdivision and swing (ADR 0365 D4)
        metronome.nameOnLockScreen(shownName)
        metronome.start()
    }

    /// The two things this screen lets you touch while it runs: the click, and a take. Neither is a
    /// transport — the block is already running (F4) — so they read as quiet inline controls rather
    /// than a control bar.
    private var runControls: some View {
        HStack(spacing: 18) {
            clickToggle
            RecordTakeToggle(recorder: recorder) {
                Task { await recorder.toggleTake(owner: .exercise(exercise), context: modelContext) }
            }
        }
    }

    /// `RecordSetupHint` is no use here — it speaks the arm grammar this screen doesn't have, and
    /// `toggleTake` passes through `.armed` synchronously so that state is never even observed. What
    /// this screen owes instead: a way out of a denied mic, and an acknowledgement that a take was
    /// kept. Once recording, `RecordingStatusView` carries the timer and the route honesty cue.
    @ViewBuilder private var recordHint: some View {
        if recorder.micDenied {
            Text("Microphone access is off. Enable it in Settings to record practice takes.")
                .font(.futura(.caption))
                .foregroundStyle(PocketColor.textSecondary)
        } else {
            TakeSavedNote(recorder: recorder, takeCount: exercise.recordings.count)
        }
    }

    /// The click's on/off while the block runs. The *settings* live on the information sheet — this is
    /// only a way to silence it without leaving, for the moment it stops helping.
    ///
    /// This can stop the metronome **mid-take**, which no ordering can protect against — silencing
    /// the click while recording is the point of the control. `RecordingController`'s session lease
    /// is what keeps the take alive when the metronome releases its own.
    ///
    /// On means **sounding**. This screen never pauses the click itself, but a call does (ADR 0323), and
    /// a paused click is silent, so it reads *Click off* and the tap brings it back.
    @ViewBuilder private var clickToggle: some View {
        if exercise.playsFreeformClick {
            let isOn = metronome.transport == .playing
            Button {
                haptic(.light)
                switch metronome.transport {
                case .playing: metronome.stop()
                case .paused: metronome.resume()
                case .stopped: startClickIfWanted()
                }
            } label: {
                Label(isOn ? "Click on" : "Click off", systemImage: isOn ? "metronome" : "speaker.slash")
                    .font(.futura(.footnote))
                    .foregroundStyle(PocketColor.textSecondary)
            }
            .buttonStyle(.borderlessInSheet)
            .accessibilityLabel(isOn ? "Metronome on, turn it off" : "Metronome off, turn it on")
        }
    }

    // MARK: - Chrome

    @ToolbarContentBuilder private var toolbarItems: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Menu {
                Button { showingDetail = true } label: {
                    Label("Edit instructions", systemImage: "square.and.pencil")
                }
                Button { showingJournal = true } label: {
                    Label("Journal", systemImage: "text.book.closed")
                }
                Button { showingTakes = true } label: {
                    Label("Takes", systemImage: "waveform")
                }
            } label: {
                Image(systemName: "ellipsis.circle")
            }
            .tint(PocketColor.practice)
            .accessibilityLabel("Block options")
        }
    }

    // MARK: - Completion

    /// The one completion seam — the Done button and the block running its planned length both land
    /// here, so a block that timed out logs and advances exactly like one finished by hand.
    private func finish() {
        // Finish the take **before** stopping the click, matching `LoopRunView`. Ordering isn't what
        // makes this safe — the session lease is — but the two must read the same everywhere, or the
        // next reader reorders one of them back.
        recorder.finishIfRecording(owner: .exercise(exercise), context: modelContext)
        $metronome?.stop()
        logCompletedRun()   // before advancing — advancing tears this screen down
        if JournalWriter.add(to: .exercise(exercise), text: note, kind: .note, into: modelContext) { note = "" }
        exercise.markPracticed()
        modelContext.saveOrLog()
        if let routineContext {
            routineContext.onFinished()
        } else {
            dismiss()
        }
    }

    /// Delete a take from the Takes sheet — remove the file and the model row (ADR 0069 retention).
    /// The same glue `LoopRunView+Recording` and `ExerciseRunView+Recording` carry for their owners.
    private func deleteTake(_ take: Recording) {
        try? RecordingStore.delete(fileName: take.fileName)
        modelContext.delete(take)
        modelContext.saveOrLog()
    }

    /// Log the block as a completed unit-run (ADR 0117). **Done is a genuine completion here**, not a
    /// hand-stop: a freeform block has no ramp to run its course, so the player deciding they're
    /// finished *is* the end of the run (F4). Skip and exit bypass this and log nothing.
    ///
    /// Logged as `.exercise` with **no new kind** (F4a) — it *is* an exercise, the log names the unit,
    /// and there is no tempo trajectory to protect from muddying (the reason `.earLoop` earned its own
    /// case). `tempoBPM` is `nil`, which `PracticeRun` already documents as the honest value when the
    /// drill states none (ADR 0121).
    private func logCompletedRun() {
        guard let startedAt else { return }
        self.startedAt = nil
        PracticeLogWriter.log(kind: .exercise,
                              startedAt: startedAt,
                              unitUID: exercise.uid,
                              routineUID: routineContext?.routineUID,
                              tempoBPM: nil,
                              unitLabel: exercise.name,
                              into: modelContext)
    }
}

#Preview("Freeform block") {
    let exercise = Exercise.commandAnchored(
        name: "Sight-reading",
        command: 90,
        template: .freeform,
        notes: "Two pages from the Berklee book, first time through only. Don't stop to fix "
             + "anything — keep the pulse and take the mistakes.")
    return NavigationStack {
        FreeformRunView(exercise: exercise)
    }
    .preferredColorScheme(.dark)
}
