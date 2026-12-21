import XCTest

/// The shared launch seam for every UI test (ADR 0146 pass 2).
///
/// Before this, each test opened with the same three lines — `continueAfterFailure = false`, append
/// `-uiTesting`, `launch()` — and then guessed at first-launch seeding with a 20-second
/// `waitForExistence` on whatever content it happened to want first. Those guesses were the flake:
/// seeding has no completion signal, so the number was chosen to be "probably enough" and a loaded
/// runner made it not enough. `PracticeRunUITests` failed on `main` that way, on a PR that touched
/// nothing in the failing path.
///
/// `launchApp()` replaces the guessing with **one** wait, on a signal the app actually raises. Two
/// things follow from that:
///
/// - Every assertion after it is against a settled app, so the generous timeouts drop to
///   `Self.uiTimeout`. A wait that is long "just in case" hides how long things really take, and
///   turns a genuine hang into a slow pass.
/// - The failure sentence becomes *"first-launch seeding never completed"* rather than *"no seeded
///   exercise to tap"* — the first names the cause, the second names a symptom three screens away.
///
/// Deliberately **no `setUp` override.** `XCTestCase.setUp` is nonisolated and an override cannot add
/// isolation its superclass method lacks, so main-actor work there compiles locally and fails CI's
/// stricter Swift 6 (that burn is recorded in ADR 0146 and cost a red CI run once already). Launching
/// from the `@MainActor` test body sidesteps it entirely.
class UITestCase: XCTestCase {

    /// The wait for anything that is merely a screen transition or a query settling. Generous enough
    /// for a loaded runner, short enough that a real hang fails in reasonable time rather than
    /// stalling the suite.
    static let uiTimeout: TimeInterval = 10

    /// The one long wait in the suite: cold-install seeding writes the first-run exercises, a routine and a
    /// demo song that decodes off-main. This is the only place a number this big is justified,
    /// because it is the only wait covering genuinely variable work.
    static let seedingTimeout: TimeInterval = 60

    /// A freshly launched Home can take a tap and do nothing (`tap(_:until:in:)`), so it gets a moment before
    /// the first touch. XCTest's slow waits used to give it one by accident (ADR 0385).
    static let launchRest: TimeInterval = 1

    /// Launch the app and return only once first-launch seeding has actually finished.
    ///
    /// Every test starts here. A test that queried the app before seeding completed is what pass 1
    /// papered over with retries; routing all four files through one function means a new test
    /// cannot forget the wait, which is the part that makes this hold over time.
    /// - Parameter extraArguments: launch arguments appended after `-uiTesting`. The manual shoot
    ///   passes `-seedScreenshots` and `-seedHistory` this way (ADR 0165 Phase 5); ordinary tests
    ///   pass nothing and get the same launch they always had.
    @MainActor
    @discardableResult
    func launchApp(extraArguments: [String] = [],
                   file: StaticString = #filePath, line: UInt = #line) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += [UITestHooks.launchArgument] + extraArguments
        app.launch()

        let seeded = app.otherElements[UITestHooks.homeSeedingComplete]
        XCTAssertTrue(
            seeded.waitForExistence(timeout: Self.seedingTimeout),
            """
            first-launch seeding never completed within \(Int(Self.seedingTimeout))s.
            Home renders before its seeding `.task` finishes; the app raises \
            '\(UITestHooks.homeSeedingComplete)' when it does. If Home is on screen but this never \
            appeared, suspect the seeding task (or the marker in HomeView) — not the assertion that \
            failed after it.
            """,
            file: file, line: line)
        RunLoop.current.run(until: Date().addingTimeInterval(Self.launchRest))
        return app
    }

