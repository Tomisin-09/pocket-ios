import XCTest
@testable import Pocket

/// ADR 0404 D1, the half `QuizSettingsKeptTests` can't see. That one checks nothing comes back from outside the
/// settings, which a round that brought nothing back would pass. This one works out which missed questions the settings
/// would ask, and checks that those do come back, the longest waiting first, and that the rest are still kept.
final class QuizMissedComeBackTests: XCTestCase {

    // MARK: - What the settings would ask, worked out here

    /// From what each setting says, not by the code that keeps to them. `nil` for *Which interval?*, which also waits
    /// while one of the four answers it would offer can't be played.
    private func wouldAsk(_ settings: QuizSettings, // swiftlint:disable:this cyclomatic_complexity
                          _ question: QuizQuestion) -> Bool? {
        switch question {
        case .nameTheNote(let asked): return isIn(settings.nameTheNote, asked.spot, asked.neck)
        case .findTheNote(let asked): return wouldAsk(settings.findTheNote, asked)
        case .twoNotes(let asked):
            let picked = settings.twoNotesIntervals.semitones
            let isAsked = asked.interval == 0 ? settings.twoNotesSameNote : picked.contains(asked.interval)
            guard isAsked, asked.from.map(picked.contains) != false else { return false }
            return asked.ask == .whichInterval ? nil : true
        case .triads(let asked): return wouldAsk(settings, asked)
        case .stayInPosition(let asked): return wouldAsk(settings, asked)
        case .hearTheGap(let asked):
            return settings.gapIntervals.semitones.contains(asked.interval)
                && settings.gapPlays.directions.contains(asked.direction)
        case .chordTones(let asked): return settings.chordToneKinds.qualities.contains(asked.quality)
        case .chordTonesByEar(let asked): return settings.chordTonesByEarKinds.qualities.contains(asked.quality)
        case .whichChord(let asked): return settings.whichChordKinds.qualities.contains(asked.quality)
        case .whichScale(let asked): return settings.whichScales.scales.contains(asked.scale)
        case .makeTheMode(let asked):
            let start: GuitarScale = settings.modeStart == .major || asked.mode.degrees.contains(4) ? .major
                : .naturalMinor
            return settings.modesToMake.scales.contains(asked.mode) && asked.scale == start
                && isDrawn(asked.shape, settings.modeShapes)
        case .finishTheScale(let asked):
            return settings.scalesToFinish.scales.contains(asked.scale) && isDrawn(asked.shape, settings.finishShapes)
        case .chordsInTheScale(let asked): return wouldAsk(settings, asked)
        case .numbersInAKey(let asked):
            return settings.numbers.numerals.contains(asked.numeral) && settings.numberKeys.tonics.contains(asked.key)
                && settings.numbersAsk.ways.contains(asked.asksFor)
        case .fillTheGaps(let asked): return wouldAsk(settings.fillChords, asked.steps)
        case .whichProgression: return true
        }
    }

    private func isIn(_ options: NoteOptions, _ spot: NeckSpot, _ neck: QuizNeck) -> Bool {
        let fromTheLowest = neck.strings.count - 1 - spot.string
        return options.strings.contains(fromTheLowest) && options.fretList.contains(spot.fret)
            && neck.midi(spot).map { options.pitchClasses.contains($0 % 12) } == true
    }

    /// Where the note is anywhere the options ask: on its string for one string's, on any for every place.
    private func wouldAsk(_ options: NoteOptions, _ asked: FindTheNoteQuestion) -> Bool {
        guard options.asksFor == .both || (options.asksFor == .everyPlace) == (asked.spot == nil) else { return false }
        return asked.neck.strings.filter { asked.spot == nil || $0 == asked.spot?.string }.contains { string in
            (0...12).contains { fret in
                let spot = NeckSpot(string: string, fret: fret)
                return isIn(options, spot, asked.neck) && asked.neck.midi(spot).map { $0 % 12 } == asked.pitchClass
            }
        }
    }

    /// The way it asks, the strings it's on and the kind of chord are all among the ones set.
    private func wouldAsk(_ settings: QuizSettings, _ asked: TriadQuestion) -> Bool {
        let itsWay: TriadsAsk = asked.asksFor == .find ? .find : .name
        let itsKind: TriadKinds = asked.isMinor ? .minorOnly : .majorOnly
        return [.both, itsWay].contains(settings.triadsAsk) && settings.triadStrings.sets.contains(asked.strings)
            && [.majorAndMinor, itsKind].contains(settings.triadKinds)
    }

