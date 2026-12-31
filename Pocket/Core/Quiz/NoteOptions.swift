import Foundation

/// Where Name the note and Find the note ask (ADR 0379 D1): which notes, which frets and which strings. A
/// preset sets the three at once; each has its own page in the puzzle's sheet too. Each puzzle keeps its own.
struct NoteOptions: Equatable, Sendable {
    /// Which notes are asked.
    enum Notes: String, CaseIterable, Codable, Sendable {
        case naturals, all, sharpsAndFlats, key
    }

    /// Which frets are asked.
    enum Frets: String, CaseIterable, Codable, Sendable {
        /// 0 to 5.
        case open
        /// 5 to 12.
        case upTheNeck
        /// 0 to 12.
        case whole
        /// The frets with markers: 3, 5, 7, 9 and 12.
        case dots
        /// The player's own range, `low` to `high`.
        case own
    }

    /// What Find the note asks for (ADR 0379 D4): where a note is on one string, every place it is, or both,
    /// half and half (ADR 0404 D3).
    enum AskFor: String, CaseIterable, Codable, Sendable {
        case oneString, everyPlace, both
    }

    var notes: Notes = .naturals
    /// The major key's tonic when `notes` is `.key`, a pitch class: G to start. It stays when another choice
    /// is made, so the key is there to go back to.
    var key = 7
    var frets: Frets = .open
    /// The player's own range, three frets at least: 3 to 8 to start.
    private(set) var low = 3
    private(set) var high = 8
    /// The strings asked, counted from the lowest, so 0 is the low E on a guitar and a bass alike and a choice
    /// asks the same strings on either, as far as the neck has them. Never empty.
    private(set) var strings: Set<Int> = Set(0..<6)
    /// Name the note: a right answer that took a while comes back in a later round (ADR 0379 D3).
    var slowComesBack = false
    /// Find the note: one string's place, every place the note is, or both.
    var asksFor: AskFor = .oneString
    /// Find the note: a note with two names is asked by one and then the other, C♯ one time and D♭ the next (ADR 0433
    /// D4). `asksByBothNames` says whether that comes up.
    var mixesNames = false

    /// The fewest frets the player's own range covers, and the frets it can reach.
    static let fewestOwnFrets = 3
    static let ownFrets = QuizNeck.frets
    /// The most strings a neck has: a guitar's six.
    static let mostStrings = 6
    /// The frets with markers, as `.dots` asks them.
    static let dotFrets = [3, 5, 7, 9, 12]

    // MARK: - The presets

    /// Naturals, frets 0 to 5, every string: where both puzzles start.
    static let openPosition = NoteOptions()
    /// All twelve on the dots of the low E and the A.
    static let theDots = NoteOptions(notes: .all, frets: .dots, strings: [0, 1])
    /// All twelve along the whole of the low E and the A, where most chords' roots are.
    static let rootStrings = NoteOptions(notes: .all, frets: .whole, strings: [0, 1])
    /// All twelve, the whole neck.
    static let everything = NoteOptions(notes: .all, frets: .whole)

    static let presets: [NoteOptions] = [openPosition, theDots, rootStrings, everything]

    init(notes: Notes = .naturals, key: Int = 7, frets: Frets = .open, strings: Set<Int> = Set(0..<6)) {
        self.notes = notes
        self.key = ((key % 12) + 12) % 12
        self.frets = frets
        setStrings(strings)
    }

    /// Whether the notes, frets and strings are a preset's; the key, the own range and the switches don't count.
    func matches(_ preset: NoteOptions) -> Bool {
        notes == preset.notes && frets == preset.frets && strings == preset.strings
    }

    /// A preset's notes, frets and strings, keeping the key, the own range and the switches.
    mutating func apply(_ preset: NoteOptions) {
        notes = preset.notes
        frets = preset.frets
        strings = preset.strings
    }

    // MARK: - Notes

    /// The notes asked, as pitch classes in the order the answers line up: rising from C, or a key's own
    /// from its tonic.
    var pitchClasses: [Int] {
        switch notes {
        case .naturals: [0, 2, 4, 5, 7, 9, 11]
        case .all: Array(0...11)
        case .sharpsAndFlats: [1, 3, 6, 8, 10]
        case .key: Self.majorScale.map { (key + $0) % 12 }
        }
    }

    /// Whether the notes asked have two names each to mix: not the naturals, which have one, nor a key's, which the key
    /// names.
    var hasNamesToMix: Bool { notes == .all || notes == .sharpsAndFlats }
    /// Whether a note is asked by one of its names and then the other.
    var asksByBothNames: Bool { mixesNames && hasNamesToMix }

    /// A major key's degrees, in semitones above its tonic.
    static let majorScale = [0, 2, 4, 5, 7, 9, 11]

    // MARK: - Frets

    var fretList: [Int] {
        switch frets {
        case .open: Array(0...5)
        case .upTheNeck: Array(5...12)
        case .whole: Array(Self.ownFrets)
        case .dots: Self.dotFrets
        case .own: Array(low...high)
        }
    }

    /// The player's own range, moved by one end at a time: an end that would leave fewer than three frets, or
    /// go off the neck, stays.
    mutating func setOwn(low newLow: Int, high newHigh: Int) {
        guard Self.ownFrets.contains(newLow), Self.ownFrets.contains(newHigh),
              newHigh - newLow + 1 >= Self.fewestOwnFrets else { return }
        low = newLow
        high = newHigh
    }

