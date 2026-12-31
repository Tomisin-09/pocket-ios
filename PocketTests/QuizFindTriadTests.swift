import XCTest
@testable import Pocket

/// Triads the other way round (ADR 0434 D1, D2): the chord and its inversion are said, and the player finds its notes.
final class QuizFindTriadTests: XCTestCase {
    private typealias Inversion = TriadQuestion.Inversion

    /// A triad as one string, so a list of them is easy to read and to compare: "gbe 0m 2" is C minor's 2nd inversion on the
    /// G, B and high E.
    private func name(_ set: TriadStrings, _ root: Int, _ minor: Bool, _ inversion: Inversion) -> String {
        "\(set.rawValue) \(root)\(minor ? "m" : "") \(inversion.rawValue)"
    }

    /// Every triad there is on each set of strings a neck has: each root, major and minor, in each inversion. `nil` for one
    /// with nowhere to play it up to the 12th fret.
    private func everyTriad(on instrument: Instrument) -> [(name: String, triad: TriadQuestion?)] {
        let neck = QuizNeck.of(instrument)
        return TriadStrings.on(neck).flatMap { set in
            (0..<12).flatMap { root in
                [false, true].flatMap { minor in
                    Inversion.allCases.map { inversion in
                        let places = TriadQuestion.places(root: root, isMinor: minor, inversion: inversion, on: set,
                                                          neck: neck)
                        return (name(set, root, minor, inversion), places.first.map {
                            TriadQuestion(root: root, isMinor: minor, notes: $0, instrument: instrument, asksFor: .find)
                        })
                    }
                }
            }
        }
    }

    private func everyAsked(on instrument: Instrument) -> [TriadQuestion] {
        everyTriad(on: instrument).compactMap(\.triad)
    }

    /// Worked out by hand from the open strings: these need the 13th fret, or a fret below the nut, so they're never asked.
    func testTwelveOfTheTriadsHaveNowhereToGoAndTheRestDo() {
        let onTheBass = ["adg 3m 2", "adg 6 1", "adg 10 0", "adg 10m 0", "adg 11 0", "adg 11m 0"]
        let onTheGuitar = ["gbe 0m 2", "gbe 8 0", "gbe 8m 0", "dgb 3 0", "dgb 3m 0", "dgb 11 1"] + onTheBass
        for (instrument, nowhere) in [(Instrument.guitar, onTheGuitar), (.bass, onTheBass)] {
            let all = everyTriad(on: instrument)
            XCTAssertEqual(all.count, 72 * TriadStrings.on(.of(instrument)).count)
            XCTAssertEqual(all.filter { $0.triad == nil }.map(\.name), nowhere, "\(instrument)")
        }
    }

    func testEachPlaceIsTheTriadAskedFor() {
        for instrument in [Instrument.guitar, .bass] {
            let neck = QuizNeck.of(instrument)
            for triad in everyAsked(on: instrument) {
                XCTAssertEqual(triad.places.first, triad.notes, "the lowest place is the one it's kept with")
                for place in triad.places {
                    let there = triad.at(place)
                    XCTAssertEqual(place.map(\.string), triad.strings.strings(on: neck), "low string to high")
                    XCTAssertEqual(there.inversion, triad.inversion)
                    XCTAssertEqual(Set(there.tones), [.root, triad.isMinor ? .flatThird : .third, .fifth])
                    XCTAssertEqual(there.strings, triad.strings)
                    let frets = place.map(\.fret)
                    XCTAssertTrue(frets.allSatisfy(QuizNeck.frets.contains))
                    XCTAssertLessThanOrEqual((frets.max() ?? 0) - (frets.min() ?? 0), TriadQuestion.span)
                }
            }
        }
    }

    /// Two are there twice up to the 12th fret, on three open strings and an octave up. Nothing else on either neck is.
    func testOnlyTheOpenStringsShapesAreInTwoPlaces() {
        let twice = everyAsked(on: .guitar).filter { $0.places.count > 1 }
        XCTAssertEqual(twice.map { [$0.root, $0.isMinor ? 1 : 0, $0.inversion.rawValue] }, [[4, 1, 1], [7, 0, 2]])
        XCTAssertEqual(twice.map(\.strings), [.gbe, .dgb])
        for triad in twice { XCTAssertEqual(triad.places.map { $0.map(\.fret) }, [[0, 0, 0], [12, 12, 12]]) }
        XCTAssertTrue(everyAsked(on: .bass).allSatisfy { $0.places.count == 1 })
    }

    // MARK: - Looking for one

    func testItsThreeNotesInAnyOrderFindItWhereverItIs() {
        for triad in everyAsked(on: .guitar) {
            for place in triad.places {
                for order in [[0, 1, 2], [2, 1, 0], [1, 0, 2], [1, 2, 0]] {
                    var hunt = ShapeHunt(places: triad.places)
                    for index in order {
                        XCTAssertNil(hunt.whole)
                        XCTAssertEqual(hunt.look(at: place[index]), .found)
                        hunt.found.append(place[index])
                        XCTAssertEqual(hunt.look(at: place[index]), .heard, "found already")
                    }
                    XCTAssertEqual(hunt.whole, place)
                }
            }
        }
    }

