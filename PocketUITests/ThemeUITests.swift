import XCTest

/// **Choosing a moon theme** (ADR 0311 D7, ADR 0312 D1), driven: Settings ▸ Appearance's Theme row
/// opens the Theme screen, a tap applies a card at once with no Save, and the row then says the new
/// theme. Without the plan, Blood Moon still applies and any other card opens the wall. The App Icon
/// row beside it does the same for the icon on its own (ADR 0314).
///
/// The colours themselves are `MoonThemeTests`' and `BrandColorContrastTests`' job; green tests can't
/// see a colour that reads wrong, which is what the phone pass is for. This guards the wiring.
final class ThemeUITests: UITestCase {

    @MainActor
    func testATapAppliesATheme() {
        let app = launchApp()
        let themeRow = openAppearance(in: app)
        XCTAssertTrue(themeRow.label.contains("Blood Moon") || (themeRow.value as? String) == "Blood Moon",
                      "a fresh launch isn't on Blood Moon: \(themeRow.label)")

        XCTAssertTrue(tap(themeRow, until: app.navigationBars["Theme"], in: app), "the Theme screen didn't open")
        let harvest = app.buttons[UITestHooks.themeCard("harvest")]
        XCTAssertTrue(harvest.waitForExistence(timeout: Self.uiTimeout))
        harvest.tap()
        XCTAssertTrue(harvest.isSelected, "Harvest Moon wasn't marked as the theme after the tap")
        XCTAssertFalse(app.buttons[UITestHooks.themeCard("blood")].isSelected, "Blood Moon stayed selected too")

        app.navigationBars["Theme"].buttons.firstMatch.tap()
        let row = app.descendants(matching: .any)[UITestHooks.themeRow]
        XCTAssertTrue(row.waitForExistence(timeout: Self.uiTimeout))
        XCTAssertTrue(row.label.contains("Harvest Moon") || (row.value as? String)?.contains("Harvest Moon") == true,
                      "the Theme row doesn't say the theme it applied: \(row.label)")
    }

    @MainActor
    func testWithoutThePlanAThemeOpensTheWall() {
        let app = launchApp(extraArguments: [UITestHooks.planArgument, UITestHooks.planFree])
        let themeRow = openAppearance(in: app)
        XCTAssertTrue(tap(themeRow, until: app.navigationBars["Theme"], in: app), "the Theme screen didn't open")

        // Locked, not hidden: the screen is open, the cards are drawn, and a theme says it needs the plan.
        let cold = app.buttons[UITestHooks.themeCard("cold")]
        XCTAssertTrue(cold.waitForExistence(timeout: Self.uiTimeout))
        XCTAssertEqual(cold.value as? String, "Needs the plan", "Cold Moon drew no lock without the plan")
        let blood = app.buttons[UITestHooks.themeCard("blood")]
        XCTAssertNotEqual(blood.value as? String, "Needs the plan", "Blood Moon drew a lock")

        let wall = app.staticTexts[UITestHooks.planWallHeadline]
        XCTAssertTrue(tap(cold, until: wall, in: app), "Cold Moon applied without the plan")
        XCTAssertTrue(closeTheWall(in: app, back: cold), "Not now didn't close the wall")
        XCTAssertTrue(blood.waitForExistence(timeout: Self.uiTimeout))
        XCTAssertTrue(blood.isSelected, "closing the wall left a theme other than Blood Moon applied")
    }

    /// **An icon on its own** (ADR 0314): the App Icon row says *Matches theme* until a moon is picked,
    /// a tap keeps that moon's icon at once, and the theme stays where it was. (The icon itself isn't
    /// set under the UI tests, where iOS's alert would sit over the next tap: this guards the choice.)
    @MainActor
    func testAnIconOnItsOwnLeavesTheTheme() {
        let app = launchApp()
        let themeRow = openAppearance(in: app)
        let iconRow = app.descendants(matching: .any)[UITestHooks.appIconRow]
        XCTAssertTrue(iconRow.waitForExistence(timeout: Self.uiTimeout), "no App Icon row on Appearance")
        XCTAssertTrue(says(iconRow, "Matches theme"), "a fresh launch's icon doesn't match the theme: \(iconRow.label)")

        XCTAssertTrue(tap(iconRow, until: app.navigationBars["App Icon"], in: app), "the App Icon screen didn't open")
        let matching = app.buttons[UITestHooks.appIconOption("matchesTheme")]
        XCTAssertTrue(matching.waitForExistence(timeout: Self.uiTimeout))
        XCTAssertTrue(matching.isSelected, "Matches theme wasn't marked as the choice")
        let pink = app.buttons[UITestHooks.appIconOption("pink")]
        XCTAssertTrue(pink.waitForExistence(timeout: Self.uiTimeout))
        pink.tap()
        XCTAssertTrue(pink.isSelected, "Pink Moon wasn't marked as the icon after the tap")
        XCTAssertFalse(matching.isSelected, "Matches theme stayed selected too")

        app.navigationBars["App Icon"].buttons.firstMatch.tap()
        XCTAssertTrue(iconRow.waitForExistence(timeout: Self.uiTimeout))
        XCTAssertTrue(says(iconRow, "Pink Moon"), "the App Icon row doesn't say the icon kept: \(iconRow.label)")
        XCTAssertTrue(says(themeRow, "Blood Moon"), "keeping an icon changed the theme: \(themeRow.label)")
    }

