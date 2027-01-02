import XCTest

/// **A swap opens on the chord it replaces** (ADR 0297), **on its page** (ADR 0335).
///
/// Which shape and root a chord reads back as, and which page that is, are unit-tested
/// (`ChordPickerCurrentTests`, `ChordPickerPageTests`). What only a UI test can see is that the editor
/// hands the chord over: the picker opens with the root row on its root, on its page, with its shape
/// marked; a chip under a chosen root inserts the chord it shows; the two moves a swap is for — another
/// shape at the same root, the same shape at another root — each land in the row; and the pages swipe,
/// remember where *Add* was last used, give way to one list for a search, and say why when empty.
final class ChordSwapUITests: UITestCase {

    @MainActor
    func testASwapOpensOnItsRootAndBothMovesLand() throws {
        let app = launchApp()
        openNewExerciseSheet(in: app)
        chooseTemplate("chords", in: app)

        // Add opens on Any, where a movable chip is a shape over a root menu — the picker as it was.
        openAdd(in: app)
        XCTAssertTrue(app.buttons["chordPicker.root.any"].isSelected, "Add should open on Any")
        let minorShape = app.buttons["Minor E-shape barre, choose a root"].firstMatch
        XCTAssertTrue(minorShape.waitForExistence(timeout: Self.uiTimeout), "E-shape minor chip missing")
        minorShape.tap()
        let rootA = app.buttons["A"].firstMatch
        XCTAssertTrue(rootA.waitForExistence(timeout: Self.uiTimeout), "the root menu did not open")
        rootA.tap()

        // The swap opens on A, with the E-shape minor marked.
        swap("Am", in: app)
        XCTAssertTrue(app.buttons["chordPicker.root.9"].isSelected, "the swap should open on the chord's root")
        let current = app.buttons["Insert Am, E-shape barre"]
        XCTAssertTrue(current.waitForExistence(timeout: Self.uiTimeout), "the placed Am chip is missing")
        XCTAssertEqual(current.value as? String, "Current shape", "the chord being swapped isn't marked")
        attachScreenshot(of: app, named: "swap-opens-on-the-chord")

        // Same root, another shape: one tap.
        tapChip("Insert Am7, E-shape barre", in: app)
        XCTAssertTrue(app.buttons["Swap chord Am7"].waitForExistence(timeout: Self.uiTimeout),
                      "another shape at the same root did not land")

        // Same shape, another root: the root, then the marked chip.
        swap("Am7", in: app)
        app.buttons["chordPicker.root.7"].tap()
        let slid = app.buttons["Insert Gm7, E-shape barre"]
        XCTAssertTrue(slid.waitForExistence(timeout: Self.uiTimeout), "the shape did not redraw at G")
        XCTAssertEqual(slid.value as? String, "Current shape", "the mark didn't follow the shape to G")
        attachScreenshot(of: app, named: "swap-same-shape-another-root")
        tapChip("Insert Gm7, E-shape barre", in: app)
        XCTAssertTrue(app.buttons["Swap chord Gm7"].waitForExistence(timeout: Self.uiTimeout),
                      "the same shape at another root did not land")

        // A chord on another page: open C is on Open, not Movable (ADR 0335). The swap has to open
        // there, or the mark is there and nobody sees it.
        swap("Gm7", in: app)
        app.buttons["chordPicker.root.0"].tap()
        tapTab("open", in: app)
        tapChip("Insert C", in: app)
        swap("C", in: app)
        XCTAssertTrue(app.buttons["chordPicker.page.open"].isSelected, "the swap should open on Open")
        let markedC = app.buttons["Insert C"]
        XCTAssertTrue(markedC.waitForExistence(timeout: Self.uiTimeout),
                      "the open C chip isn't in the tree — the sheet did not open on its page")
        XCTAssertTrue(markedC.isHittable, "the open C chip is off screen when the swap opens")
        XCTAssertEqual(markedC.value as? String, "Current chord")
        attachScreenshot(of: app, named: "swap-opens-on-the-open-page")
    }