    /// The first note picks which of the two it is, and the other one's notes are right too, so they're only heard.
    func testANoteOfTheOtherPlaceIsHeardAndNeverWrong() throws {
        let triad = try XCTUnwrap(everyAsked(on: .guitar).first { $0.root == 7 && !$0.isMinor && $0.places.count > 1 })
        var hunt = ShapeHunt(places: triad.places)
        hunt.found = [triad.places[1][0]]
        XCTAssertEqual(hunt.look(at: triad.places[0][1]), .heard)
        XCTAssertEqual(hunt.look(at: triad.places[1][1]), .found)
        XCTAssertEqual(hunt.left, [triad.places[1]])
    }

    /// The chord's own notes, where they'd make another of its inversions, aren't what was asked for.
    func testTheChordsNotesElsewhereAreWrong() {
        // C major in root position on the G, B and high E: 5, 5, 3.
        let shape = [NeckSpot(string: 2, fret: 5), NeckSpot(string: 1, fret: 5), NeckSpot(string: 0, fret: 3)]
        let triad = TriadQuestion(root: 0, isMinor: false, notes: shape, asksFor: .find)
        XCTAssertEqual(triad.places, [shape])
        let hunt = ShapeHunt(places: triad.places)
        XCTAssertEqual(hunt.look(at: NeckSpot(string: 2, fret: 9)), .wrong, "E, the lowest note of the 1st inversion")
        XCTAssertEqual(hunt.look(at: NeckSpot(string: 1, fret: 6)), .wrong, "F")
    }

    // MARK: - Asking

    func testItAsksTheWaysSetAndBothHalfAndHalf() {
        for ask in TriadsAsk.allCases {
            var generator = SeededGenerator(seed: 21), asked: [TriadQuestion] = []
            for _ in 0..<20 { asked.append(.make(kinds: .majorAndMinor, asks: ask, asked: asked, using: &generator)) }
            let finds = asked.filter { $0.asksFor == .find }.count
            XCTAssertEqual(finds, [.both: 10, .name: 0, .find: 20][ask], "\(ask)")
        }
    }

    /// One way after the other, the same triad would answer itself. A hundred is more than there are, so they run out, and
    /// it still keeps to the one kind and the one set of strings.
    func testItNeverAsksTheTriadItJustAskedEitherWay() {
        for strings in TriadStrings.allCases {
            for kinds in [TriadKinds.majorOnly, .minorOnly] {
                var generator = SeededGenerator(seed: 22), asked: [TriadQuestion] = []
                let sets = TriadStringSets([strings]) ?? .all
                for _ in 0..<100 {
                    asked.append(.make(kinds: kinds, asks: .both, strings: sets, asked: asked, using: &generator))
                }
                XCTAssertTrue(zip(asked, asked.dropFirst()).allSatisfy { !$0.isTheSameTriad(as: $1) })
                XCTAssertTrue(asked.allSatisfy { $0.strings == strings && $0.isMinor == (kinds == .minorOnly) })
            }
        }
    }

    func testABassIsAskedOnItsOwnStringsWhateverIsPicked() throws {
        var generator = SeededGenerator(seed: 23)
        for picked in [TriadStringSets.all, try XCTUnwrap(TriadStringSets([.gbe]))] {
            for _ in 0..<50 {
                let made = TriadQuestion.make(kinds: .majorAndMinor, asks: .both, strings: picked, on: .bass, asked: [],
                                              using: &generator)
                XCTAssertEqual(made.notes.map(\.string), [2, 1, 0], "its A, D and G")
                XCTAssertTrue(made.isIn(.majorAndMinor, asks: .both, strings: picked))
            }
        }
    }

    func testAQuestionThatsBackKeepsToTheSettings() {
        let shape = [NeckSpot(string: 2, fret: 5), NeckSpot(string: 1, fret: 5), NeckSpot(string: 0, fret: 3)]
        let find = TriadQuestion(root: 0, isMinor: false, notes: shape, asksFor: .find)
        XCTAssertTrue(find.isIn(.majorOnly, asks: .both, strings: .all))
        XCTAssertFalse(find.isIn(.majorOnly, asks: .name, strings: .all))
        XCTAssertFalse(find.isIn(.majorOnly, asks: .find, strings: TriadStringSets([.dgb, .adg]) ?? .all))
        XCTAssertFalse(find.isIn(.minorOnly, asks: .both, strings: .all))
        let open = [NeckSpot(string: 2, fret: 2), NeckSpot(string: 1, fret: 1), NeckSpot(string: 0, fret: 0)]
        let minor = TriadQuestion(root: 9, isMinor: true, notes: open)
        XCTAssertFalse(minor.isIn(.majorOnly, asks: .both, strings: .all))
        XCTAssertTrue(minor.isIn(.minorOnly, asks: .both, strings: .all))
        XCTAssertFalse(minor.isIn(.minorOnly, asks: .find, strings: .all))
        XCTAssertTrue(minor.isIn(.majorAndMinor, asks: .name, strings: .all))
    }

