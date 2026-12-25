import StoreKit
import SwiftData
import SwiftUI

/// The app's **front door** (ADR 0044), and since ADR 0197 a screen with a shape: what changed
/// since yesterday on top, the map underneath.
///
/// Top to bottom — a time-of-day greeting, the starter-track card while the library is empty, the
/// `Start today's session` CTA, the `Jump back in` card for whichever unit the player pinned
/// (ADR 0193), the `This week` strip (ADR 0196), the six destinations as a tile grid
/// (`HomeView+Map`). It is the app root in place of `LibraryView`
/// and retires the temporary metronome toolbar button (ADR 0043).
///
/// **The ordering is the argument.** Everything above the map is different from yesterday and
/// everything in it is not: the destinations barely move from one release to the next. Full-width
/// strips put that unchanging half in the player's way every launch — ADR 0197 is what shrank it
/// back to an index. (Six are reachable: the sixth, beside Toolkit, is Quizzes since ADR 0378 D7, and the
/// Oracle's door stays closed; `quizzesTile` in `HomeView+Map` holds the reasoning.)
///
/// Its stack is the app's one stack at every window size (ADR 0382 D3): `RootNavigation` holds the path, and
/// on an iPad the sidebar beside it writes the same path the tiles do.
struct HomeView: View {
    @Bindable var root: RootNavigation
    /// Internal, not private: `HomeView+Seeding` writes the first-run content through it.
    @Environment(\.modelContext) var context
    /// Practice reminders (ADR 0186). Home owns the launch sweep (D3) and the tap landing (D6),
    /// because both need a `ModelContext` to resolve a `uid` against and this is where the store is.
    @Environment(PracticeReminder.self) var practiceReminder
    /// The system review prompt (ADR 0214). Read here, in a live view scope, and handed **down** as a
    /// closure — never stored. `RequestReviewAction` is `Sendable`, so the compiler would happily let
    /// a service type keep one; what it would be keeping is a handle to an environment that has since
    /// been rebuilt. Non-private because `HomeView+ProfileMoment` fires the ladder's last rung.
    @Environment(\.requestReview) var requestReview
    /// Red Moon's plan (ADR 0256), read for the locks on the gated doors. The doors themselves don't
    /// read it: each screen behind one carries its own gate.
    @Environment(PlanStore.self) var plan: PlanStore?
    @Environment(\.moonTheme) var theme
    @Environment(\.dynamicTypeSize) var typeSize
    /// The mailbox `AppDelegate` posts a tapped reminder's routine into (ADR 0186 D6). A shared
    /// instance rather than an environment value because the delegate that fills it lives outside
    /// the SwiftUI environment entirely; `@Observable` still tracks it from here.
    let notificationRouter = NotificationRouter.shared
    let widgetDoors = WidgetDoors.shared
    /// Where a song shared from another app opens (ADR 0273 D3): Home says whether it can take one, and
    /// opens it. Optional, so a preview with no receive host above it has none.
    @Environment(SharedSongArrival.self) var sharedSongArrival: SharedSongArrival?
    /// Non-private since ADR 0193: `HomeView+Resume` reads them to pick the card's subject.
    @Query(sort: \Song.title) var songs: [Song]
    @Query var routines: [Routine]
    // Non-private so the `HomeView+ProfileMoment` extension (a separate file, for the length cap) can
    // read them when deciding which one-time profile moment to surface (ADR 0113).
    @Query var exercises: [Exercise]
    @Query var loops: [Loop]
    /// The newest loop runs in the practice log, which is where Jump back in finds a loop (ADR 0267).
    /// Bounded, and filtered on a plain `String` column only — see `HomeView.recentLoopRuns`.
    @Query(HomeView.recentLoopRuns) var recentLoopRuns: [PracticeRun]
    /// The local artist profile (ADR 0113). `.first?.artistName` personalises the greeting; `nil`
    /// (untouched install / no name) reads name-free.
    @Query var profiles: [Profile]
    /// One-time gate for the after-first-session name invitation, so it's offered once and never nags.
    @AppStorage(AppSettings.Key.artistNamePromptSeen) var artistNamePromptSeen = false
    /// One-time gate for the first-launch curation intake (ADR 0113 S2), so it's offered once.
    @AppStorage(AppSettings.Key.artistIntakeSeen) var artistIntakeSeen = false
    /// Which kind the "Jump back in" card offers (ADR 0193). Stored raw and resolved through
    /// `AppSettings`, so an unrecognised value degrades to the default instead of trapping — and
    /// bound to `AppSettings.jumpBackInPreferenceDefault`, never a literal, because the value an
    /// `@AppStorage` declares is what SwiftUI uses for an unset key and it does not consult the
    /// accessor. The hold menu writes this binding directly.
    @AppStorage(AppSettings.Key.jumpBackIn)
    var jumpBackInRaw = AppSettings.jumpBackInPreferenceDefault.rawValue
    /// Drives the after-first-session artist-name sheet.
    @State var showingNamePrompt = false
    /// Drives the first-launch curation intake sheet.
    @State var showingIntake = false
    /// Non-private since ADR 0219: adopting the starter track reports failure through this same
    /// alert. From the player's side that *is* an import that didn't work, and a second notice
    /// saying the same thing in different words is how two error surfaces drift apart.
    @State var importError: String?
    /// Whether the starter track is being adopted right now (ADR 0219) — the decode is a full-file
    /// read, so the card shows a spinner and refuses a second tap rather than appearing dead.
    @State var adoptingStarterTrack = false
    /// Drives multi-select import: progress overlay + partial-failure summary (shared
    /// behaviour with the library's + button).
    /// Internal since ADR 0273: a shared song mustn't open while one of Home's own imports is running.
    @State var importModel = SongImportModel()
    /// The song a single-file import just created — pushed straight to its waveform instead of the
    /// library ("open on create"). A batch still lands in the library.
    /// Non-private since ADR 0219: the starter-track card lands here too, because adopting it *is*
    /// an import and should arrive on the waveform the same way one does.
    @State var openingSong: Song?
    /// The routine a tapped reminder asked for (ADR 0186 D6), resolved out of the store; `nil` when
    /// none. Bool-bound below for the same reason `openingSong` is (`OpeningDestination`).
    @State var openingRoutine: Routine?
    /// The exercise somebody just sent, asked for by its *Added* message (ADR 0399).
    @State var openingExercise: Exercise?
    /// The tuner, asked for by its widget (ADR 0396 D4).
    @State var openingTuner = false
    /// Set when `seedFirstRunContent()` finishes, purely so `seedingMarker` can publish it to the UI
    /// tests (ADR 0146 pass 2). Nothing the player sees depends on it — seeded content appears
    /// through `@Query` as each seeder commits, exactly as before. Internal, not private, because
    /// both live in `HomeView+Seeding`.
    @State var seedingComplete = false
    /// Whether Home has appeared once already in this process (ADR 0214). Set at the end of every
    /// `maybeOfferProfileMoment()`, read by `screenIsSettled` — the review ask deliberately skips the
    /// **launch** appearance: a cold launch is the player arriving to do something, and the ask waits
    /// for the walk back instead.
    @State var homeHasAppearedThisLaunch = false
    /// Whether Home last appeared with nobody there, in the background (ADR 0405).
    @State var appearedUnseen = false
    /// Whether Home's own screen is the one showing: false while anything is pushed over it (ADR 0273
    /// D3). Every door on Home pushes, so `onAppear` and `onDisappear` on the stack root are the record.
    @State var homeIsOnTop = false

