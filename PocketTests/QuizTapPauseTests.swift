import SwiftData
import XCTest
@testable import Pocket

/// **The second tap of a double tap** (ADR 0404 D2). It lands on whatever has just come up under the finger: a question
/// nobody has read, an answer's *Next*, the end's buttons. So a round lets go of taps for a moment as its screen
/// changes. The clock here is moved by hand, and nothing plays: the guitar is never opened.
@MainActor
final class QuizTapPauseTests: XCTestCase {

    private final class HandClock {
        private(set) var now = ContinuousClock.now
        func pass(_ milliseconds: Int) { now = now.advanced(by: .milliseconds(milliseconds)) }
    }

    private func spot(_ string: Int, _ fret: Int) -> NeckSpot { NeckSpot(string: string, fret: fret) }

    /// A fret of the A string, to name: C at the 3rd, D at the 5th.
    private func note(_ fret: Int) -> QuizQuestion { .nameTheNote(.init(spot: spot(4, fret), options: .everything)) }

    private func round(_ questions: [QuizQuestion], _ clock: HandClock) -> QuizRoundModel {
        QuizRoundModel(items: questions.map { QuizRound.Item(question: $0, isBack: false) },
                       quizzes: [.nameTheNote], settings: QuizSettings(), spelling: .sharps, instrument: .guitar,
                       tapPause: QuizTapPause(now: { clock.now }))
    }

    /// The tap that answers the question showing, or finds the first of its places.
    private func answer(_ model: QuizRoundModel) { // swiftlint:disable:this cyclomatic_complexity
        switch model.question {
        case .nameTheNote(let asked): model.choose(asked.pitchClass)
        case .findTheNote(let asked): model.tap(asked.spot ?? asked.places[0])
        case .twoNotes(let asked) where asked.ask == .whichInterval: model.choose(asked.interval)
        case .twoNotes(let asked): model.tap(asked.target)
        case .triads(let asked) where asked.asksFor == .find: model.tap(asked.places[0][0])
        case .triads(let asked): model.choose(asked.inversion)
        case .stayInPosition(let asked): model.tap(asked.places(of: 0)[0][0])
        case .hearTheGap(let asked): model.choose(asked.interval)
        case .chordTones(let asked), .chordTonesByEar(let asked): model.choose(asked.tone)
        case .whichChord(let asked): model.choose(asked.quality)
        case .whichScale(let asked): model.choose(asked.scale)
        case .makeTheMode(let asked): model.tap(asked.places[0])
        case .finishTheScale(let asked): model.tap(asked.missing[0])
        case .chordsInTheScale(let asked) where asked.asksFor == .number: model.choose(asked.numeral)
        case .chordsInTheScale(let asked): model.tap(asked.target[0])
        case .numbersInAKey(let asked): model.choose(asked.numeral)
        case .fillTheGaps(let asked): model.fill(with: asked.chips.chips[0])
        case .whichProgression(let asked): model.choose(asked.answer)
        case nil: XCTFail("no question")
        }
    }

    /// Whether anything the player did shows: an answer, a place found or a gap filled.
    private func isTouched(_ model: QuizRoundModel) -> Bool {
        model.isAnswered || !model.found.isEmpty || !model.fills.isEmpty || model.stay?.found.isEmpty == false
    }

    /// How many phrases a tap plays. Each call to the guitar is numbered, so asking it before and after counts them.
    private func phrases(_ model: QuizRoundModel, playedBy tap: () -> Void) -> Int {
        let before = model.guitar.play(.note(spot(5, 0)))
        tap()
        return model.guitar.play(.note(spot(5, 0))) - before - 1
    }

    // MARK: - The pause

