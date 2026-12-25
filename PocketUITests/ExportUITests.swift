import XCTest

/// The doors ADR 0236 adds, as wiring. `TakeExportTests` covers what a file is called and where it is
/// staged; neither can say whether *Export take…* is on the menu a player holds, or whether tapping it
/// reaches the share sheet. A `ShareLink` inside a `contextMenu` is exactly the kind of thing that can
/// be built right and still do nothing.
///
/// **The share sheet is found by `ActivityListView`**, the identifier UIKit has given its activity
/// sheet since iOS 13. The sheet runs out of process and draws blank in a screenshot, so the tree is
/// the only witness. The file name is checked by its extension rather than its full text, since the
/// date in it is the seed's, and the seed's date is yesterday's.
final class ExportUITests: UITestCase {

    /// Hold the seeded take in the Journal, then **Export take…**, and the share sheet opens on a file.
    @MainActor
    func testATakeInTheJournalExportsFromItsHoldMenu() throws {
        let app = launchApp(extraArguments: ["-seedHistory"])
        let take = try openJournalTake(in: app)

        take.press(forDuration: 1.0)
        let export = app.buttons["Export take…"]
        XCTAssertTrue(export.waitForExistence(timeout: Self.uiTimeout), "the take's hold menu has no Export take…")
        export.tap()

        assertShareSheetOpens(showing: NSPredicate(format: "label ENDSWITH %@", ".m4a"), in: app)
    }

    /// The take's own screen (ADR 0174) offers the same item in its **Take actions** menu.
    @MainActor
    func testATakesOwnScreenExportsFromItsActionsMenu() throws {
        let app = launchApp(extraArguments: ["-seedHistory"])
        try openJournalTake(in: app).tap()

        // Tapped by coordinate: a toolbar `Menu` is found but never hittable on CI's iOS 18. If the
        // control were really dead the menu wouldn't open, and the next wait fails.
        let actions = app.buttons["Take actions"]
        XCTAssertTrue(actions.waitForExistence(timeout: Self.uiTimeout), "the take's screen did not open")
        actions.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()

        let export = app.buttons["Export take…"]
        XCTAssertTrue(export.waitForExistence(timeout: Self.uiTimeout), "Take actions has no Export take…")
        export.tap()

        assertShareSheetOpens(showing: NSPredicate(format: "label ENDSWITH %@", ".m4a"), in: app)
    }

    /// Song details › Audio file offers **Export audio file only…** for a song Red Moon holds a copy of, and
    /// it reaches the share sheet. The starter track is that song: it ships in the app, is the author's
    /// own recording, and arrives by one tap on a fresh install (ADR 0219).
    @MainActor
    func testASongsAudioExportsFromSongDetails() throws {
        let app = launchApp()

        // Adopt the starter track if it isn't in the library yet. On a simulator that already holds
        // it, the card still opens it (`HomeFeed.shouldOfferStarterTrack`).
        let card = app.buttons["Binta by Jack Trader, a song to start on"]
        XCTAssertTrue(card.waitForExistence(timeout: Self.uiTimeout),
                      "No Start here card on Home — does this simulator's store already hold songs?")
        let title = app.buttons["Binta, Jack Trader"]
        XCTAssertTrue(tap(card, until: title, in: app) || title.waitForExistence(timeout: Self.uiTimeout),
                      "the starter track didn't open")
        XCTAssertTrue(songPlayerIsReady(in: app), "the starter track never loaded")

        // Holding the title on the practice screen opens Song details: the door a hold and a tap from
        // where a song is heard (`SongAudioScreen`, ADR 0258).
        title.press(forDuration: 1.0)
        openAudioFile(in: app)

        let export = app.buttons["Export audio file only…"]
        XCTAssertTrue(reveal(export, in: app), "Song details › Audio file has no Export audio file only…")
        export.tap()

        // A file URL's sheet names it without its extension, so this is the song's title.
        assertShareSheetOpens(showing: NSPredicate(format: "label == %@", "Binta"), in: app)
    }

