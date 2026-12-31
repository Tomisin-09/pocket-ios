import XCTest

/// **The Chords page** (ADR 0358 D1, D5, D8): the switch's ⓘ, the bars, the picker, *Start from* and
/// Key. A built-in fills the bars in the band's key, a bar takes the chord picked for it or none, Clear
/// empties them all and Undo brings them back, and the tile says the chords.
/// Starts by setting the key and filling the bars, so whatever an earlier run left doesn't matter: a long
/// loop left behind is scrolled past to reach them (`reveal`).
final class MetronomeChordsUITests: UITestCase {

    @MainActor
    func openChords(in app: XCUIApplication) {
        let card = app.buttons["Metronome, standalone click and tempo trainer"]
        XCTAssertTrue(card.waitForExistence(timeout: Self.uiTimeout), "no Metronome tile on Home")
        XCTAssertTrue(scrollIntoView(card, in: app), "Metronome tile not reachable by scrolling")
        XCTAssertTrue(tap(card, until: app.buttons["Start"], in: app), "the metronome did not open")
        let tile = app.buttons["Chords settings"]
        XCTAssertTrue(scrollIntoView(tile, in: app), "no Chords tile in the band")
        XCTAssertTrue(tap(tile, until: app.switches["Play chords"], in: app), "the Chords page did not open")
    }

