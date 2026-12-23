import SwiftData
import SwiftUI

/// The **Journal space** (Wave 2, ADR 0100): a single, read-only practice-history timeline that
/// aggregates journal **notes** and audio **takes** across every owner — song loops (Library) and
/// exercises (Practice) alike. A top-level Home destination (the 4th nav strip), because the feed is
/// cross-cutting: it belongs above Practice and Library, not inside either.
///
/// Read-only for **owned** entries — reflection, not authoring: writing and editing an entry that
/// belongs to a loop, an exercise or a session stays on that owner's screen, because that is the only
/// place its snapshot is honest. Takes are the exception, since playing one *is* their nature.
///
/// ADR 0155 §3 narrows that rule rather than overturning it: this space writes **standalone** notes —
/// and, since ADR 0224, standalone takes — and nothing owned. What the ＋ cannot do is offer an owner
/// picker — filing a note against a unit at a moment you are not practising it would snapshot where
/// that unit stands *now* rather than where it stood when the thing being described happened, which
/// is the exact dishonesty ADR 0100 §1 was protecting against.
///
/// All the merge / filter / owner-label logic is the pure `JournalTimeline`; this view only queries,
/// groups by day, and renders.
struct JournalTabView: View {
    // Unfiltered queries (no optional `#Predicate` — those starve the main thread); the merge and
    // scope filter happen in memory via `JournalTimeline`.
    // Not `private`: the look-back card reads the unfiltered notes from `JournalTabView+List.swift`,
    // and `private` is file-scoped.
    @Query(sort: \JournalEntry.createdAt, order: .reverse) var entries: [JournalEntry]
    // Not `private` either: the feed is built in `JournalTabView+List.swift` (`makeFeed`).
    @Query(sort: \Recording.createdAt, order: .reverse) var takes: [Recording]
    // The library, for resolving a session entry's practised-unit pills (ADR 0143) **and its routine
    // caption**. Those are loose **id copies**, not relationships — that is what lets an entry outlive
    // the units it names — so there is nothing to follow and the uid has to be looked up. Unsorted and
    // unfiltered, like the two above and for the same reason.
    // Not `private`: the thread (ADR 0286) resolves its unit from them in `JournalTabView+Thread.swift`.
    @Query var exercises: [Exercise]
    @Query var loops: [Loop]
    @Query private var routines: [Routine]

