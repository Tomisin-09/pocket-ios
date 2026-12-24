import XCTest

/// The two controls ADR 0209 adds to the Exercises library, both of which are **wiring** — the kind
/// of thing a green unit suite says nothing about.
///
/// `ReceivedExerciseTests` covers what the file carries and what lands; neither can tell you whether
/// the share control is on the sheet's toolbar or whether the receive row survived being put inside a
/// menu that used to hide itself. Those are the two ways this feature can be built correctly and
/// still be unreachable.
final class ExerciseShareUITests: UITestCase {

    /// The share control is on the drill's read-only detail sheet (D3), reached the way a player
    /// reaches it: hold the row, then **Details**.
    @MainActor
    func testADrillsDetailSheetOffersToShareIt() throws {
        let app = launchApp()
        let bar = try openDetails(in: app)
        XCTAssertEqual(app.textFields["Exercise name"].value as? String, "Alternate Picking",
                       "the name row doesn't hold the drill's name")

        // `ShareLink` exposes itself as a button labelled Share; the glyph is what is drawn, and the
        // label is the system's, which is why this asks the toolbar for it rather than for an icon.
        let share = bar.buttons["Share"]
        XCTAssertTrue(share.waitForExistence(timeout: Self.uiTimeout),
                      "the detail sheet's toolbar carries no share control")
    }

    /// Where links are on the control is a menu (ADR 0392), and *Send a link* has to open the share sheet from inside
    /// it, over a sheet: nothing else in the app presents one from there.
    @MainActor
    func testAnExerciseGoesAsALink() throws {
        let app = launchApp(extraArguments: [UITestHooks.practiceLinksArgument])
        let bar = try openDetails(in: app)
        let send = bar.buttons["Send this exercise"]
        XCTAssertTrue(send.waitForExistence(timeout: Self.uiTimeout), "there's no Send this exercise")
        // By coordinate: iOS 18 says a toolbar's menu can't be tapped, as the other test here explains.
        send.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        let link = app.buttons["Send a link"]
        XCTAssertTrue(link.waitForExistence(timeout: Self.uiTimeout), "the menu offers no link")
        XCTAssertTrue(app.buttons["Send a file"].exists, "the menu offers no file")
        link.tap()
        assertShareSheetOpens(showing: NSPredicate(format: "label CONTAINS %@", "Alternate Picking"), in: app)
    }

    /// Holds *Alternate Picking* in the library and opens its **Details**.
    @MainActor
    private func openDetails(in app: XCUIApplication) throws -> XCUIElement {
        try openExercisesLibrary(in: app)

        // "Alternate Picking" is in `PracticePresets.firstRunSlugs`, so a clean install has it, and it
        // collides with no section header — the same row `RowUndoUITests` leans on, for that reason.
        // Swiped to, not waited for: the library is grouped, and a row below the fold doesn't exist to
        // XCUI until it's on screen, so drills other runs left in an earlier group hid this one.
        let drill = app.cells.containing(.staticText, identifier: "Alternate Picking").firstMatch
        for _ in 0..<8 where !(drill.exists && drill.isHittable) { app.swipeUp() }
        XCTAssertTrue(drill.exists, "no seeded exercise to open")
        XCTAssertTrue(scrollIntoView(drill, in: app), "the seeded drill was not reachable")

        drill.press(forDuration: 1.0)
        let details = app.buttons["Details"]
        XCTAssertTrue(details.waitForExistence(timeout: Self.uiTimeout), "the row menu offered no Details")
        details.tap()

        // The sheet's own gate first, so a failure below reads as "no share control" rather than
        // "the sheet never opened" — the two are indistinguishable from a bare button query.
        // The bar says *Exercise details* and the drill's name is in the name row (ADR 0339 D1, D2).
        let bar = app.navigationBars["Exercise details"]
        XCTAssertTrue(bar.waitForExistence(timeout: Self.uiTimeout), "the detail sheet did not open")
        return bar
    }

    /// *Receive an exercise…* lives in the options menu, and the menu is now unconditional (D4). The
    /// assertion that matters is the second one: it used to be wrapped in `if !presentExercises
    /// .isEmpty`, which would have hidden this row at exactly the moment it is most wanted.
    @MainActor
    func testTheExercisesLibraryOffersToReceiveOne() throws {
        let app = launchApp()
        try openExercisesLibrary(in: app)

        // **Scoped to the nav bar, then tapped by coordinate.** Two CI rounds went into this line,
        // and both failed on the *tap*, never on finding the control:
        //
        // 1. `app.buttons["List options"].tap()` — `tap()` asks the accessibility layer to scroll the
        //    element into view first, and a nav-bar button has nothing to scroll, so it failed with
        //    `kAXErrorCannotComplete performing AXAction kAXScrollToVisibleAction`.
        // 2. Waiting for `isHittable` — never satisfied on CI within the timeout, though the control
        //    exists and reports a sane nav-bar frame (x 304.7, w 42 on a 402pt-wide iPhone 16 Pro,
        //    which is exactly where the second trailing item belongs).
        //
        // Both are consistent with the label sitting on a SwiftUI `Menu` wrapper whose hit-testing
        // resolves elsewhere on iOS 18 — CI is Xcode 16.4 / iOS 18, local is iOS 26, and this passes
        // locally either way. A coordinate tap goes to the middle of the frame the element itself
        // reports and skips the hittability question.
        //
        // **That is not papering over a bug, and the next assertion is why.** If the control really
        // were covered or dead, this tap lands on whatever covers it, no menu opens, and the check
        // below fails — so a genuine defect still turns this test red. The coordinate tap can only
        // rescue the case where the control works and the accessibility layer misreports it.
        let options = app.navigationBars.buttons["List options"]
        XCTAssertTrue(options.waitForExistence(timeout: Self.uiTimeout), "no options control on Exercises")
        options.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()

        XCTAssertTrue(app.buttons["Receive an exercise…"].waitForExistence(timeout: Self.uiTimeout),
                      "the options menu offers no way to receive a shared drill")
    }

    @MainActor
    private func openExercisesLibrary(in app: XCUIApplication) throws {
        let practiceCard = app.buttons["Practice, your exercises and training runs"]
        XCTAssertTrue(practiceCard.waitForExistence(timeout: Self.uiTimeout), "Practice card missing")
        XCTAssertTrue(scrollIntoView(practiceCard, in: app), "Practice card not reachable by scrolling")
        practiceCard.tap()

        XCTAssertTrue(app.navigationBars["Practice"].waitForExistence(timeout: Self.uiTimeout),
                      "Practice hub did not open from Home")
        openPracticeLibrary("Exercises", in: app)
    }
}
