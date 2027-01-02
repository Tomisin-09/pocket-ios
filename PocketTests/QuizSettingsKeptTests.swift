import XCTest
@testable import Pocket

/// ADR 0404 D1: a round keeps to its settings, the questions it makes and the missed ones it brings back alike.
/// Tomisin, on the phone (2026-12-24): Find the note, on one string or every place with a fret range set, still
/// asked outside it. The strays were missed questions, kept from rounds with other settings.
final class QuizSettingsKeptTests: XCTestCase {

    // MARK: - Settings far apart

    /// Four sets of settings that share little, so most of what one asks is outside the others.
    static var farApart: [QuizSettings] {
        var narrow = QuizSettings()
        narrow.nameTheNote = NoteOptions(notes: .sharpsAndFlats, frets: .own, strings: [0, 1])
        narrow.nameTheNote.setOwn(low: 6, high: 9)
        narrow.findTheNote = NoteOptions(notes: .naturals, frets: .own, strings: [2, 3])
        narrow.findTheNote.setOwn(low: 4, high: 8)
        narrow.twoNotesIntervals = IntervalSet([3, 4]) ?? .all
        narrow.twoNotesSameNote = false
        narrow.triadKinds = .majorOnly
        narrow.triadsAsk = .find
        narrow.triadStrings = TriadStringSets([.dgb]) ?? .all
        narrow.stayChords = .oneFourFive
        narrow.stayStrings = .dgb
        narrow.stayFrom = 5
        narrow.gapIntervals = IntervalSet([5, 6]) ?? .all
        narrow.gapPlays = .together
        narrow.chordToneKinds = .suspended
        narrow.chordTonesByEarKinds = ChordKinds([.min7]) ?? .all
        narrow.whichChordKinds = .suspended
        narrow.whichChordPlays = .picked
        narrow.whichScales = ScaleSet([.lydian, .locrian]) ?? .toHear
        narrow.modesToMake = ScaleSet([.lydian]) ?? .toMake
        narrow.scalesToFinish = ScaleSet([.minorPentatonic]) ?? .toFinish
        narrow.scaleChordsAsk = ScaleChordAsks([.number]) ?? .all
        narrow.scaleChordNumbers = .oneFourFive
        narrow.numbers = .oneFourFive
        narrow.numbersAsk = .number
        narrow.fillChords = .oneFourFive
        narrow.hide = .one
        for quiz in QuizLooks.quizzes { narrow.looks[quiz] = .halfSecond }

        var wide = QuizSettings()
        wide.nameTheNote = .everything
        wide.findTheNote = .everything
        wide.findTheNote.asksFor = .both
        wide.stayChords = .allSix
        wide.stayKeys = .all
        wide.gapIntervals = .all
        wide.chordToneKinds = .all
        wide.chordTonesByEarKinds = .all
        wide.whichChordKinds = .all
        wide.whichScales = .toHear
        wide.makeModes(from: .major)
        wide.modeShapes = .allFive
        wide.scalesToFinish = .toFinish
        wide.finishShapes = .allFive
        wide.scaleChordShapes = .allFive
        wide.numbers = .allSix
        wide.numberKeys = .all
        wide.fillChords = .allSix
        wide.hide = .all

        var other = QuizSettings()
        other.nameTheNote = NoteOptions(notes: .key, key: 3, frets: .dots)
        other.findTheNote = NoteOptions.theDots
        other.findTheNote.asksFor = .everyPlace
        other.twoNotesIntervals = IntervalSet([7]) ?? .all
        other.triadKinds = .minorOnly
        other.triadsAsk = .name
        other.triadStrings = TriadStringSets([.gbe, .adg]) ?? .all
        other.stayStrings = .adg
        other.stayFrom = 0
        other.gapPlays = .descending
        other.chordToneKinds = .sevenths
        other.whichChordKinds = .sevenths
        other.whichChordPlays = .strummed
        other.modesToMake = ScaleSet([.dorian, .phrygian]) ?? .toMake
        other.scalesToFinish = ScaleSet([.major, .naturalMinor]) ?? .toFinish
        other.scaleChordsAsk = ScaleChordAsks([.chord, .scale]) ?? .all
        other.scaleChordNumbers = .addTheSix
        other.numbersAsk = .chord
        other.hide = .two
        return [QuizSettings(), narrow, wide, other]
    }

    // MARK: - What a round makes, and what it brings back

    private func made(_ quiz: Quiz, _ settings: QuizSettings, count: Int, on instrument: Instrument = .guitar,
                      using generator: inout SeededGenerator) -> [QuizQuestion] {
        var asked = QuizAsked()
        return (0..<count).map { _ in
            let question = QuizMaker.question(for: quiz, settings: settings, on: instrument, asked: asked,
                                              using: &generator)
            asked.record(question)
            return question
        }
    }