    /// Without the plan, Blood Moon's icon and *Matches theme* are free and another moon's icon opens
    /// the wall, which leaves the choice as it was when closed (ADR 0314 D3).
    @MainActor
    func testWithoutThePlanAMoonIconOpensTheWall() {
        let app = launchApp(extraArguments: [UITestHooks.planArgument, UITestHooks.planFree])
        _ = openAppearance(in: app)
        let iconRow = app.descendants(matching: .any)[UITestHooks.appIconRow]
        XCTAssertTrue(tap(iconRow, until: app.navigationBars["App Icon"], in: app), "the App Icon screen didn't open")

        let cold = app.buttons[UITestHooks.appIconOption("cold")]
        XCTAssertTrue(cold.waitForExistence(timeout: Self.uiTimeout))
        XCTAssertEqual(cold.value as? String, "Needs the plan", "Cold Moon's icon drew no lock without the plan")
        let blood = app.buttons[UITestHooks.appIconOption("blood")]
        XCTAssertNotEqual(blood.value as? String, "Needs the plan", "Blood Moon's icon drew a lock")

        let wall = app.staticTexts[UITestHooks.planWallHeadline]
        XCTAssertTrue(tap(cold, until: wall, in: app), "Cold Moon's icon was kept without the plan")
        XCTAssertTrue(closeTheWall(in: app, back: cold), "Not now didn't close the wall")
        let matching = app.buttons[UITestHooks.appIconOption("matchesTheme")]
        XCTAssertTrue(matching.waitForExistence(timeout: Self.uiTimeout))
        XCTAssertTrue(matching.isSelected, "closing the wall left another icon chosen")
        XCTAssertFalse(cold.isSelected)

        // Blood Moon's own icon needs nothing.
        blood.tap()
        XCTAssertTrue(blood.isSelected, "Blood Moon's icon couldn't be kept without the plan")
    }

    /// Whether a row says `text`, in its label or its value (a `LabeledContent` row can carry either).
    @MainActor
    private func says(_ row: XCUIElement, _ text: String) -> Bool {
        row.label.contains(text) || (row.value as? String)?.contains(text) == true
    }

    /// Close the plan wall with *Not now*, and wait for `tapped`, the moon that opened it, to take a tap again.
    /// One tap can be lost: on CI it landed as the wall's prices failed to load, the button dimmed, the wall
    /// stayed up, and the next tap, on the screen under it, found no point to hit. So a wall still up gets a
    /// second tap. The wait is for the moon to be hittable rather than for the wall to be gone, since a
    /// lookup that fails on a loaded runner reads as gone, never as hittable.
    @MainActor
    private func closeTheWall(in app: XCUIApplication, back tapped: XCUIElement) -> Bool {
        let notNow = app.buttons["Not now"]
        for _ in 0..<2 {
            if notNow.exists { notNow.tap() }
            let back = expectation(for: NSPredicate(format: "isHittable == true"), evaluatedWith: tapped)
            if XCTWaiter().wait(for: [back], timeout: Self.uiTimeout) == .completed { return true }
        }
        return false
    }

    /// Home → Settings → Appearance, returning the Theme row.
    @MainActor
    private func openAppearance(in app: XCUIApplication) -> XCUIElement {
        let gear = app.buttons["Settings"].firstMatch
        XCTAssertTrue(gear.waitForExistence(timeout: Self.uiTimeout), "Settings gear missing on Home")
        gear.tap()
        let appearance = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", "Appearance")).firstMatch
        XCTAssertTrue(tap(appearance, until: app.navigationBars["Appearance"], in: app), "Appearance didn't open")
        let row = app.descendants(matching: .any)[UITestHooks.themeRow]
        XCTAssertTrue(row.waitForExistence(timeout: Self.uiTimeout), "no Theme row on Appearance")
        return row
    }
}
