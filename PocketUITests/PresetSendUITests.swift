import XCTest

/// A metronome preset somebody sent (ADR 0415 D3, D5): added and sent on with the plan, played without it. The file is
/// `ReceivedToolkitSeed`'s, 72 in 6/8 with a drone and chords, opened as a tapped file is.
final class PresetSendUITests: UITestCase {

    /// Added once, and the same file opened again has nothing to add.
    @MainActor
    func testOneIsAddedOnceAndSendsOn() {
        let app = launchApp(extraArguments: [UITestHooks.receiveToolkitArgument, "preset"])
        let preview = app.navigationBars["Add this preset?"]
        XCTAssertTrue(preview.waitForExistence(timeout: 30), "the preset never arrived")
        XCTAssertTrue(app.staticTexts["The sender gave their name as Tester. Adding it makes your own copy."].exists)
        XCTAssertNotEqual(preview.buttons["Add"].value as? String, Self.locked, "it's locked on the plan")
        XCTAssertFalse(app.staticTexts[Self.freeToPlay].exists, "it talks about the plan to somebody who has it")
        keepShot("add-this-preset", of: app)
        preview.buttons["Add"].tap()
        let added = app.alerts["Added"]
        XCTAssertTrue(added.waitForExistence(timeout: Self.uiTimeout), "nothing said it was added")
        XCTAssertTrue(added.staticTexts["“Toolkit preset” is in Presets, on the Metronome."].exists)
        added.buttons["OK"].tap()
        XCTAssertTrue(waitForDisappearance(of: added))

        openMetronome(in: app)
        XCTAssertTrue(tap(app.buttons["Presets"], until: app.navigationBars["Presets"], in: app), "no Presets")
        let options = app.buttons["Options for Toolkit preset"], send = app.buttons["Send this preset…"]
        XCTAssertTrue(options.waitForExistence(timeout: Self.uiTimeout), "it isn't in Presets")
        options.tap()
        XCTAssertTrue(send.waitForExistence(timeout: Self.uiTimeout), "a preset can't be sent")
        XCTAssertNotEqual(send.value as? String, Self.locked, "sending is locked on the plan")
        send.tap()
        let sending = app.navigationBars["Send this preset"]
        XCTAssertTrue(sending.waitForExistence(timeout: Self.uiTimeout), "the send screen didn't open")
        XCTAssertTrue(app.staticTexts["72 BPM · 6/8 · drone · chords"].exists, "it doesn't say what goes")
        XCTAssertTrue(app.buttons["Link"].isSelected, "Link isn't what's lit when it opens")
        keepShot("send-this-preset", of: app)
        sending.buttons["Send…"].tap()
        assertShareSheetOpens(showing: NSPredicate(format: "label CONTAINS %@", "Toolkit preset"), in: app)

        let again = launchApp(extraArguments: [UITestHooks.receiveToolkitArgument, "preset"])
        XCTAssertTrue(again.navigationBars["Add this preset?"].waitForExistence(timeout: 30))
        XCTAssertTrue(again.staticTexts["You already have this preset, so there’s nothing to add."].exists)
        XCTAssertFalse(again.navigationBars["Add this preset?"].buttons["Add"].exists)
        keepShot("preset-already-here", of: again)
    }

