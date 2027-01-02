import XCTest

/// Taking the picture, and what's kept beside it. Split out of `ManualShotCase.swift`, which was at the 400-line cap.
extension ManualShotCase {

    /// The screen as it is now.
    ///
    /// `app.screenshot()` photographs **this app**, and two figures in the manual were of something
    /// else drawn over it: the system document picker is `com.apple.DocumentManagerUICore`, a
    /// separate process, and an app-scoped screenshot of it comes back as a clean picture of the
    /// library with no picker in it — the wrong-subject failure, arriving through the camera
    /// rather than through a missed tap. `XCUIScreen.main.screenshot()` takes the display. An iPad's always do, and a phone's
    /// on its side: there `app.screenshot()` is the right size with most of the screen cut off (ADR 0413 D6).
    /// Not the default, because the display shot also carries the simulator's own status bar
    /// rather than the app's view of it, and ninety-odd figures are better off with the narrower
    /// one they have always used.
    @MainActor
    func photograph(_ app: XCUIApplication, wholeDisplay: Bool = false) -> XCUIScreenshot {
        let window = app.windows.firstMatch.frame
        let whole = wholeDisplay || UIDevice.current.userInterfaceIdiom == .pad || window.width > window.height
        return whole ? XCUIScreen.main.screenshot() : app.screenshot()
    }

    /// Attach a picture under its figure's name, with the steps that led to it.
    @MainActor
    func keep(_ picture: XCUIScreenshot, of app: XCUIApplication, slug: String, screen title: String,
              shared: [String] = []) {
        let shot = turnedPhone(picture).map { XCTAttachment(image: $0) } ?? XCTAttachment(screenshot: picture)
        shot.name = slug.replacingOccurrences(of: "/", with: "-") + moonSuffix
        shot.lifetime = .keepAlways
        add(shot)

        // The context, stored beside the image. An image whose recorded screen is missing or
        // surprising is the one to open first when auditing the set.
        let serves = shared.isEmpty ? "" : "also serves: \(shared.joined(separator: ", "))\n"
        let context = XCTAttachment(string: "slug: \(slug)\n\(serves)screen: \(title)\nsteps:\n\(stepLog)")
        context.name = "\(shot.name ?? slug).context"
        context.lifetime = .keepAlways
        add(context)

        // The accessibility tree, when the audit is switched on (ADR 0213). Third artefact, same
        // states, no extra navigation — see `ManualShotCase+Accessibility.swift` for why it rides
        // here rather than owning a walk of its own, and for what it cannot see.
        if Self.accessibilityAuditIsOn {
            let tree = XCTAttachment(string: accessibilityDump(of: app, slug: slug, screen: title))
            tree.name = "\(shot.name ?? slug).ax"
            tree.lifetime = .keepAlways
            add(tree)
        }
        photographAtLargeText(app, slug: slug, screen: title)
    }

    /// A phone on its side, turned the way it's read. The display's picture comes back as the phone was held, with a tag that
    /// says to turn it, and what builds the figures reads the pixels and not the tag. An iPad's keeps its tag, which
    /// `appstore-frames.swift` reads. `nil` for a phone held upright.
    @MainActor private func turnedPhone(_ picture: XCUIScreenshot) -> UIImage? {
        let image = picture.image
        guard UIDevice.current.userInterfaceIdiom == .phone, image.size.width > image.size.height else { return nil }
        let format = UIGraphicsImageRendererFormat()
        format.scale = image.scale
        format.opaque = true
        format.preferredRange = .standard
        return UIGraphicsImageRenderer(size: image.size, format: format).image { _ in image.draw(at: .zero) }
    }

    /// Shoot a screen that **changes by itself**, at the moment `subject` says `moment`.
    ///
    /// The Metronome's chord card counts down on every beat, and by the time `capture` has asserted what's on screen it says
    /// something else. So the picture comes first here, and `subject` is read on both sides of it: if it said the same before
    /// and after, that's what's in the picture. If it didn't, the picture is dropped and the moment waited for again.
    @MainActor
    func captureMoment(_ app: XCUIApplication, slug: String, screen name: String,
                       when subject: XCUIElement, says moment: String, within patience: TimeInterval = 120,
                       file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(subject.waitForExistence(timeout: Self.shootTimeout),
                      "nothing to wait on for \(slug).\n\(stepLog)", file: file, line: line)
        let start = Date()
        var said: [String] = []
        while Date().timeIntervalSince(start) < patience {
            let now = subject.label
            guard now == moment else {
                if said.last != now { said.append(now) }
                continue
            }
            let picture = photograph(app)
            guard subject.label == moment else {
                note("'\(moment)' was over before the picture was, so waiting for the next one")
                continue
            }
            note("'\(moment)' before the picture and after it")
            return keep(picture, of: app, slug: slug, screen: name)
        }
        XCTFail("""
            never caught '\(moment)' for \(slug) in \(Int(patience)) seconds. It said:
            \(said.suffix(40).joined(separator: "\n"))
            \(stepLog)
            """, file: file, line: line)
    }

