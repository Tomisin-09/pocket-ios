import Foundation

/// A round (ADR 0378 D3): the ticked quizzes mixed into one. Each gets an even share of the questions, and
/// no two in a row come from the same quiz while another has questions left. Up to five missed questions
/// come back among them (D5), each inside its quiz's share, so a quiz with many missed doesn't crowd out
/// the others.
enum QuizRound {
    /// A round's lengths (D3), 15 to start.
    static let lengths = [10, 15, 20]
    static let startingLength = 15

    struct Item: Equatable, Sendable {
        let question: QuizQuestion
        /// Brought back because it was missed in a round before (D5).
        let isBack: Bool
    }

    /// The puzzles a round asks from, in the list's order: the ticked ones, and without the plan only the
    /// free one. A tick on one of the other ten is kept, but it never reaches a round without the plan (D9).
    static func quizzes(ticked: Set<Quiz>, hasPlan: Bool) -> [Quiz] {
        Quiz.allCases.filter { ticked.contains($0) && (hasPlan || $0.isFree) }
    }

    /// A round of `length` from `quizzes`, on the player's `instrument`: each quiz's share, its missed
    /// questions that are coming back first and new ones for the rest, spread so no quiz asks twice
    /// running while another has questions left. A neck question missed on another instrument waits for
    /// that neck (D12).
    static func make(quizzes: [Quiz], settings: QuizSettings, length: Int, missed: [MissedQuestion],
                     on instrument: Instrument = .guitar,
                     using generator: inout some RandomNumberGenerator) -> [Item] {
        let quizzes = Quiz.allCases.filter(quizzes.contains)
        guard !quizzes.isEmpty, length > 0 else { return [] }
        let shares = Self.shares(of: length, among: quizzes, using: &generator)
        let onThisNeck = missed.filter { ($0.question.instrument ?? instrument) == instrument }
        var asked = QuizAsked()
        var items: [Item] = []
        for question in MissedQuestions.comingBack(from: onThisNeck, within: shares) {
            asked.record(question)
            items.append(Item(question: question, isBack: true))
        }
        for quiz in quizzes {
            let back = items.filter { $0.question.quiz == quiz }.count
            for _ in 0..<max(0, (shares[quiz] ?? 0) - back) {
                let question = QuizMaker.question(for: quiz, settings: settings, on: instrument, asked: asked,
                                                  using: &generator)
                asked.record(question)
                items.append(Item(question: question, isBack: false))
            }
        }
        return spread(items, using: &generator)
    }

    /// Each quiz's share of a round: as even as the length allows, any one-more shares going to quizzes at
    /// random, so none is always the one with more.
    static func shares(of length: Int, among quizzes: [Quiz],
                       using generator: inout some RandomNumberGenerator) -> [Quiz: Int] {
        guard !quizzes.isEmpty else { return [:] }
        let more = Set(quizzes.shuffled(using: &generator).prefix(length % quizzes.count))
        var shares: [Quiz: Int] = [:]
        for quiz in quizzes { shares[quiz] = length / quizzes.count + (more.contains(quiz) ? 1 : 0) }
        return shares
    }

    /// The round's order: each next question from the quiz with the most left, never the quiz just asked
    /// while another has some left, equals taken at random.
    static func spread(_ items: [Item], using generator: inout some RandomNumberGenerator) -> [Item] {
        var left: [Quiz: [Item]] = [:]
        for item in items.shuffled(using: &generator) { left[item.question.quiz, default: []].append(item) }
        var order: [Item] = []
        var last: Quiz?
        while order.count < items.count {
            let waiting = Quiz.allCases.filter { !(left[$0] ?? []).isEmpty }
            var ties: [Quiz: Double] = [:]
            for quiz in waiting { ties[quiz] = Double.random(in: 0..<1, using: &generator) }
            let ranked = waiting.sorted {
                ((left[$0] ?? []).count, ties[$0] ?? 0) > ((left[$1] ?? []).count, ties[$1] ?? 0)
            }
            guard let quiz = ranked.first(where: { $0 != last }) ?? ranked.first,
                  let item = left[quiz]?.popLast() else { break }
            order.append(item)
            last = quiz
        }
        return order
    }
}

/// What a round has asked so far, puzzle by puzzle, so a new question doesn't repeat one where it can help it.
struct QuizAsked: Sendable {
    var spots: [NeckSpot] = []
    var findTheNote: [FindTheNoteQuestion] = []
    var twoNotes: [TwoNotesQuestion] = []
    var triads: [TriadQuestion] = []
    var gap: GapQuestion?
    var chordTones: [ChordToneQuestion] = []
    var chordTonesByEar: [ChordToneQuestion] = []
    var whichChord: [WhichChordQuestion] = []
    var numbers: [NumbersQuestion] = []
    var fill: FillQuestion?
    var which: WhichQuestion?

    // swiftlint:disable:next cyclomatic_complexity
    mutating func record(_ question: QuizQuestion) {
        switch question {
        case .nameTheNote(let asked): spots.append(asked.spot)
        case .findTheNote(let asked): findTheNote.append(asked)
        case .twoNotes(let asked): twoNotes.append(asked)
        case .triads(let asked): triads.append(asked)
        case .hearTheGap(let asked): gap = asked
        case .chordTones(let asked): chordTones.append(asked)
        case .chordTonesByEar(let asked): chordTonesByEar.append(asked)
        case .whichChord(let asked): whichChord.append(asked)
        case .numbersInAKey(let asked): numbers.append(asked)
        case .fillTheGaps(let asked): fill = asked
        case .whichProgression(let asked): which = asked
        }
    }
}

/// Makes a puzzle's next question from its settings (D2).
enum QuizMaker {
    // swiftlint:disable:next cyclomatic_complexity
    static func question(for quiz: Quiz, settings: QuizSettings, on instrument: Instrument = .guitar,
                         asked: QuizAsked, using generator: inout some RandomNumberGenerator) -> QuizQuestion {
        switch quiz {
        case .nameTheNote:
            .nameTheNote(.make(options: settings.nameTheNote, on: instrument, asked: asked.spots,
                               using: &generator))
        case .findTheNote:
            .findTheNote(.make(options: settings.findTheNote, on: instrument, asked: asked.findTheNote,
                               using: &generator))
        case .twoNotes:
            .twoNotes(.make(intervals: settings.twoNotesIntervals, on: instrument, asked: asked.twoNotes,
                            using: &generator))
        case .triads:
            .triads(.make(kinds: settings.triadKinds, on: instrument, asked: asked.triads, using: &generator))
        case .hearTheGap:
            .hearTheGap(.make(intervals: settings.gapIntervals, plays: settings.gapPlays, previous: asked.gap,
                              using: &generator))
        case .chordTones:
            .chordTones(.make(kinds: settings.chordToneKinds, asked: asked.chordTones, using: &generator))
        case .chordTonesByEar:
            .chordTonesByEar(.make(kinds: settings.chordTonesByEarKinds, asked: asked.chordTonesByEar,
                                   using: &generator))
        case .whichChord:
            .whichChord(.make(kinds: settings.whichChordKinds, plays: settings.whichChordPlays,
                              asked: asked.whichChord, using: &generator))
        case .numbersInAKey:
            .numbersInAKey(.make(numbers: settings.numbers, keys: settings.numberKeys, asks: settings.numbersAsk,
                                 asked: asked.numbers, using: &generator))
        case .fillTheGaps:
            .fillTheGaps(.make(chords: settings.fillChords, hide: settings.hide, previous: asked.fill,
                               using: &generator))
        case .whichProgression:
            .whichProgression(.make(previous: asked.which, using: &generator))
        }
    }
}