    /// Without the plan it's played on the metronome and not kept. It asks before it goes over chords that no preset has,
    /// which are the player's to lose either way. Leaves the drone and the chords off, as a new metronome has them.
    @MainActor
    func testWithoutThePlanOnePlaysAndIsntKept() {
        let free = [UITestHooks.planArgument, UITestHooks.planFree]
        var app = launchApp(extraArguments: free + [UITestHooks.receiveToolkitOnReturnArgument, "preset"])
        openMetronome(in: app)
        writeAChordOfTheirOwn(in: app)
        // An iPhone's Metronome covers Home, and what arrives waits for it to close. An iPad's is a page with no way back, and
        // the preset plays on it as it stands.
        if app.buttons["Back"].exists { app.buttons["Back"].tap() }
        leaveAndComeBack(to: app)
        checkTheWallThenPlay(in: app)
        XCTAssertTrue(question(in: app).waitForExistence(timeout: Self.uiTimeout), "it went over the player's chords")
        keepShot("sent-preset-replace-chords", of: app)
        question(in: app).buttons["Cancel"].tap()
        XCTAssertTrue(waitForDisappearance(of: question(in: app)))
        XCTAssertTrue(app.buttons["Start"].exists, "Cancel played it")
        XCTAssertNotEqual(app.buttons["Presets"].value as? String, "72 beats per minute", "Cancel loaded it")
        app.terminate()

        app = launchApp(extraArguments: free + [UITestHooks.receiveToolkitArgument, "preset"])
        checkTheWallThenPlay(in: app)
        XCTAssertTrue(question(in: app).waitForExistence(timeout: Self.uiTimeout), "Cancel didn't keep the chords")
        question(in: app).buttons["Replace"].tap()
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: Self.uiTimeout), "it doesn't play")
        XCTAssertTrue(app.otherElements["Chord card"].waitForExistence(timeout: Self.uiTimeout), "no chord card")
        XCTAssertEqual(app.buttons["Presets"].value as? String, "72 beats per minute")
        for part in ["Drone", "Chords"] {
            XCTAssertTrue(waitForValue("On", on: app.switches[part]), "\(part) isn't on")
        }
        keepShot("sent-preset-playing", of: app)

        stopAndTurnTheBandOff(in: app)
        XCTAssertTrue(tap(app.buttons["Presets"], until: app.navigationBars["Presets"], in: app), "no Presets")
        XCTAssertFalse(app.buttons["Options for Toolkit preset"].waitForExistence(timeout: 1), "it was kept")
    }

    /// With no chords to lose there's nothing to ask, and it starts as the Metronome opens. The first time puts its own bars
    /// there, whatever was on the metronome, so the second has none to ask about.
    @MainActor
    func testWithNothingToAskOneJustPlays() {
        let sent = [UITestHooks.planArgument, UITestHooks.planFree, UITestHooks.receiveToolkitArgument, "preset"]
        for time in 1...2 {
            let app = launchApp(extraArguments: sent)
            let play = app.buttons["Play it"]
            XCTAssertTrue(play.waitForExistence(timeout: 30), "the preset never arrived")
            play.tap()
            if question(in: app).waitForExistence(timeout: 3) {
                XCTAssertEqual(time, 1, "it asked about its own chords")
                question(in: app).buttons["Replace"].tap()
            }
            XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: Self.uiTimeout), "it never started")
            stopAndTurnTheBandOff(in: app)
            app.terminate()
        }
    }

    // MARK: - Getting there

    /// As a new metronome has them.
    @MainActor
    private func stopAndTurnTheBandOff(in app: XCUIApplication) {
        XCTAssertTrue(tap(app.buttons["Stop and reset"], until: app.buttons["Start"], in: app), "Stop didn't stop")
        for part in ["Drone", "Chords"] {
            XCTAssertTrue(scrollIntoView(app.switches[part], in: app))
            app.switches[part].tap()
            XCTAssertTrue(waitForValue("Off", on: app.switches[part]), "\(part) stayed on")
        }
    }

    /// **Add** is locked and meets the wall, and *Not now* leaves the preview as it was. Then *Play it*.
    @MainActor
    private func checkTheWallThenPlay(in app: XCUIApplication) {
        let preview = app.navigationBars["Add this preset?"]
        XCTAssertTrue(preview.waitForExistence(timeout: 30), "the preset never arrived")
        XCTAssertTrue(app.staticTexts[Self.freeToPlay].exists, "it doesn't say what's free")
        XCTAssertEqual(preview.buttons["Add"].value as? String, Self.locked, "Add draws no lock")
        keepShot("add-this-preset-without-the-plan", of: app)
        preview.buttons["Add"].tap()
        let wall = app.staticTexts[UITestHooks.planWallHeadline]
        XCTAssertTrue(wall.waitForExistence(timeout: Self.uiTimeout), "it was kept without the plan")
        XCTAssertEqual(wall.label, "Metronome presets are part of the plan.")
        app.buttons["Not now"].tap()
        XCTAssertTrue(waitForDisappearance(of: wall))
        XCTAssertFalse(app.alerts["Added"].exists, "Not now added it")
        app.buttons["Play it"].tap()
        XCTAssertTrue(waitForDisappearance(of: preview), "the preview stayed up")
    }

    @MainActor
    private func question(in app: XCUIApplication) -> XCUIElement { app.alerts["Replace your chords?"] }

    @MainActor
    private func openMetronome(in app: XCUIApplication) {
        let card = app.buttons["Metronome, standalone click and tempo trainer"]
        XCTAssertTrue(card.waitForExistence(timeout: Self.uiTimeout), "no Metronome tile on Home")
        XCTAssertTrue(tap(card, until: app.buttons["Start"], in: app), "the metronome didn't open")
    }

    /// Gm7 in the first bar, whatever an earlier run left there.
    @MainActor
    private func writeAChordOfTheirOwn(in app: XCUIApplication) {
        let tile = app.buttons["Chords settings"]
        let bar = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Bar 1, '")).firstMatch
        XCTAssertTrue(scrollIntoView(tile, in: app), "no Chords tile")
        XCTAssertTrue(tap(tile, until: bar, in: app), "the Chords page didn't open")
        XCTAssertTrue(tap(bar, until: app.buttons["Root G"], in: app), "no picker")
        app.buttons["Root G"].tap()
        app.buttons["Minor 7"].tap()
        XCTAssertTrue(app.buttons["Bar 1, Gm7"].waitForExistence(timeout: Self.uiTimeout), "the bar kept its chord")
        app.buttons["chordsPickerDone"].tap()
        app.navigationBars["The band"].buttons["Done"].tap()
        XCTAssertTrue(waitForDisappearance(of: app.navigationBars["The band"]))
    }

    private static let locked = "Needs the plan"
    private static let freeToPlay = "Playing it is free. Keeping it comes with the plan."

    @MainActor
    private func waitForValue(_ value: String, on element: XCUIElement) -> Bool {
        let settled = expectation(for: NSPredicate(format: "value == %@", value), evaluatedWith: element)
        return XCTWaiter().wait(for: [settled], timeout: Self.uiTimeout) == .completed
    }

    @MainActor
    private func keepShot(_ name: String, of app: XCUIApplication) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
