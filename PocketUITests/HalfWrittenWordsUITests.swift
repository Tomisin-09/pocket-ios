import XCTest

/// **Words half written are asked about before they go** (ADR 0400), on screens that kept them only by a button of
/// their own and closed on them without a word: a sheet's *Done* and its swipe, a pushed screen's Back, *Practice
/// now*'s Back. And a routine, which doesn't stop to ask and keeps them.
///
/// `UITestCase.leaves` is the shape of each: the way out asks, staying keeps the words, *Leave* goes without them.
final class HalfWrittenWordsUITests: UITestCase {

    private let writing = "What you’ve written won’t be kept."
    private let changes = "Your changes won’t be kept."

    /// *Exercise details* has no Cancel until there's something to cancel, so its bar at rest is as it was.
    @MainActor
    func testExerciseDetailsHasACancelOnceSomethingsChanged() throws {
        let app = launchApp()
        try openExercisesFromHome(in: app)
        let drill = app.cells.containing(.staticText, identifier: "Alternate Picking").firstMatch
        XCTAssertTrue(findByScrolling(drill, in: app), "no seeded exercise")
        let info = app.buttons["Exercise details"], details = app.navigationBars["Exercise details"]
        XCTAssertTrue(tap(drill, until: info, in: app), "the exercise didn't open")
        XCTAssertTrue(tap(info, until: details, in: app), "its details didn't open")
        let cancel = details.buttons["Cancel"]
        // *Share* where links are off, and there's no menu.
        let send = details.buttons
            .matching(NSPredicate(format: "label IN %@", ["Send this exercise", "Share"])).firstMatch
        XCTAssertFalse(cancel.exists, "a Cancel with nothing to cancel")
        XCTAssertTrue(send.exists, "no way to send it")

        type("Half a thought", into: field(holding: "Strict down-up", in: app), app: app)
        XCTAssertTrue(cancel.waitForExistence(timeout: Self.uiTimeout), "no way out but keeping it")
        XCTAssertFalse(send.exists, "it offers to send what isn't kept yet")
        attach(app, named: "Exercise details, with a change to keep")
        swipeDoesNothing(to: details, in: app)
        leaves(by: cancel, losing: changes, in: app)
        XCTAssertTrue(waitForDisappearance(of: details), "Leave didn't close the details")

        // Back in, they're gone, and so is Cancel.
        XCTAssertTrue(tap(info, until: details, in: app))
        XCTAssertFalse(cancel.waitForExistence(timeout: 1))
        XCTAssertFalse(field(holding: "Half a thought", in: app).exists, "Leave kept the change")
        details.buttons["Done"].tap()
        XCTAssertTrue(waitForDisappearance(of: details), "Done asked with nothing changed")
    }

    /// A unit's *Journal*: its Done, and the Back of an entry being changed inside it.
    @MainActor
    func testAJournalAsksBeforeItDropsAnEntry() {
        let app = openTheLoopTrainer()
        let pill = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Journal")).firstMatch
        let journal = app.navigationBars["Journal"]
        XCTAssertTrue(findByScrolling(pill, in: app), "no Journal on the loop trainer")
        XCTAssertTrue(tap(pill, until: journal, in: app), "the Journal didn't open")

        write("Half an entry", in: "What happened?", app: app)
        swipeDoesNothing(to: journal, in: app)
        asks(when: journal.buttons["Done"], losing: writing, in: app)
        stay(in: app)
        app.buttons["Add entry"].tap()
        let entry = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Half an entry")).firstMatch
        XCTAssertTrue(entry.waitForExistence(timeout: Self.uiTimeout), "staying lost the words")

        let editor = app.navigationBars["Edit entry"]
        XCTAssertTrue(tap(entry, until: editor, in: app), "the entry didn't open")
        type(" and more", into: field(holding: "Half an entry", in: app), app: app)
        swipeDoesNothing(to: editor, in: app)       // a page in the sheet, and the swipe is the sheet's
        leaves(by: editor.buttons["Back"], losing: changes, in: app)
        XCTAssertTrue(waitForDisappearance(of: editor), "Leave didn't go back to the Journal")
        XCTAssertTrue(entry.waitForExistence(timeout: Self.uiTimeout))
        XCTAssertFalse(entry.label.contains("and more"), "Leave kept the change")
        journal.buttons["Done"].tap()
        XCTAssertTrue(waitForDisappearance(of: journal), "Done asked with nothing written")
    }

