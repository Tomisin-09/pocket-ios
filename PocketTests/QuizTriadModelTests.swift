import XCTest
@testable import Pocket

/// Triads' *Find it* and Stay in position on the round screen's own model (ADR 0434): what a tap finds, strikes or only plays,
/// what *Show the rest* leaves on the neck, and which chord's shape is there once it's answered.
@MainActor
final class QuizTriadModelTests: XCTestCase {

    private func round(_ question: QuizQuestion) -> QuizRoundModel {
        QuizRoundModel(items: [QuizRound.Item(question: question, isBack: false)], quizzes: [question.quiz],
                       settings: QuizSettings(), spelling: .sharps, instrument: .guitar, tapPause: .none)
    }

    private func spots(_ frets: [Int], on strings: TriadStrings) -> [NeckSpot] {
        zip(strings.strings, frets).map { NeckSpot(string: $0, fret: $1) }
    }

    /// How many phrases a tap plays. Each call to the guitar is numbered, so asking it before and after counts them.
    private func phrases(_ model: QuizRoundModel, playedBy tap: () -> Void) -> Int {
        let before = model.guitar.play(.note(NeckSpot(string: 5, fret: 0)))
        tap()
        return model.guitar.play(.note(NeckSpot(string: 5, fret: 0))) - before - 1
    }

    // MARK: - Triads, to find

    /// G's 2nd inversion on the D, G and B: the open strings, or the 12th fret.
    private var open: [NeckSpot] { spots([0, 0, 0], on: .dgb) }
    private var twelfth: [NeckSpot] { spots([12, 12, 12], on: .dgb) }
    private var triad: TriadQuestion { TriadQuestion(root: 7, isMinor: false, notes: open, asksFor: .find) }

    func testATriadIsRightWhereverItsFoundAndInAnyOrder() {
        XCTAssertEqual(triad.places, [open, twelfth])
        for place in triad.places {
            for order in [place, place.reversed()] {
                let model = round(.triads(triad))
                for note in order {
                    XCTAssertFalse(model.isAnswered)
                    XCTAssertEqual(phrases(model) { model.tap(note) }, 1, "every tap is heard once")
                }
                XCTAssertTrue(model.isAnswered)
                XCTAssertTrue(model.wasRight)
                XCTAssertEqual(model.shown(triad).notes, place, "the answer is where it was found")
            }
        }
    }

    func testAWrongFretIsStruckOnceAndMakesItAMiss() {
        let model = round(.triads(triad)), wrong = NeckSpot(string: 3, fret: 5)
        model.tap(wrong)
        XCTAssertEqual(phrases(model) { model.tap(wrong) }, 1)
        XCTAssertEqual(model.strays, [wrong], "a G, and the shape hasn't one there")
        for note in open { model.tap(note) }
        XCTAssertTrue(model.isAnswered)
        XCTAssertFalse(model.wasRight)
        XCTAssertFalse(model.hasYours, "a struck fret isn't a chord to hear")
    }

    func testATapOffItsStringsOrAfterTheAnswerIsOnlyHeard() {
        let model = round(.triads(triad)), off = NeckSpot(string: 0, fret: 3)
        XCTAssertEqual(phrases(model) { model.tap(off) }, 1)
        XCTAssertEqual(model.strays, [])
        for note in open { model.tap(note) }
        XCTAssertEqual(phrases(model) { model.tap(NeckSpot(string: 3, fret: 5)) }, 1)
        XCTAssertEqual(model.strays, [])
        XCTAssertTrue(model.wasRight, "answered once")
    }

    /// Given up, it's finished where it was begun. With nothing found, it's in its lowest place.
    func testShowTheRestShowsTheShapeWhereItWasBegun() {
        let begun = round(.triads(triad))
        begun.tap(twelfth[1])
        begun.showTheRest()
        XCTAssertTrue(begun.isAnswered)
        XCTAssertFalse(begun.wasRight)
        XCTAssertEqual(begun.found, [twelfth[1]], "what was found stays found")
        XCTAssertEqual(begun.shown(triad).notes, twelfth)
        let untouched = round(.triads(triad))
        untouched.showTheRest()
        XCTAssertEqual(untouched.shown(triad).notes, open)
    }

