import Foundation

/// **Where the puzzle's widget is up to** (ADR 0407 D3): for each puzzle, the question that's up, and which answer was
/// tapped once one has been. The widget writes this one, and so does Red Moon as it goes on with a question. It's all that's
/// kept of an answer, and the next question replaces it.
struct PuzzleAnswers: WidgetFile, Codable, Equatable, Sendable {
    static let fileName = "puzzle-answers.json"
    /// How long an answer stays up when nobody taps **Next**. Then the next question takes its place, so the widget isn't
    /// still showing this morning's answer tonight.
    static let stays: TimeInterval = 3_600
    /// How soon after a tap has changed something the next one is let go. The second of a double tap lands on whatever has just
    /// come up under the finger, as in a round (`QuizTapPause`): **Next**, with the answer unread, or an answer to the question
    /// after. It's longer than a round's, because it counts from the tap and not from the widget being drawn again.
    static let pause: TimeInterval = 0.5

    /// One to a deck. A deck with none is at its first question.
    private(set) var places: [Place] = []

    struct Place: Codable, Equatable, Sendable {
        var question: UUID
        var pick: Int?
        var answered: Date?
        /// Set once the deck has been all the way round, which its question's place in it can't say.
        var hasGoneRound: Bool?
        /// When a tap last changed it.
        var changed: Date?
    }

    static func read(from folder: URL) -> PuzzleAnswers? {
        data(in: folder).flatMap { try? JSONDecoder().decode(PuzzleAnswers.self, from: $0) }
    }

    // MARK: - What's up

    func showing(in deck: WidgetPuzzles.Deck, at now: Date) -> WidgetPuzzles.Showing? {
        guard let place = place(in: deck), let index = deck.index(of: place.question) else {
            return deck.questions.first.map { .init(question: $0, pick: nil) }
        }
        if let answered = place.answered, now >= answered.addingTimeInterval(Self.stays) {
            return .init(question: deck.questions[(index + 1) % deck.questions.count], pick: nil)
        }
        return .init(question: deck.questions[index], pick: place.pick)
    }

    /// `now`, then the moment an answer that's up gives way.
    func changes(in deck: WidgetPuzzles.Deck, from now: Date) -> [Date] {
        guard let gives = place(in: deck)?.answered?.addingTimeInterval(Self.stays), gives > now else { return [now] }
        return [now, gives]
    }

    /// How many of a deck's questions have been and gone: every one of them, once it has gone round.
    func used(of deck: WidgetPuzzles.Deck) -> Int {
        guard let place = place(in: deck), let index = deck.index(of: place.question) else { return 0 }
        return place.hasGoneRound == true ? deck.questions.count : index
    }

    private func place(in deck: WidgetPuzzles.Deck) -> Place? {
        places.first { deck.index(of: $0.question) != nil }
    }

    // MARK: - Tapping

    /// An answer tapped. The first one counts. One for a question that has since gone does nothing: the widget was a moment
    /// behind.
    mutating func answer(_ question: UUID, with pick: Int, in puzzles: WidgetPuzzles, at now: Date) {
        guard !isTooSoon(question, in: puzzles, at: now),
              let showing = showing(question, in: puzzles, at: now), showing.pick == nil,
              showing.question.choices.indices.contains(pick) else { return }
        put(Place(question: question, pick: pick, answered: now), in: puzzles, at: now)
    }

    /// **Next** tapped.
    mutating func next(after question: UUID, in puzzles: WidgetPuzzles, at now: Date) {
        if !isTooSoon(question, in: puzzles, at: now) { goOn(from: question, in: puzzles, at: now) }
    }

    /// On to the next question, and from the last to the first. Only from the one that's up, so a second tap on **Next** doesn't
    /// skip one.
    mutating func goOn(from question: UUID, in puzzles: WidgetPuzzles, at now: Date) {
        guard showing(question, in: puzzles, at: now) != nil, let deck = puzzles.deck(with: question),
              let index = deck.index(of: question) else { return }
        put(Place(question: deck.questions[(index + 1) % deck.questions.count].id), in: puzzles, at: now)
    }

    /// Less than `pause` after its deck last changed. A clock that's been set back since isn't a quick tap.
    private func isTooSoon(_ question: UUID, in puzzles: WidgetPuzzles, at now: Date) -> Bool {
        guard let changed = puzzles.deck(with: question).flatMap({ place(in: $0) })?.changed else { return false }
        return (0..<Self.pause).contains(now.timeIntervalSince(changed))
    }

    /// What's up, if it's this question.
    private func showing(_ question: UUID, in puzzles: WidgetPuzzles, at now: Date) -> WidgetPuzzles.Showing? {
        puzzles.deck(with: question).flatMap { showing(in: $0, at: now) }
            .flatMap { $0.question.id == question ? $0 : nil }
    }

    /// Each deck has one place, and a deck that's gone takes its own with it.
    private mutating func put(_ place: Place, in puzzles: WidgetPuzzles, at now: Date) {
        guard let deck = puzzles.deck(with: place.question), let index = deck.index(of: place.question) else { return }
        var place = place
        place.changed = now
        if let before = self.place(in: deck) {
            let isBackAtAnEarlierOne = deck.index(of: before.question).map { index < $0 } ?? false
            place.hasGoneRound = isBackAtAnEarlierOne ? true : before.hasGoneRound
        }
        places.removeAll { other in puzzles.deck(with: other.question).map { $0.puzzle == deck.puzzle } ?? true }
        places.append(place)
    }
}