    /// Which medium the feed shows. Not `private`: `private` is file-scoped, and the empty state
    /// that has to *name* this filter lives in `JournalTabView+EmptyState.swift` (and the menu that
    /// sets the other three in `JournalTabView+Options.swift`).
    ///
    /// **Persisted, along with the sort and both filters below** (ADR 0190 D8). Every other list
    /// filter in the app is transient `@State` that resets on each visit; this screen persists
    /// because it earns it under one rule — *a filter may persist exactly when the screen shows,
    /// unopened, that it is in force.* The segmented control shows itself; the menu's two filters show
    /// themselves through the filled options glyph, and the empty state names whichever emptied the
    /// screen. The literal in each initialiser is what SwiftUI actually uses for an unset key, so
    /// every one of them reads the enum's own `default` rather than repeating a value.
    @AppStorage(AppSettings.Key.journalScope) var scope = JournalTimeline.Scope.default
    /// Free-text search over song / loop / exercise / template / date (`JournalTimeline.searchHaystack`).
    /// Deliberately **not** persisted: a search is a question you are asking now, and it is the one
    /// filter with no unopened resting state to show — the field empties itself when you leave.
    @State var query = ""
    /// Day order — newest-first by default; flip to walk the history forwards. Not `private`: the
    /// menu that sets it lives in `JournalTabView+Options.swift`.
    @AppStorage(AppSettings.Key.journalSortOrder) var sortOrder = JournalTimeline.SortOrder.default
    /// Show only what the player has pinned (ADR 0190 D4).
    @AppStorage(AppSettings.Key.journalPinnedOnly) var pinnedOnly = false
    /// Which **owner kinds** the feed shows — *just my session notes*, or session **and** loop notes
    /// together (ADR 0190 D5, D10). Empty by default, which means everything; ticking kinds widens.
    @AppStorage(AppSettings.Key.journalOwnerFilter)
    var ownerFilter = JournalTimeline.OwnerSelection.default
    /// Which **entry tags** the feed shows — 💡 Idea, 🧗 Struggle, and the rest (ADR 0207 D11). A
    /// second, independent facet beside the owner one: they compose with AND, so *Loop* + *Idea* is
    /// the ideas you had on a loop. Empty by default, which means everything.
    @AppStorage(AppSettings.Key.journalTagFilter)
    var tagFilter = JournalTimeline.TagSelection.default
    /// Whether the owner-kind sheet is up. A sheet rather than a submenu because the facet is
    /// multi-select: every tap in a popup `Menu` dismisses it (ADR 0190 D10). Opened from the month
    /// rail's Show chip since ADR 0207 D6.
    @State var choosingKinds = false
    /// How far back the look-back card reaches, or `off` (ADR 0207 D8). Stored raw and read through
    /// `JournalLookback.Period(raw:)`, so an unknown value lands on the default rather than failing
    /// the parse — and the literal here **is** the enum's own `default`, never a repeated string.
    @AppStorage(AppSettings.Key.journalLookbackPeriod)
    var lookbackPeriod = JournalLookback.Period.default.rawValue
    /// The standalone-note composer (ADR 0155 §3).
    @State private var composing = false
    /// The standalone-take recorder (ADR 0224) — the ＋ menu's second door.
    @State private var recordingTake = false
    /// One take plays at a time; stopped on dismiss (mirrors `TakesSheet`). Not `private`: the
    /// deletion glue lives in `JournalTabView+Deletion.swift`, and `private` is file-scoped.
    @State var player = RecordingPlayer()
    /// The unit an owner caption is opening (ADR 0142), or `nil`. Keyed on the unit's stable `uid`
    /// through `JournalOwnerRoute`, never `persistentModelID` (ADR 0090).
    @State private var openingOwner: JournalOwnerRoute?
    /// The take pushed onto its own screen (ADR 0174), keyed on the stable `uid` like every other
    /// model presentation here. Not `private`: the row that sets it lives in
    /// `JournalTabView+List.swift`, and `private` is file-scoped.
    @State var openedTake: StableRef<Recording>?
    /// For this space's write verbs — deleting any entry, and naming a take (ADR 0100 amendment).
    @Environment(\.modelContext) var modelContext
    /// Deferred, undoable deletion — screen-owned, like every library list's. Deferral is what makes
    /// deleting a *take* offerable at all: its audio file is only removed once the window closes, so
    /// nothing irreversible happens while Undo is still on screen.
    @State var rowDeletion = RowDeletionCoordinator()
    /// The take being named, by stable `uid` — never `persistentModelID` (ADR 0090). Not `private`:
    /// the hold menu that sets it lives in `JournalTabView+Deletion.swift`.
    @State var renaming: StableRef<Recording>?
    /// Whether the **Jump to…** date picker is up (ADR 0190 D9). Not `private`: the menu item and the
    /// sheet both live in `JournalTabView+Options.swift`.
    @State var jumping = false
    /// The month the jump grid is showing. Seeded from the feed each time the sheet opens
    /// (`beginJump()`), so it starts somewhere the journal actually reaches rather than on today.
    /// A month rather than a day since ADR 0207 D5: the grid marks the days itself, so there is no
    /// selected day to carry — picking one *is* the jump.
    @State var jumpMonth = Date()
    /// The day section the list has been asked to scroll to, consumed and cleared by the
    /// `ScrollViewReader` in `list`. A one-shot signal rather than a stored position: the feed's
    /// resting state is wherever the player left it, and a persisted scroll target would fight that
    /// every time a filter changed the sections underneath it.
    @State var scrollTarget: Date?
    /// The song being mapped from the Pieces scope (ADR 0232 D20), by the uid of its first piece's loop:
    /// `Song` has no `uid` of its own to present it by (ADR 0090).
    @State var mappingFrom: StableRef<Loop>?
    /// The loop a piece row opened in *Watch it on the neck* (ADR 0254), by its stable uid (ADR 0090).
    @State var watching: StableRef<Loop>?
    /// Set when this screen **is** a thread (ADR 0286), one unit's rows; `nil` is the feed. Its scope is
    /// its own and never saved (ADR 0190 D8 persists the feed's), and `openingThread` pushes one by `uid`.
    var thread: JournalTimeline.UnitRef?
    @State var threadScope = JournalTimeline.Scope.all
    @State var openingThread: JournalTimeline.UnitRef?
    /// The window, and the text size: what decides whether the practice log stands beside the timeline.
    @Environment(RootNavigation.self) private var root: RootNavigation?
    @Environment(\.dynamicTypeSize) private var typeSize

