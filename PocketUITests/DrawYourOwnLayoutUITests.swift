import XCTest

/// ADR 0337: Draw your own opens with the neck you tap on screen and the row it fills straight under it, its
/// guide's key and scale are picked on one sheet and kept for the next drawing, ↶ ↷ are bordered buttons a
/// thumb can hit, and *Into it*, *Bend* and *Vibrato* sit under the row, behind *Techniques* (ADR 0340), shut
/// but open in a Legato drill. Nothing is created: the form is left unsaved.
final class DrawYourOwnLayoutUITests: UITestCase {
    /// The neck first (D1) and the row under it (D5): its low E string, the bottom row of the board, is on
    /// screen before any scroll, the row's **+** comes straight after it, and the line under the row says what
    /// a tap will do. Then the guide (D2): a key and a scale picked on the sheet, and the pill on the neck's
    /// row says both. The sheet hangs off a row of the form, which is what iOS 18 has lost writes from before,
    /// so this is also the check that the picks reach the editor there. Then the guide is kept (D6), and a
    /// note placed lights ↶ (D3) and the marks under the row (D5), behind *Techniques* (ADR 0340).
    @MainActor
    func testTheNeckIsUpFirstAndTheGuideIsPickedOnOneSheet() {
        let app = launchApp()
        openNewExerciseSheet(in: app)
        openDrawYourOwn(in: app)

        let guide = app.buttons["drill.guide"]
        XCTAssertTrue(guide.waitForExistence(timeout: Self.uiTimeout), "Draw your own has no Guide pill")
        let lowString = lowEString(in: app)
        checkTheRowIsStraightUnderTheNeck(lowString, in: app)
        XCTAssertTrue(guide.isHittable, "the Guide pill isn't on screen as Draw your own opens")
        attach(app, named: "Draw your own, as it opens")
        XCTAssertEqual(guide.value as? String, "Off", "the guide didn't open off")

        guide.tap()
        let keyA = app.buttons["guide.key.9"]
        XCTAssertTrue(keyA.waitForExistence(timeout: Self.uiTimeout), "the guide's sheet has no key A")
        keyA.tap()
        let pentatonic = app.buttons["Minor Pentatonic"].firstMatch
        XCTAssertTrue(pentatonic.waitForExistence(timeout: Self.uiTimeout),
                      "the guide's sheet has no Minor Pentatonic")
        pentatonic.tap()
        attach(app, named: "The guide's sheet, A and Minor Pentatonic picked")
        app.buttons["guide.done"].tap()

        XCTAssertTrue(waitForValue("A Minor Pentatonic", of: guide),
                      "the pill says “\(guide.value as? String ?? "")”, not the key and scale picked")
        attach(app, named: "Draw your own, guide on")

        checkTheLongestGuideFitsBesideNames(guide, in: app)
        checkTheGuideIsKeptForTheNextDrawing(in: app)
        checkANotePlacedLightsUndoAndTheMarks(in: app)
    }

    /// In a Legato drill *Techniques* opens open, since its joins are what the drill is for (ADR 0340): *Into
    /// it* is under the row with no tap, where a Scales drill shows only the shut row.
    @MainActor
    func testTechniquesAreOpenInALegatoDrill() {
        let app = launchApp()
        openNewExerciseSheet(in: app)
        openDrawYourOwn(in: app, template: "legato")

        let techniques = app.buttons["drill.techniques"]
        XCTAssertTrue(scrollDown(to: techniques, in: app), "Techniques isn't reachable by scrolling")
        let intoIt = app.staticTexts["Into it"]
        XCTAssertTrue(scrollDown(to: intoIt, in: app, clearOfTheFoot: true),
                      "Into it isn't shown under Techniques in a Legato drill")
        XCTAssertGreaterThan(intoIt.frame.minY, techniques.frame.maxY, "Into it isn't under Techniques")
        attach(app, named: "Draw your own in a Legato drill, Techniques open")
    }

    // MARK: - Steps

    /// The shortest screen the app runs on: iPhone SE (2nd and 3rd generation), iOS 17.
    private static let smallestPhoneHeight: CGFloat = 667

    /// The furthest the row's **+** can start below the neck's bottom string: the fret numbers, the space
    /// between two rows of the form, and the row's own header. The marks between them put it near 300.
    private static let rowGapUnderTheNeck: CGFloat = 110

    @MainActor
    private func openDrawYourOwn(in app: XCUIApplication, template: String = "scales") {
        chooseTemplateRow(template, in: app)
        let draw = app.segmentedControls.buttons["Draw your own"]
        XCTAssertTrue(draw.waitForExistence(timeout: Self.uiTimeout), "New \(template) has no Draw your own")
        draw.tap()
    }

