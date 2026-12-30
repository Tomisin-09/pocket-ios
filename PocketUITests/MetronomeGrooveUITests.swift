import XCTest

/// **The Groove page** (ADR 0361 D9): the tile opens it, the groove picked there is marked and is what the
/// tile says, a groove with a fill has a switch for it (ADR 0426 D4), and the Mix page has the drums' fader. Picks
/// Rock first, so whatever an earlier run left doesn't matter, and turns off again what it turned on.
final class MetronomeGrooveUITests: UITestCase {

    @MainActor
    private func snapshot(_ name: String, in app: XCUIApplication) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// Opens the metronome from Home and brings its Groove tile into view.
    @MainActor
    private func openMetronome(in app: XCUIApplication) -> XCUIElement {
        let card = app.buttons["Metronome, standalone click and tempo trainer"]
        XCTAssertTrue(card.waitForExistence(timeout: Self.uiTimeout), "no Metronome tile on Home")
        XCTAssertTrue(scrollIntoView(card, in: app), "Metronome tile not reachable by scrolling")
        XCTAssertTrue(tap(card, until: app.buttons["Start"], in: app), "the metronome did not open")
        let tile = app.buttons["Groove settings"]
        XCTAssertTrue(scrollIntoView(tile, in: app), "no Groove tile in the band")
        return tile
    }

    @MainActor
    private func row(_ groove: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", groove)).firstMatch
    }

    @MainActor
    func testAGroovePickedIsMarkedIsWhatTheTileSaysAndHasAFader() {
        let app = launchApp()
        let tile = openMetronome(in: app)
        let play = app.switches["Play a groove"]
        XCTAssertTrue(tap(tile, until: play, in: app), "the Groove page did not open")

        let rock = row("Rock", in: app), funk = row("Funk", in: app)
        XCTAssertTrue(rock.waitForExistence(timeout: Self.uiTimeout), "no Rock to pick")
        rock.tap()
        XCTAssertTrue(rock.isSelected, "Rock is marked once picked")
        XCTAssertTrue(rock.label.contains("Hi-hat eighths"), "each groove says what it plays: \(rock.label)")
        XCTAssertTrue(turnOn(play, in: app), "the drums didn't turn on")
        snapshot("groove-page", in: app)
        funk.tap()
        XCTAssertTrue(funk.isSelected, "Funk is marked once picked")
        XCTAssertFalse(rock.isSelected, "and Rock no longer is")
        snapshot("groove-funk", in: app)

        let parts = app.segmentedControls.containing(NSPredicate(format: "label == %@", "Click")).firstMatch
        parts.buttons["Mix"].tap()
        let fader = app.descendants(matching: .any)["Groove level"]
        XCTAssertTrue(fader.waitForExistence(timeout: Self.uiTimeout), "the Mix page has a Groove fader")
        XCTAssertEqual(fader.value as? String, "80 percent", "the drums start at 80%")
        snapshot("groove-mix", in: app)

        app.navigationBars["The band"].buttons["Done"].tap()
        XCTAssertTrue(scrollIntoView(tile, in: app))
        XCTAssertEqual(tile.value as? String, "Funk", "the tile says the groove picked")
        snapshot("groove-tile", in: app)

        XCTAssertTrue(tap(tile, until: play, in: app), "the Groove page did not open again")
        XCTAssertTrue(turnOff(play, in: app), "the drums didn't turn off")
        app.navigationBars["The band"].buttons["Done"].tap()
        XCTAssertTrue(scrollIntoView(tile, in: app))
        XCTAssertEqual(tile.value as? String, "Off", "off again, as an earlier run found it")
    }