    /// The pages themselves (ADR 0335): a swipe and a tab change them, an empty page says why, a search
    /// leaves them for one grouped list and comes back to the same page, and *Add* reopens where the
    /// last chord was picked.
    @MainActor
    func testThePagesSwipeSearchAndRemember() throws {
        let app = launchApp()
        openNewExerciseSheet(in: app)
        chooseTemplate("chords", in: app)
        openAdd(in: app)
        XCTAssertTrue(app.buttons["chordPicker.page.movable"].isSelected,
                      "a first Add should open on the movable shapes")
        attachScreenshot(of: app, named: "add-opens-on-movable")

        // The pages swipe, and a tab brings one back.
        let minorShape = app.buttons["Minor E-shape barre, choose a root"].firstMatch
        XCTAssertTrue(minorShape.waitForExistence(timeout: Self.uiTimeout), "E-shape minor chip missing")
        minorShape.swipeLeft()
        XCTAssertTrue(waitForSelection(of: app.buttons["chordPicker.page.triads"]),
                      "a swipe left from Movable should land on Triads")
        attachScreenshot(of: app, named: "swiped-to-triads")
        tapTab("movable", in: app)

        // An empty page stays and says why: no open shape has its root on C♯.
        tapTab("open", in: app)
        app.buttons["chordPicker.root.1"].tap()
        XCTAssertTrue(app.staticTexts["Choose Any to see every open shape."].waitForExistence(
            timeout: Self.uiTimeout), "an empty Open page should say why")
        XCTAssertTrue(app.buttons["chordPicker.page.open"].isSelected, "the page should stay put")
        attachScreenshot(of: app, named: "empty-open-page")

        // A search leaves the pages for one list grouped by page; clearing it brings them back.
        app.buttons["chordPicker.root.0"].tap()
        let search = app.textFields["Search chords…"]
        XCTAssertTrue(search.waitForExistence(timeout: Self.uiTimeout), "the search field is missing")
        search.tap()
        search.typeText("m7")
        XCTAssertTrue(waitForDisappearance(of: app.buttons["chordPicker.page.open"]),
                      "the tab row should step aside for a search")
        let shells = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH 'Shells, '")).firstMatch
        XCTAssertTrue(shells.waitForExistence(timeout: Self.uiTimeout), "no Shells group in the search")
        attachScreenshot(of: app, named: "search-grouped-by-page")
        app.buttons["Clear search"].tap()
        // The pager came back on Open, not on its first page: open C is an Open chip.
        let openC = app.buttons["Insert C"]
        XCTAssertTrue(openC.waitForExistence(timeout: Self.uiTimeout), "the pages came back somewhere else")
        XCTAssertTrue(openC.isHittable, "the open C chip is off screen after the search")

        // Add opens where the last chord was picked: open C, from Open.
        openC.tap()
        XCTAssertTrue(waitForDisappearance(of: app.navigationBars["Add a chord"]), "the picker did not close")
        openAdd(in: app)
        XCTAssertTrue(app.buttons["chordPicker.page.open"].isSelected,
                      "Add should open on the page the last chord was picked from")
        // One tab selected, not all: without this, a tab row that marked every tab would pass.
        XCTAssertFalse(app.buttons["chordPicker.page.movable"].isSelected, "Movable is selected as well")
        attachScreenshot(of: app, named: "add-remembers-open")
    }

    /// A scroll that begins on a chord moves the page and adds nothing (ADR 0432). In a sheet iOS presses the button the
    /// finger began on: on iOS 18 at once, and since iOS 26 when it had rested there first. A tap adds it, once.
    @MainActor
    func testAScrollThatBeginsOnAChordAddsNothing() {
        let app = launchApp()
        openNewExerciseSheet(in: app)
        chooseTemplate("chords", in: app)
        openAdd(in: app)
        app.buttons["chordPicker.root.0"].tap()
        let chord = app.buttons["Insert C, A-shape barre"], picker = app.navigationBars["Add a chord"]
        XCTAssertTrue(chord.waitForExistence(timeout: Self.uiTimeout), "no C to scroll from")
        XCTAssertTrue(settled(chord))
        // Up, then back down: the page is only 47 points longer than the sheet, and the first drag can use them all.
        for (rest, distance) in [(0.05, CGFloat(30)), (0.4, -30)] {
            let before = chord.frame.minY
            scroll(from: chord, resting: rest, up: distance)
            XCTAssertFalse(picker.waitForNonExistence(timeout: 1.5),
                           "resting \(rest) s and scrolling added the chord it began on")
            XCTAssertNotEqual(chord.frame.minY, before, "the drag didn't scroll the page")
        }
        chord.tap()
        XCTAssertTrue(waitForDisappearance(of: picker), "a tap didn't add the chord")
        XCTAssertTrue(app.buttons["Swap chord C"].waitForExistence(timeout: Self.uiTimeout), "no C in the drill")
        XCTAssertEqual(app.buttons.matching(identifier: "Swap chord C").count, 1, "it was added more than once")
    }