    func testEachWayTakesOnlyItsOwnAnswer() {
        let find = round(.triads(triad))
        find.choose(TriadQuestion.Inversion.second)
        XCTAssertFalse(find.isAnswered, "its notes are what's asked for")
        let name = round(.triads(TriadQuestion(root: 7, isMinor: false, notes: open)))
        XCTAssertEqual(phrases(name) { name.tap(open[0]) }, 1)
        XCTAssertEqual(name.found, [])
        name.showTheRest()
        XCTAssertFalse(name.isAnswered, "an inversion to name has nothing to give up")
        name.choose(TriadQuestion.Inversion.second)
        XCTAssertTrue(name.wasRight)
    }

    // MARK: - Stay in position

    /// I, V, vi and IV in C, on the G, B and high E strings from the 3rd fret.
    private let loop = StayInPositionQuestion(steps: [Numeral.one, .five, .six, .four].map(\.step), tonic: 0,
                                              isMinor: false, strings: .gbe, lowest: 3)
    private func shape(_ place: Int) -> [NeckSpot] { loop.places(of: place)[0] }

    func testTheChordsAreFoundInTurnAndTheLastOneAnswers() {
        let model = round(.stayInPosition(loop))
        for place in loop.steps.indices {
            XCTAssertFalse(model.isAnswered)
            for note in shape(place) { XCTAssertEqual(phrases(model) { model.tap(note) }, 1) }
            XCTAssertEqual(model.stay?.shapes.count, place + 1)
        }
        XCTAssertTrue(model.isAnswered)
        XCTAssertTrue(model.wasRight)
        XCTAssertEqual(model.stayPlace, 3, "the last one found, until another is heard or tapped")
    }

    func testOneFretStruckOnTheWayMakesItAMiss() {
        let model = round(.stayInPosition(loop))
        model.tap(NeckSpot(string: 0, fret: 4))
        XCTAssertEqual(model.stay?.strays(of: 0), [NeckSpot(string: 0, fret: 4)], "G♯ isn't in C")
        for place in loop.steps.indices { for note in shape(place) { model.tap(note) } }
        XCTAssertTrue(model.isAnswered)
        XCTAssertFalse(model.wasRight)
    }

    /// The neck follows the progression as it plays, and stays where it had got to when something else is heard over it: a fret
    /// tapped on the neck, or a guide opening. Played right through, that's the last chord.
    func testTheNeckKeepsTheChordItHadGotToHoweverThePlayingStops() async throws {
        let model = round(.stayInPosition(loop)), note = GuitarPhrase.note(NeckSpot(string: 0, fret: 0))
        for place in loop.steps.indices { for note in shape(place) { model.tap(note) } }
        for stop in [{ model.tap(NeckSpot(string: 5, fret: 0)) }, { model.hush() }] {
            let before = model.guitar.play(note)
            model.play(note, chords: [0, 1, 2, 3])
            // As if it had begun a chord ago, so the second is due.
            model.light(from: .init(play: before + 1, startsAt: .now - .seconds(GuitarPhrase.chordSeconds)))
            for _ in 0..<200 where model.lit != 1 { try await Task.sleep(for: .milliseconds(5)) }
            XCTAssertEqual(model.stayPlace, 1, "it follows the G")
            stop()
            XCTAssertNil(model.lit)
            XCTAssertEqual(model.stayPlace, 1, "the G was on the neck, and still is")
        }
    }

    /// Before the answer, a chord tapped in the row is heard and gives nothing away. After it, the neck shows that chord.
    func testAChordInTheRowIsSeenOnlyOnceItsAnswered() {
        let model = round(.stayInPosition(loop))
        XCTAssertEqual(phrases(model) { model.strum(place: 2) }, 1)
        XCTAssertNil(model.stayShown)
        for note in shape(0) { model.tap(note) }
        model.showTheRest()
        XCTAssertTrue(model.isAnswered)
        XCTAssertFalse(model.wasRight)
        XCTAssertEqual([0, 1].map { model.stay?.hasFound($0) }, [true, false], "one was found, and the rest are shown")
        XCTAssertEqual(model.stayPlace, 3)
        XCTAssertEqual(phrases(model) { model.strum(place: 1) }, 1)
        XCTAssertEqual(model.stayPlace, 1)
        XCTAssertEqual(phrases(model) { model.strum(place: 4) }, 0, "there's no fifth")
        XCTAssertEqual(model.stayPlace, 1)
    }
}
