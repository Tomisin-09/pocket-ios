import XCTest

/// The **instrument axis survives the create flow** (ADR 0116 S6).
///
/// The Guitar/Bass control lives on step one of `NewExerciseSheet` and the neck is drawn on step
/// two, so the only thing that carries the choice across is the push itself. Every layer below it —
/// `ScaleRun.expanded(instrument:)`, the seeded runs, `FretboardDrill.stringCount` — is already unit
/// tested and correct in isolation, which is precisely why the break was invisible: the value simply
/// never arrived. Nothing but a UI test can see that, so this is the guard.
///
/// Asserts on `FretboardGrid.stringCountIdentifier` rather than the string-name captions: "B" is a
/// guitar string *and* a root-picker letter, and a query that can't tell them apart would pass on a
/// broken build. The bar over the board follows the neck too: Hear on the guitar's, none on the bass's
/// (ADR 0381 D1).
final class ExerciseInstrumentUITests: UITestCase {

    /// Bass chosen on the picker step must reach the configure step's board — four strings, not six.
    @MainActor
    func testBassChosenOnPickerDrawsFourStringNeck() throws {
        let app = launchApp()
        openNewExerciseSheet(in: app)

        let bass = app.buttons["Bass"].firstMatch
        XCTAssertTrue(bass.waitForExistence(timeout: Self.uiTimeout),
                      "Guitar/Bass control missing from the New exercise picker (ADR 0116 S6)")
        bass.tap()

        chooseTemplate("scales", in: app)

        let bassNeck = app.otherElements[FretboardGridIdentifiers.strings(4)]
        let guitarNeck = app.otherElements[FretboardGridIdentifiers.strings(6)]
        XCTAssertTrue(bassNeck.waitForExistence(timeout: Self.uiTimeout),
                      """
                      the configure step drew no four-string neck after Bass was chosen. \
                      If a six-string board is on screen, the instrument never reached \
                      ConfigureExerciseForm — check what NewExerciseSheet hands the push, not the \
                      generators (they are unit-tested).
                      """)
        XCTAssertFalse(guitarNeck.exists, "a guitar neck is on screen for a bass drill")
        // No Hear over a bass board: there are no bass recordings (ADR 0381 D1). The bar's Display menu is
        // found first, so the absence is read from a bar that's drawn.
        XCTAssertTrue(displayOptions(in: app).waitForExistence(timeout: Self.uiTimeout),
                      "no Display menu over the bass board")
        XCTAssertFalse(app.buttons["fretboard.hear"].exists, "Hear is offered over a bass drill's board")

        // Kept always: the identifier proves the string count, but a defect in *this* area is the kind
        // that reads correct in code and wrong on screen, so the board is worth a look after a change.
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "bass-scale-configure-step"
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// The default still holds: an untouched picker (profile default = guitar) draws six strings, so
    /// the fix above can't have simply flipped the axis.
    @MainActor
    func testUntouchedPickerDrawsSixStringNeck() throws {
        let app = launchApp()
        openNewExerciseSheet(in: app)
        chooseTemplate("scales", in: app)

        let guitarNeck = app.otherElements[FretboardGridIdentifiers.strings(6)]
        XCTAssertTrue(guitarNeck.waitForExistence(timeout: Self.uiTimeout),
                      "the configure step did not draw a guitar neck for the default instrument")
        // …with Hear over it, on the recorded guitar (ADR 0381 D1).
        let hear = app.buttons["fretboard.hear"]
        XCTAssertTrue(hear.waitForExistence(timeout: Self.uiTimeout), "no Hear over the guitar board")
        XCTAssertEqual(hear.label, "Hear the run")
    }

    /// A bass Chords drill draws **four-string** chord boxes and is offered the bass vocabulary
    /// (ADR 0164). The picker's own sections are the proof that the guitar catalog stood down: a
    /// six-string diagram anywhere in this flow means a guitar shape was offered for a bass drill.
    @MainActor
    func testBassChordsDrillUsesTheBassNeckAndVocabulary() throws {
        let app = launchApp()
        openNewExerciseSheet(in: app)

        let bass = app.buttons["Bass"].firstMatch
        XCTAssertTrue(bass.waitForExistence(timeout: Self.uiTimeout), "Guitar/Bass control missing")
        bass.tap()

        // The strum-lane templates stand down on bass; Chords does not.
        XCTAssertFalse(app.buttons["template.strumChords"].exists,
                       "Chords & Strum is offered on bass (ADR 0164 D4)")
        XCTAssertFalse(app.buttons["template.strumming"].exists, "Strumming is offered on bass")
        chooseTemplate("chords", in: app)

        let addChord = app.buttons["Add chord"].firstMatch
        XCTAssertTrue(addChord.waitForExistence(timeout: Self.uiTimeout),
                      "Add chord missing from the editor")
        addChord.tap()

        XCTAssertTrue(app.navigationBars["Add a chord"].waitForExistence(timeout: Self.uiTimeout),
                      "the chord picker did not open")
        let bassChip = app.buttons["Power (root + 5th), choose a root"].firstMatch
        XCTAssertTrue(bassChip.waitForExistence(timeout: Self.uiTimeout),
                      "no bass shapes offered for a bass chords drill")
        XCTAssertFalse(app.otherElements["chord.strings.6"].exists,
                       "a six-string chord box is on screen for a bass drill")

        bassChip.tap()
        let root = app.buttons["C"].firstMatch
        XCTAssertTrue(root.waitForExistence(timeout: Self.uiTimeout), "the root menu did not open")
        root.tap()

        XCTAssertTrue(app.otherElements["chord.strings.4"].waitForExistence(timeout: Self.uiTimeout),
                      "the inserted bass chord did not draw a four-string box")
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "bass-chords-configure-step"
        shot.lifetime = .keepAlways
        add(shot)

        // A bass swap opens on the chord's root with its shape marked, as a guitar one does (ADR 0297),
        // and still offers only bass shapes.
        let swap = app.buttons["Swap chord C5"]
        XCTAssertTrue(swap.waitForExistence(timeout: Self.uiTimeout), "no C5 row to swap")
        swap.tap()
        XCTAssertTrue(app.navigationBars["Swap chord"].waitForExistence(timeout: Self.uiTimeout),
                      "the picker did not open for a swap")
        XCTAssertTrue(app.buttons["chordPicker.root.0"].isSelected, "the bass swap should open on C")
        let marked = app.buttons["Insert C5, Power (root + 5th)"]
        XCTAssertTrue(marked.waitForExistence(timeout: Self.uiTimeout), "the placed C5 chip is missing")
        XCTAssertEqual(marked.value as? String, "Current shape", "the bass shape being swapped isn't marked")
        XCTAssertFalse(app.otherElements["chord.strings.6"].exists,
                       "a six-string chord box is on screen for a bass swap")
        let swapShot = XCTAttachment(screenshot: app.screenshot())
        swapShot.name = "bass-swap-opens-on-the-chord"
        swapShot.lifetime = .keepAlways
        add(swapShot)
    }

    /// The Display menu over a board, found by its label: a menu's element type differs between iOS versions.
    @MainActor
    private func displayOptions(in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", "Display options")).firstMatch
    }
}

/// Mirrors `FretboardGrid.stringCountIdentifier` — the UI test target doesn't link the app's types.
enum FretboardGridIdentifiers {
    static func strings(_ count: Int) -> String { "fretboard.strings.\(count)" }
}
