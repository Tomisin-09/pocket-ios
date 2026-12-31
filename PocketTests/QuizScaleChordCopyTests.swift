import XCTest
@testable import Pocket

/// What Chords in the scale says (ADR 0436): its questions, answers, fret labels, row and sheet, and a missed one on the end
/// screen. And its settings, kept and read back.
final class QuizScaleChordCopyTests: XCTestCase {
    private typealias Question = ChordInScaleQuestion

    /// C major in its most common shape, from the 7th fret, and its F on the G, B and high E strings.
    private func fourInC(_ way: Question.AsksFor, numbers: NumberSet = .allSix) -> Question {
        Question(.init(key: 0, position: 1, numeral: .four, strings: .gbe), asksFor: way, numbers: numbers)
    }

    private func spot(_ string: Int, _ fret: Int) -> NeckSpot { NeckSpot(string: string, fret: fret) }

    // MARK: - Asking and answering

    /// Never split over two lines.
    private let oneOnEach = "one\(QuizCopy.tie)on\(QuizCopy.tie)each"

    func testEachWaySaysWhatItAsksForAndWhere() {
        let words = Question.AsksFor.allCases.map { way in
            [QuizCopy.title(fourInC(way), preference: .sharps), QuizCopy.sub(fourInC(way), preference: .sharps)]
        }
        XCTAssertEqual(words, [
            ["Find the IV, F", "In C major, on the G, B and high E strings, \(oneOnEach)"],
            ["Which chord is ringed?", "In C major, on the G, B and high E strings"],
            ["Fill in C major", "Around the IV, F, on the G, B and high E strings"]
        ])
        let bass = Question(.init(key: 0, position: 2, numeral: .two, strings: .adg), asksFor: .chord, numbers: .allSix,
                            instrument: .bass)
        XCTAssertEqual(QuizCopy.title(bass, preference: .sharps), "Find the ii, Dm")
        XCTAssertEqual(QuizCopy.sub(bass, preference: .sharps), "In C major, on the A, D and G strings, \(oneOnEach)")
    }

    func testItsAnswersNameTheChordTheNumberOrHowManyWereFound() {
        func words(_ way: Question.AsksFor) -> [String] {
            [true, false].map { QuizCopy.headline(fourInC(way), right: $0, preference: .sharps) }
        }
        XCTAssertEqual(words(.chord), ["The IV, F", "Here's the IV, F"])
        XCTAssertEqual(words(.number), ["IV", "It's the IV"])
        XCTAssertEqual(words(.scale), ["All 5 found", "Here are all 5"])
    }

    /// The key's own names, whichever way sharps and flats are set.
    func testUnderEachIsWhatTheChordIsMadeOf() {
        XCTAssertEqual(QuizCopy.madeOf(fourInC(.chord), preference: .sharps),
                       "F is F, A and C: the 4th, 6th and root of C\(QuizCopy.tie)major.")
        let places = Question.places(.allFive, on: .guitar)
        func madeOf(_ numeral: Numeral, key: Int, _ preference: NoteSpelling) -> [String] {
            places.filter { $0.key == key && $0.numeral == numeral }.map {
                QuizCopy.madeOf(Question($0, asksFor: .number, numbers: .allSix), preference: preference)
            }
        }
        for preference in [NoteSpelling.sharps, .flats] {
            for (key, numeral, says) in [(3, Numeral.four, "A♭ is A♭, C and E♭: the 4th, 6th and root of E♭ major."),
                                         (4, .six, "C♯m is C♯, E and G♯: the 6th, root and 3rd of E major."),
                                         (5, .five, "C is C, E and G: the 5th, 7th and 2nd of F major."),
                                         (2, .three, "F♯m is F♯, A and C♯: the 3rd, 5th and 7th of D major.")] {
                let said = madeOf(numeral, key: key, preference)
                XCTAssertFalse(said.isEmpty)
                // The key's name is never split over two lines.
                XCTAssertEqual(Set(said), [says.replacingOccurrences(of: " major", with: "\(QuizCopy.tie)major")])
            }
        }
    }

    /// Every one it can ask, on either instrument and whichever way sharps and flats are set, in the names of its key: seven
    /// letters, each once, so no A♯ stands beside an A.
    func testEveryChordIsSpelledByItsKey() {
        for (instrument, preference) in [(Instrument.guitar, NoteSpelling.sharps), (.guitar, .flats), (.bass, .sharps),
                                         (.bass, .flats)] {
            for place in Question.places(.allFive, on: instrument) {
                let asked = Question(place, asksFor: .chord, numbers: .allSix, instrument: instrument)
                assertSpelledByItsKey(asked, preference)
            }
        }
    }