    func testEveryPuzzleMakesOnlyWhatItsSettingsAllow() {
        var generator = SeededGenerator(seed: 71)
        for (place, settings) in Self.farApart.enumerated() {
            for instrument in [Instrument.guitar, .bass] {
                for quiz in Quiz.allCases {
                    for question in made(quiz, settings, count: 40, on: instrument, using: &generator) {
                        XCTAssertTrue(allows(settings, question), "settings \(place), \(instrument): \(question)")
                    }
                }
            }
        }
    }

    /// Missed questions from each of the settings, in rounds set each of the other ways: whatever comes back is
    /// what the round's own settings allow, and what they don't allow waits, still kept.
    func testAMissedQuestionComesBackOnlyWhereTheSettingsAllowIt() {
        var generator = SeededGenerator(seed: 72)
        var cameBack = 0, waited = 0
        for quiz in Quiz.allCases {
            for (from, first) in Self.farApart.enumerated() {
                let kept = made(quiz, first, count: 12, using: &generator).enumerated()
                    .map { MissedQuestion(question: $1, missed: Date(timeIntervalSinceReferenceDate: Double($0))) }
                for (now, settings) in Self.farApart.enumerated() {
                    let items = QuizRound.make(quizzes: [quiz], settings: settings, length: 10, missed: kept,
                                               using: &generator)
                    XCTAssertEqual(items.count, 10)
                    for item in items {
                        XCTAssertTrue(allows(settings, item.question), "missed at \(from), asked at \(now): \(item)")
                    }
                    let back = items.filter(\.isBack).map(\.question)
                    XCTAssertTrue(back.allSatisfy { mine in kept.contains { mine.isTheSame(as: $0.question) } })
                    if from == now, quiz != .fillTheGaps || settings.hide != .listenOnly {
                        XCTAssertGreaterThan(back.count, 0, "\(quiz) at \(from): its own come back")
                    }
                    cameBack += back.count
                    waited += kept.filter { missed in
                        var generator = SeededGenerator(seed: 1)
                        return missed.question.within(settings, using: &generator) == nil
                    }.count
                }
            }
        }
        XCTAssertGreaterThan(cameBack, 200, "enough came back for the check to mean something")
        XCTAssertGreaterThan(waited, 200, "and enough waited")
    }

    /// The report itself: missed at the 12th fret with the whole neck set, then a round from 3 to 8.
    func testFindTheNoteKeepsToTheFretsSetWhateverWasMissedBefore() {
        let farUp = [12, 1, 11].map { fret in
            QuizQuestion.findTheNote(.init(pitchClass: (40 + fret) % 12, spot: NeckSpot(string: 5, fret: fret),
                                           options: .everything))
        }
        let kept = farUp.enumerated()
            .map { MissedQuestion(question: $1, missed: Date(timeIntervalSinceReferenceDate: Double($0))) }
        var settings = QuizSettings()
        settings.findTheNote = NoteOptions(notes: .all, frets: .own)
        settings.findTheNote.setOwn(low: 3, high: 8)
        for asksFor in NoteOptions.AskFor.allCases {
            settings.findTheNote.asksFor = asksFor
            var generator = SeededGenerator(seed: 73)
            let items = QuizRound.make(quizzes: [.findTheNote], settings: settings, length: 20, missed: kept,
                                       using: &generator)
            for case .findTheNote(let question) in items.map(\.question) {
                let places = question.spot.map { [$0] } ?? question.places
                XCTAssertTrue(places.allSatisfy { (3...8).contains($0.fret) }, "\(asksFor): \(question)")
            }
            let right = items.map { MissedQuestions.Outcome(question: $0.question, wasRight: true) }
            XCTAssertEqual(MissedQuestions.after(right, at: .now, kept: kept).count, 3, "\(asksFor): they wait, kept")
        }
        // And the whole neck asks them again.
        settings.findTheNote = .everything
        var generator = SeededGenerator(seed: 74)
        let again = QuizRound.make(quizzes: [.findTheNote], settings: settings, length: 20, missed: kept,
                                   using: &generator)
        XCTAssertEqual(again.filter(\.isBack).count, 3)
    }

    // MARK: - The same question, whatever each was set to