    /// Scroll `element` into a tappable position, stopping as soon as it is hittable **or** the view
    /// has stopped moving.
    ///
    /// Replaces `while !element.isHittable && swipes < 6 { app.swipeUp() }`, which was wrong in both
    /// directions: a fixed swipe budget overshoots a short list (scrolling past the target, or
    /// bouncing at the end while the counter burns down) and under-reaches a long one. Watching the
    /// element's own frame instead makes the stop condition a fact about the app rather than a guess
    /// about how many swipes a layout needs.
    ///
    /// It stops when the element is `inReach`, not merely `isHittable`: iOS 18 calls a row hittable with a
    /// few points of it showing under the home indicator, and the tap there goes to the system. A leftover
    /// drill one row long put *Alternate Picking* there on CI, and four tests tapped nothing.
    ///
    /// Returns whether it ended up in reach, or, once the view stops moving, whether it's hittable where it
    /// rests (a control pinned to the foot of the screen can't be scrolled any higher), so callers can
    /// assert with their own message.
    @MainActor
    @discardableResult
    func scrollIntoView(_ element: XCUIElement, in app: XCUIApplication, maxSwipes: Int = 10) -> Bool {
        guard element.exists else { return false }
        if inReach(element, in: app) { return true }

        var lastFrame = element.frame
        for _ in 0..<maxSwipes {
            app.swipeUp()
            guard element.exists else { return false }
            if inReach(element, in: app) { return true }
            // The frame not moving means the scroll view is already at its limit; more swipes would
            // only rubber-band. Bail rather than spend the rest of the budget on a foregone result.
            if element.frame == lastFrame { return element.isHittable }
            lastFrame = element.frame
        }
        return inReach(element, in: app)
    }

    /// Swipe until `element` is drawn, then into reach with `scrollIntoView`. A List or Form draws only the
    /// rows near the screen, so a seeded drill pushed down by a few leftover drills isn't in the tree at
    /// all: waiting for it fails, and `scrollIntoView` gives up on it before its first swipe. A short wait
    /// comes first, so a screen still filling in isn't swiped past.
    @MainActor
    func findByScrolling(_ element: XCUIElement, in app: XCUIApplication, maxSwipes: Int = 8) -> Bool {
        if !element.waitForExistence(timeout: 3) {
            for _ in 0..<maxSwipes where !element.exists { app.swipeUp() }
        }
        return scrollIntoView(element, in: app, maxSwipes: maxSwipes)
    }

    /// Whole on screen and clear of the home indicator, so a tap lands on it. `isHittable` alone isn't
    /// enough: iOS 18 says it of a button with 11 points showing at the foot of the screen.
    @MainActor
    func inReach(_ element: XCUIElement, in app: XCUIApplication) -> Bool {
        guard element.exists, element.isHittable else { return false }
        let window = app.windows.firstMatch.frame
        return element.frame.minY >= window.minY && element.frame.maxY <= window.maxY - Self.homeIndicatorClearance
    }