    /// Its chords, its key, its strings and its spot. A common progression's sevenths are asked as their triads.
    private func wouldAsk(_ settings: QuizSettings, _ asked: StayInPositionQuestion) -> Bool {
        let isCommon = QuizProgressions.common.contains { template in
            template.steps.count == asked.steps.count && zip(template.steps, asked.steps).allSatisfy {
                $0.semitones == $1.semitones && $0.quality.triadIntervals == $1.quality.triadIntervals
            }
        }
        return (settings.stayChords == .common ? isCommon : wouldAsk(settings.stayChords, asked.steps))
            && (settings.stayKeys == .all || [0, 2, 4, 5, 7, 9].contains(asked.tonic))
            && asked.strings == settings.stayStrings
            && (settings.stayFrom == nil || asked.lowest == settings.stayFrom)
    }

    /// Its way of asking, its number and its shape. The numbers offered with it are the ones set now, where it asks for one.
    private func wouldAsk(_ settings: QuizSettings, _ asked: ChordInScaleQuestion) -> Bool {
        settings.scaleChordsAsk.ways.contains(asked.asksFor)
            && settings.scaleChordNumbers.numerals.contains(asked.numeral)
            && isDrawn(asked.shape, settings.scaleChordShapes)
    }

    private func isDrawn(_ shape: ScaleShape, _ shapes: ScaleShapes) -> Bool {
        shapes == .allFive || shape.position == ScaleShape.mostCommon(shape.scale, root: shape.root).position
    }

    /// One of the common progressions, or four chords from the chips: the I first, and never one twice running.
    private func wouldAsk(_ chips: FillChords, _ steps: [ProgressionStep]) -> Bool {
        guard chips != .common else { return QuizProgressions.common.contains { $0.steps == steps } }
        return steps.count == 4 && steps.first == Numeral.one.step
            && zip(steps, steps.dropFirst()).allSatisfy { $0 != $1 }
            && steps.allSatisfy { chips.chips.map(\.step).contains($0) }
    }

    // MARK: - Rounds

    /// Whether two are one question to some settings: the same, or gaps in the same progression and key, which are one
    /// where the whole of it is hidden.
    private func areOne(_ one: QuizQuestion, _ other: QuizQuestion) -> Bool {
        if case .fillTheGaps(let mine) = one, case .fillTheGaps(let theirs) = other {
            return (mine.steps, mine.tonic) == (theirs.steps, theirs.tonic)
        }
        return one.isTheSame(as: other)
    }

    /// Up to twelve questions missed with these settings, the first the longest ago, no two of them one.
    private func missed(_ quiz: Quiz, _ settings: QuizSettings,
                        using generator: inout SeededGenerator) -> [MissedQuestion] {
        var asked = QuizAsked()
        var kept: [MissedQuestion] = []
        for place in 0..<12 {
            let question = QuizMaker.question(for: quiz, settings: settings, asked: asked, using: &generator)
            asked.record(question)
            guard !kept.contains(where: { areOne($0.question, question) }) else { continue }
            kept.append(MissedQuestion(question: question, missed: Date(timeIntervalSinceReferenceDate: Double(place))))
        }
        return kept
    }

    func testWhatTheSettingsWouldAskComesBackOldestFirstAndTheRestAreKept() {
        var generator = SeededGenerator(seed: 92)
        var certain = 0, waited = 0
        for quiz in Quiz.allCases {
            for (then, first) in QuizSettingsKeptTests.farApart.enumerated() {
                let kept = missed(quiz, first, using: &generator)
                for (now, settings) in QuizSettingsKeptTests.farApart.enumerated() {
                    let round = "\(quiz), missed under \(then), asked under \(now)"
                    let items = QuizRound.make(quizzes: [quiz], settings: settings, length: 10, missed: kept,
                                               using: &generator)
                    let back = items.filter(\.isBack).map(\.question)
                    let would = kept.map(\.question).filter { wouldAsk(settings, $0) == true }
                    let might = kept.map(\.question).filter { wouldAsk(settings, $0) != false }
                    XCTAssertTrue((min(5, would.count)...min(5, might.count)).contains(back.count),
                                  "\(round): \(back.count) of \(would.count) came back")
                    if would.count == might.count {
                        certain += 1
                        for question in would.prefix(5) {
                            XCTAssertTrue(back.contains { $0.isTheSame(as: question) }, "\(round): \(question)")
                        }
                    }
                    // The round answered right, all of it: what came back is gone, and what waited isn't.
                    let after = MissedQuestions.after(items.map { .init(question: $0.question, wasRight: true) },
                                                      at: .now, kept: kept)
                    let outside = kept.filter { wouldAsk(settings, $0.question) == false }
                    XCTAssertTrue(outside.allSatisfy(after.contains), "\(round): one that waited is gone")
                    XCTAssertFalse(after.contains { one in back.contains { $0.isTheSame(as: one.question) } }, round)
                    waited += outside.count
                }
            }
        }
        XCTAssertGreaterThan(certain, 200, "of 256 rounds, all but some of Two notes'")
        XCTAssertGreaterThan(waited, 500, "enough waited for that to mean something")
    }
}