    private func assertSpelledByItsKey(_ asked: Question, _ preference: NoteSpelling) {
        let letters = Array("CDEFGAB")
        let name = { (spot: NeckSpot) in
            QuizCopy.noteName(spot, in: asked.shape, on: asked.neck, preference: preference)
        }
        let names = asked.chord.map(name), said = QuizCopy.madeOf(asked, preference: preference)
        for name in names { XCTAssertTrue(said.contains(name), "\(name) in \(said)") }
        // The root, 3rd and 5th are two letters apart, whatever the key.
        let own = asked.chord.first { asked.tone(of: $0) == .root }.map(name) ?? ""
        let start = letters.firstIndex(of: own.first ?? "X") ?? 0
        XCTAssertEqual(Set(names.compactMap(\.first)), Set([0, 2, 4].map { letters[(start + $0) % 7] }), said)
        // The chord's own name starts with the same one.
        XCTAssertTrue(said.hasPrefix(own), "\(said) starts with \(own)")
    }

    // MARK: - On the neck

    func testAFretIsMarkedAsLabelsHasIt() {
        let asked = fourInC(.chord)
        let marks = ScaleNoteLabels.allCases.map { labels in
            [false, true].map { answered in
                [spot(2, 10), spot(0, 8)].map {
                    QuizCopy.text($0, asked, labels, isAnswered: answered, preference: .sharps)
                }
            }
        }
        XCTAssertEqual(marks, [[["F", "C"], ["F", "C"]], [["4", "R"], ["4", "R"]], [["", ""], ["F", "C"]]])
        let spoken = ScaleNoteLabels.allCases.map { labels in
            [false, true].map { answered in
                [spot(2, 10), spot(0, 8)].map {
                    QuizCopy.spoken($0, asked, labels, isAnswered: answered, preference: .sharps)
                }
            }
        }
        XCTAssertEqual(spoken, [[["F", "C, the root"], ["F", "C, the root"]], [["4th", "root"], ["4th", "root"]],
                                [["in the scale", "the root"], ["F", "C, the root"]]])
    }

    /// With *Off* a fret that isn't in the scale, struck, mustn't be said to be in it.
    func testAStruckFretIsNeverSaidToBeInTheScale() {
        let asked = fourInC(.scale), sharp = spot(0, 9)
        XCTAssertFalse(asked.isInTheScale(sharp), "C♯")
        XCTAssertEqual(QuizCopy.spoken(sharp, asked, .off, isAnswered: false, preference: .sharps), "a note")
        XCTAssertEqual(QuizCopy.spoken(sharp, asked, .note, isAnswered: false, preference: .sharps), "C♯")
        XCTAssertEqual(QuizCopy.text(sharp, asked, .off, isAnswered: false, preference: .sharps), "")
    }

    // MARK: - Its row and sheet

    func testItsRowSaysHowItAsksOnlyWhereThatIsntAllThreeWays() throws {
        var settings = QuizSettings()
        XCTAssertEqual(QuizCopy.value(of: .chordsInTheScale, in: settings), "All six chords, most common shape")
        settings.scaleChordNumbers = .oneFourFive
        settings.scaleChordShapes = .allFive
        for (ways, says) in [([Question.AsksFor.chord], "Find the chord"), ([.number], "Name the chord"),
                             ([.scale], "Fill in the scale"), ([.chord, .number], "Find and name"),
                             ([.chord, .scale], "Find and fill in"), ([.number, .scale], "Name and fill in")] {
            settings.scaleChordsAsk = try XCTUnwrap(ScaleChordAsks(ways))
            XCTAssertEqual(QuizCopy.value(of: .chordsInTheScale, in: settings), "\(says), I, IV and V, all five shapes")
        }
        settings.scaleChordsAsk = .all
        settings.scaleChordNumbers = .addTheSix
        XCTAssertEqual(QuizCopy.value(of: .chordsInTheScale, in: settings), "I, IV, V and vi, all five shapes")
    }

