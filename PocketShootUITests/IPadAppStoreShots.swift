import XCTest

/// **The App Store's iPad frames** (ADR 0413 D6), for the screens that show what an iPad does with its room: a routine
/// with its blocks beside the one playing, the metronome with its band, and the Journal with its log.
///
/// A song looping, a drill running and Home are `AppStoreShots`' own, which run on an iPad as they are. Either way
/// `launchForShoot` has the iPad on its side. Driven only by `scripts/shoot-manual.sh`, on a 13-inch:
///
///     POCKET_SHOOT_ONLY="AppStoreShots/testWorkItOut IPadAppStoreShots"
///
/// and `AppStoreShots/testBuildItUpArpeggio` in a run of its own, because it writes a drill.
final class IPadAppStoreShots: ManualShotCase {

    @MainActor private func onAnIPad() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "the iPad's own frames")
    }

    /// A place, by its row in the sidebar, which stands beside Home on a 13-inch either way up.
    @MainActor private func open(_ place: String, in app: XCUIApplication, until arrival: XCUIElement) {
        let row = app.buttons[UITestHooks.sidebarRow(place)]
        XCTAssertTrue(row.waitForExistence(timeout: Self.shootTimeout), "no sidebar beside Home.\n\(stepLog)")
        tap(row, labelled: "\(place) in the sidebar", revealing: arrival, called: place)
    }

    /// *Open mic, Friday*, the seeded routine built for something coming up, playing its first drill.
    @MainActor
    func testRunItPlaying() throws {
        try onAnIPad()
        let app = launchForShoot(seeding: ["-routineTunerOffer", "NO"])
        open("Practice", in: app, until: app.navigationBars["Practice"])
        tapRow(labelStartingWith: "Routines,", in: app,
               arrivingAt: app.navigationBars["Routines"], called: "the Routines library")
        tapRow(labelStartingWith: "Open mic, Friday", in: app,
               arrivingAt: app.navigationBars["Open mic, Friday"], called: "Open mic, Friday")

        let first = element(in: app, labelStartingWith: "Block 1,")
        tap(app.buttons["Start routine"], labelled: "Start routine", revealing: first, called: "the routine's blocks")
        // A routine's block starts by itself (`AppSettings.routineAutoStart`), so there's no Start to press.
        XCTAssertTrue(app.buttons["Stop and reset"].waitForExistence(timeout: Self.shootTimeout),
                      "the first block never started.\n\(stepLog)")
        note("block one is running")
        waitOutTheCountIn(in: app)
        captureChromeless(app, slug: "appstore/ipad-run-it", screen: "a routine playing",
                          ownedBy: ["Stop and reset", "Pause"], alsoRequiring: ["Skip to next block"],
                          orBeginningWith: ["Block 1,", "Block 2,"])
    }

    /// The click with the drums and the chords in, a bar or two along, so the card has a chord on it.
    @MainActor
    func testTheBand() throws {
        try onAnIPad()
        let app = launchForShoot()
        open("Metronome", in: app, until: app.buttons["Start"])
        for part in ["Chords", "Groove"] {
            let power = app.switches[part]
            scrollIntoFrame(power, called: "\(part)'s power button", in: app)
            if power.value as? String != "On" { power.tap() }
            let isOn = expectation(for: NSPredicate(format: "value == %@", "On"), evaluatedWith: power)
            XCTAssertEqual(XCTWaiter().wait(for: [isOn], timeout: Self.shootTimeout), .completed,
                           "\(part) didn't turn on.\n\(stepLog)")
            note("\(part) is on")
        }
        tap(app.buttons["Start"], labelled: "Start", revealing: app.buttons["Pause"], called: "the click going")
        waitOutTheCountIn(in: app)
        captureChromeless(app, slug: "appstore/ipad-band", screen: "the metronome with its band",
                          ownedBy: ["Pause", "Chord card"], alsoRequiring: ["Click settings", "Groove settings"])
    }

    /// Last week, which is whole whatever day the shoot runs (`AppStoreShots.testKeepItLog`).
    @MainActor
    func testKeepIt() throws {
        try onAnIPad()
        let app = launchForShoot()
        open("Journal", in: app, until: app.navigationBars["Journal"])
        let log = app.scrollViews[UITestHooks.practiceLogColumn]
        tap(log.buttons["Earlier week"], labelled: "Earlier week",
            revealing: log.buttons["This week"], called: "last week, with the way back to this one")
        capture(app, slug: "appstore/ipad-keep-it", assertingOnScreen: "Journal",
                alsoRequiring: ["This week"])
    }

    /// Home beside the sidebar: the whole app in one picture.
    @MainActor
    func testHome() throws {
        try onAnIPad()
        let app = launchForShoot()
        XCTAssertTrue(app.buttons[UITestHooks.sidebarRow("Practice")].waitForExistence(timeout: Self.shootTimeout),
                      "no sidebar beside Home.\n\(stepLog)")
        capture(app, slug: "appstore/ipad-home", assertingOnScreen: "Red Moon",
                alsoRequiring: ["JUMP BACK IN", "Good morning"])
    }

    /// A capture on arrival is a clean picture of a screen counting down.
    @MainActor private func waitOutTheCountIn(in app: XCUIApplication) {
        let countingIn = app.staticTexts["Counting in"]
        guard countingIn.waitForExistence(timeout: 2) else { return }
        note("counting in: waiting for it to finish")
        XCTAssertTrue(waitForDisappearance(of: countingIn, timeout: Self.shootTimeout),
                      "the count-in never finished.\n\(stepLog)")
    }
}
