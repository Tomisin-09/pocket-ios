import XCTest

/// **Apple's own accessibility audit**, over the screens a player is on most (ADR 0440 D8): anything to touch that's too small to
/// land on, anything drawn that VoiceOver can't reach, and anything it reaches with no name or the wrong one.
///
/// Three of the audit's checks are left out. *Contrast* reads the pixels, and calls a word faint for what's behind its edge:
/// `ThemeContrastTests` works the colours out instead. *Text clipped* and *Dynamic Type* know only the size the simulator is set to,
/// and change it: the drawn rows in `LargeText…Tests` cover every size.
final class AccessibilityAuditUITests: UITestCase {

    @MainActor
    func testHomeAndSettings() throws {
        let app = launchApp()
        try audit(app, "Home")
        XCTAssertTrue(tap(app.buttons["Settings"].firstMatch, until: app.navigationBars["Settings"], in: app),
                      "Settings didn't open")
        try audit(app, "Settings")
    }

    @MainActor
    func testTheLibraryAndASong() throws {
        let app = launchApp(extraArguments: ["-seedNamingPiece"])
        let library = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Song library,")).firstMatch
        XCTAssertTrue(tap(library, until: app.navigationBars["Library"], in: app), "the library didn't open")
        try audit(app, "the library")
        let song = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Naming test")).firstMatch
        XCTAssertTrue(findByScrolling(song, in: app), "the seeded song isn't in the library")
        _ = tap(song, until: app.buttons["Back to library"], in: app)
        XCTAssertTrue(songPlayerIsReady(in: app), "the song player never opened")
        try audit(app, "the song player")
    }

    @MainActor
    func testPracticeAndAnExercise() throws {
        let app = launchApp()
        let card = app.buttons["Practice, your exercises and training runs"]
        XCTAssertTrue(scrollIntoView(card, in: app), "the Practice card isn't in reach")
        XCTAssertTrue(tap(card, until: app.navigationBars["Practice"], in: app), "Practice didn't open")
        try audit(app, "Practice")
        openPracticeLibrary("Exercises", in: app)
        try audit(app, "Exercises")
    }

    @MainActor
    func testTheMetronome() throws {
        let app = launchApp()
        let card = app.buttons["Metronome, standalone click and tempo trainer"]
        XCTAssertTrue(scrollIntoView(card, in: app), "the Metronome card isn't in reach")
        XCTAssertTrue(tap(card, until: app.buttons["Start"], in: app), "the metronome didn't open")
        try audit(app, "the metronome")
    }

    @MainActor
    func testTheJournal() throws {
        let app = launchApp()
        try openJournal(in: app)
        XCTAssertTrue(app.buttons["Journal options"].waitForExistence(timeout: Self.uiTimeout),
                      "the Journal didn't open")
        try audit(app, "the Journal")
    }

    @MainActor
    func testThePuzzlesAndARound() throws {
        let app = launchApp()
        openQuizzes(app)
        try audit(app, "the Puzzles")
        startRound(app)
        try audit(app, "a round")
    }

    // MARK: - The audit

    /// What iOS finds on the screen in front, all of it in one failure. Everything here is for the whole app, so a screen with something
    /// of its own to excuse says so at its own call.
    @MainActor
    private func audit(_ app: XCUIApplication, _ screen: String,
                       file: StaticString = #filePath, line: UInt = #line) throws {
        var found: [String] = []
        try app.performAccessibilityAudit(for: [.hitRegion, .sufficientElementDescription, .trait]) { issue in
            // With nothing to point at there's nothing to mend: iOS says it of its own bars and of a keyboard's row of suggestions.
            guard let element = issue.element, element.exists else { return true }
            // Words in a row that opens a menu when it's held: it's the row that's touched.
            if issue.auditType == .hitRegion, element.elementType == .staticText { return true }
            found.append("\(issue.compactDescription): “\(element.label)”, \(element.identifier), \(element.frame)")
            return true
        }
        XCTAssertEqual(found, [], "iOS's audit of \(screen)", file: file, line: line)
    }
}