    func testAnsweringItRightLetsItGoWhateverItWasSetToWhenMissed() {
        let spot = NeckSpot(string: 4, fret: 3)
        let missed = QuizQuestion.nameTheNote(.init(spot: spot, options: .everything))
        let now = QuizQuestion.nameTheNote(.init(spot: spot, options: .openPosition))
        XCTAssertNotEqual(missed, now)
        XCTAssertTrue(missed.isTheSame(as: now))
        let kept = [MissedQuestion(question: missed, missed: .distantPast)]
        let right = MissedQuestions.Outcome(question: now, wasRight: true)
        XCTAssertEqual(MissedQuestions.after([right], at: .now, kept: kept), [])
        let wrong = MissedQuestions.after([.init(question: now, wasRight: false)], at: .now, kept: kept)
        XCTAssertEqual(wrong.map(\.question), [now], "missed again, it's kept once, as it was asked now")
    }

    func testWhatMakesTwoQuestionsTheSame() {
        let low = FindTheNoteQuestion(pitchClass: 4, spot: NeckSpot(string: 5, fret: 0), options: .openPosition)
        let high = FindTheNoteQuestion(pitchClass: 4, spot: NeckSpot(string: 5, fret: 12), options: .everything)
        XCTAssertTrue(QuizQuestion.findTheNote(low).isTheSame(as: .findTheNote(high)), "E on the low E string")
        let every = FindTheNoteQuestion(pitchClass: 4, spot: nil, options: .everything)
        XCTAssertFalse(QuizQuestion.findTheNote(low).isTheSame(as: .findTheNote(every)))
        let onBass = FindTheNoteQuestion(pitchClass: 4, spot: NeckSpot(string: 3, fret: 0), options: .openPosition,
                                         instrument: .bass)
        XCTAssertFalse(QuizQuestion.findTheNote(low).isTheSame(as: .findTheNote(onBass)))

        func gap(_ choices: [Int], first: Int = 45) -> QuizQuestion {
            .hearTheGap(GapQuestion(interval: 7, direction: .ascending, first: first, choices: choices))
        }
        XCTAssertTrue(gap([3, 4, 7, 12]).isTheSame(as: gap([5, 7])), "the wrong answers don't count")
        XCTAssertFalse(gap([5, 7]).isTheSame(as: gap([5, 7], first: 46)))
        XCTAssertFalse(gap([5, 7]).isTheSame(as: .findTheNote(low)), "two puzzles are never the same question")

        let shape = ProgressionResolver.shape(root: 9, quality: .minor).frets
        let picked = WhichChordQuestion(root: 9, quality: .minor, frets: shape, kinds: .all, plays: .picked)
        let strummed = WhichChordQuestion(root: 9, quality: .minor, frets: shape, kinds: .majorAndMinor,
                                          plays: .strummed)
        XCTAssertTrue(QuizQuestion.whichChord(picked).isTheSame(as: .whichChord(strummed)))
        let toSeven = WhichScaleQuestion(root: 2, scale: .dorian, scales: .toHear)
        let toFour = WhichScaleQuestion(root: 2, scale: .dorian, scales: .firstToHear)
        XCTAssertTrue(QuizQuestion.whichScale(toSeven).isTheSame(as: .whichScale(toFour)))
    }
}

// MARK: - What each setting allows

extension QuizSettingsKeptTests {
    /// Whether the settings allow a question, worked out here from what each setting says rather than by the code
    /// that keeps to them.
    private func allows(_ settings: QuizSettings, // swiftlint:disable:this cyclomatic_complexity
                        _ question: QuizQuestion) -> Bool {
        switch question {
        case .nameTheNote(let asked):
            asked.options == settings.nameTheNote && isIn(asked.options, asked.spot, asked.neck)
        case .findTheNote(let asked): allows(settings.findTheNote, asked)
        case .twoNotes(let asked): allows(settings, asked)
        case .triads(let asked): allows(settings, asked)
        case .stayInPosition(let asked): allows(settings, asked)
        case .hearTheGap(let asked):
            settings.gapIntervals.semitones.contains(asked.interval)
                && settings.gapPlays.directions.contains(asked.direction)
                && Set(settings.gapIntervals.semitones).isSubset(of: Set(asked.choices))
        case .chordTones(let asked): settings.chordToneKinds.qualities.contains(asked.quality)
        case .chordTonesByEar(let asked): settings.chordTonesByEarKinds.qualities.contains(asked.quality)
        case .whichChord(let asked):
            asked.choices == settings.whichChordKinds.qualities && asked.choices.contains(asked.quality)
                && asked.plays == settings.whichChordPlays
        case .whichScale, .makeTheMode, .finishTheScale, .chordsInTheScale: allowsScale(settings, question)
        case .numbersInAKey(let asked):
            settings.numbers.numerals.contains(asked.numeral) && settings.numberKeys.tonics.contains(asked.key)
                && settings.numbersAsk.ways.contains(asked.asksFor) && asked.numbers == settings.numbers
        case .fillTheGaps(let asked): allows(settings, asked)
        case .whichProgression: true
        }
    }

