import SwiftData
import SwiftUI

/// The reusable **ear-training core** for a loop (ADR 0104) — the identity header, the continuous
/// play control, the live tempo adjuster, and Journal note capture. Rendered as a `Form` with no
/// navigation chrome of its own, so it drops into **three** hosts: the standalone
/// `EarTrainingSheet` (from the loop settings sheet), the pushed `EarTrainingScreen` (from the
/// Loops library), and `EarLoopRunView` (an ear-training block inside a routine). Anything every
/// host must do — keeping the screen awake, logging the run — belongs here rather than on one of
/// them; `RampLessRunLog` records what the second of those cost when it didn't.
///
/// Ear training as "the loops, re-surfaced": an away-from-the-guitar exercise — the loop's own audio
/// cycles continuously so the player can **hum or sing it back** and listen again to compare. No
/// stored answer, no verdict (ADR 0070/0094 T2b): the app plays, nothing listens, the player is the
/// judge. Notes save straight to the loop's **Journal** (ADR 0100/0058) tagged 👂 `.ear`.
///
/// The three structural sections live in `LoopModeSections`, shared with `ImproviseView` (ADR 0135),
/// the sibling ramp-less mode: only the copy and the note's `EntryKind` differ between them.
///
/// **Count the notes** (ADR 0225) is the one section ear training has and improvise doesn't: tap along
/// to count a lick, save the pass as the loop's piece, then name what you heard (ADR 0234 D1). Its state lives here so
/// its sheet and prompt can hang off this body's root.
///
/// **Takes are on here too** (2026-08-06). The original exclusion reasoned that nothing is *played*
/// over an ear block, which is true and beside the point: singing or humming a line back is the one
/// thing you cannot judge while you are doing it, and a take is the only way to hear it afterwards.
/// Nothing about ADR 0070 moves — the app records and says nothing about what it recorded.
struct EarTrainingView: View {
    let loop: Loop
    /// Owned by the **host**, not by this view (ADR 0141): a routine block has to read what the audio
    /// is doing to end on a region boundary rather than mid-phrase, and it can't reach a `@State`
    /// declared here. The standalone sheet holds one just the same, so the two hosts stay symmetric.
    let player: ContinuousLoopPlayer
    /// Also host-owned, for the same reason and following `ImproviseView`: three hosts, and a
    /// controller declared here would be one per host with none of them owning the lifecycle.
    let recorder: RecordingController
    /// The routine block hosting this core, or `nil` for the standalone sheet and the pushed screen.
    /// Deliberately **not defaulted**: it decides which seam logs the run (`RampLessRunLog`), and a
    /// host that could quietly omit it is exactly how the standalone hosts came to log nothing.
    let routineContext: RoutineRunContext?
    /// The note to open Name the notes at on arrival, once (ADR 0234 D7); `nil` opens nothing.
    var namingAt: Int?
    @Environment(\.modelContext) private var modelContext
    /// Latch for `namingAt`: a return from the sheet re-fires `.onAppear`.
    @State private var openedNaming = false
    @State private var showingTakes = false
    /// The saved piece's **Versions** (ADR 0233), presented from this body's root, never from a row.
    @State private var showingVersions = false
    /// *Watch it on the neck* (ADR 0254), from *Saved on this loop*, presented from this body's root too.
    @State private var showingWatch = false
    /// Set by Name the notes' all-named banner (ADR 0373 D6): Watch opens once the naming sheet has gone,
    /// so only one sheet is ever up at a time.
    @State private var watchAfterNaming = false
    /// Count the notes (ADR 0225). Held here rather than in its section so the naming sheet can sit at this
    /// body's root, never on a row.
    @State private var counting: CountTheNotesModel

    init(loop: Loop, player: ContinuousLoopPlayer, recorder: RecordingController,
         routineContext: RoutineRunContext?, namingAt: Int? = nil) {
        self.loop = loop
        self.player = player
        self.recorder = recorder
        self.routineContext = routineContext
        self.namingAt = namingAt
        _counting = State(initialValue: CountTheNotesModel(loop: loop))
    }

