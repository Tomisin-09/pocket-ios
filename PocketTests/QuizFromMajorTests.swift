import XCTest
@testable import Pocket

/// Make the mode from major (ADR 0422 D1, D2): what moves for each mode, every question there is, and a round of it, where
/// each note that moves is found. From the scale nearest the mode, it's `QuizScaleTests`' and `QuizScaleModelTests`'.
@MainActor
final class QuizFromMajorTests: XCTestCase {

    private func spot(_ string: Int, _ fret: Int) -> NeckSpot { NeckSpot(string: string, fret: fret) }

    /// On A, in the most common shape of the scale it starts as. For major that's at the 5th fret, with its C♯s on the A
    /// string at 4 and the G at 6, its F♯s on the D at 4 and the B at 7, and its G♯s on both E strings at 4 and the D at 6.
    private func made(_ mode: GuitarScale, from start: ModeStart = .major,
                      on instrument: Instrument = .guitar) -> MakeTheModeQuestion {
        MakeTheModeQuestion(root: 9, mode: mode,
                            position: ScaleShape.mostCommon(start.scale(for: mode), root: 9).position,
                            instrument: instrument, from: start)
    }

    private func round(_ question: MakeTheModeQuestion) -> QuizRoundModel {
        QuizRoundModel(items: [QuizRound.Item(question: .makeTheMode(question), isBack: false)],
                       quizzes: [.makeTheMode], settings: QuizSettings(), spelling: .sharps,
                       instrument: question.instrument, tapPause: .none)
    }

    // MARK: - What moves

    func testEachModeChangesInMajorWhatTheTextbooksSay() {
        func moves(_ mode: GuitarScale) -> String {
            made(mode).changes.map { "\($0.from.mark) to \($0.to.mark)" }.joined(separator: ", ")
        }
        XCTAssertEqual(ModeStart.nearest.offers.scales, [.dorian, .phrygian, .lydian, .mixolydian])
        XCTAssertEqual(ModeStart.major.offers.scales, [.naturalMinor, .dorian, .phrygian, .lydian, .mixolydian])
        XCTAssertEqual(moves(.naturalMinor), "3 to ♭3, 6 to ♭6, 7 to ♭7")
        XCTAssertEqual(moves(.dorian), "3 to ♭3, 7 to ♭7")
        XCTAssertEqual(moves(.phrygian), "2 to ♭2, 3 to ♭3, 6 to ♭6, 7 to ♭7")
        XCTAssertEqual(moves(.lydian), "4 to ♯4")
        XCTAssertEqual(moves(.mixolydian), "7 to ♭7")
    }

    /// Those two are nearest to major anyway, so one missed from either start comes back from the other. Dorian isn't: from
    /// major it's another question, which the other start never asks.
    func testLydianAndMixolydianAreOneQuestionFromEitherStart() {
        for mode in [GuitarScale.lydian, .mixolydian] {
            XCTAssertEqual(made(mode), made(mode, from: .nearest), "\(mode)")
            XCTAssertNil(made(mode).startsAs, "\(mode)")
            for start in ModeStart.allCases {
                XCTAssertTrue(made(mode).isIn(start.offers, from: start, .mostCommon), "\(mode) from \(start)")
            }
        }
        for mode in [GuitarScale.dorian, .phrygian] {
            let major = made(mode), nearest = made(mode, from: .nearest)
            XCTAssertEqual([major.scale, nearest.scale], [.major, .naturalMinor])
            XCTAssertTrue(major.isIn(.toMakeFromMajor, from: .major, .mostCommon), "\(mode)")
            XCTAssertFalse(major.isIn(.toMake, from: .nearest, .allFive), "\(mode)")
            XCTAssertFalse(nearest.isIn(.toMakeFromMajor, from: .major, .allFive), "\(mode)")
        }
    }

