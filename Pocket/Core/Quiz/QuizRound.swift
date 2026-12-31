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
    /// free one. A tick on one of the others is kept, but it never reaches a round without the plan (D9).
    static func quizzes(ticked: Set<Quiz>, hasPlan: Bool) -> [Quiz] {
        Quiz.allCases.filter { ticked.contains($0) && (hasPlan || $0.isFree) }
    }

    /// A round of `length` from `quizzes`, on the player's `instrument`: each quiz's share, its missed
    /// questions that are coming back first and new ones for the rest, spread so no quiz asks twice
    /// running while another has questions left. A neck question missed on another instrument waits for
    /// that neck (D12).
    ///
    /// `first`, a question of one of these quizzes, is asked first and is one of its quiz's share (ADR 0407 D4). The
    /// rest are made knowing it, so it comes round again only where the settings leave too little else to ask. It's
    /// asked as it is, among the answers it has been seen with. One the settings no longer ask isn't asked, and nor is
    /// one on another instrument.
    static func make(quizzes: [Quiz], settings: QuizSettings, length: Int, missed: [MissedQuestion],
                     on instrument: Instrument = .guitar, startingWith first: QuizQuestion? = nil,
                     using generator: inout some RandomNumberGenerator) -> [Item] {
        let quizzes = Quiz.allCases.filter(quizzes.contains)
        guard !quizzes.isEmpty, length > 0 else { return [] }
        let isOnThisNeck = { (question: QuizQuestion) in (question.instrument ?? instrument) == instrument }
        let first = first.flatMap { isOnThisNeck($0) && $0.within(settings, using: &generator) != nil ? $0 : nil }
        var shares = Self.shares(of: length, among: quizzes, using: &generator)
        var onThisNeck = missed.filter { isOnThisNeck($0.question) }
        var asked = QuizAsked()
        var opening: Item?
        if let first {
            let isBack = onThisNeck.contains { $0.question.isTheSame(as: first) }
            onThisNeck.removeAll { $0.question.isTheSame(as: first) }
            shares[first.quiz, default: 1] -= 1
            opening = Item(question: first, isBack: isBack)
        }
        var items: [Item] = []
        for question in MissedQuestions.comingBack(from: onThisNeck, within: shares, settings: settings,
                                                   using: &generator)
            .prefix(MissedQuestions.backPerRound - (opening?.isBack == true ? 1 : 0)) {
            asked.record(question)
            items.append(Item(question: question, isBack: true))
        }
        if let first { asked.record(first) }    // last, being the one before the first that's made
        for quiz in quizzes {
            let back = items.filter { $0.question.quiz == quiz }.count
            for _ in 0..<max(0, (shares[quiz] ?? 0) - back) {
                let question = QuizMaker.question(for: quiz, settings: settings, on: instrument, asked: asked,
                                                  using: &generator)
                asked.record(question)
                items.append(Item(question: question, isBack: false))
            }
        }
        // `first`'s quiz has no share to take it from when there are more quizzes than questions, so the last one goes.
        return Array(spread(items, after: opening, using: &generator).prefix(length))
    }

    /// *Try these 4* (ADR 0417 D5): only the questions just missed, each asked as it was, in a new order and spread as a
    /// round's are. None is marked as from an earlier round, since they all are.
    static func again(_ missed: [QuizQuestion], using generator: inout some RandomNumberGenerator) -> [Item] {
        spread(missed.map { Item(question: $0, isBack: true) }, using: &generator)
            .map { Item(question: $0.question, isBack: false) }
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
    /// while another has some left, equals taken at random. A quiz's own come as `line` has them. A round's
    /// `opening` question, where it has one, comes before them all.
    static func spread(_ items: [Item], after opening: Item? = nil,
                       using generator: inout some RandomNumberGenerator) -> [Item] {
        var left: [Quiz: [Item]] = [:]
        for quiz in Quiz.allCases {
            left[quiz] = line(items.filter { $0.question.quiz == quiz },
                              after: opening?.question.quiz == quiz ? opening : nil, using: &generator)
        }
        var order: [Item] = []
        var last = opening?.question.quiz
        while order.count < items.count {
            let waiting = Quiz.allCases.filter { !(left[$0] ?? []).isEmpty }
            var ties: [Quiz: Double] = [:]
            for quiz in waiting { ties[quiz] = Double.random(in: 0..<1, using: &generator) }
            let ranked = waiting.sorted {
                ((left[$0] ?? []).count, ties[$0] ?? 0) > ((left[$1] ?? []).count, ties[$1] ?? 0)
            }
            guard let quiz = ranked.first(where: { $0 != last }) ?? ranked.first,
                  let item = left[quiz]?.first else { break }
            left[quiz]?.removeFirst()
            order.append(item)
            last = quiz
        }
        return (opening.map { [$0] } ?? []) + order
    }

    /// One quiz's questions in the order a round asks them. The new ones keep the order they were made in, each
    /// made knowing the one before it. Those coming back are dropped in among them at random, wherever each is
    /// least like the one before it (ADR 0404 D3), which is nearly always not at all. `opening` is what the first of
    /// them comes after, if anything.
    private static func line(_ items: [Item], after opening: Item?,
                             using generator: inout some RandomNumberGenerator) -> [Item] {
        var line = items.filter { !$0.isBack }
        let likeness = { (first: Item?, second: Item?) -> Int in
            guard let first, let second else { return 0 }
            return second.question.likeness(to: first.question)
        }
        for item in items.filter(\.isBack).shuffled(using: &generator) {
            let added = (0...line.count).map { place in
                let before = place > 0 ? line[place - 1] : opening
                let after = place < line.count ? line[place] : nil
                return likeness(before, item) + likeness(item, after) - likeness(before, after)
            }
            let best = added.indices.filter { added[$0] == added.min() }
            line.insert(item, at: best.randomElement(using: &generator) ?? line.count)
        }
        return line
    }
}

