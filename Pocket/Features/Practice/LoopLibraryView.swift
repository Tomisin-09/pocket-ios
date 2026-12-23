import SwiftData
import SwiftUI

/// The **Loops** library inside Practice (ADR 0046 Phase B): every song loop that can play, pushed from
/// the Practice hub. Tapping a row opens its `LoopRunView` to train the same warm-up → dwell → reach →
/// back-off staircase as an exercise, against the loop's time-stretched audio. It used to list only
/// loops with a command tempo set; since ADR 0347 an unmeasured loop is here too, and runs from its own
/// speed until a run or its Done screen sets one. Each row also carries a button
/// per **other** mode that loop qualifies for (ADR 0138 G4) — **Ear** (ADR 0104) on anything that
/// makes a sound, **Improv** (ADR 0135) on a section flagged as a backing track — so every practice
/// mode is reachable here, not just the ramp.
///
/// No creation or deletion here: a loop belongs to its **song**, made and removed on the waveform
/// screen. This library is a read-through onto the loops worth training. Every gate is an
/// **in-memory** filter, not a SwiftData optional `#Predicate` (which starves the main thread — see
/// `PracticeRunUITests`). Sort key + direction and the search query narrow the list in memory too
/// (ADR 0056), reusing the pure `PracticeLibrarySort`.
///
/// **Narrowed to one song** (ADR 0257 D6), it is what a song tile on the Practice hub opens: the same
/// screen, its filters and modes intact, over that song's loops alone.
struct LoopLibraryView: View {
    /// The song this screen is narrowed to, or `nil` for every song.
    let song: Song?

    init(song: Song? = nil) {
        self.song = song
    }

    @Environment(\.modelContext) private var context
    @Query private var storedLoops: [Loop]

    /// Every loop this screen may show, before any filter: all of them, or one song's. Each gate below
    /// reads from here, so a song screen's empty states speak about that song.
    private var allLoops: [Loop] {
        guard let song else { return storedLoops }
        return storedLoops.filter { $0.song == song }
    }
    /// Sort key + direction, persisted across launches (ADR 0056).
    @AppStorage("loopLibrarySort") private var sortKey: LoopSortKey = .song
    @AppStorage("loopLibrarySortAscending") private var sortAscending = true
    @State private var searchText = ""
    /// Which song sections are collapsed, persisted across launches (Slice 5). Collapsed is what's
    /// stored, so a song imported tomorrow brings its loops in open.
    @AppStorage("loopLibraryCollapsedSections") private var collapsedSections = ""
    /// Whether the list is narrowed to favourited passages (ADR 0119) — a session toggle, not persisted.
    @State private var favoritesOnly = false
    /// Whether the list is the **backing-tracks shelf** (ADR 0135 B4) — every section flagged as a bed
    /// to solo over, across every song. This is the payoff of the flag: the per-song browse can't show
    /// you what you can jam over, because the answer spans songs.
    @State private var backingOnly = false
    /// The loop + mode a row launched, driving a programmatic push (a plain `NavigationLink` can't carry
    /// the row's side-by-side buttons without the row swallowing their taps).
    @State private var launch: LoopLaunch?
    /// The loop on its way into a routine from its row (ADR 0222), or `nil`.
    @State private var routineRequest: AddToRoutineRequest?
    /// The loop opened in *Watch it on the neck* from its hold menu (ADR 0254), by its stable uid (ADR 0090).
    @State private var watching: StableRef<Loop>?

    /// A loop opened in one of its practice modes (ADR 0104 / 0135). Deliberately a **mode + loop**
    /// pair rather than one case per mode: the row buttons, the long-press menu and this destination
    /// are then all driven by `LoopModeAccess.modes(for:)`, and a mode added later can't reach two of
    /// the three and be forgotten by the fourth.
    private struct LoopLaunch: Identifiable, Hashable {
        let mode: LoopRunMode
        let loop: Loop

        var id: String { "\(mode.rawValue)-\(loop.uid)" }
    }