    /// *Build a chord*'s board shows five frets of its neck and a finger scrolls to the rest, inside a page that scrolls
    /// too when it doesn't fit (ADR 0433). A scroll that begins on a fret places nothing there, and a tap does.
    @MainActor
    func testTheCustomChordsBoardScrollsAndPlacesNothing() {
        let app = launchApp()
        openNewExerciseSheet(in: app)
        chooseTemplate("chords", in: app)
        openAdd(in: app)
        app.segmentedControls.buttons["Build a chord"].tap()
        let string = app.buttons["D string"], fret = app.buttons["D fret 5"]
        XCTAssertTrue(fret.waitForExistence(timeout: Self.uiTimeout), "no board to scroll")
        XCTAssertTrue(settled(fret))
        for rest in [0.05, 0.4] {
            let before = fret.frame.minY
            scroll(from: fret, resting: rest, up: 60)
            XCTAssertTrue(settled(fret))
            XCTAssertLessThan(fret.frame.minY, before, "the drag didn't scroll the board")
            XCTAssertEqual(string.value as? String, "muted", "resting \(rest) s and scrolling placed a note")
        }
        // The two drags can leave fret 5 behind the strings' own buttons, which took this tap once: the first fret below them.
        let names = string.frame.maxY
        let shown = (5...9).first { app.buttons["D fret \($0)"].frame.minY > names }
        guard let shown else { return XCTFail("no fret below the strings' names") }
        app.buttons["D fret \(shown)"].tap()
        XCTAssertEqual(string.value as? String, "fret \(shown)", "a tap didn't place the note")
    }

    @MainActor
    private func openAdd(in app: XCUIApplication) {
        let addChord = app.buttons["Add chord"].firstMatch
        XCTAssertTrue(addChord.waitForExistence(timeout: Self.uiTimeout), "Add chord missing from the editor")
        XCTAssertTrue(scrollIntoView(addChord, in: app), "Add chord not reachable by scrolling")
        addChord.tap()
        XCTAssertTrue(app.navigationBars["Add a chord"].waitForExistence(timeout: Self.uiTimeout),
                      "the chord picker did not open")
    }

    @MainActor
    private func swap(_ name: String, in app: XCUIApplication) {
        let row = app.buttons["Swap chord \(name)"]
        XCTAssertTrue(row.waitForExistence(timeout: Self.uiTimeout), "no \(name) row to swap")
        XCTAssertTrue(scrollIntoView(row, in: app), "the \(name) row not reachable by scrolling")
        row.tap()
        XCTAssertTrue(app.navigationBars["Swap chord"].waitForExistence(timeout: Self.uiTimeout),
                      "the picker did not open for a swap")
    }

    @MainActor
    private func tapChip(_ label: String, in app: XCUIApplication) {
        let chip = app.buttons[label]
        XCTAssertTrue(chip.waitForExistence(timeout: Self.uiTimeout), "\(label) missing from the picker")
        chip.tap()
        XCTAssertTrue(waitForDisappearance(of: app.navigationBars["Swap chord"]),
                      "the picker did not close on insert")
    }

    /// Tap a page's tab, swiping the tab row along first if it is off the edge: seven tabs don't fit
    /// across a phone, and XCUI won't scroll a horizontal row to reach one.
    @MainActor
    private func tapTab(_ page: String, in app: XCUIApplication) {
        let tab = app.buttons["chordPicker.page.\(page)"]
        XCTAssertTrue(tab.waitForExistence(timeout: Self.uiTimeout), "no \(page) tab")
        // By frame, not `isHittable`: asked of an element off the edge, that throws rather than says no.
        let window = app.windows.firstMatch.frame
        for _ in 0..<3 where !window.contains(tab.frame) {
            app.scrollViews["chordPicker.tabs"].swipeLeft()
        }
        tab.tap()
        XCTAssertTrue(waitForSelection(of: tab), "the \(page) tab did not select")
    }

    /// Wait for a tab to be the selected one: a page change animates, and the tab follows it.
    @MainActor
    private func waitForSelection(of tab: XCUIElement) -> Bool {
        let selected = NSPredicate(format: "isSelected == true")
        return XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: selected, object: tab)],
                                timeout: Self.uiTimeout) == .completed
    }

    /// Kept always: a green run can't see a clipped chip or a crowded row, and this is a changed screen.
    @MainActor
    private func attachScreenshot(of app: XCUIApplication, named name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