    /// Every question there is, on both necks: each note that moves is in the shape to be found, and moving them everywhere
    /// makes the mode.
    func testMovingEachNoteEverywhereItIsMakesTheMode() {
        for instrument in [Instrument.guitar, .bass] {
            for mode in ModeStart.major.offers.scales {
                let common = MakeTheModeQuestion.questions(mode, from: .major, .mostCommon, on: instrument)
                let all = MakeTheModeQuestion.questions(mode, from: .major, .allFive, on: instrument)
                XCTAssertGreaterThanOrEqual(common.count, 5, "\(mode) on \(instrument): a few keys")
                XCTAssertGreaterThanOrEqual(all.count, 25, "\(mode) on \(instrument): and the other shapes")
                XCTAssertTrue(common.allSatisfy(all.contains))
                for question in all {
                    let name = "\(question)", notes = question.notes, places = question.places
                    XCTAssertEqual(question.scale, .major, name)
                    XCTAssertEqual(Set(places.compactMap { question.moves[$0] }), Set(question.changes),
                                   "\(name): one that moves isn't there to be found")
                    let moved = notes.map(question.moved)
                    XCTAssertEqual(Set(moved).count, notes.count, "\(name): a note lands on another")
                    XCTAssertEqual(Set(question.movedPlaces), Set(places.map(question.moved)), name)
                    XCTAssertTrue(moved.allSatisfy { QuizNeck.frets.contains($0.fret) }, name)
                    let makes = Set(moved.compactMap { question.neck.midi($0).map { $0 % 12 } })
                    let wanted = Set(mode.intervals.map { (question.root + $0) % 12 })
                    XCTAssertTrue(makes.isSubset(of: wanted), "\(name): only the mode's notes")
                    if instrument == .guitar { XCTAssertEqual(makes, wanted, "\(name): and all of them") }
                }
            }
        }
    }

    func testARoundAsksThosePickedAndNeverTheSameTwiceRunning() {
        var generator = SeededGenerator(seed: 86)
        for modes in [ScaleSet.toMakeFromMajor, ScaleSet([.naturalMinor]) ?? .toMakeFromMajor] {
            for shapes in ScaleShapes.allCases {
                var asked: [MakeTheModeQuestion] = []
                for _ in 0..<60 {
                    let made = MakeTheModeQuestion.make(modes: modes, from: .major, shapes: shapes, asked: asked,
                                                        using: &generator)
                    XCTAssertTrue(modes.contains(made.mode))
                    XCTAssertEqual(made.scale, .major)
                    XCTAssertNotEqual(made, asked.last)
                    if modes.scales.count > 1 { XCTAssertNotEqual(made.mode, asked.last?.mode) }
                    if shapes == .mostCommon { XCTAssertEqual(made.shape, .mostCommon(.major, root: made.root)) }
                    asked = asked.suffix(19) + [made]
                }
            }
        }
    }

    // MARK: - A round

    func testEachNoteThatMovesIsFoundAtAnyOfItsPlaces() {
        let model = round(made(.naturalMinor))
        XCTAssertEqual(made(.naturalMinor).places,
                       [spot(5, 4), spot(4, 4), spot(3, 4), spot(3, 6), spot(2, 6), spot(1, 7), spot(0, 4)])
        model.tap(spot(2, 5))
        XCTAssertEqual([model.found, model.strays], [[], []], "a C isn't in the shape yet, so it only plays")
        model.tap(spot(2, 6))
        XCTAssertEqual(model.found, [spot(2, 6)], "a C♯")
        model.tap(spot(4, 4))
        XCTAssertEqual([model.found, model.strays], [[spot(2, 6)], []], "the other C♯ is the same note")
        model.tap(spot(1, 7))
        XCTAssertFalse(model.isAnswered, "two of the three")
        model.tap(spot(0, 4))
        XCTAssertTrue(model.isAnswered)
        XCTAssertTrue(model.wasRight)
        XCTAssertNil(model.tapped, "no one tap was the answer")
    }

    func testANoteThatStaysIsStruckAndTheQuestionGoesOn() {
        let model = round(made(.dorian))
        for _ in 0..<2 { model.tap(spot(5, 5)) }
        model.tap(spot(1, 5))
        XCTAssertEqual(model.strays, [spot(5, 5), spot(1, 5)], "the root and the E, once each")
        XCTAssertFalse(model.isAnswered)
        model.tap(spot(4, 4))
        model.tap(spot(3, 6))
        XCTAssertTrue(model.isAnswered)
        XCTAssertFalse(model.wasRight, "both found, but two struck")
        model.tap(spot(0, 5))
        XCTAssertEqual(model.strays.count, 2, "answered, a tap only plays")
    }

