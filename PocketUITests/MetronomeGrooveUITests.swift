import XCTest

/// **The Groove page** (ADR 0361 D9): the tile opens it, the groove picked there is marked and is what the
/// tile says, and the Mix page has the drums' fader. Picks Rock first, so whatever an earlier run left
/// doesn't matter, and turns the drums off again at the end.
final class MetronomeGrooveUITests: UITestCase {

    @MainActor
    private func snapshot(_ name: String, in app: XCUIApplication) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// Flip a switch to off: `turnOn`'s twin.
    @MainActor
    private func turnOff(_ toggle: XCUIElement) -> Bool {
        for _ in 0..<3 where toggle.value as? String != "0" {
            toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
            let switched = expectation(for: NSPredicate(format: "value == %@", "0"), evaluatedWith: toggle)
            _ = XCTWaiter().wait(for: [switched], timeout: 3)
        }
        return toggle.value as? String == "0"
    }

    @MainActor
    func testAGroovePickedIsMarkedIsWhatTheTileSaysAndHasAFader() {
        let app = launchApp()
        let card = app.buttons["Metronome, standalone click and tempo trainer"]
        XCTAssertTrue(card.waitForExistence(timeout: Self.uiTimeout), "no Metronome tile on Home")
        XCTAssertTrue(scrollIntoView(card, in: app), "Metronome tile not reachable by scrolling")
        XCTAssertTrue(tap(card, until: app.buttons["Start"], in: app), "the metronome did not open")
        let tile = app.buttons["Groove settings"]
        XCTAssertTrue(scrollIntoView(tile, in: app), "no Groove tile in the band")
        let play = app.switches["Play a groove"]
        XCTAssertTrue(tap(tile, until: play, in: app), "the Groove page did not open")

        let rock = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Rock'")).firstMatch
        let jazz = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Jazz'")).firstMatch
        XCTAssertTrue(rock.waitForExistence(timeout: Self.uiTimeout), "no Rock to pick")
        rock.tap()
        XCTAssertTrue(rock.isSelected, "Rock is marked once picked")
        XCTAssertTrue(rock.label.contains("Hi-hat eighths"), "each groove says what it plays: \(rock.label)")
        XCTAssertTrue(turnOn(play, in: app), "the drums didn't turn on")
        snapshot("groove-page", in: app)
        jazz.tap()
        XCTAssertTrue(jazz.isSelected, "Jazz is marked once picked")
        XCTAssertFalse(rock.isSelected, "and Rock no longer is")
        snapshot("groove-jazz", in: app)

        let parts = app.segmentedControls.containing(NSPredicate(format: "label == %@", "Click")).firstMatch
        parts.buttons["Mix"].tap()
        let fader = app.descendants(matching: .any)["Groove level"]
        XCTAssertTrue(fader.waitForExistence(timeout: Self.uiTimeout), "the Mix page has a Groove fader")
        XCTAssertEqual(fader.value as? String, "80 percent", "the drums start at 80%")
        snapshot("groove-mix", in: app)

        app.navigationBars["The band"].buttons["Done"].tap()
        XCTAssertTrue(scrollIntoView(tile, in: app))
        XCTAssertEqual(tile.value as? String, "Jazz", "the tile says the groove picked")
        snapshot("groove-tile", in: app)

        XCTAssertTrue(tap(tile, until: play, in: app), "the Groove page did not open again")
        XCTAssertTrue(turnOff(play), "the drums didn't turn off")
        app.navigationBars["The band"].buttons["Done"].tap()
        XCTAssertTrue(scrollIntoView(tile, in: app))
        XCTAssertEqual(tile.value as? String, "Off", "off again, as an earlier run found it")
    }
}
