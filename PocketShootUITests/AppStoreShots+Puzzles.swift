import XCTest

/// **Two of the puzzles** 1.7 adds: *Stay in position* (ADR 0434 D3), partway through its chords, and *Chords in the scale*
/// (ADR 0436), answered.
///
/// A round's questions are random, so a shot starts a round again until it has one worth a picture. Then it reads what's
/// asked and works out the frets, as a player does. The puzzle rides in on the launch arguments (`-quizTicks`), for the
/// reason `testHomeInEachMoon` gives: a `-uiTesting` launch clears only what's stored.
extension AppStoreShots {
    /// The keys a picture may be in: the ones a beginner's chords are in, with two sharps at most.
    private static let plainKeys = ["C major": 0, "G major": 7, "D major": 2]

    /// Two chords of four found and in their colours, and two notes of the third in place, with the second left on the neck
    /// in outline.
    @MainActor
    func testStayInPosition() throws {
        let app = launchForShoot(seeding: ["-quizTicks", "stayInPosition"])
        openQuizzes(app)
        note("the puzzles are open")
        startARound(in: app) { self.plainKey(in: app) != nil && self.numerals(in: app).count == 4 }

        let strings = ["G", "B", "high E"]
        for place in 0..<2 {
            for (string, fret) in zip(strings, try shape(asked: app, on: strings)) {
                self.fret(fret, on: string, in: app).tap()
            }
            let slot = app.buttons[UITestHooks.quizSlot(place)]
            let found = expectation(for: NSPredicate(format: "label ENDSWITH %@", ", found"), evaluatedWith: slot)
            XCTAssertEqual(XCTWaiter().wait(for: [found], timeout: Self.shootTimeout), .completed,
                           "chord \(place + 1) wasn't found: '\(slot.label)'.\n\(stepLog)")
            note("found \(slot.label)")
        }
        for (string, fret) in zip(strings, try shape(asked: app, on: strings)).prefix(2) {
            self.fret(fret, on: string, in: app).tap()
        }
        XCTAssertTrue(noteOnTheNeck(ending: ", found", in: app).waitForExistence(timeout: Self.shootTimeout),
                      "no note of the third chord is in place.\n\(stepLog)")
        // The chords found are strummed, and each lights its place in the row while it sounds.
        letThePausePass()
        letThePausePass()
        captureChromeless(app, slug: "appstore/stay-in-position", screen: "Stay in position, at its third chord",
                          ownedBy: [UITestHooks.quizCounter, UITestHooks.quizSlot(3)],
                          alsoRequiring: ["Found 2 of 4"],
                          orBeginningWith: ["Find the "])
    }

    /// *Which chord is ringed?*, answered right, so the card says what the chord is made of and where that is in the scale.
    @MainActor
    func testChordsInTheScale() throws {
        let app = launchForShoot(seeding: ["-quizTicks", "chordsInTheScale"])
        openQuizzes(app)
        openSettings(of: "chordsInTheScale", in: app)
        for way in ["chord", "scale"] {
            let chip = app.buttons[UITestHooks.quizAskFor(way)]
            XCTAssertTrue(chip.waitForExistence(timeout: Self.shootTimeout), "it has no Ask for.\n\(stepLog)")
            chip.tap()
            let off = expectation(for: NSPredicate(format: "isSelected == false"), evaluatedWith: chip)
            XCTAssertEqual(XCTWaiter().wait(for: [off], timeout: Self.shootTimeout), .completed,
                           "'\(way)' stayed on.\n\(stepLog)")
        }
        tap(app.buttons[UITestHooks.quizSheetDone], labelled: "Done",
            revealing: app.buttons[UITestHooks.quizStart], called: "the list, with Start")
        XCTAssertTrue(waitForDisappearance(of: app.buttons[UITestHooks.quizSheetDone]),
                      "its sheet stayed up.\n\(stepLog)")

        // Not the I, whose root is the scale's own: any other chord shows more of what the puzzle is about.
        var numeral = ""
        startARound(in: app) {
            guard let key = self.plainKey(in: app), let ringed = self.ringed(in: app, key: key) else { return false }
            numeral = ringed
            return ringed != "I"
        }
        app.buttons[UITestHooks.quizNumberChip(numeral)].tap()
        let next = app.buttons[UITestHooks.quizNext]
        XCTAssertTrue(next.waitForExistence(timeout: Self.shootTimeout), "\(numeral) didn't answer.\n\(stepLog)")
        XCTAssertEqual(headline(app), "Right, \(numeral)", stepLog)
        XCTAssertTrue(settled(next), "the answer's card kept moving.\n\(stepLog)")
        letThePausePass()
        captureChromeless(app, slug: "appstore/chords-in-the-scale", screen: "Chords in the scale, answered",
                          ownedBy: [UITestHooks.quizCounter, UITestHooks.quizNext, UITestHooks.quizHearIt],
                          alsoRequiring: ["Which chord is ringed?"])
    }

