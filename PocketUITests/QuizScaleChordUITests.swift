import XCTest

/// **Chords in the scale** (ADR 0436), driven: each of the three ways it asks, picked on its sheet and answered. A round is
/// random, so a test reads what's asked, and with *Labels* at *Interval* it reads on the neck what each note is in the scale.
final class QuizScaleChordUITests: UITestCase {

    /// The scale's notes each chord takes, as the neck says them.
    private static let chords: [String: Set<String>] = [
        "I": ["root", "3rd", "5th"], "ii": ["2nd", "4th", "6th"], "iii": ["3rd", "5th", "7th"],
        "IV": ["4th", "6th", "root"], "V": ["5th", "7th", "2nd"], "vi": ["6th", "root", "3rd"]
    ]
    private static let open = ["low E": 40, "A": 45, "D": 50, "G": 55, "B": 59, "high E": 64]

    @MainActor
    func testEachWayOfAskingIsAnswered() throws {
        let app = launchApp()
        openQuizzes(app)

        ask("chord", in: app, turningOff: ["number", "scale"], says: "Find the chord") {
            let labels = app.buttons["What each note is to the root"]
            XCTAssertTrue(self.scrollIntoView(labels, in: app), "it has no Labels")
            XCTAssertTrue(self.pick(labels), "a tap on Interval didn't pick it")
        }
        try findTheChord(app)
        ask("number", in: app, turningOff: ["chord"], says: "Name the chord")
        try nameTheChord(app)
        ask("scale", in: app, turningOff: ["number"], says: "Fill in the scale")
        try fillInTheScale(app)
    }

    // MARK: - The three ways

    /// "Find the IV, F": its 4th, 6th and root, one on each lit string. A note that isn't the chord's is struck and counts for
    /// nothing, the three that are answer, and the question's a miss. The next is right.
    @MainActor
    private func findTheChord(_ app: XCUIApplication) throws {
        let found = app.staticTexts[UITestHooks.quizFound], title = app.staticTexts[UITestHooks.quizTitle]
        for question in 1...2 {
            let named = String(title.label.dropFirst("Find ".count))
            let number = try XCTUnwrap(named.dropFirst("the ".count).split(separator: ",").first.map(String.init))
            let wanted = try XCTUnwrap(Self.chords[number], "it asks '\(title.label)'")
            let strings = try litStrings(app)
            let notes = strings.map { string in marks(on: string, in: app) }
            let shape = try XCTUnwrap(oneOnEach(notes, making: wanted), "no \(named) on \(strings): \(notes)")
            XCTAssertTrue(waitForLabel("Found 0 of 3", on: found), "it counts '\(found.label)'")
            if question == 1 {
                let outside = try XCTUnwrap(notes[0].first { !wanted.contains($0.value) }, "every note is the chord's")
                fret(outside.key, on: strings[0], in: app).tap()
                let struck = noteOnTheNeck(ending: "not in the chord", in: app)
                XCTAssertTrue(struck.waitForExistence(timeout: Self.uiTimeout), "it isn't struck")
                XCTAssertEqual(found.label, "Found 0 of 3")
            }
            for (index, string) in strings.enumerated() {
                fret(shape[index], on: string, in: app).tap()
                if index < 2 {
                    XCTAssertTrue(waitForLabel("Found \(index + 1) of 3", on: found), "it counts '\(found.label)'")
                }
            }
            XCTAssertTrue(app.buttons[UITestHooks.quizNext].waitForExistence(timeout: Self.uiTimeout),
                          "the last note didn't answer")
            XCTAssertEqual(headline(app), question == 1 ? "Wrong, Here's \(named)"
                : "Right, \(named.prefix(1).uppercased() + named.dropFirst())")
            next(app, after: question)
        }
        app.buttons[UITestHooks.quizEndRound].tap()
    }

    /// "Which chord is ringed?": the three ringed say which.
    @MainActor
    private func nameTheChord(_ app: XCUIApplication) throws {
        XCTAssertEqual(app.staticTexts[UITestHooks.quizTitle].label, "Which chord is ringed?")
        let strings = try litStrings(app)
        let ringed = strings.flatMap { labels(on: $0, in: app) }.filter { $0.hasSuffix(", ringed") }
            .compactMap { $0.components(separatedBy: ": ").last?.replacingOccurrences(of: ", ringed", with: "") }
        XCTAssertEqual(ringed.count, 3, "\(ringed)")
        let number = try XCTUnwrap(Self.chords.first { $0.value == Set(ringed) }?.key, "no chord is \(ringed)")
        app.buttons[UITestHooks.quizNumberChip(number)].tap()
        XCTAssertTrue(app.buttons[UITestHooks.quizNext].waitForExistence(timeout: Self.uiTimeout), "it didn't answer")
        XCTAssertEqual(headline(app), "Right, \(number)")
        app.buttons[UITestHooks.quizEndRound].tap()
    }