    private func isIn(_ options: NoteOptions, _ spot: NeckSpot, _ neck: QuizNeck) -> Bool {
        options.strings(on: neck).contains(spot.string) && options.fretList.contains(spot.fret)
            && neck.midi(spot).map { options.pitchClasses.contains($0 % 12) } == true
    }

    private func allows(_ options: NoteOptions, _ asked: FindTheNoteQuestion) -> Bool {
        guard asked.options == options else { return false }
        if let spot = asked.spot {
            return options.asksFor != .everyPlace && isIn(options, spot, asked.neck)
                && asked.neck.midi(spot).map { $0 % 12 } == asked.pitchClass
        }
        return options.asksFor != .oneString && !asked.places.isEmpty
            && asked.places.allSatisfy { isIn(options, $0, asked.neck) }
    }

    private func allows(_ settings: QuizSettings, _ asked: TwoNotesQuestion) -> Bool {
        let picked = Set(settings.twoNotesIntervals.semitones)
        if asked.interval == 0 { return asked.ask == .put && settings.twoNotesSameNote }
        guard picked.contains(asked.interval), asked.from.map(picked.contains) ?? true else { return false }
        // Four answers, from the intervals picked while there are four of them.
        return asked.ask != .whichInterval || Set(asked.choices).isSubset(of: picked)
            || picked.isSubset(of: Set(asked.choices))
    }

    /// A bass has one set of strings, so there every set is that one.
    private func allows(_ settings: QuizSettings, _ asked: TriadQuestion) -> Bool {
        guard settings.triadKinds == .majorAndMinor || (settings.triadKinds == .minorOnly) == asked.isMinor else {
            return false
        }
        guard settings.triadsAsk == .both || (settings.triadsAsk == .find) == (asked.asksFor == .find) else {
            return false
        }
        return asked.instrument == .bass
            || settings.triadStrings.sets.contains { $0.strings == asked.notes.map(\.string) }
    }

    private func allows(_ settings: QuizSettings, _ asked: StayInPositionQuestion) -> Bool {
        let chords = asked.steps.map { Numeral($0) }
        let isOffered = settings.stayChords == .common
            ? QuizProgressions.common.contains { $0.steps.map { Numeral($0) } == chords }
            : chords.count == 4 && chords.allSatisfy(settings.stayChords.chips.contains)
        return isOffered && settings.stayKeys.tonics.contains(asked.tonic)
            && asked.strings == (asked.instrument == .bass ? .adg : settings.stayStrings)
            && asked.lowest == settings.stayFrom ?? asked.lowest
    }

    private func allows(_ settings: QuizSettings, _ asked: FillQuestion) -> Bool {
        // Up to three, and never the first chord, so a three-chord progression hides two at most (0378 D2).
        let hidden = settings.hide == .all ? asked.steps.count : min(settings.hide.rawValue, asked.steps.count - 1)
        guard asked.chips == settings.fillChords, asked.hidden.count == hidden else { return false }
        if settings.fillChords == .common { return QuizProgressions.common.contains { $0.steps == asked.steps } }
        return asked.steps.count == 4 && asked.steps.allSatisfy { settings.fillChords.chips.map(\.step).contains($0) }
    }

    private func allowsScale(_ settings: QuizSettings, _ question: QuizQuestion) -> Bool {
        func isShape(_ shapes: ScaleShapes, _ shape: ScaleShape) -> Bool {
            shapes == .allFive || shape == .mostCommon(shape.scale, root: shape.root)
        }
        return switch question {
        case .whichScale(let asked):
            asked.scales == settings.whichScales && settings.whichScales.contains(asked.scale)
        case .makeTheMode(let asked):
            settings.modesToMake.contains(asked.mode) && isShape(settings.modeShapes, asked.shape)
                && asked.scale == (settings.modeStart == .major || asked.mode.degrees.contains(4) ? .major
                                                                                                 : .naturalMinor)
        case .finishTheScale(let asked):
            settings.scalesToFinish.contains(asked.scale) && isShape(settings.finishShapes, asked.shape)
        case .chordsInTheScale(let asked):
            settings.scaleChordNumbers.numerals.contains(asked.numeral) && asked.numbers == settings.scaleChordNumbers
                && settings.scaleChordsAsk.contains(asked.asksFor) && isShape(settings.scaleChordShapes, asked.shape)
        default: false
        }
    }
}