    /// A template row, Legato's too, which is low in the picker: a row below the fold isn't in the tree
    /// until the list is scrolled to it, and the shared `chooseTemplate` asks for it first. Whole on screen
    /// above the home indicator before the tap, where iOS 18 calls a sliver hittable.
    @MainActor
    private func chooseTemplateRow(_ rawValue: String, in app: XCUIApplication) {
        let row = app.buttons["template.\(rawValue)"]
        _ = row.waitForExistence(timeout: 2)
        let floor = app.windows.firstMatch.frame.maxY - 100
        for _ in 0..<6 where !(row.exists && row.isHittable && row.frame.maxY < floor) { app.swipeUp() }
        XCTAssertTrue(row.exists && row.isHittable && row.frame.maxY < floor,
                      "the \(rawValue) template row isn't reachable by scrolling")
        row.tap()
    }

    @MainActor
    private func lowEString(in app: XCUIApplication) -> XCUIElement {
        let lowString = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "E string, fret 1,"))
            .firstMatch
        XCTAssertTrue(lowString.waitForExistence(timeout: Self.uiTimeout), "the neck has no low E string")
        return lowString
    }

    /// The neck's bottom string on screen on the smallest phone too: an iPhone SE is 667 points tall, and
    /// what's above the editor (the bar, the name, the mode) is the same height there. The preview on top put
    /// it near 810. And the row's **+** straight under it, with the line that says what a tap does.
    @MainActor
    private func checkTheRowIsStraightUnderTheNeck(_ lowString: XCUIElement, in app: XCUIApplication) {
        XCTAssertTrue(lowString.isHittable, "the neck's bottom string isn't on screen as Draw your own opens")
        XCTAssertLessThanOrEqual(lowString.frame.maxY, Self.smallestPhoneHeight,
                                 "the neck's bottom string ends at \(lowString.frame.maxY) points")
        let slot = app.buttons["drill.slot"]
        XCTAssertTrue(slot.waitForExistence(timeout: Self.uiTimeout), "the row has no +")
        XCTAssertTrue(slot.isHittable, "the row's + isn't on screen as Draw your own opens")
        let gap = slot.frame.minY - lowString.frame.maxY
        XCTAssertGreaterThan(gap, 0, "the row's + is above the neck's bottom string")
        XCTAssertLessThanOrEqual(gap, Self.rowGapUnderTheNeck, "the row's + starts \(gap) points under the neck")
        let hint = app.staticTexts["drill.hint"]
        XCTAssertTrue(hint.waitForExistence(timeout: Self.uiTimeout), "no line under the row says what a tap does")
        XCTAssertEqual(hint.label, "Tap the neck for the first note.")
    }

    /// ↶'s row is under the neck and the row, past the fold, and a `Form` row past the fold isn't built until
    /// it's scrolled to, so it can't be waited for first. The drag starts in the left margin, since one that
    /// starts on the neck's spots is a tap and never scrolls. `clearOfTheFoot` scrolls on until it's well above
    /// the home indicator: for what's tapped next, since iOS 18 calls a sliver there hittable, and for what a
    /// screenshot should show, since a row just under the fold is already in the tree.
    @MainActor
    private func scrollDown(to element: XCUIElement, in app: XCUIApplication, clearOfTheFoot: Bool = false) -> Bool {
        let floor = clearOfTheFoot ? app.windows.firstMatch.frame.maxY - 100 : .greatestFiniteMagnitude
        func inReach() -> Bool { element.exists && element.isHittable && element.frame.maxY < floor }
        for _ in 0..<5 {
            if inReach() { return true }
            let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.03, dy: 0.8))
            let to = app.coordinate(withNormalizedOffset: CGVector(dx: 0.03, dy: 0.45))
            from.press(forDuration: 0.05, thenDragTo: to)
        }
        return inReach()
    }

    /// The longest title there is, *C♯ Diminished (whole–half)*, still shares the row with *Names*, short of
    /// it, and *Names* keeps its width rather than giving way.
    @MainActor
    private func checkTheLongestGuideFitsBesideNames(_ guide: XCUIElement, in app: XCUIApplication) {
        guide.tap()
        let keyCSharp = app.buttons["guide.key.1"]
        XCTAssertTrue(keyCSharp.waitForExistence(timeout: Self.uiTimeout), "the guide's sheet has no key C♯")
        keyCSharp.tap()
        let longest = app.buttons["Diminished (whole–half)"].firstMatch
        for _ in 0..<4 where !(longest.exists && longest.isHittable) { app.swipeUp() }
        XCTAssertTrue(longest.isHittable, "the guide's sheet has no Diminished (whole–half)")
        longest.tap()
        app.buttons["guide.done"].tap()
        XCTAssertTrue(waitForValue("C♯ Diminished (whole–half)", of: guide),
                      "the pill says “\(guide.value as? String ?? "")” for the longest guide")
        let names = app.descendants(matching: .any)["neck.names"]
        XCTAssertLessThanOrEqual(guide.frame.maxX, names.frame.minX, "the longest guide ran into Names")
        // And Names keeps its own width rather than giving way to it: squeezed, it read "Na m…".
        XCTAssertGreaterThanOrEqual(names.frame.width, 75, "Names was squeezed to \(names.frame.width) points")
        attach(app, named: "Draw your own, the longest guide")
    }

    /// The guide is the phone's, not the drill's (D6): the form left unsaved and a new one opened, Draw your
    /// own opens on the guide last picked. The form is pushed over the template picker, so it's back to the
    /// picker, whose *Cancel* closes the sheet, and *New exercise* again.
    @MainActor
    private func checkTheGuideIsKeptForTheNextDrawing(in app: XCUIApplication) {
        // By its bar and label: iOS 26 gives the back button a "BackButton" identifier, iOS 18 none.
        let back = app.navigationBars["New scales"].buttons["New exercise"]
        XCTAssertTrue(back.waitForExistence(timeout: Self.uiTimeout), "the form has no way back to the picker")
        back.tap()
        let cancel = app.buttons["Cancel"]
        XCTAssertTrue(cancel.waitForExistence(timeout: Self.uiTimeout), "the template picker has no Cancel")
        cancel.tap()
        XCTAssertTrue(waitForDisappearance(of: app.navigationBars["New exercise"]), "Cancel left the sheet up")
        let add = app.buttons["New exercise"]
        XCTAssertTrue(add.waitForExistence(timeout: Self.uiTimeout), "New exercise + missing after Cancel")
        add.tap()
        XCTAssertTrue(app.navigationBars["New exercise"].waitForExistence(timeout: Self.uiTimeout),
                      "the create sheet didn't open again")
        openDrawYourOwn(in: app)
        let guide = app.buttons["drill.guide"]
        XCTAssertTrue(guide.waitForExistence(timeout: Self.uiTimeout), "the new form's Draw your own has no Guide")
        XCTAssertTrue(waitForValue("C♯ Diminished (whole–half)", of: guide),
                      "a new drawing opened on “\(guide.value as? String ?? "")”, not the guide last picked")
        attach(app, named: "Draw your own, a new form, the guide kept")
    }

    /// The furthest the subdivision can start below a shut *Techniques*: the space between two rows of the
    /// form. *Into it* and *Bend* between them put it past 100.
    private static let rowGapUnderShutTechniques: CGFloat = 60

    /// A note placed: the line under the row moves on, ↶ is the writer's bordered button, not a bare glyph,
    /// and under ↶'s row *Techniques* is shut, the subdivision straight under it, saying the note just placed
    /// has none (ADR 0340). Opened, *Vibrato*, which waits for a note, is lit under it; put on, and the row
    /// shut again, it says so.
    @MainActor
    private func checkANotePlacedLightsUndoAndTheMarks(in app: XCUIApplication) {
        lowEString(in: app).tap()
        let hint = app.staticTexts["drill.hint"]
        XCTAssertTrue(waitForLabel("Tap the neck for note 2.", on: hint),
                      "the line under the row says “\(hint.label)” after a note was placed")
        let undo = app.buttons["drill.undo"]
        XCTAssertTrue(scrollDown(to: undo, in: app), "↶ isn't reachable by scrolling")
        XCTAssertTrue(undo.isEnabled, "↶ is off after a note was placed")
        XCTAssertGreaterThanOrEqual(undo.frame.height, 30, "↶ is drawn \(undo.frame.height) points tall")

        let techniques = app.buttons["drill.techniques"]
        XCTAssertTrue(scrollDown(to: techniques, in: app, clearOfTheFoot: true),
                      "Techniques isn't reachable by scrolling")
        XCTAssertGreaterThan(techniques.frame.minY, undo.frame.maxY, "Techniques isn't under the row and ↶")
        XCTAssertEqual(techniques.value as? String, "None on note 1", "the shut row misreads the note just placed")
        let subdivision = app.segmentedControls["Fretboard subdivision"]
        XCTAssertTrue(scrollDown(to: subdivision, in: app), "the subdivision isn't reachable by scrolling")
        let gap = subdivision.frame.minY - techniques.frame.maxY
        XCTAssertLessThanOrEqual(gap, Self.rowGapUnderShutTechniques,
                                 "the subdivision starts \(gap) points under Techniques, so it didn't open shut")
        attach(app, named: "Draw your own, a note placed, Techniques shut")

        techniques.tap()
        let vibrato = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Vibrato")).firstMatch
        XCTAssertTrue(scrollDown(to: vibrato, in: app, clearOfTheFoot: true), "Vibrato isn't reachable by scrolling")
        XCTAssertTrue(vibrato.isEnabled, "Vibrato is off with a note placed")
        XCTAssertGreaterThan(vibrato.frame.minY, techniques.frame.maxY, "the marks aren't under Techniques")
        attach(app, named: "Draw your own, a note placed, Techniques open")

        vibrato.tap()
        XCTAssertTrue(techniques.isHittable, "Techniques went off screen with the marks open")
        techniques.tap()
        XCTAssertTrue(waitForValue("Vibrato", of: techniques),
                      "the shut row says “\(techniques.value as? String ?? "")”, not the vibrato just put on")
        attach(app, named: "Draw your own, Techniques shut over vibrato")
    }

    @MainActor
    private func waitForValue(_ expected: String, of element: XCUIElement) -> Bool {
        let deadline = Date().addingTimeInterval(Self.uiTimeout)
        repeat {
            if element.value as? String == expected { return true }
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        } while Date() < deadline
        return element.value as? String == expected
    }

    @MainActor
    private func attach(_ app: XCUIApplication, named name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