    /// **Home is shot on its own, before anything is played.** *Jump back in* offers whatever was practised
    /// last, so after a drill's picture Home says *Last practised 14 seconds ago*, and a different time in each
    /// of the eight moons. Both happened on 2026-12-31, in green runs: XCTest takes a class's tests in the
    /// order of their names, and the drill's comes first.
    @MainActor
    func requireNothingJustPractised(in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let song = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", "Slow Bend")).firstMatch
        XCTAssertTrue(song.waitForExistence(timeout: Self.shootTimeout),
                      "Home isn't offering Slow Bend, the seed's made-up song.\n\(stepLog)", file: file, line: line)
        let recent = ["second ago", "seconds ago", "minute ago", "minutes ago"]
            .map { NSPredicate(format: "label CONTAINS %@", $0) }
        let justNow = app.descendants(matching: .any)
            .matching(NSCompoundPredicate(orPredicateWithSubpredicates: recent)).firstMatch
        XCTAssertFalse(justNow.exists, """
            Home says '\(justNow.label)', because another test in this run has just played something. \
            Shoot this one alone: POCKET_SHOOT_ONLY=<class>/<this test>.
            \(stepLog)
            """, file: file, line: line)
    }

    // MARK: - In the picture

    /// The window an element has to be inside, **with half a point of give**, because a frame comes back with the arithmetic
    /// still in it: a routine's strip, edge to edge, is 402.00000000000006 points wide in a window of 402, and `contains`
    /// calls that outside (2026-12-31, twice).
    @MainActor
    func edges(of app: XCUIApplication) -> CGRect { app.windows.firstMatch.frame.insetBy(dx: -0.5, dy: -0.5) }

    /// Is this element in the **photograph** — not merely in the accessibility tree?
    ///
    /// `exists` was the original check here, and it is not the same question. A scrolled-away section
    /// stays in the tree at its true offset, so an element metres above the top of the screen reports
    /// `exists == true` for as long as its scroll view holds it. `journal/progress` was shot that way
    /// and passed: the run asserted `THIS WEEK`, the tree agreed, and the image that came back showed
    /// This month and All-time with This week nowhere in it. A green run, a clean picture, the wrong
    /// figure — which is the one failure this whole file is written against, arriving through the
    /// assertion meant to prevent it.
    ///
    /// Full containment, not intersection: a section sliced by the edge of the frame is not a section
    /// the reader can see, and half a bar chart in a manual is worse than a missing one.
    ///
    /// Occlusion is a separate problem this cannot see — the navigation bar is translucent and draws
    /// over content that is legitimately inside the window. That is a matter of how a figure is
    /// composed rather than what is asserted about it, and is handled by not scrolling a header under
    /// the bar in the first place.
    /// Takes a **query**, not an element, and asks whether *any* match is in the picture.
    ///
    /// Both halves of that matter. `element.frame` throws outright when its query matches more than
    /// one thing — `Start`, `Done` and `Less` each match a button and the label inside it — and
    /// `exists` does not, so the first version of this sailed through the existence gate and then
    /// failed five tests with `Multiple matching elements found`. Taking `.firstMatch` would have
    /// silenced that while introducing something worse: a screen showing two `More`s would be judged
    /// on whichever the query reached first, which may be the one scrolled off the top.
    @MainActor
    func isInFrame(_ query: XCUIElementQuery, of app: XCUIApplication) -> Bool {
        let window = edges(of: app)
        return query.allElementsBoundByAccessibilityElement.contains { candidate in
            let frame = candidate.frame
            return !frame.isEmpty && window.contains(frame)
        }
    }

    /// `isInFrame`, asked again for a few seconds, for a screen that has only just arrived. If it never comes, where it was
    /// goes in the step log.
    @MainActor
    func comesIntoFrame(_ query: XCUIElementQuery, of app: XCUIApplication, within seconds: TimeInterval = 5) -> Bool {
        let limit = Date().addingTimeInterval(seconds)
        while !isInFrame(query, of: app) {
            guard Date() < limit else {
                let window = edges(of: app)
                note("outside \(window): \(query.allElementsBoundByAccessibilityElement.map { "\($0.frame)" })")
                return false
            }
            RunLoop.current.run(until: Date().addingTimeInterval(0.3))
        }
        return true
    }
}
