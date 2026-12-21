import XCTest

/// Home's **Start here** card (ADR 0219), and what the song behind it arrives knowing (ADR 0220). Also
/// the starter track's second door, the Library's **Try the demo** (ADR 0383).
///
/// The unit tests pin the figures and prove `SongImporter.signpostStarterTrack` writes them onto an
/// uninserted song. What only a driven run can show is that they survive the **real** path: the card
/// adopts the bundled file, inserts the song into the live store, assigns the markers to a song that
/// is already in a context, and the waveform then reads all of it back. A missing inverse or a marker
/// that never got inserted passes every unit test and fails here.
///
/// **Stable across re-runs on one simulator**, which keeps its store: the card is offered while the
/// library is empty *or* holds only the starter track (`HomeFeed.shouldOfferStarterTrack`), so a
/// second run opens the song the first one adopted. First-run seeding writes no song, and no UI test
/// imports one.
final class StarterTrackUITests: UITestCase {

    @MainActor
    func testTheStarterTrackArrivesSignposted() {
        let app = launchApp()

        let card = app.buttons["Binta by Jack Trader, a song to start on"]
        // A simulator that has run the manual shoot holds its five seeded songs, and the card rightly
        // steps aside for them — delete the app and re-run. CI's simulator is always fresh.
        XCTAssertTrue(card.waitForExistence(timeout: Self.uiTimeout),
                      "No Start here card on Home — does this simulator's store already hold songs?")

        // The metronome only offers a click once a grid exists, which needs a tempo *and* a downbeat
        // (`canUseMetronome` is `!beatGrid.isEmpty`). Without ADR 0220 this same control reads
        // "Set tempo". The longer wait covers adoption, which decodes the file off the main actor.
        let metronome = app.buttons["Metronome click"]
        XCTAssertTrue(tap(card, until: metronome, in: app)
                      || metronome.waitForExistence(timeout: Self.uiTimeout),
                      "The starter track opened without a beat grid")
        XCTAssertTrue(songPlayerIsReady(in: app), "The starter track never loaded")
        // An `Other`, not a button — see `ManualPlayerShots.testCarryTempo`. Full speed on open, so
        // the readout is the stored tempo itself: 83, not 0219's 104.
        XCTAssertTrue(app.descendants(matching: .any)["83 beats per minute"].exists)
        XCTAssertTrue(app.buttons["Hide gridlines"].exists, "Grid lines should be on when it opens")
        // Still no loop: making the first one is the player's job (ADR 0219 D1, kept by 0220). Asked
        // of the panel's own empty state, and before the panel is folded away below — once it is,
        // an absent loop row would prove nothing.
        XCTAssertTrue(app.staticTexts["No loops yet"].exists, "The starter track arrived with a loop")
        // `-uiTesting` alone keeps the first-song walkthrough off this screen (ADR 0149): it would sit
        // over the controls every other test here drives. `SongWalkthroughUITests` asks for it by name.
        XCTAssertFalse(app.buttons["Close the guide"].waitForExistence(timeout: 1),
                       "The walkthrough ran without -walkthrough")

        // Loops opens expanded and Markers collapsed (`WaveformPracticeModel`, per visit, never
        // persisted), which leaves the marker rows below the fold where SwiftUI has not built them.
        // Folding Loops away and opening Markers puts both rows on screen without a swipe. Swipes are
        // what the first three runs of this test tried: from the screen's centre one scrubs the
        // waveform, and from a panel header it lands as a tap and folds the panel shut again.
        app.buttons["Loops, expanded"].tap()
        // The fold is animated, and it slides Markers up by what Loops held. Tapped while it slides,
        // the tap lands where Markers *was*, by then on the Snags header, and opens Snags. A slow
        // simulator did exactly that (pocket-562; the run's video shows it). So wait for the fold to
        // land, and for Markers to stop moving.
        XCTAssertTrue(app.buttons["Loops, collapsed"].waitForExistence(timeout: Self.uiTimeout),
                      "Loops didn't fold")
        let markers = app.buttons["Markers, collapsed"]
        XCTAssertTrue(settled(markers), "the Markers header never stopped moving")
        markers.tap()
        for label in ["Chords start", "Solo start"] {
            XCTAssertTrue(app.buttons["Go to \(label)"].waitForExistence(timeout: Self.uiTimeout),
                          "The starter track arrived without its \(label) marker")
        }
    }

    /// **Try the demo** adds *Binta*, not the generated *Slow Bend*, and opens it as the card does (ADR
    /// 0383). Binta's 83 is the proof: Slow Bend's tempo is 76.
    ///
    /// It always ends with **delete, then Try the demo**. An empty library adopts Binta first; a store
    /// that already holds it (the test above leaves it there) starts from that. Under `-uiTesting` the
    /// Undo window is two minutes, so the deleted Binta is still pending when the new one is adopted,
    /// under the same file name (`starter-binta`). The button commits that delete first. Without that,
    /// the old song's delete runs when the Library is left and takes the new song's audio with it, and
    /// the reopen at the end sees *This song's audio is missing*.
    @MainActor
    func testTryTheDemoAddsBintaEvenWithADeleteStillPending() {
        let app = launchApp()
        let library = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Song library,")).firstMatch
        XCTAssertTrue(library.waitForExistence(timeout: Self.uiTimeout), "no Song library on Home")
        XCTAssertTrue(tap(library, until: app.navigationBars["Library"], in: app), "the library didn't open")

        let demo = app.buttons["Try the demo"]
        if demo.waitForExistence(timeout: 3) {
            assertTheDemoOpensBinta(demo, in: app)
            backToLibrary(in: app)
        }

        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Binta")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: Self.uiTimeout), "Binta isn't the library's song")
        row.swipeLeft()
        let delete = app.buttons["Delete Binta"]
        XCTAssertTrue(delete.waitForExistence(timeout: Self.uiTimeout), "the row's swipe offered no Delete")
        delete.tap()
        XCTAssertTrue(app.buttons["Undo"].waitForExistence(timeout: Self.uiTimeout), "no Undo after deleting Binta")
        XCTAssertTrue(demo.waitForExistence(timeout: Self.uiTimeout), "deleting Binta didn't empty the library")
        assertTheDemoOpensBinta(demo, in: app)

        // Out and back in: whatever delete was pending has run by now, so this is the audio Binta keeps.
        backToLibrary(in: app)
        XCTAssertTrue(tap(row, until: app.buttons["Back to library"], in: app), "Binta didn't open again")
        let missing = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", "audio is missing")).firstMatch
        XCTAssertFalse(missing.waitForExistence(timeout: 5),
                       "the new Binta lost its audio to the old one's delete")
    }

    /// Tap *Try the demo* and check the song that opens is Binta, by its tempo.
    @MainActor
    private func assertTheDemoOpensBinta(_ demo: XCUIElement, in app: XCUIApplication) {
        let back = app.buttons["Back to library"]
        XCTAssertTrue(tap(demo, until: back, in: app), "Try the demo didn't open a song")
        XCTAssertTrue(songPlayerIsReady(in: app), "the demo's song never loaded")
        XCTAssertTrue(app.descendants(matching: .any)["83 beats per minute"].waitForExistence(timeout: Self.uiTimeout),
                      "the song Try the demo opened isn't Binta (no 83 BPM)")
    }

    @MainActor
    private func backToLibrary(in app: XCUIApplication) {
        XCTAssertTrue(tap(app.buttons["Back to library"], until: app.navigationBars["Library"], in: app),
                      "the player didn't go back to the library")
    }
}