    /// Whether the journal holds anything at all, **before** any filter. Gates the month rail: a
    /// fresh install should not meet a filter control before it has met an entry (ADR 0207 D6).
    var hasAnyHistory: Bool {
        !entries.isEmpty || !takes.isEmpty || loops.contains { $0.transcriptionData != nil }
    }

    /// Free for good (ADR 0263 D1), so the screen carries no `PlanGated`.
    var body: some View {
        // Built once per render and handed down (`Feed`, in `JournalTabView+List.swift`).
        let feed = makeFeed()
        columns(feed)
            .navigationBarTitleDisplayMode(.inline)
            .background(PocketColor.background.ignoresSafeArea())
            .navigationDestination(item: $openingOwner) { route in
                JournalOwnerDestinationView(route: route)
            }
            // A thread (ADR 0286) is this screen again, narrowed to one unit, opening on the feed's scope.
            .navigationDestination(item: $openingThread) { JournalTabView(thread: $0, scope: scope) }
            // The take's own screen (ADR 0174), carrying this space's shared player so a take auditioned
            // from the feed and then opened is still the one playing. Delete goes back through the
            // feed's deferred, undoable path — the audio file is only removed once the toast closes.
            .navigationDestination(item: $openedTake) { ref in
                TakeDetailView(take: ref.value, player: player) { requestDelete(.take(ref.value)) }
            }
            // The Journal space's own write seam (ADR 0155 §3, widened by ADR 0224): standalone notes
            // and standalone takes, and nothing owned. No owner picker — filing a note against a unit you
            // are not currently practising is what makes a snapshot dishonest, and that prohibition
            // outlives this screen.
            .sheet(isPresented: $composing) {
                QuickJournalSheet(owner: .standalone)
            }
            .sheet(isPresented: $recordingTake) { StandaloneTakeSheet() }
            // Jump to a date (ADR 0190 D9) — the sheet and its rule live in `JournalTabView+Options`.
            .sheet(isPresented: $jumping) { jumpSheet(days: feed.visibleDays) }
            // The two Show facets — owner kind and tag (ADR 0190 D5, D10; ADR 0207 D11) — in the same
            // file.
            .sheet(isPresented: $choosingKinds) { showSheet }
            // Full screen, as from Song details: the board is wide (ADR 0232 D1). No way to the waveform
            // from here, so the Tab view just says what's missing.
            .fullScreenCover(item: $mappingFrom) { ref in
                if let song = ref.value.song { SongMapView(song: song) }
            }
            .sheet(item: $watching) { WatchOnNeckSheet(loop: $0.value) }
            .onDisappear { player.stop() }
    }

    /// The practice log stands beside the timeline in a window with room for the sidebar (ADR 0382 D4). Not beside a
    /// thread, which is one unit's rows, nor at the accessibility text sizes, whose words a column is too narrow for.
    nonisolated static func showsLog(in window: WindowLayout?, isThread: Bool, largeText: Bool) -> Bool {
        window == .sidebar && !isThread && !largeText
    }

    private func columns(_ feed: Feed) -> some View {
        HStack(spacing: 0) {
            screen(feed)
                // Above the list-vs-empty-state branch on purpose: deleting the last row swaps the `List` for
                // the empty state, and a host applied inside either branch would take the toast with it.
                .pocketRowUndoHost(rowDeletion)
                .renameTakeAlert($renaming, context: modelContext)
                // A readable column in a wide window; on a phone, all of it (ADR 0105).
                .readableWidth()
            if Self.showsLog(in: root?.sidebar.layout, isThread: thread != nil,
                             largeText: typeSize.isAccessibilitySize) {
                PracticeLogColumn()
            }
        }
    }

    /// The feed, or one unit's thread (ADR 0286): what differs is above the list (`JournalTabView+Thread`).
    @ViewBuilder private func screen(_ feed: Feed) -> some View {
        if let thread {
            threadScreen(thread, feed: feed)
        } else {
            feedScreen(feed)
        }
    }