    /// Scroll back up until `element` is clear of `bar`. Content scrolled up slides under a floating bar,
    /// where `inReach` still passes but a tap lands on the bar. On a 375-point phone, placing notes in
    /// Name the notes scrolls the neck into view and the strip under the bar. The drag starts in the
    /// margin, since a drag that starts on a control never scrolls.
    @MainActor
    func backUp(to element: XCUIElement, under bar: XCUIElement, in app: XCUIApplication) -> Bool {
        for _ in 0..<6 where element.frame.minY < bar.frame.maxY {
            let below = app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.75))
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.35))
                .press(forDuration: 0.05, thenDragTo: below, withVelocity: .default, thenHoldForDuration: 0.3)
        }
        return element.frame.minY >= bar.frame.maxY && inReach(element, in: app)
    }

    /// The strip at the foot of the screen a touch can't reach an app through.
    static let homeIndicatorClearance: CGFloat = 40

    /// Wait for `element` to go away — the mirror of `waitForExistence`, which XCTest doesn't ship.
    @MainActor
    func waitForDisappearance(of element: XCUIElement,
                              timeout: TimeInterval = UITestCase.uiTimeout) -> Bool {
        let gone = expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: element)
        return XCTWaiter().wait(for: [gone], timeout: timeout) == .completed
    }

    /// Wait for `element` to carry `label`. For an element that is already on screen while the thing
    /// that changes it is still happening — a button under a sheet that is dismissing — reading
    /// `.label` outright asks what it said at an instant, not what it settled on.
    @MainActor
    func waitForLabel(_ label: String, on element: XCUIElement,
                      timeout: TimeInterval = UITestCase.uiTimeout) -> Bool {
        let settled = expectation(for: NSPredicate(format: "label == %@", label), evaluatedWith: element)
        return XCTWaiter().wait(for: [settled], timeout: timeout) == .completed
    }

    /// Wait until `element` stops moving: two reads of its frame, 0.3 s apart, that agree. A tap is
    /// aimed at the frame read just before it, so a moving target is missed. A list still coasting from
    /// a swipe takes the tap as "stop scrolling". A panel header sliding up while the panel above it
    /// folds is tapped where it *was*, which is wherever the next header has slid to.
    @MainActor
    func settled(_ element: XCUIElement) -> Bool {
        var last = element.frame
        for _ in 0..<10 {
            usleep(300_000)
            let now = element.frame
            if now == last { return true }
            last = now
        }
        return false
    }

    /// Tap `control` until `destination` appears. A freshly launched Home can take a tap and do
    /// nothing — the card is in the tree and hittable, the touch lands before the screen settles, and
    /// the app is left where it was — so a single tap and a wait for the next screen fails on
    /// whichever run happens to be fastest. A control that has gone means the tap did land, and the
    /// destination is only slow.
    @MainActor
    func tap(_ control: XCUIElement, until destination: XCUIElement,
             in app: XCUIApplication, attempts: Int = 3) -> Bool {
        for _ in 0..<attempts {
            guard control.exists else { return destination.waitForExistence(timeout: Self.uiTimeout) }
            guard scrollIntoView(control, in: app) else { return false }
            control.tap()
            if destination.waitForExistence(timeout: 3) { return true }
        }
        return destination.exists
    }

    /// Turn a switch on, tapping its control (`control(of:in:)`): a switch with a label spans its whole row,
    /// and a tap on its middle lands on the label. Says whether it ended up on.
    @MainActor
    func turnOn(_ toggle: XCUIElement, in app: XCUIApplication) -> Bool { flip(toggle, to: "1", in: app) }

    /// Turn a switch off: `turnOn`'s twin. Scrolls only down the page, so call it while the switch is
    /// on screen or below.
    @MainActor
    func turnOff(_ toggle: XCUIElement, in app: XCUIApplication) -> Bool { flip(toggle, to: "0", in: app) }

    @MainActor
    private func flip(_ toggle: XCUIElement, to value: String, in app: XCUIApplication) -> Bool {
        guard toggle.waitForExistence(timeout: Self.uiTimeout), scrollIntoView(toggle, in: app) else {
            return false
        }
        for _ in 0..<3 where toggle.value as? String != value {
            control(of: toggle, in: app).tap()
            let switched = expectation(for: NSPredicate(format: "value == %@", value), evaluatedWith: toggle)
            _ = XCTWaiter().wait(for: [switched], timeout: 3)
        }
        return toggle.value as? String == value
    }

    /// Where a switch is tapped. In a List row on iOS 18 the switch is the whole row, 362 pt wide, and
    /// its control a second, unlabelled switch at the row's right end: 95 % across the row lands on the
    /// control's last tenth of a point, and the tap does nothing (PR #519's full UI run, 2026-12-12). So
    /// the control is tapped in its middle when there is one, and the switch's trailing end when not.
    @MainActor
    private func control(of toggle: XCUIElement, in app: XCUIApplication) -> XCUICoordinate {
        let row = toggle.frame
        let inner = app.switches.allElementsBoundByIndex.first { $0.frame.width < row.width && row.contains($0.frame) }
        return inner?.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            ?? toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5))
    }

    // MARK: - Text fields

    /// Empty a text field: select what's in it, delete, and repeat until it is actually empty.
    ///
    /// The obvious one-liner — tap, then one delete per character — is wrong three ways, and each has
    /// failed on CI while passing locally.
    ///
    /// An empty SwiftUI `TextField` reports its **placeholder** as its `value`, so the count has to
    /// come from a value that is really text.
    ///
    /// **A tap doesn't reliably put the caret anywhere.** A plain `tap()` lands it mid-string, at the
    /// edge of the word under the touch. And on iOS 18 a tap in the empty space past the end of a
    /// `TextField`'s text doesn't move the caret at all (XCUI reports the field there as its whole form
    /// row, 362×44, where iOS 26 reports the field itself, 338×22). On CI's iOS 18.5 that is how
    /// *New exercise*'s name test failed (ADR 0334): the tap that focused the field put the caret in
    /// front of "fret 5", the tap meant to move it to the end left it there, so the deletes cleared
    /// "A minor pentatonic · " and the typed "My box" went in front of the rest: "My boxfret 5". A
    /// **triple tap** selects everything in a single-line field on both iOS 18.5 and 26.5 (measured),
    /// and the first delete takes the selection; in a multi-line field it takes the paragraph.
    ///
    /// **A single burst of N deletes does not reliably delete N characters.** A fresh install seeds
    /// Morning Routine with ADR 0177's description, about 130 characters; on CI's slower runner one
    /// burst left 17 characters behind on the first attempt and 58 on the retry.
    ///
    /// So the value is re-read and the select and delete repeated until the field is empty, which
    /// converges whatever a round left behind. The bound keeps a field that genuinely will not clear
    /// from spinning: it fails, naming what is still in there.
    @MainActor
    func clear(_ field: XCUIElement, called name: String = "the field", rounds: Int = 10,
               file: StaticString = #filePath, line: UInt = #line) {
        for _ in 0..<rounds {
            guard let value = field.value as? String,
                  !value.isEmpty, value != field.placeholderValue else { return }
            field.tap(withNumberOfTaps: 3, numberOfTouches: 1)
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: value.count + 2))
        }
        let left = field.value as? String ?? ""
        XCTAssertTrue(left.isEmpty || left == field.placeholderValue,
                      "\(name) would not clear in \(rounds) rounds — it still reads “\(left)”",
                      file: file, line: line)
    }

    // MARK: - The share sheet (ADR 0236)

    /// The suite's other long wait, for the same reason: the work is genuinely variable, and it isn't
    /// ours. `ActivityListView` is the app's own frame for the sheet and is up within about three
    /// seconds. What fills it (the file's name, the activities) is drawn by a system service out of
    /// process, and that is the slow part: about two seconds as a rule on CI, but 11 and 16 s on two
    /// runs in seven (#364, #367), the screen dimmed and the sheet empty, then right. It had 10 s.
    static let shareSheetTimeout: TimeInterval = 30

    /// The share sheet is up, and something in it is labelled as `name` describes: the file the export
    /// staged, as the sheet's header names it. A file URL's sheet names it without its extension.
    ///
    /// The tree is the witness, not a screenshot. If it fails, it says which of two things happened: the
    /// sheet never filled in, or it filled in on something else, and then what it said instead.
    @MainActor
    func assertShareSheetOpens(showing name: NSPredicate, in app: XCUIApplication,
                               file: StaticString = #filePath, line: UInt = #line) {
        let sheet = app.otherElements["ActivityListView"]
        XCTAssertTrue(sheet.waitForExistence(timeout: Self.shareSheetTimeout),
                      "nothing opened the share sheet", file: file, line: line)
        let named = sheet.descendants(matching: .any).matching(name).firstMatch
        if named.waitForExistence(timeout: Self.shareSheetTimeout) { return }

        let said = sheet.descendants(matching: .any).allElementsBoundByIndex
            .map { $0.label }.filter { !$0.isEmpty }
        XCTFail(said.isEmpty
                ? "the share sheet opened but never filled in within \(Int(Self.shareSheetTimeout))s"
                : "the share sheet opened, but not on the file expected (\(name.predicateFormat)): it says \(said)",
                file: file, line: line)
    }

    // MARK: - The Practice hub (ADR 0257)

    /// Open one of Practice's libraries from the hub, by its shelf's **All N ›** link.
    ///
    /// The hub is shelves, not a list, so there is no cell to find. The link keeps the label its row
    /// had, `Exercises, 43` (ADR 0257 D8), and is found by that prefix. It is scrolled until the whole
    /// link is clear of the home indicator first, because iOS 18 calls a sliver at the foot of the
    /// screen hittable and gives the tap to the system.
    @MainActor
    func openPracticeLibrary(_ name: String, in app: XCUIApplication) {
        let link = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "\(name), ")).firstMatch
        XCTAssertTrue(link.waitForExistence(timeout: Self.uiTimeout), "no \(name) shelf on Practice")
        XCTAssertTrue(scrollIntoReach(link, in: app), "the \(name) shelf's All link isn't reachable")
        XCTAssertTrue(tap(link, until: app.navigationBars[name], in: app), "the \(name) library didn't open")
    }

    // MARK: - Today's session (ADR 0354)

    /// **Start today's session** on the screen in front → the question screen.
    ///
    /// Home and Practice draw the same button (D7), and a screen under a pushed one can stay in the
    /// tree, so with Practice open there may be two. The one taken is the one that can be tapped.
    @MainActor
    func openTodaysSession(in app: XCUIApplication) {
        let doors = app.buttons.matching(identifier: "Start today's session")
        XCTAssertTrue(doors.firstMatch.waitForExistence(timeout: Self.uiTimeout), "no Start today's session")
        let door = doors.allElementsBoundByIndex.first(where: \.isHittable) ?? doors.firstMatch
        XCTAssertTrue(tap(door, until: app.staticTexts["How long have you got?"], in: app),
                      "the question screen never opened")
    }

    /// The question screen's **Edit goals** → the Goals sheet, on its Today tab.
    @MainActor
    func openGoalsSheet(in app: XCUIApplication) {
        let edit = app.buttons["Edit goals"]
        XCTAssertTrue(edit.waitForExistence(timeout: Self.uiTimeout), "no Edit goals under the question")
        XCTAssertTrue(tap(edit, until: app.navigationBars["Goals"], in: app), "the Goals sheet never opened")
    }

    /// Scroll until `element` is wholly on screen and at least 40 pt above the bottom — not merely
    /// `isHittable`, which on iOS 18 is true of a few points showing under the home indicator.
    @MainActor
    func scrollIntoReach(_ element: XCUIElement, in app: XCUIApplication) -> Bool {
        for _ in 0..<8 where !inReach(element, in: app) {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75))
                .press(forDuration: 0.05,
                       thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)),
                       withVelocity: .default, thenHoldForDuration: 0.3)
        }
        return inReach(element, in: app)
    }

    // MARK: - The create flow (shared by the instrument and progression tests)

    @MainActor
    func openNewExerciseSheet(in app: XCUIApplication) {
        let practiceCard = app.buttons["Practice, your exercises and training runs"]
        XCTAssertTrue(practiceCard.waitForExistence(timeout: Self.uiTimeout), "Practice card missing")
        XCTAssertTrue(scrollIntoView(practiceCard, in: app), "Practice card not reachable by scrolling")
        practiceCard.tap()
        // Wait on the hub itself, not on the row inside it. A tap taken while Home is still settling
        // from `scrollIntoView` can be swallowed, and the failure then reads "Exercises row missing"
        // — a symptom one screen away from the cause (the ADR 0146 lesson). One re-tap, then insist.
        if !app.navigationBars["Practice"].waitForExistence(timeout: Self.uiTimeout) {
            practiceCard.tap()
            XCTAssertTrue(app.navigationBars["Practice"].waitForExistence(timeout: Self.uiTimeout),
                          "Practice hub did not open from Home")
        }

        openPracticeLibrary("Exercises", in: app)
        let add = app.buttons["New exercise"]
        XCTAssertTrue(add.waitForExistence(timeout: Self.uiTimeout), "New exercise + missing from the library toolbar")
        add.tap()
        XCTAssertTrue(app.navigationBars["New exercise"].waitForExistence(timeout: Self.uiTimeout),
                      "the create sheet did not open on its template picker")
    }

    /// Tap a template row by identifier. The library behind the sheet has its own rows labelled
    /// "Scales" and "Chords", and a label query happily matches those covered ones instead.
    @MainActor
    func chooseTemplate(_ rawValue: String, in app: XCUIApplication) {
        let row = app.buttons["template.\(rawValue)"]
        XCTAssertTrue(row.waitForExistence(timeout: Self.uiTimeout), "\(rawValue) template row missing")
        XCTAssertTrue(scrollIntoView(row, in: app), "\(rawValue) template row not reachable by scrolling")
        row.tap()
    }
}