    func testShowTheRestGivesUpWhereSeveralMove() {
        let several = round(made(.phrygian))
        several.tap(spot(5, 4))
        several.showTheRest()
        XCTAssertTrue(several.isAnswered)
        XCTAssertFalse(several.wasRight)
        XCTAssertEqual(several.found, [spot(5, 4)], "what was found stays found")

        let one = round(made(.lydian))
        one.showTheRest()
        XCTAssertFalse(one.isAnswered, "one note moves, so there's nothing to give up")
        one.tap(spot(4, 5))
        XCTAssertTrue(one.wasRight, "its 4th, a D: the first tap answers, as from the nearest scale")
        XCTAssertEqual(one.tapped, spot(4, 5))
    }

    /// The found note as it was, then where it goes, on the guitar whichever neck is drawn.
    func testANoteFoundIsHeardMoving() {
        for instrument in [Instrument.guitar, .bass] {
            let question = made(.naturalMinor, on: instrument)
            for place in question.places {
                let heard = question.sound(moving: place)
                XCTAssertEqual(heard.picks.map(\.spot), [question.neck.played(place),
                                                        question.neck.played(spot(place.string, place.fret - 1))])
                XCTAssertEqual(heard.picks.map(\.time), [0, 0.35])
                XCTAssertNil(heard.drone, "the organ waits for the answer")
            }
        }
        // Each tap plays once: a find, a note that stays, a fret outside the shape, and the last find, which plays the scale
        // and then the mode in place of its own note.
        let model = round(made(.dorian))
        for tap in [spot(4, 4), spot(5, 5), spot(2, 5), spot(3, 6)] {
            let before = model.guitar.play(.note(spot(5, 0)))
            model.tap(tap)
            XCTAssertEqual(model.guitar.play(.note(spot(5, 0))) - before, 2, "\(tap)")
        }
        XCTAssertTrue(model.isAnswered)
    }

    // MARK: - What it says

    func testItSaysHowManyMoveAndThenWhich() {
        let minor = made(.naturalMinor), dorian = made(.dorian), phrygian = made(.phrygian)
        XCTAssertEqual(QuizCopy.title(minor, preference: .sharps), "Make it A Natural Minor")
        XCTAssertEqual([made(.lydian), dorian, minor, phrygian].map { QuizCopy.sub($0, preference: .sharps) }, [
            "This is A Major. Tap the note that changes.", "This is A Major. Tap the two notes that change.",
            "This is A Major. Tap the three notes that change.", "This is A Major. Tap the four notes that change."
        ])
        XCTAssertEqual(QuizCopy.headline(minor, right: true), "The 3rd, 6th and 7th")
        XCTAssertEqual(QuizCopy.headline(dorian, right: false), "It's the 3rd and 7th")
        XCTAssertEqual(QuizCopy.changeLine(minor, preference: .flats),
                       "C♯, F♯ and G♯ each go down a fret, and Major becomes Natural Minor.")
        XCTAssertEqual(QuizCopy.changeLine(phrygian, preference: .sharps),
                       "B, C♯, F♯ and G♯ each go down a fret, and Major becomes Phrygian.")
        XCTAssertEqual(QuizCopy.hearsBoth(dorian, preference: .sharps), "Hear it plays A Major, then A Dorian.")
        let missed = QuizCopy.missed(.makeTheMode(phrygian), preference: .sharps)
        XCTAssertEqual(missed.name, "A Phrygian · the 2nd, 3rd, 6th and 7th")
        XCTAssertEqual(missed.detail, "Scales · from Major")
    }

    func testItsRowSaysItsFromMajor() throws {
        var settings = QuizSettings()
        settings.makeModes(from: .major)
        XCTAssertEqual(QuizCopy.value(of: .makeTheMode, in: settings), "Five modes from Major, most common shape")
        settings.modesToMake = try XCTUnwrap(ScaleSet([.dorian, .lydian]))
        settings.modeShapes = .allFive
        XCTAssertEqual(QuizCopy.value(of: .makeTheMode, in: settings), "Dorian and Lydian from Major, all five shapes")
        XCTAssertEqual(ModeStart.allCases.map { QuizCopy.segment($0).text }, ["Nearest scale", "Major"])
        XCTAssertEqual(ModeStart.allCases.map(QuizCopy.startLine), [
            "Major or Natural Minor, whichever is one note away.", "One to four notes change. Tap each of them."
        ])
    }