/// What a round has asked so far, puzzle by puzzle, so a new question doesn't repeat one where it can help it.
struct QuizAsked: Sendable {
    var spots: [NeckSpot] = []
    var findTheNote: [FindTheNoteQuestion] = []
    var twoNotes: [TwoNotesQuestion] = []
    var triads: [TriadQuestion] = []
    var stayInPosition: [StayInPositionQuestion] = []
    var gap: GapQuestion?
    var chordTones: [ChordToneQuestion] = []
    var chordTonesByEar: [ChordToneQuestion] = []
    var whichChord: [WhichChordQuestion] = []
    var whichScale: [WhichScaleQuestion] = []
    var makeTheMode: [MakeTheModeQuestion] = []
    var finishTheScale: [FinishTheScaleQuestion] = []
    var chordsInTheScale: [ChordInScaleQuestion] = []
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
        case .stayInPosition(let asked): stayInPosition.append(asked)
        case .hearTheGap(let asked): gap = asked
        case .chordTones(let asked): chordTones.append(asked)
        case .chordTonesByEar(let asked): chordTonesByEar.append(asked)
        case .whichChord(let asked): whichChord.append(asked)
        case .whichScale(let asked): whichScale.append(asked)
        case .makeTheMode(let asked): makeTheMode.append(asked)
        case .finishTheScale(let asked): finishTheScale.append(asked)
        case .chordsInTheScale(let asked): chordsInTheScale.append(asked)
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
            .twoNotes(.make(intervals: settings.twoNotesIntervals, sameNote: settings.twoNotesSameNote,
                            on: instrument, asked: asked.twoNotes, using: &generator))
        case .triads:
            .triads(.make(kinds: settings.triadKinds, asks: settings.triadsAsk, strings: settings.triadStrings,
                          on: instrument, asked: asked.triads, using: &generator))
        case .stayInPosition:
            .stayInPosition(.make(chords: settings.stayChords, keys: settings.stayKeys, strings: settings.stayStrings,
                                  from: settings.stayFrom, on: instrument, asked: asked.stayInPosition,
                                  using: &generator))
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
        case .whichScale:
            .whichScale(.make(scales: settings.whichScales, asked: asked.whichScale, using: &generator))
        case .makeTheMode:
            .makeTheMode(.make(modes: settings.modesToMake, from: settings.modeStart, shapes: settings.modeShapes,
                               on: instrument, asked: asked.makeTheMode, using: &generator))
        case .finishTheScale:
            .finishTheScale(.make(scales: settings.scalesToFinish, shapes: settings.finishShapes, on: instrument,
                                  asked: asked.finishTheScale, using: &generator))
        case .chordsInTheScale:
            .chordsInTheScale(.make(numbers: settings.scaleChordNumbers, asks: settings.scaleChordsAsk,
                                    shapes: settings.scaleChordShapes, on: instrument,
                                    asked: asked.chordsInTheScale, using: &generator))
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