    /// The note under a loop's own screens, on *Active listening*. Improvise is the same field and the same two ways out.
    @MainActor
    func testActiveListeningsDoneAsks() {
        let app = openEditLoop()
        let listen = app.buttons["Active listening on this loop"], listening = app.navigationBars["Active listening"]
        XCTAssertTrue(scrollIntoReach(listen, in: app), "no Active listening in Edit loop")
        XCTAssertTrue(tap(listen, until: listening, in: app), "Active listening didn't open")

        write("It starts on the", in: "What did you hear? (e.g. starts on the b3, descending run)", app: app)
        swipeDoesNothing(to: listening, in: app)
        leaves(by: listening.buttons["Done"], losing: writing, in: app)
        XCTAssertTrue(waitForDisappearance(of: listening), "Leave didn't close it")
    }

    /// *Practice now* opens the loop trainer over the song player, with a Back of its own. The card for a note is up
    /// while the loop plays. Stop with something on it and it stays, to be saved, and to say so.
    @MainActor
    func testTheLoopTrainersBackAsks() {
        let app = openTheLoopTrainer()
        let start = app.buttons["Start training routine"], stop = app.buttons["Stop and reset"]
        let card = "What's working, what's fighting back?"
        start.tap()
        XCTAssertTrue(stop.waitForExistence(timeout: 90), "the loop didn't start")
        XCTAssertTrue(field(named: card, in: app).exists, "no note card while the loop plays")
        stop.tap()
        XCTAssertTrue(start.waitForExistence(timeout: Self.uiTimeout), "it didn't stop")
        XCTAssertTrue(waitForDisappearance(of: field(named: card, in: app)), "an empty card stayed")

        start.tap()
        XCTAssertTrue(stop.waitForExistence(timeout: 90))
        write("The slide is late", in: card, app: app)
        stop.tap()
        XCTAssertTrue(start.waitForExistence(timeout: Self.uiTimeout))
        XCTAssertTrue(field(holding: "The slide is late", in: app).waitForExistence(timeout: Self.uiTimeout),
                      "stopping took the words away")
        let save = app.buttons["Save to Journal"]
        XCTAssertTrue(scrollIntoReach(save, in: app), "no way to save it")
        save.tap()
        let saved = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Saved to Journal")).firstMatch
        XCTAssertTrue(saved.waitForExistence(timeout: Self.uiTimeout), "the card went without saying it was saved")
        write("And the bend", in: card, app: app)
        leaves(by: app.buttons["Back to waveform"], losing: writing, in: app)
        XCTAssertTrue(waitForDisappearance(of: start), "Leave didn't go back to the song")
    }

    /// A routine's block keeps what's written on it. Leaving from its Done screen says a note goes too, and the finish
    /// screen's Done asks.
    @MainActor
    func testARoutineKeepsABlocksNoteAndAsksOnItsOwnScreens() throws {
        let app = launchApp(extraArguments: [UITestHooks.ownPracticeRoutineArgument])
        let done = app.buttons["Done with this block"]
        start("Own practice routine", showing: done, in: app)
        write("Got through one page", in: "What did you get through? What stayed hard?", app: app)
        done.tap()

        write("One more", in: "Jot how it went…", app: app)
        app.buttons["Exit routine"].tap()
        let leaving = app.alerts["Leave this routine?"]
        XCTAssertTrue(leaving.waitForExistence(timeout: Self.uiTimeout), "Exit didn't ask")
        let says = leaving.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", writing)).firstMatch
        XCTAssertTrue(says.exists, "it doesn't say the note goes too")
        attach(app, named: "Leaving a routine with a note half written")
        leaving.buttons["Keep practising"].tap()
        app.buttons["Finish"].tap()

        let finished = app.staticTexts["Session complete"]
        XCTAssertTrue(finished.waitForExistence(timeout: Self.uiTimeout), "no finish screen")
        write("A good one", in: "Anything worth keeping about this session?", app: app)
        leaves(by: app.buttons["Done"], losing: writing, in: app)
        XCTAssertTrue(waitForDisappearance(of: finished), "Leave didn't close the routine")

        // The Journal has the block's note, and its Done screen's, and not the one left behind.
        try returnHome(in: app)
        try openJournalFromHome(in: app)
        XCTAssertTrue(text(holding: "Got through one page", in: app).waitForExistence(timeout: Self.uiTimeout),
                      "the block's note wasn't kept")
        XCTAssertTrue(text(holding: "One more", in: app).exists, "the Done screen's note wasn't kept")
        XCTAssertEqual(texts(holding: "Got through one page", in: app).count, texts(holding: "One more", in: app).count,
                       "the block's note was kept twice, by its Done and as it went")
        XCTAssertFalse(text(holding: "A good one", in: app).exists, "Leave kept the last one")
    }