    // MARK: - A round worth a picture

    /// Starts a round, and ends it and starts another until the question is one for the picture.
    @MainActor
    private func startARound(in app: XCUIApplication, until isForThePicture: () -> Bool) {
        for attempt in 1...60 {
            startRound(app)
            if isForThePicture() {
                note("round \(attempt) asks one for the picture: \(line(in: app))")
                return
            }
            app.buttons[UITestHooks.quizEndRound].tap()
            XCTAssertTrue(awaitHittable(app.buttons[UITestHooks.quizStart]), "the list didn't come back.\n\(stepLog)")
        }
        XCTFail("60 rounds, and none asked one for the picture.\n\(stepLog)")
    }

    // MARK: - Reading a question

    /// What a question says under its title: "In C major, on the G, B and high E strings, frets 3 to 7".
    @MainActor
    private func line(in app: XCUIApplication) -> String {
        let saysWhere = NSPredicate(format: "label BEGINSWITH 'In ' AND label CONTAINS ' strings'")
        return app.staticTexts.matching(saysWhere).firstMatch.label
    }

    /// The question's key as a pitch class, where it's one a picture may be in.
    @MainActor
    private func plainKey(in app: XCUIApplication) -> Int? {
        let line = line(in: app)
        return Self.plainKeys.first { line.hasPrefix("In \($0.key),") }?.value
    }

    /// The chords in the row, each once: "Chord 1: I, C, find this one".
    @MainActor
    private func numerals(in app: XCUIApplication) -> Set<String> {
        let slots = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "quiz.slot."))
        return Set(slots.allElementsBoundByIndex.compactMap {
            $0.label.components(separatedBy: ": ").last?.components(separatedBy: ", ").first
        })
    }

    /// Where the triad the title asks for is, one fret to a string: "Find the Em chord", inside the frets its line names.
    @MainActor
    private func shape(asked app: XCUIApplication, on strings: [String]) throws -> [Int] {
        let title = app.staticTexts[UITestHooks.quizTitle].label
        let chord = try XCTUnwrap(title.components(separatedBy: " ").dropFirst(2).first,
                                  "it asks '\(title)'.\n\(stepLog)")
        let naturals: [Character: Int] = ["C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11]
        let letter = try XCTUnwrap(chord.first.flatMap { naturals[$0] }, "it asks '\(title)'.\n\(stepLog)")
        let root = letter + (chord.contains("♯") ? 1 : 0) + (chord.contains("♭") ? 11 : 0)
        let pitches = [root, root + (chord.hasSuffix("m") ? 3 : 4), root + 7].map { $0 % 12 }
        // The line ties its numbers with spaces that don't break.
        let numbers = line(in: app).components(separatedBy: CharacterSet.decimalDigits.inverted).compactMap(Int.init)
        let lowest = try XCTUnwrap(numbers.first), highest = try XCTUnwrap(numbers.last)

        let open = strings.compactMap { Self.openStrings[$0] }
        for bottom in 0..<3 {
            let places = open.indices.map { string in
                (lowest...highest).filter { (open[string] + $0) % 12 == pitches[(bottom + string) % 3] }
            }
            for low in places[0] {
                for middle in places[1] {
                    for high in places[2] {
                        let notes = [open[0] + low, open[1] + middle, open[2] + high]
                        let isAShape = notes[0] < notes[1] && notes[1] < notes[2] && notes[2] - notes[0] < 12
                        if isAShape { return [low, middle, high] }
                    }
                }
            }
        }
        XCTFail("no \(chord) on \(strings), frets \(lowest) to \(highest).\n\(stepLog)")
        return []
    }

    /// The number in the key of the chord that's ringed, from its three notes.
    @MainActor
    private func ringed(in app: XCUIApplication, key: Int) -> String? {
        let isRinged = NSPredicate(format: "label CONTAINS ' string, ' AND label ENDSWITH ', ringed'")
        let rings = app.buttons.matching(isRinged)
        let notes = rings.allElementsBoundByIndex.compactMap { ring in
            pitch(atPlaceIn: ring.label).map { ($0 - key + 120) % 12 }
        }
        let chords: [String: Set<Int>] = ["I": [0, 4, 7], "ii": [2, 5, 9], "iii": [4, 7, 11],
                                          "IV": [5, 9, 0], "V": [7, 11, 2], "vi": [9, 0, 4]]
        return notes.count == 3 ? chords.first { $0.value == Set(notes) }?.key : nil
    }
}
