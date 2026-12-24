import XCTest

/// The ways in, and the typing, for `HalfWrittenWordsUITests`. In a file of their own for its length.
extension HalfWrittenWordsUITests {

    /// The seeded song's *Verse riff* ▸ *Active listening* ▸ its saved piece.
    @MainActor
    func openNameTheNotes() -> XCUIApplication {
        let app = openEditLoop()
        let listen = app.buttons["Active listening on this loop"], saved = app.buttons["count.saved.name"]
        XCTAssertTrue(scrollIntoReach(listen, in: app), "no Active listening in Edit loop")
        XCTAssertTrue(tap(listen, until: app.navigationBars["Active listening"], in: app))
        XCTAssertTrue(findByScrolling(saved, in: app), "no saved piece on the loop")
        XCTAssertTrue(tap(saved, until: app.navigationBars["Name the notes"], in: app), "Name the notes didn't open")
        return app
    }

    /// Holds the note to snag it, and leaves a line half written on the snag.
    @MainActor
    func writeALine(_ words: String, on chip: XCUIElement, in app: XCUIApplication) {
        XCTAssertTrue(chip.waitForExistence(timeout: Self.uiTimeout))
        chip.press(forDuration: 1.0)
        let add = app.buttons["naming.snagLine"], line = app.textFields["naming.snagLineField"]
        XCTAssertTrue(tap(add, until: line, in: app), "holding the note made no snag to write on")
        line.tap()
        line.typeText(words)
        dismissKeyboard(in: app)
    }

    /// The seeded song ▸ hold *Verse riff*.
    @MainActor
    func openEditLoop() -> XCUIApplication {
        let app = launchApp(extraArguments: [UITestHooks.namingPieceArgument])
        openSeededSong(in: app)
        let loop = app.buttons["Play Verse riff"]
        XCTAssertTrue(loop.waitForExistence(timeout: Self.uiTimeout), "no Verse riff row")
        XCTAssertTrue(hold(loop, opening: app.navigationBars["Edit loop"]), "holding the loop didn't open Edit loop")
        return app
    }

    /// Then *Practice now*, and wait for its Start: it's greyed out until the loop has loaded, and a tap then is lost.
    @MainActor
    func openTheLoopTrainer() -> XCUIApplication {
        let app = openEditLoop()
        let practise = app.buttons["Practice this loop now"], start = app.buttons["Start training routine"]
        XCTAssertTrue(scrollIntoReach(practise, in: app), "no Practice now in Edit loop")
        XCTAssertTrue(tap(practise, until: start, in: app), "the trainer didn't open")
        let loaded = expectation(for: NSPredicate(format: "isEnabled == true"), evaluatedWith: start)
        XCTAssertEqual(XCTWaiter().wait(for: [loaded], timeout: 90), .completed, "the loop never loaded")
        return app
    }

    /// Practice ▸ Routines ▸ the routine ▸ Start, past the tune-up it offers first (ADR 0195), to its block.
    @MainActor
    func start(_ routine: String, showing block: XCUIElement, in app: XCUIApplication) {
        let practice = app.buttons["Practice, your exercises and training runs"]
        XCTAssertTrue(practice.waitForExistence(timeout: Self.uiTimeout), "no Practice card on Home")
        XCTAssertTrue(tap(practice, until: app.navigationBars["Practice"], in: app), "Practice never opened")
        openPracticeLibrary("Routines", in: app)
        let row = app.cells.containing(.staticText, identifier: routine).firstMatch
        XCTAssertTrue(findByScrolling(row, in: app), "\(routine) isn't in the library")
        let start = app.buttons["Start routine"]
        XCTAssertTrue(tap(row, until: start, in: app), "\(routine) didn't open")
        start.tap()
        let notNow = app.buttons["Not now"]
        if notNow.waitForExistence(timeout: Self.uiTimeout) { notNow.tap() }
        XCTAssertTrue(block.waitForExistence(timeout: Self.uiTimeout), "\(routine) didn't start")
    }

    /// The ⋯ menu, by coordinate: iOS 18 finds a menu on a bar and never calls it hittable.
    @MainActor
    func openInstructions(from options: XCUIElement, in app: XCUIApplication) {
        let edit = app.buttons["Edit instructions"], details = app.navigationBars["Exercise details"]
        XCTAssertTrue(options.waitForExistence(timeout: Self.uiTimeout), "no ⋯ on the block")
        options.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(edit.waitForExistence(timeout: Self.uiTimeout), "no Edit instructions")
        edit.tap()
        XCTAssertTrue(details.waitForExistence(timeout: Self.uiTimeout), "its details didn't open")
    }

    /// Types into an empty field, found by what it asks for. One with something in it no longer says.
    @MainActor
    func write(_ words: String, in name: String, app: XCUIApplication) {
        XCTAssertTrue(field(named: name, in: app).waitForExistence(timeout: Self.uiTimeout), "no \(name)")
        type(words, into: field(named: name, in: app), app: app)
    }

    /// Types into `field`, and puts the keyboard away.
    @MainActor
    func type(_ words: String, into field: XCUIElement, app: XCUIApplication) {
        XCTAssertTrue(scrollIntoView(field, in: app), "the field isn't in reach")
        field.tap()
        field.typeText(words)
        dismissKeyboard(in: app)
        XCTAssertTrue(waitForDisappearance(of: app.keyboards.firstMatch), "the keyboard stayed up")
    }

    /// A field that grows is a text field on iOS 26 and a text view before it.
    @MainActor
    func field(named name: String, in app: XCUIApplication) -> XCUIElement {
        let line = app.textFields[name]
        return line.waitForExistence(timeout: 3) ? line : app.textViews[name]
    }

    @MainActor
    func field(holding words: String, in app: XCUIApplication) -> XCUIElement {
        let holding = NSPredicate(format: "value CONTAINS %@", words)
        let line = app.textFields.matching(holding).firstMatch
        return line.exists ? line : app.textViews.matching(holding).firstMatch
    }

    @MainActor
    func text(holding words: String, in app: XCUIApplication) -> XCUIElement {
        texts(holding: words, in: app).firstMatch
    }

    @MainActor
    func texts(holding words: String, in app: XCUIApplication) -> XCUIElementQuery {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", words))
    }

    @MainActor
    func attach(_ app: XCUIApplication, named name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