    /// A sheet over a block is the block's, and went with it when the block ended by itself. With something half written
    /// in it, the routine waits for it.
    @MainActor
    func testARoutineWaitsForAQuickNote() {
        let app = launchApp(extraArguments: [UITestHooks.ownPracticeRoutineArgument])
        let quick = app.navigationBars["Quick note"]
        // The first block plays as soon as the tune-up is answered.
        start("Short run routine", showing: app.buttons["Stop and reset"], in: app)
        XCTAssertTrue(tap(app.buttons["Write a quick journal note"], until: quick, in: app), "no quick note")
        write("Half a thought", in: "What just happened?", app: app)

        // Half a minute, and the drill's over. Its Start is back under the note, or the block's own screen has come.
        let again = app.buttons["Start training routine"], next = app.buttons["Finish"]
        let over = NSPredicate { _, _ in again.exists || next.exists }
        let ended = XCTNSPredicateExpectation(predicate: over, object: nil)
        XCTAssertEqual(XCTWaiter().wait(for: [ended], timeout: 90), .completed, "the drill never ended")
        XCTAssertFalse(next.waitForExistence(timeout: 2), "the routine moved on without it")
        XCTAssertTrue(field(holding: "Half a thought", in: app).exists, "the block took the note with it")
        attach(app, named: "A quick note its block has ended under")
        quick.buttons["Save"].tap()
        XCTAssertTrue(next.waitForExistence(timeout: Self.uiTimeout), "the routine didn't move on once it closed")
    }

    /// *Your own practice*'s instructions wait for the same Done. They used to save themselves as they scrolled out of
    /// sight, and Done then put the old ones back. With text this large they do go out of sight.
    @MainActor
    func testInstructionsOutOfSightAreKeptByDone() throws {
        let app = launchApp(extraArguments: [UITestHooks.ownPracticeRoutineArgument,
                                             "-UIPreferredContentSizeCategoryName",
                                             "UICTContentSizeCategoryAccessibilityXL"])
        try openExercisesFromHome(in: app)
        let block = app.cells.containing(.staticText, identifier: "Own practice test").firstMatch
        XCTAssertTrue(findByScrolling(block, in: app), "the seeded block isn't in the library")
        let options = app.buttons["Block options"], details = app.navigationBars["Exercise details"]
        XCTAssertTrue(tap(block, until: options, in: app), "it didn't open")
        openInstructions(from: options, in: app)

        // Long enough that they leave the screen as the rest is read.
        let pages = (1...9).map { "\nPage \($0)" }.joined()
        type(pages, into: field(holding: "Read two pages", in: app), app: app)
        for _ in 0..<6 { app.swipeUp() }
        let beside = app.switches["I can do this without my instrument"]
        XCTAssertFalse(beside.exists || field(holding: "Page 9", in: app).exists, "still there, so this proves nothing")
        details.buttons["Done"].tap()
        XCTAssertTrue(waitForDisappearance(of: details), "Done didn't close it")
        openInstructions(from: options, in: app)
        XCTAssertTrue(field(holding: "Page 9", in: app).waitForExistence(timeout: Self.uiTimeout),
                      "Done put the old instructions back")
        details.buttons["Done"].tap()
    }

