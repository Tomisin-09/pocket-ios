import XCTest

/// **Finding triads on the neck** (ADR 0434), driven: *Triads* asked the other way round, and *Stay in position*. A round is random,
/// so a test reads what's asked and works out where the notes are for itself, from the strings' tuning and the chord's name.
final class QuizTriadUITests: UITestCase {

    /// *Find it* for minor chords on one set of strings, picked on the sheet and said on the row, and every chord asked is a minor
    /// one. A fret that isn't in the shape is struck and counts for nothing, the three that are answer, and the question's a miss. One
    /// found without a wrong tap is right, and *Show the rest* gives the shape up. The neck shows seven frets, as wide as a finger and
    /// the same ones with the answer, on its side too.
    @MainActor
    func testATriadIsFoundNoteByNote() throws {
        let app = launchApp()
        openQuizzes(app)
        openSettings(of: "triads", in: app)
        let find = app.buttons["Find the triad on the neck"]
        XCTAssertTrue(find.waitForExistence(timeout: Self.uiTimeout), "Triads has no Ask for")
        XCTAssertTrue(pick(find), "a tap on Find it didn't pick it")
        let minorOnly = app.buttons["Minor only"]
        XCTAssertTrue(scrollIntoView(minorOnly, in: app), "Triads has no Minor only")
        XCTAssertTrue(pick(minorOnly), "a tap on Minor only didn't pick it")
        for set in ["gbe", "adg"] {
            let chip = app.buttons[UITestHooks.quizStringsPick(set)]
            // On the smallest phones they start below the edge of the sheet, and what's there isn't in the tree yet.
            XCTAssertTrue(findByScrolling(chip, in: app), "no \(set) chip")
            chip.tap()
        }
        closeSettings(app, sayingOf: "triads", "Find it, minor only, D-G-B")
        startTen(app)

        let found = app.staticTexts[UITestHooks.quizFound], title = app.staticTexts[UITestHooks.quizTitle]
        XCTAssertTrue(app.staticTexts["On the D, G and B strings"].exists, "it doesn't say which strings")
        XCTAssertTrue(waitForLabel("Found 0 of 3", on: found), "it counts '\(found.label)'")
        let asked = try minorTriadAsked(app)
        XCTAssertEqual(asked.frets.count, 7)
        let outside = try XCTUnwrap(asked.frets.first { !asked.triad.pitches.contains((Self.dgb[0].open + $0) % 12) })
        fret(outside, on: "D", in: app).tap()
        XCTAssertTrue(noteOnTheNeck(ending: "not in the shape", in: app).waitForExistence(timeout: Self.uiTimeout),
                      "it isn't struck")
        XCTAssertEqual(found.label, "Found 0 of 3")
        tap(asked.shape, on: Self.dgb, counting: found, in: app)
        XCTAssertEqual(headline(app), "Wrong, Here's \(title.label.dropFirst("Find ".count))", "one was struck")
        XCTAssertTrue(app.buttons[UITestHooks.quizTile(2)].exists, "its notes have no tiles")
        XCTAssertEqual(try fretsShown(app), asked.frets, "the answer shows other frets")
        next(app, after: 1)

        try findOneOnItsSide(app)
        next(app, after: 2)
        app.buttons[UITestHooks.quizFullScreen].tap()
        XCTAssertTrue(waitForSideways(false, app), "the round didn't turn back")

        _ = try minorTriadAsked(app)
        app.buttons[UITestHooks.quizShowTheRest].tap()
        XCTAssertTrue(app.buttons[UITestHooks.quizNext].waitForExistence(timeout: Self.uiTimeout),
                      "Show the rest didn't answer")
        XCTAssertTrue(noteOnTheNeck(ending: "not found", in: app).exists, "the shape doesn't show")
        app.buttons[UITestHooks.quizEndRound].tap()
    }

    /// One found without a wrong tap, the round turned on its side for it. The answer takes nearly half the page there, and the
    /// neck beside it has the same frets, still wide enough for a finger.
    @MainActor
    private func findOneOnItsSide(_ app: XCUIApplication) throws {
        app.buttons[UITestHooks.quizFullScreen].tap()
        XCTAssertTrue(waitForSideways(true, app), "the round didn't turn")
        let asked = try minorTriadAsked(app)
        let named = app.staticTexts[UITestHooks.quizTitle].label.dropFirst("Find ".count)
        tap(asked.shape, on: Self.dgb, counting: app.staticTexts[UITestHooks.quizFound], in: app)
        XCTAssertEqual(headline(app), "Right, \(named)")
        XCTAssertEqual(try fretsShown(app), asked.frets, "the answer shows other frets")
    }