    func testItLastsAsLongAsADoubleTapTakesAndATurnsLonger() {
        let clock = HandClock()
        var pause = QuizTapPause(now: { clock.now })
        XCTAssertTrue(pause.isOver, "nothing has shown yet")
        pause.begin()
        XCTAssertFalse(pause.isOver)
        clock.pass(349)
        XCTAssertFalse(pause.isOver)
        clock.pass(1)
        XCTAssertTrue(pause.isOver)

        pause.begin(turning: true)
        clock.pass(100)
        pause.begin()
        clock.pass(499)
        XCTAssertFalse(pause.isOver, "a question that shows as the round turns doesn't cut the turn's short")
        clock.pass(1)
        XCTAssertTrue(pause.isOver)
    }

    /// The app's own, which this host runs with. A UI test taps as soon as something shows, so it goes without unless
    /// it asks.
    func testThePlayerHasItAndAUITestOnlyWhereItAsks() {
        XCTAssertEqual(QuizTapPause.inTheApp.asItChanges, .milliseconds(350))
        XCTAssertEqual(QuizTapPause.inTheApp.asItTurns, .milliseconds(600))
        XCTAssertTrue(UITestRuntime.parseQuizTapPause(in: ["/path/to/Pocket.app"]))
        XCTAssertFalse(UITestRuntime.parseQuizTapPause(in: [UITestHooks.launchArgument]))
        XCTAssertTrue(UITestRuntime.parseQuizTapPause(in: [UITestHooks.launchArgument,
                                                           UITestHooks.quizTapPauseArgument]))
    }

    // MARK: - A round

    private func makeContext() throws -> ModelContext {
        ModelContext(try ModelContainer(for: PracticeRun.self, MissedQuizQuestion.self,
                                        configurations: ModelConfiguration(isStoredInMemoryOnly: true)))
    }

    /// Upright, an answer leaves the finger on the chip or the fret it tapped, and *Next* comes up clear of it, so a
    /// player who goes straight on isn't held up. It waits where it can be under the finger.
    func testNextCountsAtOnceWhereItsClearOfTheFinger() throws {
        let context = try makeContext(), clock = HandClock()
        var everyPlace = NoteOptions.rootStrings
        everyPlace.asksFor = .everyPlace
        let gap = QuizQuestion.fillTheGaps(.init(steps: QuizProgressions.oneFiveFour, tonic: 0, isMinor: false,
                                                 template: nil, chips: .common, hidden: [1]))
        var generator = SeededGenerator(seed: 92)
        let model = round([note(3), note(5), gap, .findTheNote(.init(pitchClass: 7, spot: nil, options: everyPlace)),
                           QuizMaker.question(for: .finishTheScale, settings: QuizSettings(), asked: QuizAsked(),
                                              using: &generator)], clock)
        clock.pass(350)
        model.choose(0)
        model.next(in: context, pageMoved: true)
        XCTAssertEqual(model.question, note(3), "on its side the answer moves the page")
        model.next(in: context, pageMoved: false)
        XCTAssertEqual(model.question, note(5), "a press meant for Next was let go")

        clock.pass(350)
        model.choose(2)
        model.turns()
        model.next(in: context, pageMoved: false)
        XCTAssertEqual(model.question, note(5), "a turn moves everything")
        clock.pass(600)
        model.next(in: context, pageMoved: false)
        XCTAssertEqual(model.question, gap)

        clock.pass(350)
        model.fill(with: .five)
        model.check()
        XCTAssertTrue(model.wasRight)
        model.next(in: context, pageMoved: false)
        XCTAssertEqual(model.question, gap, "Next is where Check was")
        clock.pass(350)
        model.next(in: context, pageMoved: false)
        for place in [3, 4] {
            clock.pass(350)
            model.showTheRest()
            model.next(in: context, pageMoved: false)
            XCTAssertEqual(model.progress.index, place, "Next is where Show the rest was")
            XCTAssertFalse(model.progress.isOver, "and it's where the last one's was too")
            clock.pass(350)
            model.next(in: context, pageMoved: false)
        }
        XCTAssertTrue(model.progress.isOver)
    }