    /// A snag's line in *Name the notes* has a Save of its own. Cancel asks before dropping one, and Done keeps it.
    @MainActor
    func testASnagsLineIsAskedAboutAndKeptByDone() {
        let app = openNameTheNotes()
        let naming = app.navigationBars["Name the notes"], saved = app.buttons["count.saved.name"]
        let chip = app.descendants(matching: .any)["naming.chip.2"], line = app.textFields["naming.snagLineField"]
        writeALine("The stretch", on: chip, in: app)
        asks(when: naming.buttons["Cancel"], losing: changes, in: app)
        stay(in: app)
        XCTAssertEqual(line.value as? String, "The stretch", "staying lost the line")
        naming.buttons["Done"].tap()
        XCTAssertTrue(waitForDisappearance(of: naming), "Done didn't close it")

        XCTAssertTrue(tap(saved, until: naming, in: app), "Name the notes didn't open again")
        chip.tap()
        XCTAssertTrue(app.staticTexts["The stretch"].waitForExistence(timeout: Self.uiTimeout), "Done dropped the line")
        naming.buttons["Cancel"].tap()
    }

    /// Take a note out and every note after it moves down one, so a line being written was left on its neighbour's snag,
    /// or on none. It's kept first, on the note it's about. And an emptied box takes nothing out: only its own Save does.
    @MainActor
    func testASnagsLineStaysWithItsNote() {
        let app = openNameTheNotes()
        let chip = app.descendants(matching: .any)["naming.chip.2"], line = app.textFields["naming.snagLineField"]
        writeALine("The stretch", on: chip, in: app)
        app.buttons["naming.takeOut"].tap()
        XCTAssertTrue(waitForDisappearance(of: line), "it's still being written, on the next note")
        app.buttons["naming.undoCorrection"].tap()
        let kept = app.staticTexts["The stretch"]
        XCTAssertTrue(kept.waitForExistence(timeout: Self.uiTimeout), "the line didn't come back with its note")

        XCTAssertTrue(tap(app.buttons["naming.snagLine"], until: line, in: app), "no Edit line")
        line.tap()
        line.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: "The stretch".count))
        dismissKeyboard(in: app)
        XCTAssertNotEqual(line.value as? String, "The stretch", "the box isn't empty, so this proves nothing")
        app.descendants(matching: .any)["naming.chip.0"].tap()
        XCTAssertTrue(waitForDisappearance(of: line))
        chip.tap()
        XCTAssertTrue(kept.waitForExistence(timeout: Self.uiTimeout), "going on to another note took the line out")
        app.navigationBars["Name the notes"].buttons["Cancel"].tap()
        XCTAssertTrue(waitForDisappearance(of: line), "Cancel asked with nothing to lose")
    }

    /// A session built for you is only being looked over until it's saved, so Back takes it away. Once it's been named,
    /// Back asks. This one is a page in *Song details*, whose swipe would take it as well.
    @MainActor
    func testASessionBuiltForYouAsksOnceItsDescribed() {
        let app = launchApp(extraArguments: [UITestHooks.namingPieceArgument])
        openSeededSong(in: app)
        let heading = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Naming test,")).firstMatch
        let details = app.navigationBars["Song details"], session = app.navigationBars["Naming test practice"]
        XCTAssertTrue(hold(heading, opening: details), "no Song details")
        let build = app.buttons["Build a routine for this song"]
        XCTAssertTrue(scrollIntoReach(build, in: app), "no Build a routine")
        XCTAssertTrue(tap(build, until: session, in: app), "no routine was built")
        session.buttons.firstMatch.tap()
        XCTAssertTrue(details.waitForExistence(timeout: Self.uiTimeout), "Back asked with nothing changed")

        XCTAssertTrue(tap(build, until: session, in: app), "it wasn't built again")
        let about = app.descendants(matching: .any)[UITestHooks.routineDescriptionField].firstMatch
        XCTAssertTrue(about.waitForExistence(timeout: Self.uiTimeout), "no description to write")
        type("For Tuesday", into: about, app: app)
        swipeDoesNothing(to: session, in: app)
        leaves(by: session.buttons["Back"], losing: "This routine won’t be kept.", in: app)
        XCTAssertTrue(details.waitForExistence(timeout: Self.uiTimeout), "Leave didn't go back to the song")
        details.buttons["Done"].tap()
        XCTAssertTrue(waitForDisappearance(of: details), "Done asked with nothing written")
    }
}
