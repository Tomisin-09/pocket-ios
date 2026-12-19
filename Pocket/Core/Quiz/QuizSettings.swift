import Foundation

/// What each quiz asks about (ADR 0378 D2), as its sheet sets it, starting where the mockup started. The
/// list remembers these (D3); keeping them between visits is the list's job.
struct QuizSettings: Equatable, Sendable {
    var noteRange: NoteRange = .naturalsToFifth
    /// Two notes: every interval to start.
    var twoNotesIntervals: IntervalSet = .all
    var triadKinds: TriadKinds = .majorAndMinor
    /// Hear the gap: 3rds, 5ths and the octave to start, played both ways.
    var gapIntervals: IntervalSet = .thirdsFifthsAndOctave
    var gapPlays: GapPlays = .both
    var chordToneKinds: ChordKinds = .allFive
    var chordTonesByEarKinds: ChordKinds = .allFive
    var fillChords: FillChords = .common
    var hide: Hide = .three
}

/// Which notes Name the note asks about, and where on the neck (D2).
enum NoteRange: String, CaseIterable, Codable, Sendable {
    /// The naturals, frets 0 to 5.
    case naturalsToFifth
    /// The naturals, frets 5 to 12.
    case naturalsFifthToTwelfth
    /// All twelve, the whole neck.
    case allTwelve
    /// The notes of G major, the whole neck.
    case gMajor

    var frets: ClosedRange<Int> {
        switch self {
        case .naturalsToFifth: 0...5
        case .naturalsFifthToTwelfth: 5...12
        case .allTwelve, .gMajor: QuizNeck.frets
        }
    }

    /// The notes asked about, as pitch classes in the order the answers line up: rising from C, or G major
    /// from G.
    var pitchClasses: [Int] {
        switch self {
        case .naturalsToFifth, .naturalsFifthToTwelfth: [0, 2, 4, 5, 7, 9, 11]
        case .allTwelve: Array(0...11)
        case .gMajor: [7, 9, 11, 0, 2, 4, 6]
        }
    }
}

/// The intervals a quiz asks about, in semitones: any of the twelve from the minor 2nd (1) to the octave
/// (12), the tritone included, and never none (D2).
struct IntervalSet: Equatable, Hashable, Sendable {
    /// Rising, each once.
    let semitones: [Int]

    static let range = 1...12

    /// `nil` when none of them is an interval a quiz asks about.
    init?(_ semitones: some Sequence<Int>) {
        let kept = Set(semitones).filter(Self.range.contains).sorted()
        guard !kept.isEmpty else { return nil }
        self.semitones = kept
    }

    private init(checked semitones: [Int]) { self.semitones = semitones }

    /// Every interval to the octave: where Two notes starts.
    static let all = IntervalSet(checked: Array(range))
    /// 3rds, 4ths and 5ths: Two notes' other quick pick.
    static let thirdsFourthsAndFifths = IntervalSet(checked: [3, 4, 5, 7])
    /// 3rds, 5ths and the octave: where Hear the gap starts.
    static let thirdsFifthsAndOctave = IntervalSet(checked: [3, 4, 7, 12])

    /// Whether a note can move from one of them to another along its string within the hand's reach: two of
    /// them at most four frets apart, as Two notes' *Move its 4th to the 5th* needs (D2).
    var canMove: Bool {
        semitones.contains { first in semitones.contains { $0 != first && abs($0 - first) <= 4 } }
    }

    /// Four intervals to answer from, rising: `answer` and the three nearest it among these, then the
    /// nearest of the rest where fewer are picked (D2). Equally near ones are taken at random.
    func choices(around answer: Int, using generator: inout some RandomNumberGenerator) -> [Int] {
        let picked = semitones.filter { $0 != answer }
        let others = Self.range.filter { $0 != answer && !picked.contains($0) }
        var choices = [answer]
        for group in [picked, others] {
            var ties: [Int: Double] = [:]
            for interval in group { ties[interval] = Double.random(in: 0..<1, using: &generator) }
            let ranked = group.sorted {
                (abs($0 - answer), ties[$0] ?? 0) < (abs($1 - answer), ties[$1] ?? 0)
            }
            for interval in ranked where choices.count < 4 { choices.append(interval) }
        }
        return choices.sorted()
    }
}

/// How Hear the gap plays its two notes (D2): going up, going down, both ways mixed, or together.
enum GapPlays: String, CaseIterable, Codable, Sendable {
    case ascending, descending, both, together
}

/// Which triads the Triads quiz asks about (D2).
enum TriadKinds: String, CaseIterable, Codable, Sendable {
    case majorAndMinor, majorOnly
}

/// Which chords the two chord-tone quizzes ask about (D2): major and minor, the three sevenths, or all five.
enum ChordKinds: String, CaseIterable, Codable, Sendable {
    case majorAndMinor, sevenths, allFive

    var qualities: [ChordGrip.Quality] {
        switch self {
        case .majorAndMinor: [.major, .minor]
        case .sevenths: [.dom7, .maj7, .min7]
        case .allFive: [.major, .minor, .dom7, .maj7, .min7]
        }
    }
}

/// Which chords Fill the gaps uses (D2): the common progressions, or four chords from I, IV and V, from those
/// and the vi, or from all six of the major key's own.
enum FillChords: String, CaseIterable, Codable, Sendable {
    case common, oneFourFive, addTheSix, allSix

    /// The chips the gaps are filled from.
    var chips: [Numeral] {
        switch self {
        case .common: [.one, .two, .four, .five, .six, .minorOne, .flatSix, .flatSeven]
        case .oneFourFive: [.one, .four, .five]
        case .addTheSix: [.one, .four, .five, .six]
        case .allSix: [.one, .two, .three, .four, .five, .six]
        }
    }
}

/// How many chords Fill the gaps hides (D2). With none hidden it's listening only; with all hidden the
/// player starts by finding home.
enum Hide: Int, CaseIterable, Codable, Sendable {
    case listenOnly = 0, one, two, three, all
}

/// A chord as Fill the gaps' chips name it (D2): a degree of the key, major or minor, its seventh left out,
/// so the jazz cadence's ii7 is filled with the ii chip.
struct Numeral: Hashable, Codable, Sendable {
    /// Semitones above the tonic, 0–11.
    let semitones: Int
    let isMinor: Bool

    init(_ semitones: Int, minor: Bool = false) {
        self.semitones = ((semitones % 12) + 12) % 12
        self.isMinor = minor
    }

    /// The chip a chord of a progression is filled with.
    init(_ step: ProgressionStep) { self.init(step.semitones, minor: step.isMinorFamily) }

    /// The chord the chip stands for: its degree's triad. Its label is this step's numeral.
    var step: ProgressionStep { ProgressionStep(semitones, isMinor ? .minor : .major) }

    static let one = Numeral(0)
    static let two = Numeral(2, minor: true)
    static let three = Numeral(4, minor: true)
    static let four = Numeral(5)
    static let five = Numeral(7)
    static let six = Numeral(9, minor: true)
    static let minorOne = Numeral(0, minor: true)
    static let flatSix = Numeral(8)
    static let flatSeven = Numeral(10)
}