    func testADoubleTapNeverReachesWhatComesNext() throws {
        let context = try makeContext(), clock = HandClock()
        let model = round([note(3), note(5)], clock)
        clock.pass(350)
        model.choose(0)
        XCTAssertTrue(model.wasRight)
        model.next(in: context, pageMoved: true)
        XCTAssertEqual(model.question, note(3), "a second tap on an answer skipped what it says")
        clock.pass(350)
        model.next(in: context)
        model.choose(2)
        XCTAssertEqual(model.question, note(5))
        XCTAssertFalse(model.isAnswered, "a second tap on Next answered a question nobody had read")
        XCTAssertNil(model.pick)
        clock.pass(350)
        model.choose(2)
        XCTAssertTrue(model.wasRight)
        clock.pass(350)
        model.next(in: context)
        XCTAssertTrue(model.progress.isOver)
        XCTAssertFalse(model.takesTaps, "the end's buttons are where Next was")
        clock.pass(350)
        XCTAssertTrue(model.takesTaps)
    }

    /// A slow phone can take longer than the pause to show what a tap brought, the end most of all, with its round to save.
    /// The second tap has waited in line all that time.
    func testThePauseCountsFromWhenItShowsHoweverLongThatTook() throws {
        let context = try makeContext(), clock = HandClock()
        let model = round([note(3), note(5)], clock)
        clock.pass(350)
        let taps: [() -> Void] = [{ model.choose(0) }, { model.next(in: context) },
                                  { model.choose(2) }, { model.next(in: context) }]
        for (step, tap) in taps.enumerated() {
            XCTAssertEqual(model.progress.steps, step, "the round's view says each step has shown")
            tap()
            XCTAssertEqual(model.progress.steps, step + 1)
            clock.pass(500)
            model.hasShown()
            XCTAssertFalse(model.takesTaps, "step \(step + 1)")
            clock.pass(350)
            XCTAssertTrue(model.takesTaps, "step \(step + 1)")
        }
        XCTAssertTrue(model.progress.isOver)
    }

    /// Every puzzle, both ways of asking: a tap as the question shows does nothing, and the same tap after it does.
    func testNoPuzzleTakesATapMeantForWhatWasThereBefore() {
        var generator = SeededGenerator(seed: 91)
        var settings = QuizSettings()
        settings.findTheNote.asksFor = .both
        for quiz in Quiz.allCases {
            var asked = QuizAsked()
            for _ in 0..<8 {
                let question = QuizMaker.question(for: quiz, settings: settings, asked: asked, using: &generator)
                asked.record(question)
                let clock = HandClock()
                let model = round([question], clock)
                XCTAssertEqual(phrases(model) { answer(model) }, 0, "\(question): it played as it showed")
                XCTAssertFalse(isTouched(model), "\(question): it was taken as it showed")
                clock.pass(350)
                XCTAssertEqual(phrases(model) { answer(model) }, 1, "\(question)")
                XCTAssertTrue(isTouched(model), "\(question): it wasn't taken after")
            }
        }
    }

    /// Once one of these shows its answer, its chips play what they name. A second tap on the chip that answered would
    /// cut the answer off.
    func testAnAnswersChipsLetItBeHeardFirst() {
        let shape = ProgressionResolver.shape(root: 9, quality: .minor).frets
        for question: QuizQuestion in [
            .whichChord(.init(root: 9, quality: .minor, frets: shape, kinds: .all, plays: .both)),
            .whichScale(.init(root: 9, scale: .dorian, scales: .toHear)),
            .numbersInAKey(.init(key: 4, numeral: .four, asksFor: .chord, numbers: .allSix))
        ] {
            let clock = HandClock()
            let model = round([question], clock)
            clock.pass(350)
            XCTAssertEqual(phrases(model) { answer(model) }, 1, "\(question): the answer plays")
            XCTAssertEqual(phrases(model) { answer(model) }, 0, "\(question): and nothing cuts it off")
            clock.pass(350)
            XCTAssertEqual(phrases(model) { answer(model) }, 1, "\(question): then the chip is there to hear")
        }
    }