    // MARK: - Kept

    /// Missed before there were two ways, it has no key for it and goes on naming the inversion.
    func testATriadKeptBeforeNamesItsInversionAndAnOlderBuildCanReadOneThatDoes() throws {
        let old = Data("""
        {"root":0,"isMinor":false,"instrument":"guitar",
         "notes":[{"string":2,"fret":5},{"string":1,"fret":5},{"string":0,"fret":3}]}
        """.utf8)
        let read = try JSONDecoder().decode(TriadQuestion.self, from: old)
        XCTAssertEqual(read.asksFor, .name)
        let written = try JSONEncoder().encode(read)
        XCTAssertEqual(try JSONSerialization.jsonObject(with: written) as? NSDictionary,
                       try JSONSerialization.jsonObject(with: old) as? NSDictionary)
        var find = read
        find.asksFor = .find
        XCTAssertEqual(try JSONDecoder().decode(TriadQuestion.self, from: JSONEncoder().encode(find)), find)
    }

    func testStringSetsAreNeverNoneAndLeaveOutWhatThisBuildDoesntKnow() throws {
        XCTAssertNil(TriadStringSets([]))
        XCTAssertEqual(TriadStringSets.all.flipping(.dgb)?.sets, [.gbe, .adg])
        XCTAssertNil(TriadStringSets([.dgb])?.flipping(.dgb))
        XCTAssertEqual(TriadStringSets([.adg, .gbe])?.flipping(.dgb), .all,
                       "in the neck's order, however they're picked")
        let kept = try JSONDecoder().decode(TriadStringSets.self, from: Data(#"["dgb","low"]"#.utf8))
        XCTAssertEqual(kept.sets, [.dgb])
        XCTAssertThrowsError(try JSONDecoder().decode(TriadStringSets.self, from: Data(#"["low"]"#.utf8)))
        XCTAssertEqual(try JSONEncoder().encode(TriadStringSets.all), Data(#"["gbe","dgb","adg"]"#.utf8))
    }

    // MARK: - Its words

    func testItsWords() {
        let shape = [NeckSpot(string: 3, fret: 0), NeckSpot(string: 2, fret: 0), NeckSpot(string: 1, fret: 0)]
        let triad = TriadQuestion(root: 7, isMinor: false, notes: shape, asksFor: .find)
        XCTAssertEqual(QuizCopy.findTitle(triad, preference: .sharps), "Find G's 2nd inversion")
        XCTAssertEqual(QuizCopy.onStrings(triad.strings, neck: .guitar), "On the D, G and B strings")
        XCTAssertEqual(QuizCopy.findHeadline(triad, right: true, preference: .sharps), "G's 2nd inversion")
        XCTAssertEqual(QuizCopy.findHeadline(triad, right: false, preference: .sharps), "Here's G's 2nd inversion")
        XCTAssertEqual(QuizCopy.alsoLine(triad, shown: triad.places[0]), "It's also up at fret 12.")
        XCTAssertEqual(QuizCopy.alsoLine(triad, shown: triad.places[1]), "It's also on the open strings.")
        let atSeven = [NeckSpot(string: 2, fret: 9), NeckSpot(string: 1, fret: 8), NeckSpot(string: 0, fret: 7)]
        let rooted = TriadQuestion(root: 4, isMinor: true, notes: atSeven, asksFor: .find)
        XCTAssertEqual(QuizCopy.findTitle(rooted, preference: .sharps), "Find Em in root position")
        XCTAssertNil(QuizCopy.alsoLine(rooted, shown: rooted.notes))
        XCTAssertEqual(QuizCopy.missed(.triads(triad), preference: .sharps).name, "G · 2nd inversion")
        XCTAssertEqual(QuizCopy.missed(.triads(triad), preference: .sharps).detail,
                       "Fretboard · to find on the D, G and B strings")
    }

    func testItsRowSaysHowItAsksAndTheStringsWhereTheyArentAll() throws {
        var settings = QuizSettings()
        XCTAssertEqual(QuizCopy.value(of: .triads, in: settings), "Both ways, major and minor")
        settings.triadsAsk = .find
        settings.triadKinds = .majorOnly
        settings.triadStrings = try XCTUnwrap(TriadStringSets([.dgb]))
        XCTAssertEqual(QuizCopy.value(of: .triads, in: settings), "Find it, major only, \(QuizCopy.letters(.dgb))")
        settings.triadStrings = try XCTUnwrap(TriadStringSets([.dgb, .gbe]))
        XCTAssertEqual(QuizCopy.value(of: .triads, in: settings),
                       "Find it, major only, \(QuizCopy.letters(.gbe)) and \(QuizCopy.letters(.dgb))")
        XCTAssertEqual(QuizCopy.value(of: .triads, in: settings, on: .bass), "Find it, major only")
        settings.triadKinds = .minorOnly
        XCTAssertEqual(QuizCopy.value(of: .triads, in: settings, on: .bass), "Find it, minor only")
    }
}