    /// Drag the band sheet's page until `control` is in reach, up it or down: the rhythms are a screen below the bars, and a
    /// loop an earlier run left long (the blues' twelve bars) puts more between them. The drag is down the page's margin:
    /// past twelve bars the strip scrolls itself, so a drag begun on a bar moves the bars and not the page.
    @MainActor
    func reveal(_ control: XCUIElement, in app: XCUIApplication) -> Bool {
        let hint = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Tap a bar'")).firstMatch
        for _ in 0..<8 where !inReach(control, in: app) {
            guard hint.exists else { break }
            let window = app.windows.firstMatch, height = window.frame.height
            let isAbove = control.exists && control.frame.midY < height / 2
            let start = window.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: hint.frame.minX - 10, dy: height * (isAbove ? 0.45 : 0.75)))
            start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: isAbove ? 240 : -240)))
        }
        return inReach(control, in: app)
    }

    @MainActor
    func snapshot(_ name: String, in app: XCUIApplication) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    @MainActor
    func testStartFromFillsTheBarsAndABarTakesThePickedChord() {
        let app = launchApp()
        openChords(in: app)
        snapshot("chords-page", in: app)
        // Tapped until it opens: a tap as the sheet finishes rising can land and do nothing.
        let when = app.staticTexts["Comes in at the next downbeat, and plays on when the click drops out."]
        XCTAssertTrue(tap(app.buttons["About Play chords"], until: when, in: app),
                      "the ⓘ says when the chords come in")
        snapshot("chords-about", in: app)
        let dismiss = app.otherElements["PopoverDismissRegion"]
        if dismiss.exists { dismiss.tap() }
        XCTAssertTrue(waitForDisappearance(of: when), "the explanation didn't close")

        let key = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Key, '")).firstMatch
        XCTAssertTrue(reveal(key, in: app), "Key is not reachable under the bars")
        XCTAssertTrue(tap(key, until: app.buttons["Key of A"], in: app), "the keys did not open")
        snapshot("chords-key", in: app)
        app.buttons["Key of A"].tap()
        app.buttons["chordsPanelClose"].tap()

        let startFrom = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Start from'")).firstMatch
        let loop = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'I – V – vi – IV'")).firstMatch
        XCTAssertTrue(reveal(startFrom, in: app), "Start from is not reachable under the bars")
        XCTAssertTrue(tap(startFrom, until: loop, in: app), "Start from did not open")
        snapshot("chords-start-from", in: app)
        loop.tap()
        XCTAssertTrue(app.buttons["Bar 3, F♯m"].waitForExistence(timeout: Self.uiTimeout),
                      "I–V–vi–IV in A should fill F♯m into bar 3")

        XCTAssertTrue(tap(app.buttons["Bar 2, E"], until: app.buttons["Root G"], in: app), "no picker")
        XCTAssertTrue(tap(app.buttons["No chord"], until: app.buttons["Bar 2, no chord"], in: app),
                      "No chord empties the bar")
        app.buttons["Root G"].tap()
        app.buttons["Minor 7"].tap()
        XCTAssertTrue(app.buttons["Bar 2, Gm7"].waitForExistence(timeout: Self.uiTimeout),
                      "bar 2 should take the chord picked")
        snapshot("chords-picker", in: app)
        app.buttons["chordsPickerDone"].tap()

        let blues = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '12-bar blues'")).firstMatch
        XCTAssertTrue(tap(startFrom, until: blues, in: app), "Start from did not open again")
        // Start from fills every bar as written, so the blues says its chords (ADR 0360 D3).
        XCTAssertTrue(blues.label.contains("I7 – IV7 – V7"), "the blues' line: \(blues.label)")
        if scrollIntoView(blues, in: app) { snapshot("chords-start-from-blues", in: app) }
        blues.tap()
        XCTAssertTrue(app.staticTexts["12 BARS"].waitForExistence(timeout: Self.uiTimeout),
                      "the blues fills twelve bars")
        XCTAssertTrue(app.buttons["Bar 1, A7"].exists)
        snapshot("chords-blues", in: app)

        checkListen(in: app)
        checkClear(in: app)
        checkAScrollStepsNothing(in: app)
        checkMixDroneAndTile(in: app)
    }

    @MainActor
    private func checkClear(in app: XCUIApplication) {
        let clear = app.buttons["chordsClear"]
        XCTAssertTrue(settled(clear) && inReach(clear, in: app), "the picker's Done should go back up to the bars")
        XCTAssertTrue(tap(clear, until: app.buttons["Bar 1, no chord"], in: app),
                      "Clear empties every bar")
        XCTAssertFalse(app.buttons["bandListen"].waitForExistence(timeout: 1), "there's nothing to listen to")
        XCTAssertFalse(app.buttons["rhythmListen"].exists, "and nothing for a rhythm to play")
        XCTAssertTrue(app.staticTexts["12 BARS"].exists, "and keeps how many there are")
        snapshot("chords-cleared", in: app)
        XCTAssertTrue(tap(app.buttons["chordsUndoClear"], until: app.buttons["Bar 1, A7"], in: app),
                      "Undo brings the bars back")
    }

    /// **Sound** picks the guitar (ADR 0362 D1, D2, 0431 D5): its rhythms are strums, picked ones and comps, the
    /// one picked is marked and on the card, and the tile says it. Ends back on the keys,
    /// chords off, as it found them, and the keys show no strums. The switch is flipped while the page is
    /// at its top, where it is: `turnOn` and `turnOff` only scroll down. That each sound keeps its own
    /// rhythm is checked in `GuitarStrummingTests`.
    @MainActor
    func testTheGuitarStrumsAndTheTileSaysHow() {
        let app = launchApp()
        openChords(in: app)
        let power = app.switches["Play chords"]
        XCTAssertTrue(turnOn(power, in: app), "the chords didn't turn on")
        let guitar = app.buttons["Sound, Guitar"]
        XCTAssertTrue(reveal(guitar, in: app), "Sound is not reachable under the bars")
        let strum = app.staticTexts["Strum"]
        XCTAssertTrue(tap(guitar, until: strum, in: app), "the guitar's strums did not appear")
        XCTAssertTrue(guitar.isSelected, "Guitar is marked once picked")
        XCTAssertTrue(app.staticTexts["Comp"].exists, "the comp rhythms are the guitar's too")
        // The chips are in a lazy grid: one below the screen's edge isn't in the tree until the page is
        // scrolled to it. The headings and the card are always there.
        let reggae = app.buttons["Reggae"]
        XCTAssertTrue(reveal(reggae, in: app), "Reggae out of reach")
        reggae.tap()
        XCTAssertTrue(app.staticTexts["Up-strums between the beats."].waitForExistence(timeout: Self.uiTimeout),
                      "the card doesn't say what it plays")
        XCTAssertTrue(reggae.isSelected, "Reggae is marked once picked")
        snapshot("chords-guitar", in: app)

        app.navigationBars["The band"].buttons["Done"].tap()
        let tile = app.buttons["Chords settings"]
        XCTAssertTrue(scrollIntoView(tile, in: app))
        XCTAssertTrue((tile.value as? String)?.hasSuffix("· Reggae") == true,
                      "the tile says the strum: \(String(describing: tile.value))")
        snapshot("chords-guitar-tile", in: app)

        XCTAssertTrue(tap(tile, until: power, in: app), "the Chords page did not open again")
        XCTAssertTrue(turnOff(power, in: app), "the chords didn't turn off")
        let keys = app.buttons["Sound, Keys"]
        XCTAssertTrue(reveal(keys, in: app), "Sound is not reachable under the bars")
        keys.tap()
        XCTAssertTrue(waitForDisappearance(of: strum), "the keys don't strum")
        XCTAssertTrue(keys.isSelected, "back on the keys, as an earlier run found it")
    }

    /// **Loading asks first** (ADR 0364 D5): with bars on the metronome that no preset holds, loading one
    /// with other bars asks before replacing them. Cancel keeps them and Replace loads. Saves a preset of
    /// the starting bars and deletes it at the end.
    @MainActor
    func testLoadingAPresetAsksBeforeReplacingBarsKeptNowhereElse() {
        let app = launchApp()
        openChords(in: app)
        fillTheStartingBarsInA(in: app)
        app.navigationBars["The band"].buttons["Done"].tap()

        let name = "Bars \(Int(Date().timeIntervalSince1970) % 100_000)"
        openPresets(in: app)
        app.buttons["Save as a preset"].tap()
        let field = app.alerts.textFields["Name"]
        XCTAssertTrue(field.waitForExistence(timeout: Self.uiTimeout), "no name prompt")
        field.typeText(name)
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name + ",")).firstMatch
        // Tapped again while the alert is up: on iOS 27.3 it ignored one tap in 37.
        XCTAssertTrue(tap(app.alerts.buttons["Save"], until: row, in: app), "the saved preset is not listed")
        app.navigationBars["Presets"].buttons["Done"].tap()

        // Bars of the player's own, in no preset.
        let tile = app.buttons["Chords settings"]
        XCTAssertTrue(scrollIntoView(tile, in: app))
        XCTAssertTrue(tap(tile, until: app.buttons["Bar 2, E"], in: app), "the Chords page did not open")
        XCTAssertTrue(tap(app.buttons["Bar 2, E"], until: app.buttons["Root G"], in: app), "no picker")
        app.buttons["Root G"].tap()
        app.buttons["Minor 7"].tap()
        XCTAssertTrue(app.buttons["Bar 2, Gm7"].waitForExistence(timeout: Self.uiTimeout))
        app.buttons["chordsPickerDone"].tap()
        app.navigationBars["The band"].buttons["Done"].tap()

        let question = app.alerts["Replace your chords?"]
        openPresets(in: app)
        row.tap()
        XCTAssertTrue(question.waitForExistence(timeout: Self.uiTimeout), "loading didn't ask first")
        snapshot("presets-replace-chords", in: app)
        question.buttons["Cancel"].tap()
        XCTAssertTrue(waitForDisappearance(of: question))
        app.navigationBars["Presets"].buttons["Done"].tap()
        XCTAssertTrue(scrollIntoView(tile, in: app))
        XCTAssertTrue(tap(tile, until: app.buttons["Bar 2, Gm7"], in: app), "Cancel didn't keep the bars")
        app.navigationBars["The band"].buttons["Done"].tap()

        openPresets(in: app)
        row.tap()
        XCTAssertTrue(question.waitForExistence(timeout: Self.uiTimeout), "loading didn't ask again")
        question.buttons["Replace"].tap()
        XCTAssertTrue(waitForDisappearance(of: app.navigationBars["Presets"]), "Replace didn't load the preset")
        XCTAssertTrue(scrollIntoView(tile, in: app))
        XCTAssertTrue(tap(tile, until: app.buttons["Bar 2, E"], in: app), "Replace didn't put its bars back")
        app.navigationBars["The band"].buttons["Done"].tap()

        openPresets(in: app)
        row.swipeLeft()
        app.buttons["Delete"].tap()
        app.alerts.buttons["Delete"].tap()
        XCTAssertTrue(row.waitForNonExistence(timeout: Self.uiTimeout), "the preset is still listed")
        app.navigationBars["Presets"].buttons["Done"].tap()
    }

    /// **Listen** (ADR 0430 D4): it reads Stop while the bars are heard, a tap stops them, and one on a bar takes over from
    /// it. The metronome stays stopped, so the button stays.
    @MainActor
    private func checkListen(in app: XCUIApplication) {
        let listen = app.buttons["bandListen"]
        XCTAssertTrue(settled(listen) && inReach(listen, in: app), "Start from should go back up to the bars")
        XCTAssertEqual(listen.label, "Listen to the chords")
        XCTAssertTrue(tap(listen, until: app.buttons["Stop"], in: app), "Listen didn't start")
        snapshot("chords-listen", in: app)
        app.buttons["Stop"].tap()
        XCTAssertTrue(app.buttons["Listen to the chords"].waitForExistence(timeout: Self.uiTimeout), "Stop didn't stop")

        XCTAssertTrue(tap(listen, until: app.buttons["Stop"], in: app), "Listen didn't start again")
        app.buttons["Bar 5, D7"].tap()
        XCTAssertTrue(app.buttons["Listen to the chords"].waitForExistence(timeout: Self.uiTimeout),
                      "a bar tapped is heard in its place")
        // It's below the edge of a picker that has only just opened, and a tap as it comes into view can be lost.
        XCTAssertTrue(tap(app.buttons["chordsPickerDone"], until: app.buttons["One bar more"], in: app),
                      "the picker stayed open")
    }

    /// Key of A, then *Start from* I–V–vi–IV, whatever an earlier run left.
    @MainActor
    func fillTheStartingBarsInA(in app: XCUIApplication) {
        let key = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Key, '")).firstMatch
        XCTAssertTrue(reveal(key, in: app), "Key is not reachable under the bars")
        XCTAssertTrue(tap(key, until: app.buttons["Key of A"], in: app), "the keys did not open")
        app.buttons["Key of A"].tap()
        app.buttons["chordsPanelClose"].tap()
        let startFrom = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Start from'")).firstMatch
        let loop = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'I – V – vi – IV'")).firstMatch
        XCTAssertTrue(reveal(startFrom, in: app), "Start from is not reachable under the bars")
        XCTAssertTrue(tap(startFrom, until: loop, in: app), "Start from did not open")
        loop.tap()
        XCTAssertTrue(app.buttons["Bar 2, E"].waitForExistence(timeout: Self.uiTimeout), "I–V–vi–IV in A")
    }

    @MainActor
    private func openPresets(in app: XCUIApplication) {
        XCTAssertTrue(tap(app.buttons["Presets"], until: app.navigationBars["Presets"], in: app),
                      "Presets did not open")
    }

    /// The Mix page's Chords fader, the Drone page's follow switch, and the tile, Off.
    @MainActor
    private func checkMixDroneAndTile(in app: XCUIApplication) {
        // The sheet's parts, by name: the rhythm chips have a Mix too.
        let parts = app.segmentedControls.containing(NSPredicate(format: "label == %@", "Click")).firstMatch
        parts.buttons["Mix"].tap()
        XCTAssertTrue(app.buttons["Chords"].firstMatch.waitForExistence(timeout: Self.uiTimeout))
        XCTAssertTrue(app.descendants(matching: .any)["Chords level"].exists, "the Mix page has a Chords fader")
        snapshot("chords-mix", in: app)
        parts.buttons["Drone"].tap()
        XCTAssertTrue(app.switches["Follow the chords' key"].waitForExistence(timeout: Self.uiTimeout),
                      "the drone can follow the chords' key")
        snapshot("chords-drone-follows", in: app)

        app.navigationBars["The band"].buttons["Done"].tap()
        let tile = app.buttons["Chords settings"]
        XCTAssertTrue(scrollIntoView(tile, in: app))
        XCTAssertEqual(tile.value as? String, "Off", "the tile says Off until Chords is on")
        snapshot("chords-tile", in: app)
    }

    /// **Settings ▸ Help & About ▸ Sound credits** lists who wrote the grooves (ADR 0425 D7), then the keys' library
    /// (ADR 0358 D9), the guitar's (ADR 0362 D5) and the drums' three (ADR 0361 D10, ADR 0425 D7).
    @MainActor
    func testSoundCreditsListTheGroovesTheKeysTheGuitarAndTheDrums() {
        let app = launchApp()
        let gear = app.buttons["Settings"].firstMatch
        XCTAssertTrue(gear.waitForExistence(timeout: Self.uiTimeout), "no Settings on Home")
        XCTAssertTrue(tap(gear, until: app.navigationBars["Settings"], in: app), "Settings didn't open")
        let about = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", "Help & About")).firstMatch
        XCTAssertTrue(scrollIntoView(about, in: app), "no Help & About row")
        XCTAssertTrue(tap(about, until: app.buttons["Sound credits"], in: app), "no Sound credits in Help & About")
        XCTAssertTrue(tap(app.buttons["Sound credits"], until: app.navigationBars["Sound credits"], in: app))
        // Top to bottom, as the page has them.
        for name in ["AB Composer", "Meta Piano", "Meta Steel Guitar", "Virtuosity Drums", "Big Rusty Drums",
                     "Versilian Community Sample Library"] {
            let credit = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", name))
                .firstMatch
            XCTAssertTrue(findByScrolling(credit, in: app), "\(name) isn't credited")
            if name == "AB Composer" { snapshot("sound-credits", in: app) }
        }
        snapshot("sound-credits-end", in: app)
    }
}

extension MetronomeChordsUITests {

    /// A finger that rests on + and then scrolls adds no bar (ADR 0432).
    @MainActor
    private func checkAScrollStepsNothing(in app: XCUIApplication) {
        let more = app.buttons["One bar more"]
        XCTAssertTrue(reveal(more, in: app), "Bars is not reachable under the bars")
        let before = more.frame.minY
        scroll(from: more, resting: 0.4, up: 80)
        XCTAssertTrue(settled(more))
        XCTAssertLessThan(more.frame.minY, before, "the drag didn't scroll the page")
        XCTAssertTrue(app.staticTexts["12 BARS"].exists, "scrolling from + added a bar")
    }
}