    /// The key you're hearing (ADR 0305 D3): the recording's, moved by the song's shift and the player's.
    private var heard: HeardKey {
        HeardKey(recording: loop.song?.musicalKey ?? .unknown, shift: player.keyShift, song: player.songShift)
    }

    var body: some View {
        KeyboardFollowingScroll {
            Form {
                Section { LoopModeIdentityHeader(loop: loop) }
                introSection
                Section {
                    ContinuousLoopControls(player: player,
                                           playingStatus: "Looping — hum or sing along",
                                           recorder: recorder,
                                           onStopped: finishTake,
                                           takeCount: loop.recordings.count,
                                           bedNoun: "loop",
                                           onOpenTakes: openTakes,
                                           recordingKey: loop.song?.musicalKey ?? .unknown)
                }
                // Straight under the loop, above Count the notes: a thought about what you heard is the
                // quick thing, and it shouldn't sit below a long tapping and naming section.
                JournalNoteComposer(owner: .loop(loop), kind: .ear,
                                    header: "Note what you hear",
                                    placeholder: "What did you hear? "
                                        + "(e.g. starts on the b3, descending run)")
                CountTheNotesSection(model: counting, player: player) {
                    LoopTransport.toggle(player, recorder: recorder, onStopped: finishTake)
                }
                SavedPieceSection(loop: loop, spelling: counting.spelling, onEdit: { note in
                    stopForNaming()
                    counting.nameSaved(at: note, hearing: heard)
                }, onVersions: { showingVersions = true }, onWatch: PieceNeck.canWatch(loop) ? {
                    // Quiet first, as for naming: the sheet plays the loop itself.
                    stopForNaming()
                    showingWatch = true
                } : nil, heard: heard)
            }
        }
        .onAppear {
            // The lock screen's stop finishes the take before the bed stops, as ■ does (ADR 0304).
            player.onRemoteStop = finishTake
            if let namingAt, !openedNaming {
                openedNaming = true
                counting.nameSaved(at: namingAt)
            }
        }
        .onDisappear {
            finishTake()     // before the bed stops — see `ContinuousLoopControls`' stop branch
            player.onRemoteStop = nil       // the hook holds this screen; the player mustn't
            player.stop()
        }
        .endsTakeOnInterruption(finishTake)
        .reportsUnsavedTake(recorder)
        .sheet(isPresented: $showingTakes) {
            TakesSheet(owner: .loop(loop, .ear), onDelete: deleteTake)
        }
        .sheet(isPresented: $showingVersions) {
            PieceVersionsSheet(loop: loop, spelling: counting.spelling)
        }
        .sheet(isPresented: $showingWatch) {
            WatchOnNeckSheet(loop: loop)
        }
        .sheet(item: Bindable(counting).naming, onDismiss: namingClosed) { request in
            // Spelled for the key the sheet's request was made in (ADR 0305 D3), which the player still plays.
            let spelling = request.shifted.map(counting.spelling(hearing:)) ?? counting.spelling
            NameTheNotesSheet(request: request, loop: loop, player: player, spelling: spelling,
                              onWatch: { watchAfterNaming = true },
                              onDone: { counting.finishNaming(request, result: $0, context: modelContext) })
        }
        // On the shared core, so all three hosts get it once (ADR 0050). Humming along is exactly the
        // hands-free practice the setting exists for, and this screen had never asked.
        .keepAwakeDuringPractice()
        .logsRampLessRun(kind: .earLoop, loop: loop, player: player,
                         routineContext: routineContext)
    }

    /// Finalize an in-flight take against *this loop* when the bed stops or the screen exits, so a take
    /// is never left recording after the audio it was hummed over has stopped. Idempotent — the two
    /// seams overlap on purpose.
    private func finishTake() {
        recorder.finishIfRecording(owner: .loop(loop, .ear), context: modelContext)
    }

    /// Relisten, without leaving the loop. **Stops the bed first**: one `RecordingPlayer` and the loop
    /// would otherwise sound at once, and a take of your own humming is unlistenable under the thing
    /// you hummed along to. Finalising first keeps the ordering rule the stop branch states.
    private func openTakes() {
        finishTake()
        player.stop()
        showingTakes = true
    }

