import Foundation

/// The puzzles the widget can ask (ADR 0407 D1): the ones that need no sound and are answered from a few answers. The raw
/// values are `Quiz`'s.
enum WidgetPuzzle: String, CaseIterable, Codable, Sendable {
    case nameTheNote, twoNotes, numbersInAKey
}

/// **The questions the puzzle's widget asks** (ADR 0407 D2), ready made. The app makes them by the puzzles' own rules, in
/// their own words, so the widget holds no puzzle: only what's asked, the answers and which is right. Only the app
/// writes this file. The widget's own is `PuzzleAnswers`.
struct WidgetPuzzles: WidgetFile, Codable, Equatable, Sendable {
    static let fileName = "puzzles.json"
    /// The name iOS knows the widget by.
    static let widget = "Puzzle"

    /// One for each puzzle this player can have here. Without the plan that's Name the note.
    var decks: [Deck]

    struct Deck: Codable, Equatable, Sendable {
        var puzzle: WidgetPuzzle
        /// What it was made from: how the puzzle is set, the neck, how notes are spelled, and the Red Moon that made it.
        var madeFrom: String
        var questions: [Question]
    }

    struct Question: Codable, Equatable, Sendable {
        var id: UUID
        /// *Name this note*.
        var title: String
        /// What it's about: notes on a neck, or a number or a chord in a key.
        var neck: Neck?
        var tile: Tile?
        /// The same for VoiceOver: *Fret 3 on the low E string.*
        var spoken: String
        var choices: [Choice]
        /// Which of the choices is right.
        var answer: Int
        /// The answer's headline, to a right pick and to a wrong one: *G*, *It's G*.
        var right: String
        var wrong: String
        /// Under the headline, where the picture doesn't say it plainly: *Fret 3 on the low E string.*
        var line: String?
        /// The question as the app keeps one, so a round there can start with it.
        var kept: Data
    }

    struct Choice: Codable, Equatable, Sendable {
        var text: String
        /// A note's other name, under its first.
        var under: String?
        var spoken: String
    }

    struct Tile: Codable, Equatable, Sendable {
        /// *IV*, over *in G major*.
        var text: String
        var line: String
    }

    /// `fretsShown` frets of a neck, the highest string first, as everywhere in the app.
    struct Neck: Codable, Equatable, Sendable {
        static let fretsShown = 6

        /// The strings' letters.
        var strings: [String]
        /// The strings that aren't in play, crossed out.
        var muted: [Int]
        /// The first fret shown. 0 is the open strings, left of the nut.
        var first: Int
        var dots: [Dot]
    }

    /// What a note on the neck is there for.
    enum Role: String, Codable, Sendable {
        /// The root, a square.
        case root
        /// The note to name, with a question mark in it.
        case asked
        /// The note whose distance from the root is asked, with nothing in it.
        case other
    }

    struct Dot: Codable, Equatable, Sendable {
        var string: Int
        var fret: Int
        var role: Role
        /// What's in it once the answer shows.
        var answer: String
    }

    /// What the widget has up: a question, and once it's been answered, which answer was tapped.
    struct Showing: Equatable, Sendable {
        let question: Question
        let pick: Int?

        var isRight: Bool { pick == question.answer }
    }

    static func read(from folder: URL) -> WidgetPuzzles? {
        data(in: folder).flatMap { try? JSONDecoder().decode(WidgetPuzzles.self, from: $0) }
    }

    /// The deck for the puzzle picked, or Name the note's where there isn't one: without the plan it's the only one (D1).
    func deck(for puzzle: WidgetPuzzle) -> Deck? {
        decks.first { $0.puzzle == puzzle } ?? decks.first { $0.puzzle == .nameTheNote }
    }

    /// The deck a question is in.
    func deck(with question: UUID) -> Deck? { decks.first { $0.index(of: question) != nil } }
}

extension WidgetPuzzles.Deck {
    func index(of question: UUID) -> Int? { questions.firstIndex { $0.id == question } }
}
