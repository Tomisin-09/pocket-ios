import SwiftData
import SwiftUI

@main
struct PocketApp: App {
    // Drives per-screen orientation (ADR 0042) — see OrientationGate.swift.
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    // Appearance override (ADR 0062 follow-up) — read at the root so the whole app
    // repaints when it changes, rather than each screen consulting it separately.
    @AppStorage(AppSettings.Key.appearance) private var appearance = AppearancePreference.system

    // MetricKit's crash and hang reports (ADR 0183) — read by the Diagnostics screen and, only when
    // the player has opted in, by the support sheet. Owned **here** and nowhere else, because
    // `MXMetricManager` holds its subscribers weakly: a recorder created further down the tree is
    // dropped by the OS the moment that view goes away, silently and with nothing to notice.
    @State private var diagnostics = DiagnosticsRecorder()

    // Per-routine practice reminders (ADR 0186 D4) — owns the pending requests and the stored
    // schedules. Lives here for the app's lifetime, and is read from the environment by the routine
    // screen's reminder row and by Settings ▸ Practice. Its launch sweep (D3) runs from `HomeView`,
    // which is where a `ModelContext` to resolve routines against is; the same sweep clears the
    // retired trial reminder (ADR 0237 D5). It reads whether iOS allows notifications each time the app
    // comes forward, below, and has iOS hold the reminders that are on and no others (ADR 0409).
    @State private var practiceReminder: PracticeReminder

    // Red Moon's plan (ADR 0256 D9): the one type that talks to the App Store, created once for the
    // app's lifetime so its `Transaction.updates` listener is never orphaned, and read by every
    // gated screen through `PlanGated`.
    @State private var plan = PlanStore()

    // The hold tips count openings of the app, not launches (ADR 0244 D5): iOS keeps a suspended app
    // for days, and a return after half an hour away is the player opening it again.
    @Environment(\.scenePhase) private var scenePhase

    private let store = PocketStore.container()

    init() {
        _practiceReminder = State(initialValue: PracticeReminder(routinesIn: store))
        store.clearRowsWhenAutosaveFails()
        // The Metronome widget's ▶ can be what launched this (ADR 0405), and its press is delivered straight after.
        LoneClick.shared.connect(to: store)
        // The Journal's list filters persist (ADR 0190 D8), and a simulator keeps its `UserDefaults`
        // between runs — so a driven test starts from whatever the last one left behind unless the
        // state is cleared here. See `AppSettings.resetJournalFilters` for the figure it silently
        // corrupted.
        if UITestRuntime.isActive {
            AppSettings.resetJournalFilters()
            // Home's resume-card preference is the same trap on the app's front door (ADR 0193): a
            // test that pins the card to *Routine* leaves it pinned for the next test and the next
            // run, and `reference/home` is shot through that card.
            AppSettings.resetJumpBackInPreference()
            // The Quizzes list's ticks, settings and length are the same trap (ADR 0378 D3): a test that
            // ticks a quiz would tick it for every test after, and for the list's figures.
            AppSettings.resetQuizChoices()
            // And the References library's grouping (ADR 0275): a test that groups it by site would
            // leave every later test, and the library's figure, reading other sections.
            AppSettings.resetReferencesLayout()
            // And the chord picker's remembered page (ADR 0335): a test that picks a shell would open
            // every later test's *Add* on Shells.
            AppSettings.resetChordPickerPages()
            // And the editors' Names switch (ADR 0336 D7): a test that turns names off would leave every
            // later test's neck, and the editors' figures, without them.
            AppSettings.resetNeckNames()
            // And sharps or flats (ADR 0433), which a test can now change from five screens.
            AppSettings.resetAccidentals()
            // And Draw your own's guide (ADR 0337 D6), for the same reason: it opens on the last one picked.
            AppSettings.resetDrawGuide()
            // And Repeat in Name the notes (ADR 0373 D1): a test that turns it on would leave every later
            // test's naming sheet playing.
            AppSettings.resetNamingRepeat()
            // And the moon theme (ADR 0311) and the icon choice (ADR 0314): the manual's figures are
            // Blood Moon's, and so is the suite.
            AppSettings.resetMoonTheme()
            // And Plain font (ADR 0440 D5), which would redraw every word after it.
            AppSettings.resetPlainFont()
            // And what the Metronome last played, which is how it opens (ADR 0415 D2): a test that plays it in 7/8
            // would open every later test's Metronome in 7/8, and the manual's.
            LastPlayedClick.forget()
            // The Oracle's cadence is the same trap with a longer fuse (ADR 0187 D15). Its gate is
            // driven by a stored date, so the *second* run of a suite finds the week already spent
            // and the screen showing a persisted reading instead of the button. A test written
            // against that lands on whichever side the last run left — the failure this block
            // exists to stop, and one that reads as a broken gate rather than a dirty simulator.
            OracleReadingLog().clear()
            // The walkthrough's ledger is the same trap again (ADR 0149): a second run finds it
            // spent. Only the test that asks for it gets it back — see `walkthroughArgument`.
            if UITestRuntime.walkthroughIsOpen { AppSettings.resetSongWalkthroughForUITest() }
            // And the hold tips' (ADR 0244): the first run retires the tag it shows.
            if UITestRuntime.gestureHintsAreOpen { AppSettings.resetGestureHints() }
            #if DEBUG
            // A UI test's stand-in for a call (ADR 0323). Debug only, so no build a player holds listens.
            UITestInterruptionDrill.listen()
            WidgetTapSeed.startClickIfAsked(.launch)
            #endif
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                // What *Save to Red Moon* kept while the app was away, and the snapshot it picks from
                // (ADR 0264 D9). Inside `.environment(plan)`, which it reads.
                .shareInboxHost()
                // What the widgets draw (ADR 0396), written as the app is left.
                .widgetHost()
                // The moon theme (ADR 0311, 0312): the player's choice while the plan is on, Blood
                // Moon while it's off, and the App Icon to match. Outside the hosts above, which
                // draw and snapshot in it; inside `.environment(plan)`, which it reads.
                .moonThemeHost()
                // Plain font and iOS's Bold Text (ADR 0440 D5).
                .textFaceHost()
                .environment(diagnostics)
                .environment(practiceReminder)
                .environment(plan)
                .preferredColorScheme(appearance.colorScheme)
        }
        // Pinned to the app's own Application Support (`PocketStore`): since ADR 0264 the app has an App
        // Group, and SwiftData's default would move the store into it.
        .modelContainer(store)
        .onChange(of: scenePhase) { _, phase in
            GestureHintOpening.current.sceneChanged(to: phase)
            guard phase == .active else { return }
            // A lapse mints no transaction, so nothing else would notice it until a cold launch: the
            // 2026-08 sandbox pass watched a lapsed monthly stay open (ADR 0256 D9).
            Task { await plan.refresh() }
            // Notifications can have been allowed or stopped in the Settings app meanwhile (ADR 0409).
            Task { await practiceReminder.look() }
        }
    }
}
