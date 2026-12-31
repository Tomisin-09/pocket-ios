import Foundation

/// **A saved round of puzzles** (ADR 0378 D8, ADR 0380 D1): the puzzles ticked, their settings and the round's
/// length, kept as a Puzzles exercise's content (ADR 0065 T4). It carries its version, and it's read the way
/// the list reads its own stored choices: a puzzle or a setting this build doesn't know falls back rather than
/// failing, so an exercise saved by a later build still runs here. With no puzzle left that this build knows,
/// it doesn't decode, and the exercise reads as content this build can't show (`hasUnreadableContent`).
struct QuizExerciseContent: Equatable, Sendable {
    /// The version written. A later one is still read, a setting at a time.
    static let currentVersion = 1

    /// The puzzles a round asks from. Never empty.
    private(set) var quizzes: Set<Quiz>
    var settings: QuizSettings
    /// Questions in a round: one of `QuizRound.lengths`.
    private(set) var length: Int
    /// Whether its rounds are timed (ADR 0435 D1): never with a puzzle in it that can't be.
    private(set) var isTimed: Bool

    /// `nil` with no puzzle ticked: there would be nothing to ask.
    init?(quizzes: Set<Quiz>, settings: QuizSettings, length: Int, isTimed: Bool = false) {
        guard !quizzes.isEmpty else { return nil }
        self.quizzes = quizzes
        self.settings = settings
        self.length = QuizChoices.length(from: length)
        self.isTimed = isTimed && quizzes.allSatisfy(\.canBeTimed)
    }

    /// The round its times are kept by, on `instrument`, where it's timed.
    func timed(on instrument: Instrument) -> QuizTimedRound? {
        isTimed ? QuizTimedRound(quizzes: quizzes, settings: settings, length: length, instrument: instrument) : nil
    }

    /// The puzzles in the list's order.
    var ordered: [Quiz] { Quiz.allCases.filter(quizzes.contains) }

    /// What it works on (0378 D8): every skill its puzzles serve, in catalogue order.
    var skills: [String] { Self.skills(for: quizzes, settings: settings) }

    static func skills(for quizzes: Set<Quiz>, settings: QuizSettings) -> [String] {
        var ids: Set<String> = []
        for quiz in quizzes { ids.formUnion(quiz.skills) }
        // Finish the scale works on modes too once it has one to finish (ADR 0422 D3).
        if quizzes.contains(.finishTheScale), settings.scalesToFinish.kept(from: .toMake) != nil {
            ids.formUnion(Quiz.makeTheMode.skills)
        }
        return SkillAssociation.catalogueOrdered(ids)
    }
}

extension QuizExerciseContent: Codable {
    private enum CodingKeys: String, CodingKey { case version, quizzes, settings, length, timed }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let names: [String] = container.forgiving(.quizzes) ?? []
        let known = Set(names.compactMap { Quiz(rawValue: $0) })
        guard !known.isEmpty else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath,
                                                    debugDescription: "No puzzle this build knows"))
        }
        quizzes = known
        settings = container.forgiving(.settings) ?? QuizSettings()
        length = QuizChoices.length(from: container.forgiving(.length) ?? QuizRound.startingLength)
        isTimed = (container.forgiving(.timed) ?? false) && known.allSatisfy(\.canBeTimed)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(Self.currentVersion, forKey: .version)
        try container.encode(ordered.map(\.rawValue), forKey: .quizzes)
        try container.encode(settings, forKey: .settings)
        try container.encode(length, forKey: .length)
        // Only where it's on: a build from before it can't time a round, and leaves one that says so as it is.
        if isTimed { try container.encode(true, forKey: .timed) }
    }
}

extension Quiz {
    /// The skills a puzzle serves once it's saved as an exercise (0378 D8; the three of ADR 0379 by ADR 0380
    /// D4, the scales' by ADR 0404 D6 and ADR 0436 D6): what it checks you know, and relative pitch for the ones you
    /// answer by ear.
    var skills: [String] {
        switch self {
        case .nameTheNote, .findTheNote: ["know.notes"]
        case .twoNotes: ["know.intervals"]
        case .triads, .stayInPosition, .chordTones: ["know.chord-construction"]
        case .hearTheGap: ["ear.relative-pitch", "know.intervals"]
        case .chordTonesByEar, .whichChord: ["ear.relative-pitch", "know.chord-construction"]
        case .whichScale: ["ear.relative-pitch", "scale.modes"]
        case .makeTheMode: ["scale.modes"]
        case .finishTheScale: ["scale.major-minor", "scale.pentatonic"]
        case .chordsInTheScale: ["scale.major-minor", "know.chord-construction"]
        case .numbersInAKey: ["scale.major-minor"]
        case .fillTheGaps, .whichProgression: ["ear.relative-pitch"]
        }
    }
}

/// **The name a saved round starts with** (ADR 0380 D2): what it asks, kept short, since it's the run
/// screen's title and a routine block's name. One puzzle is its own name. Two or more from one group are that
/// group's puzzles, and more than one group is *Mixed puzzles*. A name the library already has gets the first
/// number that's free: *Fretboard puzzles 2*.
enum QuizExerciseName {
    static let mixed = "Mixed puzzles"

    static func suggested(for quizzes: Set<Quiz>, among existing: [String]) -> String {
        unused(base(for: quizzes), among: existing)
    }

    static func base(for quizzes: Set<Quiz>) -> String {
        if quizzes.count == 1, let quiz = quizzes.first { return QuizCopy.name(quiz) }
        let groups = Set(quizzes.map(\.group))
        guard groups.count == 1, let group = groups.first else { return mixed }
        return "\(firstWord(group)) puzzles"
    }

    /// The group as the name's first word: *Interval puzzles*, not *Intervals puzzles*.
    static func firstWord(_ group: Quiz.Group) -> String {
        switch group {
        case .fretboard: "Fretboard"
        case .intervals: "Interval"
        case .scales: "Scale"
        case .progressions: "Progression"
        }
    }

    /// `name`, or the first of `name 2`, `name 3`… the library doesn't have. Compared without case or the
    /// spaces around it, since *fretboard puzzles* beside *Fretboard puzzles* would read as the same name.
    static func unused(_ name: String, among existing: [String]) -> String {
        let taken = Set(existing.map(comparable))
        guard taken.contains(comparable(name)) else { return name }
        var number = 2
        while taken.contains(comparable("\(name) \(number)")) { number += 1 }
        return "\(name) \(number)"
    }

    private static func comparable(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}