    /// *Stay in position* in one spot, moved up a fret on the sheet and said on the row. Every chord is found in the spot its question
    /// says, the one before it left there in outline, and the last one answers. Then a chord in the row shows its shape, and the row
    /// says it's the one on the neck. The next question is given up.
    @MainActor
    func testAProgressionIsFoundChordByChord() throws {
        let app = launchApp()
        openQuizzes(app)
        openSettings(of: "stayInPosition", in: app)
        let one = app.buttons[UITestHooks.quizSpot("one")]
        XCTAssertTrue(scrollIntoView(one, in: app), "Stay in position has no Where")
        XCTAssertTrue(pick(one), "a tap on One spot didn't pick it")
        XCTAssertTrue(app.staticTexts[tied("Frets 3 to 7.")].waitForExistence(timeout: Self.uiTimeout),
                      "the spot says no frets")
        let higher = app.buttons["From fret: higher"].firstMatch
        XCTAssertTrue(scrollIntoView(higher, in: app), "the spot can't be moved")
        higher.tap()
        XCTAssertTrue(app.staticTexts[tied("Frets 4 to 8.")].waitForExistence(timeout: Self.uiTimeout),
                      "the spot didn't move")
        closeSettings(app, sayingOf: "stayInPosition", "Common progressions, G-B-e, frets 4 to 8")
        startTen(app)

        let title = app.staticTexts[UITestHooks.quizTitle], next = app.buttons[UITestHooks.quizNext]
        let says = NSPredicate(format: "label ENDSWITH %@", tied("on the G, B and high E strings, frets 4 to 8"))
        XCTAssertTrue(app.staticTexts.matching(says).firstMatch.waitForExistence(timeout: Self.uiTimeout),
                      "it doesn't say where")
        let chords = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "quiz.slot.")).count
        XCTAssertGreaterThan(chords, 2, "the progression isn't in a row")
        var names: [String] = []
        for place in 0..<chords {
            let asked = title.label
            let triad = try XCTUnwrap(Triad(asked: asked), "it asks '\(asked)'")
            XCTAssertTrue(app.buttons[UITestHooks.quizSlot(place)].label.hasSuffix(", \(triad.name), find this one"),
                          "the row's at '\(app.buttons[UITestHooks.quizSlot(place)].label)' for '\(asked)'")
            if let last = names.last {
                XCTAssertTrue(noteOnTheNeck(ending: "from \(last)", in: app).exists, "\(last) isn't left in outline")
            }
            let shape = try XCTUnwrap(shapes(of: triad, on: Self.gbe, frets: 4...8).first, "no \(triad.name) there")
            for (string, spot) in zip(Self.gbe, shape) { fret(spot, on: string.name, in: app).tap() }
            names.append(triad.name)
            guard place < chords - 1 else { continue }
            let filled = expectation(for: NSPredicate(format: "label ENDSWITH %@", ", found"),
                                     evaluatedWith: app.buttons[UITestHooks.quizSlot(place)])
            XCTAssertEqual(XCTWaiter().wait(for: [filled], timeout: Self.uiTimeout), .completed,
                           "\(triad.name) wasn't found")
        }
        XCTAssertTrue(next.waitForExistence(timeout: Self.uiTimeout), "the last chord didn't answer")
        XCTAssertEqual(headline(app), "Right, All \(chords) found")
        XCTAssertTrue(scrollIntoView(app.buttons[UITestHooks.quizSlot(0)], in: app), "the row isn't in reach")
        app.buttons[UITestHooks.quizSlot(0)].tap()
        let root = noteOnTheNeck(ending: "root of \(names[0]), found", in: app)
        XCTAssertTrue(root.waitForExistence(timeout: Self.uiTimeout), "its shape doesn't show")
        let onTheNeck = (0..<chords).filter { app.buttons[UITestHooks.quizSlot($0)].label.hasSuffix(", on the neck") }
        XCTAssertEqual(onTheNeck, [0], "the row doesn't say which chord that is")
        self.next(app, after: 1)
        try giveUpPartwayThroughAChord(app)
        app.buttons[UITestHooks.quizEndRound].tap()
    }

    /// Given up with a wrong fret struck and one note of its first chord found. In the answer that note is still found, the fret is
    /// still struck, and the chord's other two are shown.
    @MainActor
    private func giveUpPartwayThroughAChord(_ app: XCUIApplication) throws {
        let asked = app.staticTexts[UITestHooks.quizTitle].label
        let triad = try XCTUnwrap(Triad(asked: asked), "it asks '\(asked)'")
        let shape = try XCTUnwrap(shapes(of: triad, on: Self.gbe, frets: 4...8).first, "no \(triad.name) there")
        let wrong = try XCTUnwrap((4...8).first { !triad.pitches.contains((55 + $0) % 12) },
                                  "every fret is in \(triad.name)")
        fret(wrong, on: "G", in: app).tap()
        fret(shape[0], on: "G", in: app).tap()
        app.buttons[UITestHooks.quizShowTheRest].tap()
        XCTAssertTrue(app.buttons[UITestHooks.quizNext].waitForExistence(timeout: Self.uiTimeout),
                      "Show the rest didn't answer")
        XCTAssertTrue(headline(app).hasPrefix("Wrong, Here are all "), "it says '\(headline(app))'")
        app.buttons[UITestHooks.quizSlot(0)].tap()
        let rest = noteOnTheNeck(ending: "of \(triad.name), not found", in: app)
        XCTAssertTrue(rest.waitForExistence(timeout: Self.uiTimeout), "the rest of it doesn't show")
        let begun = fret(shape[0], on: "G", in: app).label
        XCTAssertTrue(begun.hasSuffix("of \(triad.name), found"), "the note found is '\(begun)'")
        let struck = fret(wrong, on: "G", in: app).label
        XCTAssertTrue(struck.hasSuffix("not in \(triad.name)"), "the fret struck is '\(struck)'")
    }

    // MARK: - Where the notes are

    /// A string by its name on the neck and its open note, low to high.
    private typealias StringNamed = (name: String, open: Int)
    private static let dgb: [StringNamed] = [("D", 50), ("G", 55), ("B", 59)]
    private static let gbe: [StringNamed] = [("G", 55), ("B", 59), ("high E", 64)]

    /// What a question asks for, read from its own words: "Find G's 2nd inversion", "Find Em in root position",
    /// "Find the C♯m chord".
    private struct Triad {
        let name: String, root: Int, isMinor: Bool
        /// Which note is at the bottom: 0 the root, 1 the 3rd, 2 the 5th, or `nil` for whichever fits.
        var lowest: Int?

        init?(asked: String) {
            let words = asked.split(separator: " ").map(String.init)
            guard words.first == "Find", let chord = words.dropFirst().first(where: { $0 != "the" }) else { return nil }
            name = chord.replacingOccurrences(of: "'s", with: "")
            let naturals = ["C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11]
            guard let letter = name.first, let natural = naturals[String(letter)] else { return nil }
            root = (natural + (name.contains("♯") ? 1 : 0) + (name.contains("♭") ? 11 : 0)) % 12
            isMinor = name.hasSuffix("m")
            lowest = asked.contains("root position") ? 0 : asked.contains("1st") ? 1 : asked.contains("2nd") ? 2 : nil
        }

        /// Its root, 3rd and 5th.
        var pitches: [Int] { [root, (root + (isMinor ? 3 : 4)) % 12, (root + 7) % 12] }
    }

    /// Every way to play it on three strings inside the frets, one note to a string and all of it inside an octave.
    private func shapes(of triad: Triad, on strings: [StringNamed], frets: ClosedRange<Int>) -> [[Int]] {
        (triad.lowest.map { [$0] } ?? [0, 1, 2]).flatMap { lowest -> [[Int]] in
            let places = strings.indices.map { index in
                frets.filter { (strings[index].open + $0) % 12 == triad.pitches[(lowest + index) % 3] }
            }
            return places[0].flatMap { low in places[1].flatMap { mid in places[2].map { [low, mid, $0] } } }
                .filter { shape in
                    let notes = zip(strings, shape).map { $0.open + $1 }
                    return notes[0] < notes[1] && notes[1] < notes[2] && notes[2] - notes[0] < 12
                }
        }
    }

    // MARK: - On the screen

    /// A question of *Find it* on the D, G and B: the triad, the frets shown, and its shape on them.
    private struct Asked {
        let triad: Triad, frets: ClosedRange<Int>, shape: [Int]
    }

    /// The question showing, which has to be for a minor chord.
    @MainActor
    private func minorTriadAsked(_ app: XCUIApplication) throws -> Asked {
        let title = app.staticTexts[UITestHooks.quizTitle].label
        let triad = try XCTUnwrap(Triad(asked: title), "it asks '\(title)'")
        XCTAssertTrue(triad.isMinor, "Minor only, and it asks '\(title)'")
        let frets = try fretsShown(app)
        let shape = try XCTUnwrap(shapes(of: triad, on: Self.dgb, frets: frets).first, "no \(triad.name) on \(frets)")
        return Asked(triad: triad, frets: frets, shape: shape)
    }

    /// The frets the neck shows, read off the D string. They share its width evenly, and each has to be as wide as a finger: Apple asks
    /// for 44 points.
    @MainActor
    private func fretsShown(_ app: XCUIApplication) throws -> ClosedRange<Int> {
        let shown = (0...12).filter { fret($0, on: "D", in: app).exists }
        let first = try XCTUnwrap(shown.first, "the D string has no frets"), last = try XCTUnwrap(shown.last)
        XCTAssertEqual(shown, Array(first...last), "some are missing")
        XCTAssertGreaterThanOrEqual(fret(last, on: "D", in: app).frame.width, 44, "frets \(first)-\(last) are narrow")
        return first...last
    }

    /// The three notes of a shape, each counted as it's found, and the last one answering.
    @MainActor
    private func tap(_ shape: [Int], on strings: [StringNamed], counting found: XCUIElement, in app: XCUIApplication) {
        for (index, string) in strings.enumerated() {
            fret(shape[index], on: string.name, in: app).tap()
            if index < 2 {
                XCTAssertTrue(waitForLabel("Found \(index + 1) of 3", on: found), "it counts '\(found.label)'")
            }
        }
        XCTAssertTrue(app.buttons[UITestHooks.quizNext].waitForExistence(timeout: Self.uiTimeout),
                      "the last note didn't answer")
    }
}