    /// The loops in scope before search and favourites narrow them: the **backing-tracks** shelf when
    /// it's on (ADR 0135 B4), else every loop the trainer can run, which since ADR 0347 is every loop
    /// whose audio plays. ADR 0138 G4's *Show all loops* went with that: the only loops it could still
    /// add are ones on an Apple Music song, which qualify for no mode at all.
    private var loopsInScope: [Loop] {
        allLoops.filter { LoopModeAccess.allows(backingOnly ? .improvise : .trainer, $0) }
    }

    /// The in-scope loops narrowed by search and ordered by the current sort. The flat list still
    /// exists because the empty states ask "is there anything at all here", a question sections
    /// can't answer more cheaply.
    private var visibleLoops: [Loop] {
        let narrowed = loopsInScope
            .filter { !favoritesOnly || $0.isFavorite }
            .filter { PracticeLibrarySort.loopMatches(fields(for: $0), query: searchText) }
        return PracticeLibrarySort.sortedLoops(narrowed, by: sortKey,
                                               ascending: sortAscending, fields: fields(for:))
    }

    /// The visible loops grouped into **song sections** (Slice 5, note N8). A loop belongs to its
    /// song — that's the ownership the whole feature rests on — so the song is the bucket, the same
    /// one `AddRoutineUnitSheet` drills into. The chosen sort orders the loops *within* a song.
    private var sections: [LibrarySection<Loop>] {
        PracticeLibrarySort.loopSections(visibleLoops, sortedBy: sortKey,
                                         ascending: sortAscending, fields: fields(for:))
    }

    /// Are there loops to practise at all, before search narrows them? Distinguishes the "none yet"
    /// empty state from the "no search matches" one.
    private var hasPracticeLoops: Bool { allLoops.contains { LoopModeAccess.allows(.trainer, $0) } }

    /// Whether the options menu is offered: whenever there are loops, so the backing-tracks shelf in
    /// it stays reachable.
    private var hasAnyLoops: Bool { !allLoops.isEmpty }

    /// The "nothing to train" copy. A loop goes when its song does, so loops that can't be practised
    /// are loops on an Apple Music song (ADR 0001), whose audio can't be played here.
    private var emptyStateMessage: String {
        hasAnyLoops
            ? "Loops on an Apple Music song can't be played here. A loop on a song from your files "
              + "shows up here to practise."
            : "No loops yet. Open a song, draw a loop on the waveform, and it'll show up here."
    }

    /// What the **backing-tracks shelf** says when it's empty — the one empty state that has to teach
    /// a feature, since the shelf is populated by a flag the player sets somewhere else entirely.
    private var emptyShelfMessage: String {
        "No backing tracks yet. Open a loop's settings from the waveform and turn on Backing track — "
        + "a section with no vocal, over a whole number of bars, makes the best bed to solo over."
    }

    /// One song section's rows, with the shared row actions.
    @ViewBuilder private func rows(of section: LibrarySection<Loop>) -> some View {
        ForEach(section.items) { loop in
            loopRow(loop)
                .listRowBackground(PocketColor.background)
                .pocketRowActions(displayName(loop),
                                  tint: PocketColor.practice,
                                  menu: menuItems(for: loop),
                                  favorite: favorite(for: loop))
        }
    }

    private func fields(for loop: Loop) -> LoopSortFields {
        LoopSortFields(name: loop.name, songTitle: loop.song?.title ?? "", command: loop.command)
    }