    /// Naming needs quiet: stop the loop the way every exit does, the take finalised first, before the
    /// sheet opens (ADR 0225). A slice must never play over the loop it was cut from.
    private func stopForNaming() {
        finishTake()
        player.stop()
    }

    /// The naming sheet has gone: silence, then Watch if its banner asked for it (ADR 0373 D6). The names
    /// were kept before it closed, so Watch opens on them.
    private func namingClosed() {
        player.stop()
        guard watchAfterNaming else { return }
        watchAfterNaming = false
        showingWatch = true
    }

    private func deleteTake(_ take: Recording) {
        try? RecordingStore.delete(fileName: take.fileName)
        modelContext.delete(take)
        modelContext.saveOrLog()
    }

    // MARK: - Intro (hum / sing, away from the guitar)

    private var introSection: some View {
        Section {
            Text("Listen it into your ear, then hum or sing it back — no guitar needed. Or slow it down "
                + "and count it: tap once for every note you hear. No score, no right answer.")
                .font(.futura(.footnote))
                .foregroundStyle(PocketColor.textSecondary)
        }
    }
}

/// The **standalone** ear-training host — presented from the loop settings sheet (ADR 0104). Wraps
/// `EarTrainingView` in a navigation container with a Done button; the routine block uses
/// `EarLoopRunView` instead.
struct EarTrainingSheet: View {
    let loop: Loop
    @Environment(\.dismiss) private var dismiss
    @State private var player: ContinuousLoopPlayer
    @State private var recorder = RecordingController()

    init(loop: Loop) {
        self.loop = loop
        _player = State(initialValue: ContinuousLoopPlayer(loop: loop))
    }

    /// Behind the plan (ADR 0256 D3): every route here meets the same wall, and nothing below is built
    /// until the plan is on.
    var body: some View {
        PlanGated(.earTraining, presentation: .modal) { gatedScreen }
    }

    @ViewBuilder private var gatedScreen: some View {
        NavigationStack {
            EarTrainingView(loop: loop, player: player, recorder: recorder,
                            routineContext: nil)
                .navigationTitle("Active listening")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                    }
                }
        }
        .presentationDetents([.large])
    }
}

/// The **pushed** ear-training host — what the Loops library navigates to (ADR 0138 G4), and a Journal
/// caption and Home's Jump back in through `LoopModeScreen`. Same core view, same owned player; it
/// differs from `EarTrainingSheet` only in having no modal chrome, since a pushed screen already has a
/// back button.
///
/// **Gated like the sheet** (ADR 0256 D3). It wasn't until ADR 0267: the Loops library only pushes it
/// from inside the gated Practice hub, so nothing showed, but the Journal went free in ADR 0263 and its
/// captions opened this screen for a player without the plan, where 0263 D3 promised the wall.
struct EarTrainingScreen: View {
    let loop: Loop
    /// Open Name the notes at this note once the screen is up: a snag's line in the Journal leads here
    /// (ADR 0234 D7).
    var namingAt: Int?
    @State private var player: ContinuousLoopPlayer
    @State private var recorder = RecordingController()

    init(loop: Loop, namingAt: Int? = nil) {
        self.loop = loop
        self.namingAt = namingAt
        _player = State(initialValue: ContinuousLoopPlayer(loop: loop))
    }

    var body: some View {
        PlanGated(.earTraining) { gatedScreen }
    }

    @ViewBuilder private var gatedScreen: some View {
        EarTrainingView(loop: loop, player: player, recorder: recorder,
                        routineContext: nil, namingAt: namingAt)
            .navigationTitle(LoopRunMode.ear.label)
            .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview("Active listening") {
    let song = Song.sample()
    let loop = Loop(name: "Verse riff", start: 0.2, end: 0.35, speed: 0.85, repeats: 4)
    loop.song = song
    loop.loopType = .lick
    loop.commandTempo = 0.85
    loop.tags = ["solo", "bends"]
    return EarTrainingSheet(loop: loop).preferredColorScheme(.dark)
}
