import XCTest

/// A chord, a progression and a tab somebody sent (ADR 0394), from the preview to the Toolkit, and back out through the send
/// screen. The file is `ReceivedToolkitSeed`'s, opened as a tapped file is.
final class ToolkitSendUITests: UITestCase {

    /// Added once, and the same file opened again has nothing to add.
    @MainActor
    func testAChordIsAddedOnceAndSendsAgain() throws {
        let app = launchApp(extraArguments: [UITestHooks.receiveToolkitArgument, "chord"])
        let preview = app.navigationBars["Add this chord?"]
        XCTAssertTrue(preview.waitForExistence(timeout: 30), "the chord never arrived")
        XCTAssertTrue(app.staticTexts["The sender gave their name as Tester. Adding it makes your own copy."].exists)
        keepShot("add-this-chord", of: app)
        add(from: preview, saying: "“Toolkit chord” is in My chords.", in: app)

        try open("My chords", in: app)
        let chord = app.buttons["Chord Toolkit chord"]
        XCTAssertTrue(chord.waitForExistence(timeout: Self.uiTimeout), "it isn't in My chords")
        chord.tap()
        app.navigationBars["Toolkit chord"].buttons["Send this chord"].tap()
        XCTAssertTrue(app.navigationBars["Send this chord"].waitForExistence(timeout: Self.uiTimeout))
        XCTAssertTrue(app.staticTexts["Guitar chord"].exists, "it doesn't say what goes")
        XCTAssertTrue(app.buttons["Link"].isSelected, "Link isn't what's lit when it opens")
        keepShot("send-this-chord", of: app)
        app.navigationBars["Send this chord"].buttons["Send…"].tap()
        assertShareSheetOpens(showing: NSPredicate(format: "label CONTAINS %@", "Toolkit chord"), in: app)

        let again = launchApp(extraArguments: [UITestHooks.receiveToolkitArgument, "chord"])
        XCTAssertTrue(again.navigationBars["Add this chord?"].waitForExistence(timeout: 30))
        let here = "You already have this chord in My chords, so there’s nothing to add."
        XCTAssertTrue(again.staticTexts[here].exists, "it offers the same chord again")
        XCTAssertFalse(again.navigationBars["Add this chord?"].buttons["Add"].exists)
        keepShot("chord-already-here", of: again)
    }

    /// It can come up over a song that's playing. Hearing it stops the song first: two at once is neither.
    @MainActor
    func testHearingAChordYouWereSentPausesTheSongUnderIt() {
        let app = launchApp(extraArguments: [UITestHooks.receiveToolkitOnReturnArgument, "chord",
                                             UITestHooks.namingPieceArgument])
        openSeededSong(in: app)
        app.buttons["Play"].firstMatch.tap()
        let pause = app.buttons["Pause"].firstMatch
        XCTAssertTrue(pause.waitForExistence(timeout: Self.uiTimeout), "the song didn't play")
        leaveAndComeBack(to: app)

        let preview = app.navigationBars["Add this chord?"]
        XCTAssertTrue(preview.waitForExistence(timeout: 30), "the chord never arrived")
        XCTAssertTrue(pause.exists, "looking at it is no reason to stop the song")
        app.buttons["Hear"].tap()
        XCTAssertTrue(app.buttons["Play"].firstMatch.waitForExistence(timeout: Self.uiTimeout),
                      "the song plays on under the chord")
        preview.buttons["Cancel"].tap()
        XCTAssertTrue(waitForDisappearance(of: preview), "it didn't close")
        XCTAssertFalse(pause.exists, "the song started again by itself")
    }

    @MainActor
    func testAProgressionIsAddedAndSendsFromItsRow() throws {
        let app = launchApp(extraArguments: [UITestHooks.receiveToolkitArgument, "progression"])
        let preview = app.navigationBars["Add this progression?"]
        XCTAssertTrue(preview.waitForExistence(timeout: 30), "the progression never arrived")
        XCTAssertTrue(app.staticTexts["4 chords in the key of G"].exists)
        XCTAssertTrue(app.buttons["toolkit.sent.hear"].exists, "it can't be heard")
        keepShot("add-this-progression", of: app)
        add(from: preview, saying: "“Toolkit changes” is in My progressions.", in: app)

        try open("My progressions", in: app)
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Toolkit changes")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: Self.uiTimeout), "it isn't in My progressions")
        row.press(forDuration: 1.0)
        let send = app.buttons["Send this progression…"]
        XCTAssertTrue(send.waitForExistence(timeout: Self.uiTimeout), "a row can't be sent")
        send.tap()
        XCTAssertTrue(app.navigationBars["Send this progression"].waitForExistence(timeout: Self.uiTimeout))
        XCTAssertTrue(app.staticTexts["4 chords in the key of G"].exists)
        keepShot("send-this-progression", of: app)
    }

    @MainActor
    func testATabIsAddedAndSendsFromItsMenu() throws {
        let app = launchApp(extraArguments: [UITestHooks.receiveToolkitArgument, "tab"])
        let preview = app.navigationBars["Add this tab?"]
        XCTAssertTrue(preview.waitForExistence(timeout: 30), "the tab never arrived")
        keepShot("add-this-tab", of: app)
        add(from: preview, saying: "“Toolkit riff” is in My tabs.", in: app)

        try open("My tabs", in: app)
        let row = app.cells.containing(NSPredicate(format: "label BEGINSWITH %@", "Toolkit riff")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: Self.uiTimeout), "it isn't in My tabs")
        row.tap()
        let menu = app.buttons["Send or export tab"], send = app.buttons["Send this tab…"]
        XCTAssertTrue(menu.waitForExistence(timeout: Self.uiTimeout), "the tab can't be sent")
        menu.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(send.waitForExistence(timeout: Self.uiTimeout), "the menu has no Send")
        XCTAssertTrue(app.buttons["PDF"].exists, "the exports have gone")
        send.tap()
        XCTAssertTrue(app.navigationBars["Send this tab"].waitForExistence(timeout: Self.uiTimeout))
        keepShot("send-this-tab", of: app)
    }

    // MARK: - Getting there

    @MainActor
    private func add(from preview: XCUIElement, saying words: String, in app: XCUIApplication) {
        preview.buttons["Add"].tap()
        let added = app.alerts["Added"]
        XCTAssertTrue(added.waitForExistence(timeout: Self.uiTimeout), "nothing said it was added")
        XCTAssertTrue(added.staticTexts[words].exists, "it says something else")
        added.buttons["OK"].tap()
        XCTAssertTrue(waitForDisappearance(of: added))
    }

    @MainActor
    private func open(_ shelf: String, in app: XCUIApplication) throws {
        let toolkit = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Toolkit,")).firstMatch
        XCTAssertTrue(toolkit.waitForExistence(timeout: Self.uiTimeout), "no Toolkit on Home")
        XCTAssertTrue(tap(toolkit, until: app.navigationBars["Toolkit"], in: app), "the Toolkit didn't open")
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "\(shelf),")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: Self.uiTimeout), "no \(shelf) row")
        row.tap()
        XCTAssertTrue(app.navigationBars[shelf].waitForExistence(timeout: Self.uiTimeout), "\(shelf) didn't open")
    }

    @MainActor
    private func keepShot(_ name: String, of app: XCUIApplication) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