    /// A tab written in My tabs exports as plain text from its reading screen (ADR 0236 D9).
    @MainActor
    func testAWrittenTabExportsAsPlainText() throws {
        let app = launchApp()
        let toolkit = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Toolkit,")).firstMatch
        XCTAssertTrue(toolkit.waitForExistence(timeout: Self.uiTimeout), "no Toolkit on Home")
        XCTAssertTrue(tap(toolkit, until: app.navigationBars["Toolkit"], in: app), "the Toolkit didn't open")
        let myTabs = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "My tabs,")).firstMatch
        XCTAssertTrue(myTabs.waitForExistence(timeout: Self.uiTimeout), "no My tabs row")
        myTabs.tap()

        app.navigationBars["My tabs"].buttons["New tab"].tap()
        let spot = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "B string, fret 3,")).firstMatch
        XCTAssertTrue(spot.waitForExistence(timeout: Self.uiTimeout), "the writer didn't open")
        spot.tap()
        app.navigationBars["New tab"].buttons["Done"].tap()

        let written = app.cells.element(boundBy: 0)
        XCTAssertTrue(written.waitForExistence(timeout: Self.uiTimeout), "the tab wasn't kept")
        written.tap()
        tapToolbarMenu(app.buttons["Send or export tab"], in: app)
        let text = app.buttons["Plain text"]
        XCTAssertTrue(text.waitForExistence(timeout: Self.uiTimeout), "Export has no Plain text")
        text.tap()

        assertShareSheetOpens(showing: NSPredicate(format: "label ENDSWITH %@", ".txt"), in: app)
        leaveNoTabBehind(in: app)
    }

    /// A song's tab exports as a PDF from Map the song's Tab view (ADR 0236 D9). The seeded song's Verse
    /// riff has a piece, so its tab has something to draw.
    @MainActor
    func testASongsTabExportsAsAPDFFromMapTheSong() throws {
        let app = launchApp(extraArguments: [UITestHooks.namingPieceArgument])
        let library = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Song library,")).firstMatch
        XCTAssertTrue(library.waitForExistence(timeout: Self.uiTimeout), "no Song library on Home")
        XCTAssertTrue(tap(library, until: app.navigationBars["Library"], in: app), "the library didn't open")
        let song = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Naming test")).firstMatch
        XCTAssertTrue(song.waitForExistence(timeout: Self.uiTimeout), "the seeded song isn't in the library")
        XCTAssertTrue(scrollIntoView(song, in: app), "the seeded song isn't reachable")
        song.tap()

        let title = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Naming test,")).firstMatch
        XCTAssertTrue(songPlayerIsReady(in: app), "the song player never opened")
        title.press(forDuration: 1.0)
        let map = app.buttons["Map the song"]
        XCTAssertTrue(reveal(map, in: app), "Song details has no Map the song")
        map.tap()

        let tabMode = app.segmentedControls.buttons["Tab"]
        XCTAssertTrue(tabMode.waitForExistence(timeout: Self.uiTimeout), "the map has no Tab view")
        tabMode.tap()
        tapToolbarMenu(app.buttons["Export tab"], in: app)
        let pdf = app.buttons["PDF"]
        XCTAssertTrue(pdf.waitForExistence(timeout: Self.uiTimeout), "Export has no PDF")
        pdf.tap()

        assertShareSheetOpens(showing: NSPredicate(format: "label ENDSWITH %@", ".pdf"), in: app)
    }

    /// Song details › Audio file › **Send this song…** opens the send screen, which says the audio stays, and
    /// **Send…** opens the share sheet: on a link to start with (ADR 0392), and on the file it writes where **File** is
    /// picked, which is what this one sends (ADR 0236 D4, ADR 0355 D2).
    @MainActor
    func testASongSendsFromSongDetails() throws {
        let app = launchApp()
        let card = app.buttons["Binta by Jack Trader, a song to start on"]
        XCTAssertTrue(card.waitForExistence(timeout: Self.uiTimeout),
                      "No Start here card on Home — does this simulator's store already hold songs?")
        let title = app.buttons["Binta, Jack Trader"]
        XCTAssertTrue(tap(card, until: title, in: app) || title.waitForExistence(timeout: Self.uiTimeout),
                      "the starter track didn't open")
        XCTAssertTrue(songPlayerIsReady(in: app), "the starter track never loaded")
        title.press(forDuration: 1.0)
        openAudioFile(in: app)

        let send = app.buttons["Send this song…"]
        XCTAssertTrue(reveal(send, in: app), "Song details › Audio file has no Send this song…")
        // Tapped until it takes: a tap on a row in this sheet is now and then dropped, settled or not.
        XCTAssertTrue(tap(send, until: app.navigationBars["Send this song"], in: app),
                      "the send screen didn't open")
        let sendNow = app.navigationBars["Send this song"].buttons["Send…"]
        XCTAssertTrue(sendNow.waitForExistence(timeout: Self.uiTimeout), "the send screen has no Send…")
        XCTAssertTrue(app.buttons["Link"].isSelected, "Link isn't what's lit when it opens")
        let file = app.buttons["File"]
        file.tap()
        XCTAssertTrue(file.isSelected, "File isn't lit once it's tapped")
        XCTAssertTrue(findByScrolling(app.staticTexts["The audio file"], in: app),
                      "the send screen doesn't say the audio stays")
        sendNow.tap()

        // A file URL's sheet names it without its extension: the file is named for the song.
        assertShareSheetOpens(showing: NSPredicate(format: "label == %@", "Binta"), in: app)
    }

    /// A song someone sent opens on **Add this song?**, which says the audio doesn't come, and **Add** lands
    /// it in the library as the receiver's own (ADR 0236 D4, D5, ADR 0355 D4). `-receiveSongPack` writes the
    /// file at launch and opens it as a tapped file arrives; everything from there is the real path.
    @MainActor
    func testAReceivedSongLandsInTheLibrary() throws {
        let app = launchApp(extraArguments: [UITestHooks.receivePackArgument])
        let preview = app.navigationBars["Add this song?"]
        XCTAssertTrue(preview.waitForExistence(timeout: 30), "the pack didn't open on the receive door")
        // The name as the file gives it, said as the sender's word (ADR 0356 D4).
        let sentBy = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "their name as Tester"))
            .firstMatch
        XCTAssertTrue(sentBy.exists, "the preview doesn't give the name the sender gave")
        let noAudio = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "The audio doesn’t come"))
        XCTAssertTrue(noAudio.firstMatch.exists, "the preview doesn't say the audio stays with the sender")

        // Tapped until it takes: on a cold iOS 18.5 simulator a tap the moment the sheet appears lands
        // and does nothing, and the sheet stays up. Once Add has gone, the landing is only slow.
        let added = app.alerts["Added"]
        XCTAssertTrue(tap(preview.buttons["Add"], until: added, in: app) || added.waitForExistence(timeout: 30),
                      "the song never landed")
        let said = added.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "“Pack test")).firstMatch
        XCTAssertTrue(said.exists, "the confirmation doesn't name the song")
        // Tapped until the alert has gone: a tap during its appear animation is dropped, and the alert
        // then sits over Home, where every card is found and none is hittable.
        for _ in 0..<3 where added.exists {
            added.buttons["OK"].tap()
            if waitForDisappearance(of: added, timeout: 3) { break }
        }
        XCTAssertFalse(added.exists, "the confirmation never closed")

        let library = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Song library,")).firstMatch
        XCTAssertTrue(library.waitForExistence(timeout: Self.uiTimeout), "no Song library on Home")
        XCTAssertTrue(tap(library, until: app.navigationBars["Library"], in: app), "the library didn't open")
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Pack test")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: Self.uiTimeout), "the received song isn't in the library")
    }

    /// A song someone sent arrives without its audio, so **Open** on the *Added* alert shows it on the
    /// missing-audio notice, saying why, with **Find the file** for the receiver's own copy (ADR 0355 D4).
    @MainActor
    func testAReceivedSongOpensOnFindTheFile() throws {
        let app = launchApp(extraArguments: [UITestHooks.receivePackArgument])
        let preview = app.navigationBars["Add this song?"]
        XCTAssertTrue(preview.waitForExistence(timeout: 30), "the song didn't open on the receive door")
        let added = app.alerts["Added"]
        XCTAssertTrue(tap(preview.buttons["Add"], until: added, in: app) || added.waitForExistence(timeout: 30),
                      "the song never landed")
        let open = added.buttons["Open"]
        XCTAssertTrue(open.exists, "the Added alert has no Open for a song that arrived without audio")

        let find = app.buttons["Find the file"]
        XCTAssertTrue(tap(open, until: find, in: app), "the received song didn't open on Find the file")
        // The notice's words are one combined element (so VoiceOver reads them in a breath), so any type.
        let words = "A song someone sends you arrives without its recording"
        let why = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", words))
        XCTAssertTrue(why.firstMatch.exists, "the notice doesn't say why there's no audio")
    }

    // MARK: - Steps

    /// A toolbar `Menu` is found but never hittable on CI's iOS 18, so it's tapped by coordinate. A dead
    /// control still fails: the menu wouldn't open, and the next wait would time out.
    @MainActor
    private func tapToolbarMenu(_ menu: XCUIElement, in app: XCUIApplication) {
        XCTAssertTrue(menu.waitForExistence(timeout: Self.uiTimeout), "no \(menu.description) in the toolbar")
        menu.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }

    /// Close the share sheet and delete the tab the test wrote. Best effort, with no assertions: the
    /// test has already said what it came to say, and the other My tabs tests count rows as a delta.
    @MainActor
    private func leaveNoTabBehind(in app: XCUIApplication) {
        let sheet = app.otherElements["ActivityListView"]
        let close = sheet.buttons["Close"]
        if close.exists { close.tap() } else { sheet.swipeDown(velocity: .fast) }
        _ = waitForDisappearance(of: sheet)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        guard app.navigationBars["My tabs"].waitForExistence(timeout: Self.uiTimeout) else { return }
        app.cells.element(boundBy: 0).swipeLeft()
        let delete = app.buttons["Delete Untitled tab"].firstMatch
        if delete.waitForExistence(timeout: 3) { delete.tap() }
    }

    /// Song details › **Audio file** (ADR 0258): the row that holds the file's two ways out. Its label
    /// carries the file's format and size after the title, so it is matched by its start.
    ///
    /// Not `reveal`: since the sheet regrouped, this row is at or near the end of a sheet barely taller
    /// than the screen, and the list can't scroll its last row 100 pt clear of the bottom. 40 pt is what
    /// keeps the tap off the home indicator (the iOS 18 sliver), and a last row can always reach it.
    @MainActor
    private func openAudioFile(in app: XCUIApplication) {
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Audio file")).firstMatch
        let floor = app.windows.firstMatch.frame.maxY - 40
        for _ in 0..<6 {
            if row.waitForExistence(timeout: 2), row.isHittable, row.frame.maxY < floor { break }
            app.swipeUp()
        }
        XCTAssertTrue(row.exists && row.isHittable && row.frame.maxY < floor && settled(row),
                      "Song details has no Audio file row clear of the bottom edge")
        XCTAssertTrue(tap(row, until: app.navigationBars["Audio file"], in: app),
                      "the Audio file screen didn't open")
    }

    /// Swipe until `element` exists and sits **wholly clear of the bottom edge**. A `List` in a sheet
    /// builds its rows lazily, so a row below the fold doesn't exist yet and `scrollIntoView` (which
    /// needs it to) can't reach it. And `isHittable` alone is not enough: a row peeking out by a sliver
    /// at the home indicator reports hittable, and the tap goes to the system instead.
    @MainActor
    private func reveal(_ element: XCUIElement, in app: XCUIApplication, maxSwipes: Int = 6) -> Bool {
        let floor = app.windows.firstMatch.frame.maxY - 100
        for _ in 0..<maxSwipes {
            if element.waitForExistence(timeout: 2), element.isHittable, element.frame.maxY < floor {
                return settled(element)
            }
            app.swipeUp()
        }
        return element.exists && element.isHittable && element.frame.maxY < floor && settled(element)
    }

    /// The Practice log's ⋯ menu offers **Export spreadsheet…** (ADR 0351 D8), and it reaches the
    /// share sheet on a CSV. What the file holds is `PracticeLogSpreadsheetTests`'; this is the door.
    @MainActor
    func testThePracticeLogExportsAsASpreadsheet() {
        let app = launchApp(extraArguments: ["-seedHistory"])
        let door = app.buttons[UITestHooks.practiceLogDoor]
        XCTAssertTrue(door.waitForExistence(timeout: Self.uiTimeout), "no This week strip on Home")
        XCTAssertTrue(tapItem(door, revealing: app.navigationBars["Practice log"]),
                      "the This week strip opened no Practice log")

        // Tapped by coordinate, as Take actions is above: a toolbar `Menu` is never hittable on CI's iOS 18.
        let actions = app.buttons[UITestHooks.practiceLogActions]
        XCTAssertTrue(actions.waitForExistence(timeout: Self.uiTimeout), "the Practice log has no ⋯ menu")
        actions.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()

        let export = app.buttons["Export spreadsheet…"]
        XCTAssertTrue(export.waitForExistence(timeout: Self.uiTimeout), "the ⋯ menu has no Export spreadsheet…")
        export.tap()
        // One run in nine (iOS 26.5, 2026-12-09) lost this tap: the recording showed the menu still open
        // and the item untouched for the rest of the test. Tap again only when that is what happened, the
        // menu still showing the item and no sheet, so an item that really does nothing still fails below.
        if !app.otherElements["ActivityListView"].waitForExistence(timeout: 5), export.exists {
            export.tap()
        }

        assertShareSheetOpens(showing: NSPredicate(format: "label ENDSWITH %@", ".csv"), in: app)
    }

    /// Home → Journal → the seeded take's row, scrolled into reach.
    @MainActor
    private func openJournalTake(in app: XCUIApplication) throws -> XCUIElement {
        let journal = app.buttons["Journal, your notes and practice takes"]
        XCTAssertTrue(journal.waitForExistence(timeout: Self.uiTimeout), "no Journal card on Home")
        journal.tap()
        XCTAssertTrue(app.buttons["Journal options"].waitForExistence(timeout: Self.uiTimeout),
                      "the Journal did not open")

        let take = app.buttons[UITestHooks.takeRowOpen].firstMatch
        XCTAssertTrue(take.waitForExistence(timeout: Self.uiTimeout), "no seeded take in the Journal")
        XCTAssertTrue(scrollIntoView(take, in: app), "the seeded take was not reachable")
        return take
    }
}
