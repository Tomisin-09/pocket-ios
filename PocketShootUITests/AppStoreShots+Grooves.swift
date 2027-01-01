import XCTest

/// **The Groove page** (ADR 0430), taken twice over: once without the *Originals*, the five grooves that carry people's
/// names, and once with all five in view. Which of them goes on the App Store is chosen by looking at the two side by side
/// (Tomisin, 2026-12-31), so nothing else in the pictures differs: *Rock* is picked in both, and its two bars are over.
///
/// The Originals are the page's last family. A 6.3-inch iPhone's screen ends over their heading, so the first is taken on one;
/// a Pro Max is taller and would have a row of them cut through the middle. The second is scrolled, on a Pro Max.
extension AppStoreShots {
    private static let originals = ["Molawa's", "Lekside's", "Raven's", "Deco's", "AB's"].map { "\($0) Groove" }

    @MainActor
    func testTheGrooves() {
        let app = launchForShoot()
        openTheGroovePage(in: app)

        // Any part of one, not the whole of it: a tile cut by the foot of the screen still shows whose it is.
        let window = app.windows.firstMatch.frame
        for name in Self.originals {
            let tile = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
            XCTAssertFalse(tile.exists && tile.frame.intersects(window), """
                '\(name)' is in the picture that should have none of them. It wants a 6.3-inch iPhone: this screen is \
                \(Int(window.height)) points tall.
                \(stepLog)
                """)
        }
        // The jazz row runs off the foot of the screen by a point or two, as a page that scrolls does.
        capture(app, slug: "appstore/grooves", assertingOnScreen: "The band",
                alsoRequiring: ["Listen to Rock", "grooveSetTempo"],
                orBeginningWith: ["Rock, 100 BPM", "Bossa nova,"])
    }

    @MainActor
    func testTheGroovesWithTheOriginals() {
        let app = launchForShoot()
        openTheGroovePage(in: app)

        // Dragged and held, never flung: just far enough for the last of them to clear the home indicator, so as much of
        // Rock's card as there's room for stays in the picture.
        let window = app.windows.firstMatch.frame
        let lastOne = NSPredicate(format: "label BEGINSWITH %@", Self.originals.last ?? "")
        let last = app.buttons.matching(lastOne).firstMatch
        dragUp(in: app, called: "AB's Groove") {
            last.exists ? last.frame.maxY - (window.maxY - Self.homeIndicatorClearance) : 120
        }
        // That can leave the line under Rock's name half behind the page's tabs. Then it goes the rest of the way.
        let page = app.scrollViews.containing(.button, identifier: "grooveSetTempo").firstMatch
        let words = app.staticTexts["Straight and steady"]
        dragUp(in: app, called: "Rock's own words") {
            words.exists && words.frame.minY < page.frame.minY ? words.frame.maxY - page.frame.minY : 0
        }
        capture(app, slug: "appstore/grooves-originals", assertingOnScreen: "The band",
                alsoRequiring: ["Listen to Rock"], orBeginningWith: Self.originals)
    }

    /// Drags the page up until there's nothing left to go. The drag starts on a family's name, which isn't a button, and
    /// asks for ten points more than it wants: a scroll view gives the first ten to telling a drag from a tap.
    @MainActor
    private func dragUp(in app: XCUIApplication, called name: String, until pointsToGo: () -> CGFloat) {
        let handle = app.staticTexts["African and Latin"]
        XCTAssertTrue(handle.waitForExistence(timeout: Self.shootTimeout), "no families on the page.\n\(stepLog)")
        for _ in 0..<8 {
            let points = pointsToGo()
            guard points > 0 else { return }
            let start = handle.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -min(points + 10, 160))),
                        withVelocity: .slow, thenHoldForDuration: 0.4)
            note("dragged the page up for \(name), which had \(Int(points)) points to go")
        }
    }

    /// Home ▸ Metronome ▸ Groove, with Rock picked and heard to its end: picking one plays two bars of it, and its button says
    /// *Stop* until they're over.
    @MainActor
    private func openTheGroovePage(in app: XCUIApplication) {
        tapHomeCard("Metronome, standalone click and tempo trainer", in: app,
                    arrivingAt: app.buttons["Tap to set tempo"].firstMatch)
        let tile = app.buttons["Groove settings"]
        scrollIntoFrame(tile, called: "the Groove tile", in: app)
        tap(tile, labelled: "the Groove tile", revealing: app.switches["Play a groove"], called: "the Groove page")

        let rock = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Rock,")).firstMatch
        XCTAssertTrue(rock.waitForExistence(timeout: Self.shootTimeout), "no Rock to pick.\n\(stepLog)")
        // Once: a second tap would only stop it.
        rock.tap()
        note("picked Rock")
        XCTAssertTrue(app.buttons["Listen to Rock"].waitForExistence(timeout: Self.shootTimeout),
                      "Rock's two bars never ended, or it was never picked.\n\(stepLog)")
        XCTAssertTrue(rock.isSelected, "Rock isn't the one picked.\n\(stepLog)")
        note("Rock is picked, and its two bars are over")
    }
}