    func testItsSheetsWords() {
        XCTAssertEqual(Question.AsksFor.allCases.map { "\(QuizCopy.chip($0).top) \(QuizCopy.chip($0).bottom)" },
                       ["Find the chord", "Name the chord", "Fill in the scale"])
        XCTAssertEqual(Question.AsksFor.allCases.map(QuizCopy.spoken), [
            "Find the chord in the scale", "Name the chord that's ringed", "Fill in the scale around the chord"
        ])
        XCTAssertEqual(ScaleNoteLabels.allCases.map { QuizCopy.segment($0).text }, ["Note", "Interval", "Off"])
        XCTAssertEqual(ScaleNoteLabels.allCases.map { QuizCopy.segment($0).spoken }, [
            "Each note's name", "What each note is to the root", "No labels until the answer"
        ])
    }

    /// Only a bass's most common shape leaves any out, and the line goes by which were picked.
    func testTheSheetSaysWhichChordsAShapeHasntWhole() {
        XCTAssertNil(QuizCopy.neverAskedLine([]))
        XCTAssertEqual(QuizCopy.neverAskedLine([.four]), "The IV isn't whole in this shape on a bass, so it isn't "
                       + "asked. With all five shapes, it is.")
        XCTAssertEqual(QuizCopy.neverAskedLine([.four, .six]), "The IV and vi aren't whole in this shape on a bass, so "
                       + "they aren't asked. With all five shapes, they are.")
        func line(_ numbers: NumberSet, _ shapes: ScaleShapes, _ instrument: Instrument) -> String? {
            QuizCopy.neverAskedLine(Question.neverAsked(numbers, shapes, on: instrument))
        }
        XCTAssertEqual(line(.oneFourFive, .mostCommon, .bass)?.hasPrefix("The IV isn't"), true)
        XCTAssertEqual(line(.allSix, .mostCommon, .bass)?.hasPrefix("The IV and vi aren't"), true)
        XCTAssertNil(line(.allSix, .allFive, .bass))
        XCTAssertNil(line(.allSix, .mostCommon, .guitar))
    }

    func testAMissedOneIsNamedByItsNumberKeyAndChord() {
        let rows = Question.AsksFor.allCases.map {
            QuizCopy.missed(.chordsInTheScale(fourInC($0)), preference: .sharps)
        }
        XCTAssertEqual(rows.map(\.name), Array(repeating: "IV in C major · F", count: 3))
        XCTAssertEqual(rows.map { $0.detail.replacingOccurrences(of: "\u{2060}", with: "") }, [
            "Scales · to find on G-B-e", "Scales · to name on G-B-e", "Scales · the scale around it on G-B-e"
        ])
    }

    // MARK: - Its settings, kept

    func testANewListAsksAllThreeWaysAndOneKeptBeforeReadsAsNew() {
        let new = QuizSettings()
        for read in [new, QuizChoices.settings(from: ""), QuizChoices.settings(from: #"{"triadKinds":"majorOnly"}"#)] {
            XCTAssertEqual(read.scaleChordsAsk, .all)
            XCTAssertEqual(read.scaleChordNumbers, .allSix)
            XCTAssertEqual(read.scaleChordShapes, .mostCommon)
            XCTAssertEqual(read.scaleChordLabels, .note)
        }
    }

    func testEverySettingIsKeptAndReadBack() throws {
        for ways in [[Question.AsksFor.chord], [.number, .scale], Question.AsksFor.allCases] {
            for labels in ScaleNoteLabels.allCases {
                var settings = QuizSettings()
                settings.scaleChordsAsk = try XCTUnwrap(ScaleChordAsks(ways))
                settings.scaleChordNumbers = .addTheSix
                settings.scaleChordShapes = .allFive
                settings.scaleChordLabels = labels
                XCTAssertEqual(QuizChoices.settings(from: QuizChoices.stored(settings)), settings)
            }
        }
    }

    func testAValueThisBuildCantReadCostsThatSettingAlone() {
        let read = QuizChoices.settings(from: #"{"scaleChordsAsk":["sing"],"scaleChordNumbers":"seven","#
            + #""scaleChordShapes":4,"scaleChordLabels":"colours","numbers":"oneFourFive"}"#)
        XCTAssertEqual(read.scaleChordsAsk, .all)
        XCTAssertEqual(read.scaleChordNumbers, .allSix)
        XCTAssertEqual(read.scaleChordShapes, .mostCommon)
        XCTAssertEqual(read.scaleChordLabels, .note)
        XCTAssertEqual(read.numbers, .oneFourFive)
        // One way it knows among one it doesn't is that one alone.
        let oneKnown = QuizChoices.settings(from: #"{"scaleChordsAsk":["sing","number"]}"#)
        XCTAssertEqual(oneKnown.scaleChordsAsk.ways, [.number])
    }
}