    // MARK: - What's kept

    /// The modes picked, as *Start from* goes from one to the other and back.
    func testThePicksFollowWhereItStarts() throws {
        var settings = QuizSettings()
        XCTAssertEqual(settings.modeStart, .nearest)
        settings.makeModes(from: .major)
        XCTAssertEqual(settings.modesToMake, .toMakeFromMajor, "all of them stays all of them, natural minor too")
        settings.makeModes(from: .major)
        XCTAssertEqual(settings.modesToMake, .toMakeFromMajor)
        settings.makeModes(from: .nearest)
        XCTAssertEqual(settings.modesToMake, .toMake, "and back")
        settings.modesToMake = try XCTUnwrap(ScaleSet([.dorian, .lydian]))
        settings.makeModes(from: .major)
        XCTAssertEqual(settings.modesToMake.scales, [.dorian, .lydian], "some stay the same some")
        settings.modesToMake = try XCTUnwrap(ScaleSet([.naturalMinor, .phrygian]))
        settings.makeModes(from: .nearest)
        XCTAssertEqual(settings.modesToMake.scales, [.phrygian], "natural minor is what it starts as there")
        settings.makeModes(from: .major)
        settings.modesToMake = try XCTUnwrap(ScaleSet([.naturalMinor]))
        settings.makeModes(from: .nearest)
        XCTAssertEqual(settings.modesToMake, .toMake, "with none left, all of them")
    }

    func testTheStartIsKeptAndWhatAnEarlierBuildKeptStartsFromTheNearest() throws {
        var settings = QuizSettings()
        settings.makeModes(from: .major)
        settings.modesToMake = try XCTUnwrap(ScaleSet([.naturalMinor, .dorian]))
        settings.modeLabels = .interval
        XCTAssertEqual(QuizChoices.settings(from: QuizChoices.stored(settings)), settings)

        let before = QuizChoices.settings(from: #"{"modesToMake":["dorian","lydian"],"modeShapes":"allFive"}"#)
        XCTAssertEqual(before.modeStart, .nearest)
        XCTAssertEqual(before.modesToMake.scales, [.dorian, .lydian])
        XCTAssertEqual([before.modeLabels, before.finishLabels], [.note, .note])
        XCTAssertEqual(QuizChoices.settings(from: #"{"modeStart":"major"}"#).modesToMake, .toMakeFromMajor)
        XCTAssertEqual(QuizChoices.settings(from: #"{"modesToMake":["naturalMinor"]}"#).modesToMake, .toMake,
                       "it's not one the nearest start makes")
        let odd = #"{"modeStart":"dorian","modeLabels":"degrees","finishShapes":"allFive"}"#
        let later = QuizChoices.settings(from: odd)
        XCTAssertEqual([later.modeStart == .nearest, later.modeLabels == .note, later.finishShapes == .allFive],
                       [true, true, true], "a later build's word is left out, and the rest read")
    }

    /// A question missed before there was a choice, as the build before wrote it, and one from major.
    func testAMissedQuestionReadsBackFromTheStartItHad() throws {
        let before = #"{"instrument":"guitar","mode":"dorian","position":5,"root":9}"#
        XCTAssertEqual(try JSONDecoder().decode(MakeTheModeQuestion.self, from: Data(before.utf8)),
                       made(.dorian, from: .nearest))
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        XCTAssertEqual(String(data: try encoder.encode(made(.dorian, from: .nearest)), encoding: .utf8), before,
                       "and it's still written as it was")
        for mode in ModeStart.major.offers.scales {
            let question = QuizQuestion.makeTheMode(made(mode))
            let read = try JSONDecoder().decode(QuizQuestion.self, from: JSONEncoder().encode(question))
            XCTAssertEqual(read, question, "\(mode)")
        }
    }
}
