import Foundation

/// **Quick look** (ADR 0439): how long a question's notes show before they go, and it's answered from memory. Off is `nil`,
/// wherever one is kept.
enum QuizLook: String, CaseIterable, Codable, Sendable {
    case twoSeconds, oneSecond, halfSecond

    var duration: Duration {
        switch self {
        case .twoSeconds: .seconds(2)
        case .oneSecond: .seconds(1)
        case .halfSecond: .milliseconds(500)
        }
    }

    /// How long every place the notes could be stays filled after a look, so none of it lingers in the eye.
    static let cover = Duration.milliseconds(250)
}

/// Each puzzle's Quick look, where it's on. Only the puzzles that show notes and ask what they are can have one.
struct QuizLooks: Equatable, Sendable {
    private var kept: [Quiz: QuizLook] = [:]

    static let quizzes: [Quiz] = [.nameTheNote, .twoNotes, .triads, .chordTones]

    var isEmpty: Bool { kept.isEmpty }

    subscript(quiz: Quiz) -> QuizLook? {
        get { kept[quiz] }
        set { if Self.quizzes.contains(quiz) { kept[quiz] = newValue } }
    }
}

/// Kept by the puzzles' names. A puzzle or a length this build doesn't know is left out, as any setting is.
extension QuizLooks: Codable {
    init(from decoder: Decoder) throws {
        let stored = try decoder.singleValueContainer().decode([String: String].self)
        for (name, value) in stored {
            if let quiz = Quiz(rawValue: name), Self.quizzes.contains(quiz), let look = QuizLook(rawValue: value) {
                kept[quiz] = look
            }
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(Dictionary(uniqueKeysWithValues: kept.map { ($0.key.rawValue, $0.value.rawValue) }))
    }
}

extension QuizSettings {
    /// The look `question` gets. Only one that shows its notes and asks what they are: where the neck is what's tapped, as in
    /// *Find it*, *Put* and *Move*, there's nothing to take away.
    func look(for question: QuizQuestion) -> QuizLook? {
        switch question {
        case .nameTheNote, .chordTones: looks[question.quiz]
        case .twoNotes(let asked): asked.ask == .whichInterval ? looks[.twoNotes] : nil
        case .triads(let asked): asked.asksFor == .name ? looks[.triads] : nil
        default: nil
        }
    }
}

/// One question's looks as they're taken (ADR 0439 D1). The player starts each, and can take as many as they like. Pure: what
/// waits out the time is the round's.
struct QuizLooking: Equatable, Sendable {
    enum Stage: Equatable, Sendable {
        /// Nothing has shown yet: *Show it*.
        case ready
        /// The notes are on the neck.
        case looking
        /// Every place they could be is filled.
        case covered
        /// The neck is bare: *Look again*.
        case hidden
    }

    let look: QuizLook
    private(set) var stage = Stage.ready
    private(set) var looks = 0

    init(_ look: QuizLook) { self.look = look }

    /// More than one, so the question comes back however it's answered.
    var lookedAgain: Bool { looks > 1 }
    var canLook: Bool { stage == .ready || stage == .hidden }
    /// Whether it can be answered: once its notes have shown.
    var canAnswer: Bool { stage != .ready }

    mutating func start() {
        guard canLook else { return }
        looks += 1
        stage = .looking
    }

    mutating func cover() { if stage == .looking { stage = .covered } }
    mutating func hide() { if stage == .covered { stage = .hidden } }

    /// Red Moon went away during a look, so it wasn't one: it's to be taken again, and isn't counted.
    mutating func interrupt() {
        switch stage {
        case .looking:
            looks -= 1
            stage = looks == 0 ? .ready : .hidden
        case .covered: stage = .hidden
        case .ready, .hidden: break
        }
    }
}