    // MARK: - Strings

    /// Set the strings, counted from the lowest; none, or none a neck has, leaves them as they were.
    mutating func setStrings(_ chosen: Set<Int>) {
        let kept = chosen.filter { (0..<Self.mostStrings).contains($0) }
        guard !kept.isEmpty else { return }
        strings = kept
    }

    /// The strings asked on a neck, as its strings are numbered (high first): those it has, or all of them
    /// where it has none of these, as a bass has none of a guitar's top two.
    func strings(on neck: QuizNeck) -> [Int] {
        let count = neck.strings.count
        let positions = strings.filter { $0 < count }
        let asked = positions.isEmpty ? Set(0..<count) : positions
        return neck.strings.filter { asked.contains(count - 1 - $0) }
    }

    /// Whether every string the neck has is asked.
    func asksEveryString(on neck: QuizNeck) -> Bool { strings(on: neck).count == neck.strings.count }

    // MARK: - Places

    /// The options as a round asks them: as they are, or along the whole of the strings where the frets set hold
    /// none of the notes, as sharps and flats on the D string's dots do, so a round always has a question. Every
    /// note is somewhere on every string's first twelve frets.
    func asAsked(on neck: QuizNeck) -> NoteOptions {
        guard places(on: neck).isEmpty else { return self }
        var wider = self
        wider.frets = .whole
        return wider
    }

    /// The stretch of neck a round asks on, whatever its notes: the strings along the frets.
    func light(on neck: QuizNeck) -> QuizNeckLight {
        QuizNeckLight(strings: Set(strings(on: neck)), frets: Set(asAsked(on: neck).fretList))
    }

    /// The frets a round's neck shows: those asked, and any between them (ADR 0404 D2).
    func fretsShown(on neck: QuizNeck) -> ClosedRange<Int> {
        let frets = light(on: neck).frets
        return (frets.min() ?? Self.ownFrets.lowerBound)...(frets.max() ?? Self.ownFrets.upperBound)
    }

    /// The places a round asks.
    func askedPlaces(on neck: QuizNeck) -> [NeckSpot] { asAsked(on: neck).places(on: neck) }

    /// Every place set: the strings, low to high, and along each the frets, where the note is one asked.
    func places(on neck: QuizNeck) -> [NeckSpot] {
        let asked = Set(pitchClasses)
        return strings(on: neck).reversed().flatMap { string in
            fretList.compactMap { fret -> NeckSpot? in
                let spot = NeckSpot(string: string, fret: fret)
                return neck.midi(spot).map { asked.contains($0 % 12) } == true ? spot : nil
            }
        }
    }
}

/// Each option decodes on its own, so a value from a later build leaves that one where it starts.
extension NoteOptions: Codable {
    private enum CodingKeys: String, CodingKey {
        case notes, key, frets, low, high, strings, slowComesBack, asksFor, mixesNames
        /// Whether Find the note asked for every place, before it could ask both ways (ADR 0404 D3). Still
        /// written, for the builds that read it.
        case everyPlace
    }

    init(from decoder: Decoder) throws {
        self.init()
        let container = try decoder.container(keyedBy: CodingKeys.self)
        notes = container.forgiving(.notes) ?? notes
        if let key: Int = container.forgiving(.key), (0...11).contains(key) { self.key = key }
        frets = container.forgiving(.frets) ?? frets
        if let low: Int = container.forgiving(.low), let high: Int = container.forgiving(.high) {
            setOwn(low: low, high: high)
        }
        if let strings: [Int] = container.forgiving(.strings) { setStrings(Set(strings)) }
        slowComesBack = container.forgiving(.slowComesBack) ?? slowComesBack
        asksFor = container.forgiving(.asksFor) ?? (container.forgiving(.everyPlace) == true ? .everyPlace : asksFor)
        mixesNames = container.forgiving(.mixesNames) ?? mixesNames
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(notes, forKey: .notes)
        try container.encode(key, forKey: .key)
        try container.encode(frets, forKey: .frets)
        try container.encode(low, forKey: .low)
        try container.encode(high, forKey: .high)
        try container.encode(strings.sorted(), forKey: .strings)
        try container.encode(slowComesBack, forKey: .slowComesBack)
        try container.encode(asksFor, forKey: .asksFor)
        try container.encode(asksFor == .everyPlace, forKey: .everyPlace)
        // Only when it's on: a build from before it takes a key it doesn't know for a round it can't edit.
        if mixesNames { try container.encode(mixesNames, forKey: .mixesNames) }
    }
}

/// Name the note's one setting before ADR 0379, read back from a list or a missed question kept by an earlier
/// build. Nothing writes it now.
enum NoteRange: String, CaseIterable, Codable, Sendable {
    case naturalsToFifth, naturalsFifthToTwelfth, allTwelve, gMajor

    /// The same notes, frets and strings as options.
    var options: NoteOptions {
        switch self {
        case .naturalsToFifth: .openPosition
        case .naturalsFifthToTwelfth: NoteOptions(notes: .naturals, frets: .upTheNeck)
        case .allTwelve: .everything
        case .gMajor: NoteOptions(notes: .key, key: 7, frets: .whole)
        }
    }
}