    var body: some View {
        NavigationStack(path: $root.path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    greeting
                    // While the monthly's free week is set to turn into a payment, how long is left
                    // and the way to cancel (ADR 0256 D1). First, because it is the one thing on Home
                    // that costs money if missed. Draws nothing otherwise.
                    FreeWeekCountdown()
                    // A song to start on, above the session CTA while the library is empty
                    // (ADR 0219, kept as onboarding by ADR 0237 D4). A fresh install has no song,
                    // and the first thing worth doing is hearing one. Retires itself the moment a
                    // song of their own lands.
                    if offersStarterTrack { starterTrackCard }
                    startTodaySessionCard
                    // Which unit this offers is the player's choice since ADR 0193; the card and the
                    // hold that changes the choice live in `HomeView+Resume`.
                    // `duplicatesStarterTrackCard` keeps Home from stacking two cards for one song
                    // once the starter track has been practised (ADR 0219).
                    if let target = resumeTarget, !duplicatesStarterTrackCard(target) {
                        resumeCard(target)
                    }
                    // The one thing on Home that changed since yesterday (ADR 0196). Below the
                    // resume card, because what you were doing outranks how much of it there has
                    // been; above the navigation sections, because those are static for the life of
                    // the app. Draws nothing at all until something has been practised, so a fresh
                    // install is unchanged.
                    HomeStatsStrip()
                    // The six destinations, grouped into the titled sections ADR 0102 fixed and
                    // drawn as a 2-up tile grid since ADR 0197 — hierarchy keeps the home calm as
                    // destinations accrue, and the tiles are what stop the map from owning the
                    // screen it is only the index to. It lives whole in `HomeView+Map`.
                    homeMap
                    // The Recent routines rail that sat here moved to the Practice hub's Routines
                    // shelf (ADR 0257 D4); Jump back in is Home's one "carry on" card.
                }
                .padding(20)
                // Cap the hub to a readable column so it doesn't stretch edge-to-edge at
                // regular width (iPad / iPhone Pro Max landscape). Dormant on the iPhone-only
                // v1 build — a no-op at compact width (ADR 0105).
                .readableWidth()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(PocketColor.background.ignoresSafeArea())
            .navigationTitle("Red Moon")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { homeToolbar }
            .navigationDestination(for: HomePlace.self) { placeDestination($0) }
            // Import a single song from the hub and it opens for practice.
            .navigationDestination(opening: $openingSong) { WaveformPracticeView(song: $0, context: context) }
            // Where a tapped reminder lands (ADR 0186 D6) — see `HomeView+Routines`.
            .navigationDestination(opening: $openingRoutine) {
                RoutineDetailView(container: context.container, existing: $0)
            }
            .navigationDestination(opening: $openingExercise) { ExerciseRunScreen(exercise: $0) }
            .navigationDestination(isPresented: $openingTuner) { TunerView().showsTuner() }
            // The "you've earned a name" invitation (ADR 0113). Offered once, full-screen, only
            // after the player has completed an exercise or captured a loop, and only if they
            // haven't named themselves yet; dismissing (This is me or Not now) marks it seen so it
            // never returns. The name stays editable in Settings regardless.
            .fullScreenCover(isPresented: $showingNamePrompt,
                             onDismiss: {
                                 artistNamePromptSeen = true
                                 root.isAskingFirst = false
                                 openFromWidget()
                             },
                             content: { ArtistNamePromptSheet(profile: profiles.first) })
            // The first-launch curation intake (ADR 0113 S2). Offered once, before any name is
            // earned; dismissing (Done or Skip) marks it seen so it never returns. The fields stay
            // editable in Settings. Mutually exclusive with the name prompt (see maybeOfferProfileMoment).
            .fullScreenCover(isPresented: $showingIntake,
                             onDismiss: {
                                 artistIntakeSeen = true
                                 root.isAskingFirst = false
                                 seedAfterIntake()       // ADR 0248: the first run follows the answers
                                 openFromWidget()
                             },
                             content: { ArtistIntakeView() })
            .onAppear(perform: maybeOfferProfileMoment)
            // Seeding first, then the reminder sweep — the ordering is load-bearing, see
            // `sweepOrphanedReminders`.
            .task { await seedFirstRunContent(); await sweepOrphanedReminders() }
            .onChange(of: notificationRouter.pending) { _, _ in openWhatWasTapped() }
            .onAppear(perform: openWhatWasTapped)
            // A widget or a Control Center button (ADR 0396): see `HomeView+Widgets`.
            .onChange(of: widgetDoors.pending) { _, _ in openFromWidget() }
            .onAppear(perform: openFromWidget)
            .modifier(ComesToTheFront(isQuiet: isQuiet, arrived: comeToTheFront, left: noteWhereItsLeft,
                                      meet: meetTheClick))
            // A song shared from another app (ADR 0273): see `HomeView+SharedSong`.
            .onAppear { homeIsOnTop = true }
            .onDisappear { homeIsOnTop = false }
            .onChange(of: canOpenSharedSong, initial: true) { _, can in sharedSongArrival?.homeCanOpen = can }
            .onChange(of: sharedSongArrival?.pending == nil) { _, _ in openSharedSong() }
            .overlay(alignment: .topLeading) { seedingMarker }
            .background { EnclosingStack { root.stack = $0 } }
        }
        // On the stack, not on Home's screen: the sidebar's + imports with any screen on top (ADR 0382 D3).
        .fileImporter(isPresented: $root.importingSong, allowedContentTypes: [.audio],
                      allowsMultipleSelection: true, onCompletion: handleImport)
        .alert("Couldn’t import", isPresented: importErrorBinding) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(importError ?? "")
        }
        // A batch lands in the library, so the player sees where the songs went.
        .songImportFeedback(importModel, open: openImported, afterBatch: { root.show(.place(.library)) })
    }

    /// A song from **+** opens over whatever is there, which with a sidebar can be a screen holding work.
    /// The person agreed to lose it when they tapped **+**; it goes now, not when the files opened.
    private func openImported(_ song: Song) {
        root.makeWay()
        openingSong = song
    }

    // MARK: - Greeting

    private var greeting: some View {
        VStack(alignment: .leading, spacing: 2) {
            // `shotHour` is nil in every normal launch; the manual's shoot names an hour so the
            // greeting agrees with the status bar it fakes (see `UITestHooks.shotHourArgument`).
            Text(HomeFeed.TimeOfDay
                .at(hour: UITestRuntime.shotHour
                    ?? Calendar.current.component(.hour, from: .now))
                .greeting(name: profiles.first?.artistName))
                .font(.futura(.subheadline))
                .foregroundStyle(PocketColor.textSecondary)
            Text("Ready to practice?")
                .font(.futura(.largeTitle, weight: .semibold))
                .foregroundStyle(PocketColor.textPrimary)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: - Song library subtitle

    /// Count-aware library copy: it nudges an empty library toward the toolbar's add button, and
    /// carries the count otherwise. Since ADR 0197 it is the **accessibility label's** tail on every
    /// install and the Song library tile's visible caption on an empty one — one string either way,
    /// so a fresh install's nudge and what VoiceOver reads cannot drift apart. Non-private because
    /// the tile that reads it lives in `HomeView+Map`.
    var librarySubtitle: String {
        songs.isEmpty ? "Add a song to get started"
                      : "\(songs.count) song\(songs.count == 1 ? "" : "s")"
    }

    // MARK: - Derived

    private var importErrorBinding: Binding<Bool> {
        Binding(get: { importError != nil }, set: { if !$0 { importError = nil } })
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            Task {
                let arrivals = root.arrivals
                let outcome = await importModel.run(urls: urls, into: context)
                // One song: open it — importing a single file is the start of practising it. A batch
                // reads under the import sheet, and closing it lands the user in the library to see
                // what was added (`afterBatch`); if nothing was, the sheet has said why.
                //
                // Not over what a widget or a reminder has opened meanwhile: the song waits in the library.
                guard root.arrivals == arrivals else { return }
                if let song = importModel.takeSongToOpen(after: outcome) { openImported(song) }
            }
        case .failure(let error):
            importError = error.localizedDescription
        }
    }
}
