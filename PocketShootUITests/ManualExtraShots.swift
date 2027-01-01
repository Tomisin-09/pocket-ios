import XCTest

/// Three figures' worth of screens that each need something no other figure may see: the **References library** with sources
/// still to file, **Then and now** with three takes of one drill, and the **Metronome playing** with its chords on.
///
/// What each puts in, no other in the pass shows, so one device does for all of them (`extras`, in
/// `scripts/shoot-manual.sh`).
final class ManualExtraShots: ManualShotCase {

    // MARK: - The References library

    /// `references/library`: three sources to file over four that are filed.
    @MainActor
    func testTheReferencesLibrary() {
        let app = launchForShoot(seeding: ["-seedReferenceLibrary"])
        openTheReferencesLibrary(in: app)
        capture(app, slug: "references/library", assertingOnScreen: "References",
                orBeginningWith: ["Legato, slowly", "Ways round a twelve-bar", "Chord shapes, one page",
                                  "Chords for the verse", "Tab for the whole run", "The lesson this came from",
                                  "The pattern, written out"])
    }

    /// `references/source`: one that isn't filed yet, with a note.
    @MainActor
    func testAReferencesSource() {
        let app = launchForShoot(seeding: ["-seedReferenceLibrary"])
        openTheReferencesLibrary(in: app)
        let start = app.buttons["Start an exercise from this"]
        tapRow(labelStartingWith: "Legato, slowly", in: app, arrivingAt: start, called: "the source's screen")
        XCTAssertTrue(settled(start), "its screen kept moving.\n\(stepLog)")
        captureChromeless(app, slug: "references/source", screen: "A source that isn't filed",
                          ownedBy: ["Start an exercise from this", "Attach to…"],
                          alsoRequiring: ["Open link", "What you took from it", "Where it's used", "Not filed yet",
                                          "Delete"])
    }

    /// Home ▸ Toolkit ▸ References.
    @MainActor
    private func openTheReferencesLibrary(in app: XCUIApplication) {
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Toolkit,")).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: Self.shootTimeout), "no Toolkit card on Home.\n\(stepLog)")
        tapHomeCard(card.label, in: app, arrivingAt: app.navigationBars["Toolkit"])
        tapRow(labelStartingWith: "References,", in: app,
               arrivingAt: app.navigationBars["References"], called: "the References library")
    }

    // MARK: - Then and now

    /// `journal/then-and-now`: the newest of three takes beside the first, neither playing.
    @MainActor
    func testThenAndNow() {
        let app = launchForShoot(seeding: [UITestHooks.threeTakesArgument])
        tapHomeCard("Journal, your notes and practice takes", in: app, arrivingAt: app.navigationBars["Journal"])
        // The newest take in the Journal is the drill's third, made as the app opened.
        let newest = app.buttons[UITestHooks.takeRowOpen].firstMatch
        XCTAssertTrue(newest.waitForExistence(timeout: Self.shootTimeout), "no take in the Journal.\n\(stepLog)")
        let row = app.buttons[UITestHooks.thenAndNowRow]
        tap(newest, labelled: "the newest take", revealing: row, called: "its Then and now")
        tap(row, labelled: "Then and now", revealing: app.navigationBars["Then and now"], called: "the two takes")
        capture(app, slug: "journal/then-and-now", assertingOnScreen: "Then and now",
                alsoRequiring: ["Play Take 1", "Play Take 3", "Both from the start"])
    }

    // MARK: - The Metronome, playing

    /// `metronome/playing`: a 12-bar blues in A, caught on the first beat of bar 5, as the D7 comes in.
    @MainActor
    func testTheMetronomePlaying() {
        let app = launchForShoot()
        tapHomeCard("Metronome, standalone click and tempo trainer", in: app,
                    arrivingAt: app.buttons["Tap to set tempo"].firstMatch)
        let tile = app.buttons["Chords settings"], power = app.switches["Play chords"]
        scrollIntoFrame(tile, called: "the Chords tile", in: app)
        tap(tile, labelled: "the Chords tile", revealing: power, called: "the Chords page")
        XCTAssertTrue(turnOn(power, in: app), "the chords' switch didn't turn on.\n\(stepLog)")

        let startFrom = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Start from'")).firstMatch
        let blues = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '12-bar blues'")).firstMatch
        scrollIntoFrame(startFrom, called: "Start from", in: app)
        tap(startFrom, labelled: "Start from", revealing: blues, called: "the progressions to start from")
        tap(blues, labelled: "12-bar blues", revealing: app.staticTexts["12 BARS"], called: "its twelve bars")
        let done = app.navigationBars["The band"].buttons["Done"], start = app.buttons["Start"]
        done.tap()
        XCTAssertTrue(waitForDisappearance(of: done), "the band's sheet stayed up.\n\(stepLog)")

        let card = app.descendants(matching: .any)["Chord card"].firstMatch
        tap(start, labelled: "Start", revealing: card, called: "the chord card")
        captureMoment(app, slug: "metronome/playing", screen: "Metronome, playing", when: card,
                      says: "Chord now D7, next A7 in 8 beats, line 2 of 3")
    }
}