    private func feedScreen(_ feed: Feed) -> some View {
        VStack(spacing: 0) {
            scopePicker
            // Above the practice-log row and always on when there is history, because it carries the
            // Show chip — the thing ADR 0190 D8 requires to be legible without opening anything.
            monthRail(feed)
            // **No Practice log row** since ADR 0208 — Home's *This week* strip is the door now, and
            // two doors to one screen is what ADR 0176 was tidying up. The band it occupied is the
            // band the month rail spends, so the screen carries the same amount above the list as it
            // did before ADR 0207, not one thing more.
            if feed.sections.isEmpty { emptyState } else { list(feed) }
        }
        .navigationTitle("Journal")
        .searchable(text: $query, prompt: "Search by song, exercise, template or date")
        .toolbar {
            // ADR 0126's grammar is `ellipsis.circle` then `+`, and three bare trailing items is
            // exactly the shape it was written to stop (ADR 0155, the open toolbar question). That
            // resolution folded **both** Progress and Sort into this menu, which cost the practice
            // log its discoverability — ADR 0176 gave it a row on this screen instead, and ADR 0208
            // moved it off the Journal altogether onto Home's *This week* strip. The menu keeps only
            // Sort, a two-state flip that isn't even persisted and had the weakest claim on a
            // top-level slot all along.
            // The menu itself is `JournalTabView+Options.swift` — it grew a second filter with ADR
            // 0190 S2 and took this file past the 400-line cap.
            ToolbarItem(placement: .topBarTrailing) { optionsMenu(feed) }
            // ＋ holds both of this space's writes since ADR 0224 — a note and a take, each against
            // nothing. The take stops any audition first: the feed's player and the mic would
            // otherwise share the session, and the take would record what the speaker was playing.
            ToolbarItem(placement: .topBarTrailing) {
                JournalNewMenu(onWriteNote: { composing = true },
                               onRecordTake: { player.stop(); recordingTake = true })
            }
        }
    }

    /// Follow an item's owner caption (ADR 0142).
    private func openOwner(of item: JournalTimeline.Item) {
        guard let route = JournalOwnerRoute.route(for: item, routines: routines) else { return }
        open(route)
    }

    /// The caption's tap action, or `nil` when the item has nowhere to go — a song-owned take, a loop
    /// whose audio no longer resolves, or a session whose routine has been deleted. `nil` keeps the
    /// caption as plain text. Not `private`: the rows live in `JournalTabView+List.swift`.
    func openAction(for item: JournalTimeline.Item) -> (() -> Void)? {
        guard JournalOwnerRoute.route(for: item, routines: routines) != nil else { return nil }
        return { openOwner(of: item) }
    }

    /// The tap action for one of a session entry's practised-unit pills (ADR 0143), or `nil` when the
    /// unit was deleted since the session — the pill then renders dimmed rather than as a promise the
    /// tap can't keep.
    func openAction(for ref: SessionUnitRef) -> (() -> Void)? {
        guard let route = JournalOwnerRoute.route(for: ref, exercises: exercises, loops: loops)
        else { return nil }
        return { open(route) }
    }

    /// A piece row's *Watch it on the neck* (ADR 0254), or `nil` when there's nothing to watch (its D2).
    /// The feed's take stops first. Not `private`, for the same reason as `openAction`.
    func watchAction(for piece: JournalPiece) -> (() -> Void)? {
        guard PieceNeck.canWatch(piece.piece, on: piece.loop) else { return nil }
        return {
            player.stop()
            watching = StableRef(value: piece.loop)
        }
    }

    /// Follow a resolved route. Not `private`: the thread's **Open** (ADR 0286) lives in another file.
    func open(_ route: JournalOwnerRoute) {
        openingOwner = route
    }

    // MARK: - Scope filter

    private var scopePicker: some View {
        Picker("Show", selection: $scope) {
            Text("All").tag(JournalTimeline.Scope.all)
            Text("Notes").tag(JournalTimeline.Scope.notes)
            Text("Takes").tag(JournalTimeline.Scope.takes)
            // A loop's saved piece, one row per loop (ADR 0229).
            Text("Pieces").tag(JournalTimeline.Scope.pieces)
        }
        .pickerStyle(.segmented)
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 12)
    }

}