    /// "Fill in C major": only the chord shows, and every fret of the three strings that's one of the key's notes is tapped until
    /// it answers. One the shape hasn't there is only heard, so none of them is a miss.
    @MainActor
    private func fillInTheScale(_ app: XCUIApplication) throws {
        let title = app.staticTexts[UITestHooks.quizTitle], found = app.staticTexts[UITestHooks.quizFound]
        XCTAssertTrue(title.label.hasPrefix("Fill in ") && title.label.hasSuffix(" major"), "it asks '\(title.label)'")
        XCTAssertTrue(found.label.hasPrefix("Found 0 of "), "it counts '\(found.label)'")
        let tonic = try XCTUnwrap(pitch(String(title.label.dropFirst("Fill in ".count).dropLast(" major".count))))
        let strings = try litStrings(app)
        XCTAssertEqual(strings.map { marks(on: $0, in: app).count }, [1, 1, 1], "only the chord should show")
        let nextButton = app.buttons[UITestHooks.quizNext]
        for string in strings {
            let shown = Set(marks(on: string, in: app).keys), open = try XCTUnwrap(Self.open[string])
            for place in places(on: string, in: app) where !shown.contains(place) {
                guard [0, 2, 4, 5, 7, 9, 11].contains((open + place - tonic + 120) % 12) else { continue }
                if nextButton.exists { break }
                fret(place, on: string, in: app).tap()
            }
        }
        XCTAssertTrue(nextButton.waitForExistence(timeout: Self.uiTimeout), "it didn't answer: \(found.label)")
        XCTAssertTrue(headline(app).hasPrefix("Right, All "), "it says '\(headline(app))'")
        app.buttons[UITestHooks.quizEndRound].tap()
    }

    // MARK: - Its sheet

    /// Its sheet with only this way of asking left on, the row saying so, and a round started.
    @MainActor
    private func ask(_ way: String, in app: XCUIApplication, turningOff others: [String], says asks: String,
                     also: () -> Void = {}) {
        openSettings(of: "chordsInTheScale", in: app)
        let chip = app.buttons[UITestHooks.quizAskFor(way)]
        XCTAssertTrue(chip.waitForExistence(timeout: Self.uiTimeout), "it has no Ask for")
        if !chip.isSelected { chip.tap() }
        for other in others {
            let off = app.buttons[UITestHooks.quizAskFor(other)]
            off.tap()
            let turned = expectation(for: NSPredicate(format: "isSelected == false"), evaluatedWith: off)
            XCTAssertEqual(XCTWaiter().wait(for: [turned], timeout: Self.uiTimeout), .completed, "\(other) stayed on")
        }
        also()
        closeSettings(app, sayingOf: "chordsInTheScale", "\(asks), All six chords, most common shape")
        startRound(app)
    }

    // MARK: - On the neck

    /// The three strings its line names, low to high: "In C major, on the G, B and high E strings, one on each".
    @MainActor
    private func litStrings(_ app: XCUIApplication) throws -> [String] {
        let says = NSPredicate(format: "label CONTAINS ' major, on the ' OR label BEGINSWITH 'Around '")
        let line = app.staticTexts.matching(says).firstMatch
        XCTAssertTrue(line.waitForExistence(timeout: Self.uiTimeout), "it doesn't say which strings")
        let named = try XCTUnwrap(line.label.components(separatedBy: " strings").first?
            .components(separatedBy: "on the ").last)
        let strings = named.replacingOccurrences(of: " and ", with: ", ").components(separatedBy: ", ")
        XCTAssertEqual(strings.count, 3, "'\(line.label)'")
        return strings
    }

    /// Every fret of a string, as the neck says it: "G string, fret 5: 4th".
    @MainActor
    private func labels(on string: String, in app: XCUIApplication) -> [String] {
        frets(ofThe: string, in: app).allElementsBoundByIndex.map(\.label)
    }

    /// The frets of a string that are marked, and with what: what's after the colon.
    @MainActor
    private func marks(on string: String, in app: XCUIApplication) -> [Int: String] {
        labels(on: string, in: app).reduce(into: [:]) { marks, label in
            let parts = label.components(separatedBy: ": ")
            if parts.count == 2, let fret = place(parts[0]) { marks[fret] = parts[1] }
        }
    }

    @MainActor
    private func places(on string: String, in app: XCUIApplication) -> [Int] {
        labels(on: string, in: app).compactMap { place($0.components(separatedBy: ": ")[0]) }
    }

    /// The fret in "G string, fret 5", or "G string, open".
    private func place(_ label: String) -> Int? {
        label.hasSuffix(", open") ? 0 : label.components(separatedBy: "fret ").last.flatMap { Int($0) }
    }

    /// One fret of each string that together are the chord. A shape has only one such three.
    private func oneOnEach(_ notes: [[Int: String]], making wanted: Set<String>) -> [Int]? {
        notes[0].flatMap { low in notes[1].flatMap { mid in notes[2].map { [low, mid, $0] } } }
            .first { Set($0.map(\.value)) == wanted }?.map(\.key)
    }

    /// A key's name as a pitch class: "C" is 0, "E♭" 3.
    private func pitch(_ name: String) -> Int? {
        let naturals = ["C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11]
        guard let letter = name.first, let natural = naturals[String(letter)] else { return nil }
        return (natural + (name.contains("♯") ? 1 : 0) + (name.contains("♭") ? 11 : 0)) % 12
    }
}