    var body: some View {
        List {
            if backingOnly && visibleLoops.isEmpty && searchText.isEmpty && !favoritesOnly {
                emptyRow(emptyShelfMessage)
            } else if !hasPracticeLoops && !backingOnly {
                emptyRow(emptyStateMessage)
            } else if visibleLoops.isEmpty {
                emptyRow(favoritesOnly
                         ? "No favourite loops yet. Swipe or hold a loop and tap Favourite to pin it."
                         : searchText.isEmpty
                           ? "No loops yet. Open a song and draw one on the waveform."
                           : "No loops match “\(searchText)”.")
            } else {
                ForEach(sections, id: \.title) { section in
                    if song != nil {
                        // One song, so one section: its header would only repeat the title above.
                        rows(of: section)
                    } else {
                        CollapsibleLibrarySection(title: section.title,
                                                  count: section.items.count,
                                                  isExpanded: expansion(of: section.title)) {
                            rows(of: section)
                        }
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .readableRows()
        .background(PocketColor.background.ignoresSafeArea())
        .navigationTitle(backingOnly ? "Backing tracks" : (song?.title ?? "Loops"))
        .navigationBarTitleDisplayMode(.inline)
        // `.always`, as Routines and Exercises (ADR 0226 D1) — a search you have to pull down for is
        // one most players never find.
        .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always),
                    prompt: "Loops and songs")
        // One fixed-width trailing control for sort + filters, matching the exercise and routine
        // libraries so the inline title centres against the back button alone (`LibraryOptionsMenu`).
        .toolbar {
            if hasAnyLoops {
                ToolbarItem(placement: .topBarTrailing) {
                    LibraryOptionsMenu(favoritesOnly: $favoritesOnly,
                                       narrowFilter: $backingOnly,
                                       sortControls: {
                        LibrarySortPickers(sortKey: $sortKey, ascending: $sortAscending)
                    })
                }
            }
        }
        // Item-bound safely: the request is a value with its own id, not the model (ADR 0090).
        .sheet(item: $routineRequest) { AddToRoutineSheet(request: $0) }
        .sheet(item: $watching) { WatchOnNeckSheet(loop: $0.value) }
        .navigationDestination(item: $launch) { LoopModeScreen(loop: $0.loop, mode: $0.mode) }
    }

    /// Whether a song section shows its loops, and the write-back that persists a tap. A live search
    /// forces every section open, so a query can never match a loop inside a collapsed song and read
    /// as a search that found nothing.
    private func expansion(of title: String) -> Binding<Bool> {
        Binding(get: {
            LibrarySectionExpansion.isExpanded(title, in: collapsedSections,
                                               searching: !searchText.isEmpty)
        }, set: {
            collapsedSections = LibrarySectionExpansion.setting(title, expanded: $0,
                                                                in: collapsedSections)
        })
    }

    private func emptyRow(_ message: String) -> some View {
        Text(message)
            .font(.futura(.footnote))
            .foregroundStyle(PocketColor.textSecondary)
            .listRowBackground(PocketColor.background)
    }

    /// A loop row, offering **exactly the modes that loop qualifies for** (ADR 0138 G4). Sibling
    /// buttons rather than nested ones, each with a non-default style, so the List routes each tap
    /// to its own target instead of firing the whole row.
    ///
    /// The trainer is the row body; every other qualifying mode is a trailing button. So Ear appears
    /// on anything audible and **Improv only on a flagged backing track** (ADR 0135 B8a) — the
    /// asymmetry is the flag's payoff, and a row that isn't a backing track shouldn't offer an
    /// affordance that leads to a bad bed.
    ///
    /// Every listed loop qualifies for the trainer now (ADR 0347), so the inert branch is a guard
    /// rather than a state a player sees: a row never offers a tap into a mode its loop can't run.
    @ViewBuilder
    private func loopRow(_ loop: Loop) -> some View {
        HStack(spacing: 12) {
            if LoopModeAccess.allows(.trainer, loop) {
                Button {
                    launch = LoopLaunch(mode: .trainer, loop: loop)
                } label: {
                    summary(loop).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            } else {
                summary(loop)
            }

            ForEach(secondaryModes(for: loop)) { mode in
                modeButton(mode, loop)
            }
        }
    }

    /// The modes a row offers as a **button** — everything the loop qualifies for except the trainer,
    /// which is the row body itself.
    private func secondaryModes(for loop: Loop) -> [LoopRunMode] {
        LoopModeAccess.modes(for: loop).filter { $0 != .trainer }
    }

    private func modeButton(_ mode: LoopRunMode, _ loop: Loop) -> some View {
        Button {
            launch = LoopLaunch(mode: mode, loop: loop)
        } label: {
            VStack(spacing: 2) {
                Image(systemName: mode.symbolName)
                    .font(.futura(.body))
                Text(mode.rowLabel)
                    .font(.futura(.caption2))
            }
            .foregroundStyle(PocketColor.practice)
            .padding(.leading, 4)
        }
        .buttonStyle(.borderless)
        .accessibilityLabel("\(mode.label) — \(displayName(loop))")
    }

    /// The row's unit summary. An unmeasured loop has no command to state, so it says so, rather than
    /// showing the speed it falls back to as `Command 100% → 106%`, which would read as a measurement.
    private func summary(_ loop: Loop) -> some View {
        HStack {
            PracticeUnitRow(title: displayName(loop),
                            context: loop.song?.title,
                            progress: loop.hasMeasuredCommand ? commandSummary(loop)
                                                              : Self.unmeasuredSummary,
                            isFavorite: loop.isFavorite)
            Spacer(minLength: 0)
        }
    }

    /// `Command 85% → 91%` — the command and the reach a run of it climbs to, or the command alone
    /// when Reach is off, because that is what a run of it plays (ADR 0221 D6).
    private func commandSummary(_ loop: Loop) -> String {
        let command = "Command \(LoopCommandRamp.percent(loop.command))%"
        guard loop.includeReach else { return command }
        return "\(command) → \(LoopCommandRamp.percent(loop.targetSpeed))%"
    }

    /// What an unmeasured loop's row says (ADR 0347). Its run opens at the loop's own speed, and Start
    /// or its Done screen gives it a command tempo.
    static let unmeasuredSummary = "No command tempo yet"

    private func displayName(_ loop: Loop) -> String {
        loop.name.isEmpty ? "Untitled loop" : loop.name
    }

    /// A loop's long-press actions (Slice 3): its practice modes, so each is reachable from the menu
    /// as well as from the row's tap targets — then **Add to routine…** (ADR 0222), offered wherever
    /// there is at least one mode, since a mode is what a routine block runs.
    ///
    /// **No Delete here, deliberately** — a loop belongs to its song and is removed on the waveform
    /// where it was drawn (this library is a read-through, see the type doc). The shared modifier
    /// takes an optional delete precisely so a list can decline it rather than inventing a second
    /// owner for the same object.
    ///
    /// Built from `LoopModeAccess.modes(for:)` rather than listed by hand, so the menu and the row's
    /// buttons can't disagree about what a loop can do — and so a mode added later appears in both
    /// the moment its precondition is stated.
    private func menuItems(for loop: Loop) -> [PocketRowMenuItem] {
        var items = LoopModeAccess.modes(for: loop).map { mode in
            PocketRowMenuItem(mode.label, systemImage: mode.symbolName) {
                launch = LoopLaunch(mode: mode, loop: loop)
            }
        }
        // After the modes, since it isn't one: it never goes in a routine (ADR 0254 D1).
        if PieceNeck.canWatch(loop) {
            items.append(PocketRowMenuItem(WatchOnNeckSheet.title, systemImage: WatchOnNeckSheet.symbol) {
                watching = StableRef(value: loop)
            })
        }
        guard let request = AddToRoutineRequest.loop(loop, named: displayName(loop)) else { return items }
        return items + [PocketRowMenuItem("Add to routine…", systemImage: "text.badge.plus") {
            addToRoutine(request)
        }]
    }

    /// Open the add-to-routine sheet for a loop (ADR 0222).
    private func addToRoutine(_ request: AddToRoutineRequest) {
        routineRequest = request
    }

    /// The favourite pin (ADR 0119) — what surfaces this passage in the cross-song "my key
    /// passages" view.
    private func favorite(for loop: Loop) -> PocketRowFavorite {
        PocketRowFavorite(isFavorite: loop.isFavorite) {
            loop.isFavorite.toggle()
            context.saveOrLog()
        }
    }
}

#Preview("Loops — empty") {
    // swiftlint:disable:next force_try
    let container = try! ModelContainer(for: Song.self,
                                        configurations: .init(isStoredInMemoryOnly: true))
    return NavigationStack { LoopLibraryView() }
        .modelContainer(container)
        .preferredColorScheme(.dark)
}