extension JournalTabView {
    /// A thread (ADR 0286) on the feed's scope; under Pieces there are no counts to open one, so All.
    /// Here, not in `+Thread`: a wrapper's `_threadScope` is private to the file that declares it.
    init(thread: JournalTimeline.UnitRef, scope: JournalTimeline.Scope) {
        self.init()
        self.thread = thread
        _threadScope = State(initialValue: scope == .pieces ? .all : scope)
    }
}

#Preview("Journal — mixed") {
    NavigationStack { JournalTabView() }
        .modelContainer(JournalTabPreview.container())
        .preferredColorScheme(.dark)
}

// An iPad's window with room for the sidebar (ADR 0382 D4): the practice log beside the timeline.
#Preview("Journal — iPad, the log beside it", traits: .fixedLayout(width: 914, height: 790)) {
    NavigationStack { JournalTabView() }
        .modelContainer(JournalTabPreview.container())
        .environment(JournalTabPreview.window(.sidebar))
}

#Preview("Journal — iPad, upright", traits: .fixedLayout(width: 834, height: 1150)) {
    NavigationStack { JournalTabView() }
        .modelContainer(JournalTabPreview.container())
        .environment(JournalTabPreview.window(.wideColumn))
}

/// Seeds an in-memory store with a mixed feed (loop + exercise notes and a take) for the preview.
/// Kept in a helper so the `#Preview` body stays a single view expression.
private enum JournalTabPreview {
    /// A window of this size, as `RootShell` measures it.
    @MainActor static func window(_ layout: WindowLayout) -> RootNavigation {
        let root = RootNavigation()
        root.windowBecame(layout)
        return root
    }

    @MainActor static func container() -> ModelContainer {
        // swiftlint:disable:next force_try
        let container = try! ModelContainer(for: Schema(PocketStore.models),
                                            configurations: .init(isStoredInMemoryOnly: true))
        let context = container.mainContext
        let now = Date()

        let song = Song.sample()
        song.title = "Slow Bend"
        song.artist = "Jack Trader"
        let loop = Loop(name: "Verse riff", start: 0.2, end: 0.35, speed: 0.9, repeats: 4)
        loop.commandTempo = 0.9
        song.loops = [loop]
        context.insert(song)

        let drill = Exercise(name: "Chords", currentTempo: 84, commandTempo: 96)
        context.insert(drill)

        let breakthrough = JournalEntry.forExercise(text: "Clean run at 90% — finally locked it.",
                                                    kind: .breakthrough, commandBpmAtEntry: 96,
                                                    createdAt: now.addingTimeInterval(-3600))
        breakthrough.exercise = drill
        // Pinned in the seed (ADR 0190) so the canvas shows the gold `PinnedGlyph` on a note row
        // without anyone having to drive the hold menu to see it.
        breakthrough.isPinned = true
        context.insert(breakthrough)

        let struggle = JournalEntry.forLoop(text: "Barre still buzzing on the B string.",
                                            kind: .struggle, masteryAtEntry: 3,
                                            commandTempoAtEntry: 0.9,
                                            createdAt: now.addingTimeInterval(-86_400))
        struggle.loop = loop
        context.insert(struggle)

        let take = Recording(fileName: "demo.m4a", duration: 48,
                             createdAt: now.addingTimeInterval(-7200), loop: loop)
        // The take is pinned too: the mark has to read identically on both row kinds (ADR 0190 D2),
        // and a preview showing only one of them would hide exactly the drift that matters.
        take.isPinned = true
        context.insert(take)

        // A session entry (ADR 0143), with one pill that resolves and one that doesn't — the deleted
        // unit is the case worth seeing, since it's what an old entry looks like months later.
        let session = JournalEntry.forSession(
            text: "Shoulders tight for the first twenty minutes. Chord changes only came good at the end.",
            kind: .session, routineUID: UUID(), routineName: "Morning warm-up",
            units: [SessionUnitRef(uid: drill.uid, title: "Chords", kind: .exercise),
                    SessionUnitRef(uid: loop.uid, title: "Verse riff", kind: .loop),
                    SessionUnitRef(uid: UUID(), title: "Deleted drill", kind: .exercise)],
            createdAt: now.addingTimeInterval(-1800))
        context.insert(session)

        context.saveOrLog()
        return container
    }
}