    /// *Hear yours* comes up where *Check* was, and played the player's own wrong chords over the right ones.
    func testAnAnswersButtonsLetItBeHeardFirst() {
        let clock = HandClock()
        let gap = round([.fillTheGaps(.init(steps: QuizProgressions.oneFiveFour, tonic: 0, isMinor: false,
                                            template: nil, chips: .common, hidden: [1]))], clock)
        let chord = round([.whichChord(.init(root: 9, quality: .minor, frets: [0, 1, 2, 2, 0, nil], kinds: .all,
                                             plays: .both))], clock)
        clock.pass(350)
        gap.fill(with: .six)
        XCTAssertEqual(phrases(gap) { gap.check() }, 1, "the answer plays")
        XCTAssertFalse(gap.wasRight)
        chord.choose(ChordGrip.Quality.major)
        let buttons: [(String, () -> Int)] = [
            ("Hear it", { self.phrases(gap) { gap.hearIt() } }),
            ("Hear yours", { self.phrases(gap) { gap.hearYours() } }),
            ("a chord", { self.phrases(gap) { gap.strum(place: 0) } }),
            ("a note's tile", { self.phrases(chord) { chord.hearTile(0) } })
        ]
        for (name, played) in buttons { XCTAssertEqual(played(), 0, "\(name) cut the answer off") }
        clock.pass(350)
        for (name, played) in buttons { XCTAssertEqual(played(), 1, "\(name) plays nothing") }
    }

    /// *Show the rest* is where *Next* was, and gives a question up.
    func testShowTheRestWaitsTooAndSoDoesARoundThatsTurning() {
        var options = NoteOptions.rootStrings
        options.asksFor = .everyPlace
        let clock = HandClock()
        let model = round([.findTheNote(.init(pitchClass: 7, spot: nil, options: options))], clock)
        model.showTheRest()
        XCTAssertFalse(model.isAnswered)
        clock.pass(350)
        model.turns()
        clock.pass(599)
        model.tap(spot(5, 3))
        model.showTheRest()
        XCTAssertEqual(model.found, [])
        XCTAssertFalse(model.isAnswered)
        clock.pass(1)
        model.tap(spot(5, 3))
        model.tap(spot(4, 9))
        XCTAssertEqual(model.found, [spot(5, 3)], "the places of one question can be tapped as fast as you like")
        XCTAssertEqual(model.strays, [spot(4, 9)])
        model.showTheRest()
        XCTAssertTrue(model.isAnswered)
    }
}

// MARK: - Inside a question

extension QuizTapPauseTests {
    /// A chord found clears the neck for the next one (ADR 0434 D4), where the second tap of a double tap would be a note of a
    /// chord nobody has read: here the C's own G, which the G chord has too, or its C, which the G chord doesn't.
    func testAChordFoundLetsTheNextBeReadFirst() {
        let loop = StayInPositionQuestion(steps: [Numeral.one, .five, .six, .four].map(\.step), tonic: 0,
                                          isMinor: false, strings: .gbe, lowest: 3)
        let clock = HandClock()
        let model = round([.stayInPosition(loop)], clock)
        clock.pass(350)
        let chordC = loop.places(of: 0)[0]
        for spot in chordC { model.tap(spot) }
        XCTAssertEqual(model.stay?.shapes, [chordC], "a chord's notes can be tapped as fast as you like")
        XCTAssertEqual(phrases(model) { model.tap(chordC[2]) }, 0, "it cut the chord off")
        model.tap(chordC[0])
        XCTAssertEqual(model.stay?.found, [], "it was taken for the next chord")
        XCTAssertEqual(model.stay?.hasStruck, false)
        clock.pass(350)
        model.tap(chordC[2])
        XCTAssertEqual(model.stay?.found, [chordC[2]])
        model.tap(chordC[0])
        XCTAssertEqual(model.stay?.hasStruck, true)
    }
}
