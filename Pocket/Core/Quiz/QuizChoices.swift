import Foundation

/// What the Puzzles list remembers (ADR 0378 D3): the ticked puzzles, each puzzle's setting and the round's
/// length, kept as three stored values. Every reading is forgiving: a value this build doesn't know, from a
/// later one, falls back to where the list starts, never to an error.
enum QuizChoices {
    /// Name the note is ticked to start: it's the free one, so a round can start for everyone (D9).
    static let startingTicks: Set<Quiz> = [.nameTheNote]

    /// The ticks as stored: raw values in the list's order, a comma between.
    static func stored(_ ticks: Set<Quiz>) -> String {
        Quiz.allCases.filter(ticks.contains).map(\.rawValue).joined(separator: ",")
    }

    static let startingTicksStored = stored(startingTicks)

    /// The ticks read back. An empty value is nothing ticked; a name this build doesn't know is dropped.
    static func ticks(from stored: String) -> Set<Quiz> {
        Set(stored.split(separator: ",").compactMap { Quiz(rawValue: String($0)) })
    }

    /// The settings as stored: JSON, so a quiz's new setting is one more key.
    static func stored(_ settings: QuizSettings) -> String {
        guard let data = try? JSONEncoder().encode(settings) else { return "" }
        return String(bytes: data, encoding: .utf8) ?? ""
    }

    /// The settings read back: each one that's missing or unknown starts where the list starts.
    static func settings(from stored: String) -> QuizSettings {
        guard !stored.isEmpty else { return QuizSettings() }
        return (try? JSONDecoder().decode(QuizSettings.self, from: Data(stored.utf8))) ?? QuizSettings()
    }

    /// The length read back: one of the three, or 15.
    static func length(from stored: Int) -> Int {
        QuizRound.lengths.contains(stored) ? stored : QuizRound.startingLength
    }
}

/// Each setting decodes on its own, so a missing key or a value from a later build leaves that one setting
/// where it starts and keeps the rest. Synthesized decoding would throw instead: a default on a declaration
/// doesn't survive a missing key. Name the note's range from before ADR 0379 reads as its options.
extension QuizSettings: Codable {
    private enum CodingKeys: String, CodingKey {
        case nameTheNote, findTheNote, twoNotesIntervals, triadKinds, gapIntervals, gapPlays, chordToneKinds,
             chordTonesByEarKinds, whichChordKinds, whichChordPlays, numbers, numberKeys, numbersAsk, fillChords,
             hide
        /// Name the note's one setting before ADR 0379: read, never written.
        case noteRange
    }

    init(from decoder: Decoder) throws {
        self.init()
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let earlier: NoteRange? = container.forgiving(.noteRange)
        nameTheNote = container.forgiving(.nameTheNote) ?? earlier?.options ?? nameTheNote
        findTheNote = container.forgiving(.findTheNote) ?? findTheNote
        twoNotesIntervals = container.forgiving(.twoNotesIntervals) ?? twoNotesIntervals
        triadKinds = container.forgiving(.triadKinds) ?? triadKinds
        gapIntervals = container.forgiving(.gapIntervals) ?? gapIntervals
        gapPlays = container.forgiving(.gapPlays) ?? gapPlays
        chordToneKinds = container.forgiving(.chordToneKinds) ?? chordToneKinds
        chordTonesByEarKinds = container.forgiving(.chordTonesByEarKinds) ?? chordTonesByEarKinds
        whichChordKinds = container.forgiving(.whichChordKinds) ?? whichChordKinds
        whichChordPlays = container.forgiving(.whichChordPlays) ?? whichChordPlays
        numbers = container.forgiving(.numbers) ?? numbers
        numberKeys = container.forgiving(.numberKeys) ?? numberKeys
        numbersAsk = container.forgiving(.numbersAsk) ?? numbersAsk
        fillChords = container.forgiving(.fillChords) ?? fillChords
        hide = container.forgiving(.hide) ?? hide
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(nameTheNote, forKey: .nameTheNote)
        try container.encode(findTheNote, forKey: .findTheNote)
        try container.encode(twoNotesIntervals, forKey: .twoNotesIntervals)
        try container.encode(triadKinds, forKey: .triadKinds)
        try container.encode(gapIntervals, forKey: .gapIntervals)
        try container.encode(gapPlays, forKey: .gapPlays)
        try container.encode(chordToneKinds, forKey: .chordToneKinds)
        try container.encode(chordTonesByEarKinds, forKey: .chordTonesByEarKinds)
        try container.encode(whichChordKinds, forKey: .whichChordKinds)
        try container.encode(whichChordPlays, forKey: .whichChordPlays)
        try container.encode(numbers, forKey: .numbers)
        try container.encode(numberKeys, forKey: .numberKeys)
        try container.encode(numbersAsk, forKey: .numbersAsk)
        try container.encode(fillChords, forKey: .fillChords)
        try container.encode(hide, forKey: .hide)
    }
}

/// An interval set is kept as its semitones. A list with none a quiz asks about doesn't decode.
extension IntervalSet: Codable {
    init(from decoder: Decoder) throws {
        let semitones = try decoder.singleValueContainer().decode([Int].self)
        guard let set = IntervalSet(semitones) else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath,
                                                    debugDescription: "No interval a quiz asks about"))
        }
        self = set
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(semitones)
    }
}

extension KeyedDecodingContainer {
    /// The value, or `nil` when it's missing or this build can't read it: what the puzzles' stored settings
    /// decode by, a setting at a time.
    func forgiving<Value: Decodable>(_ key: Key) -> Value? {
        (try? decodeIfPresent(Value.self, forKey: key)) ?? nil
    }
}