    /// **Fills** is under Rock, which has one, and gone with Funk, which hasn't. It stays as it was left, and is still on
    /// once the app has been closed and opened again.
    @MainActor
    func testFillsIsUnderAGrooveThatHasOneAndIsKept() {
        var app = launchApp()
        let play = "Play a groove"
        XCTAssertTrue(tap(openMetronome(in: app), until: app.switches[play], in: app), "the Groove page did not open")
        let hasOne = NSPredicate(format: "label BEGINSWITH 'Fills'")
        var fills = app.switches.matching(hasOne).firstMatch
        row("Rock", in: app).tap()
        XCTAssertTrue(turnOff(fills, in: app), "no Fills under Rock")
        snapshot("groove-fills-off", in: app)
        XCTAssertTrue(turnOn(fills, in: app), "Fills didn't turn on")
        snapshot("groove-fills-on", in: app)

        row("Funk", in: app).tap()
        XCTAssertTrue(waitForDisappearance(of: fills), "Funk has no fill to turn on")
        row("Rock", in: app).tap()
        XCTAssertTrue(fills.waitForExistence(timeout: Self.uiTimeout), "back with Rock")
        XCTAssertEqual(fills.value as? String, "1", "as it was left")

        app = launchApp()
        fills = app.switches.matching(hasOne).firstMatch
        XCTAssertTrue(tap(openMetronome(in: app), until: app.switches[play], in: app), "the Groove page did not open")
        XCTAssertTrue(fills.waitForExistence(timeout: Self.uiTimeout), "Rock wasn't kept, or its Fills wasn't")
        XCTAssertEqual(fills.value as? String, "1", "kept")
        XCTAssertTrue(turnOff(fills, in: app), "Fills didn't turn off")
    }

    /// The whole list, top to bottom, for the eye: every groove 4/4 has, and what each says it plays.
    @MainActor
    func testEveryGrooveInFourIsListed() {
        let app = launchApp()
        XCTAssertTrue(tap(openMetronome(in: app), until: app.switches["Play a groove"], in: app),
                      "the Groove page did not open")
        for title in ["Rock", "Funk", "R&B", "Boom bap", "Lo-fi", "Afrobeats", "Sangotedo Rhythm", "Bossa nova", "Jazz",
                      "Walking Jazz", "Shuffle", "Molawa's Groove", "Lekside's Groove", "Raven's Groove",
                      "Deco's Groove", "AB's Groove"] {
            XCTAssertTrue(findByScrolling(row(title, in: app), in: app), "\(title) isn't in the list")
            if ["Bossa nova", "AB's Groove"].contains(title) { snapshot("grooves to \(title)", in: app) }
        }
        XCTAssertFalse(row("Ballad", in: app).exists, "one in 6/8 is listed in 4/4")
    }

    /// A groove this Red Moon doesn't have isn't swapped for Rock: the tile and the page say so, and another can be
    /// picked (ADR 0389). The launch arguments stand in for what a newer app left in the settings.
    @MainActor
    func testAGrooveFromANewerAppSaysSoAndCanBeReplaced() {
        let app = launchApp(extraArguments: ["-metronomeGroove", "samba", "-metronomeGrooveOn", "YES"])
        let tile = openMetronome(in: app)
        XCTAssertEqual(tile.value as? String, "Needs a newer Red Moon")
        snapshot("groove-newer-tile", in: app)
        let play = app.switches["Play a groove"]
        XCTAssertTrue(tap(tile, until: play, in: app), "the Groove page did not open")
        let line = app.staticTexts.matching(
            NSPredicate(format: "label BEGINSWITH 'This groove came from a newer Red Moon'")).firstMatch
        XCTAssertTrue(line.waitForExistence(timeout: Self.uiTimeout), "the page doesn't say why the drums rest")
        let rock = row("Rock", in: app)
        XCTAssertFalse(rock.isSelected, "Rock isn't what was picked")
        snapshot("groove-newer-page", in: app)

        rock.tap()
        XCTAssertTrue(rock.isSelected, "Rock is marked once picked")
        XCTAssertTrue(waitForDisappearance(of: line), "the line stays once a groove it has is picked")
        app.navigationBars["The band"].buttons["Done"].tap()
        XCTAssertTrue(scrollIntoView(tile, in: app))
        XCTAssertEqual(tile.value as? String, "Rock")

        XCTAssertTrue(tap(tile, until: play, in: app), "the Groove page did not open again")
        XCTAssertTrue(turnOff(play, in: app), "the drums didn't turn off")
    }
}
