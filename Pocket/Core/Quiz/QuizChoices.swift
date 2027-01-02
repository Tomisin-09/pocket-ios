import Foundation

/// What the Puzzles list remembers (ADR 0378 D3, ADR 0417 D2): the puzzle picked on its own, each puzzle's setting
/// and the round's length, kept as three stored values. Every reading is forgiving: a value this build doesn't
/// know, from a later one, falls back to where the list starts, never to an error.
enum QuizChoices {
    /// Name the note is picked to start: it's the free one, so a round can start for everyone (D9).
    static let startingQuiz = Quiz.nameTheNote

    /// The puzzle picked on its own, read back from its raw value. Before ADR 0417 every tick was kept, with commas
    /// between, so several read as the first of them in the list. A name this build doesn't know is dropped, and
    /// with none left the list starts where it did the first time.
    static func picked(from stored: String) -> Quiz {
        let kept = stored.split(separator: ",").compactMap { Quiz(rawValue: String($0)) }
        return Quiz.allCases.first(where: kept.contains) ?? startingQuiz
    }

    // MARK: Picking (ADR 0417 D1, D3)

    /// The puzzles picked once `quiz` is tapped. With *Mix* on, its tick goes on or off. With it off, `quiz` takes the
    /// place of the one picked before.
    static func tapping(_ quiz: Quiz, in picked: Set<Quiz>, mixes: Bool) -> Set<Quiz> {
        mixes ? picked.symmetricDifference([quiz]) : [quiz]
    }

    /// The puzzles picked once one of `quiz`'s settings changes. A player setting one up means to play it, so with *Mix*
    /// off it's picked. A mix is only what was ticked, so it stays as it is.
    static func setting(_ quiz: Quiz, in picked: Set<Quiz>, mixes: Bool) -> Set<Quiz> {
        mixes ? picked : [quiz]
    }

    /// The one puzzle left when *Mix* goes off: the one picked before it went on, or, where that has been unticked, the
    /// first in the list still ticked.
    static func leaving(_ mix: Set<Quiz>, before one: Quiz) -> Quiz {
        mix.contains(one) ? one : Quiz.allCases.first(where: mix.contains) ?? one
    }

    // MARK: Settings and length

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
        case nameTheNote, findTheNote, twoNotesIntervals, twoNotesSameNote, triadKinds, triadsAsk, triadStrings,
             stayChords, stayKeys, stayStrings, stayFrom, gapIntervals, gapPlays, chordToneKinds,
             chordTonesByEarKinds, whichChordKinds, whichChordPlays, whichScales, modesToMake, modeStart, modeShapes,
             modeLabels, scalesToFinish, finishShapes, finishLabels, scaleChordsAsk, scaleChordNumbers,
             scaleChordShapes, scaleChordLabels, numbers, numberKeys, numbersAsk, fillChords, hide, looks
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
        // Before its chip the same note came up whatever was picked: with some intervals picked that's what was
        // outside the settings, so it's on only where every interval was.
        twoNotesSameNote = container.forgiving(.twoNotesSameNote) ?? (twoNotesIntervals == .all)
        triadKinds = container.forgiving(.triadKinds) ?? triadKinds
        // Settings kept before it could ask both ways go on naming the inversion, as they did (ADR 0434 D1).
        triadsAsk = container.forgiving(.triadsAsk) ?? .name
        triadStrings = container.forgiving(.triadStrings) ?? triadStrings
        stayChords = container.forgiving(.stayChords) ?? stayChords
        stayKeys = container.forgiving(.stayKeys) ?? stayKeys
        stayStrings = container.forgiving(.stayStrings) ?? stayStrings
        stayFrom = container.forgiving(.stayFrom)
        gapIntervals = container.forgiving(.gapIntervals) ?? gapIntervals
        gapPlays = container.forgiving(.gapPlays) ?? gapPlays
        chordToneKinds = container.forgiving(.chordToneKinds) ?? chordToneKinds
        chordTonesByEarKinds = container.forgiving(.chordTonesByEarKinds) ?? chordTonesByEarKinds
        let kinds: ChordKinds? = container.forgiving(.whichChordKinds)
        whichChordKinds = kinds.flatMap { $0.qualities.count < Self.fewestToTellApart ? nil : $0 } ?? whichChordKinds
        whichChordPlays = container.forgiving(.whichChordPlays) ?? whichChordPlays
        // The scale puzzles' (ADR 0404 D6): only scales each can ask about, and two at least to tell apart by ear.
        let heard: ScaleSet? = container.forgiving(.whichScales)
        whichScales = heard?.kept(from: .toHear, atLeast: Self.fewestToTellApart) ?? whichScales
        // What it can make depends on what it starts from (ADR 0422 D1).
        modeStart = container.forgiving(.modeStart) ?? modeStart
        let made: ScaleSet? = container.forgiving(.modesToMake)
        modesToMake = made?.kept(from: modeStart.offers) ?? modeStart.offers
        modeShapes = container.forgiving(.modeShapes) ?? modeShapes
        modeLabels = container.forgiving(.modeLabels) ?? modeLabels
        let finished: ScaleSet? = container.forgiving(.scalesToFinish)
        scalesToFinish = finished?.kept(from: .toFinish) ?? scalesToFinish
        finishShapes = container.forgiving(.finishShapes) ?? finishShapes
        finishLabels = container.forgiving(.finishLabels) ?? finishLabels
        scaleChordsAsk = container.forgiving(.scaleChordsAsk) ?? scaleChordsAsk
        scaleChordNumbers = container.forgiving(.scaleChordNumbers) ?? scaleChordNumbers
        scaleChordShapes = container.forgiving(.scaleChordShapes) ?? scaleChordShapes
        scaleChordLabels = container.forgiving(.scaleChordLabels) ?? scaleChordLabels
        numbers = container.forgiving(.numbers) ?? numbers
        numberKeys = container.forgiving(.numberKeys) ?? numberKeys
        numbersAsk = container.forgiving(.numbersAsk) ?? numbersAsk
        fillChords = container.forgiving(.fillChords) ?? fillChords
        hide = container.forgiving(.hide) ?? hide
        looks = container.forgiving(.looks) ?? looks
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(nameTheNote, forKey: .nameTheNote)
        try container.encode(findTheNote, forKey: .findTheNote)
        try container.encode(twoNotesIntervals, forKey: .twoNotesIntervals)
        try container.encode(twoNotesSameNote, forKey: .twoNotesSameNote)
        try container.encode(triadKinds, forKey: .triadKinds)
        try container.encode(triadsAsk, forKey: .triadsAsk)
        try container.encode(triadStrings, forKey: .triadStrings)
        try container.encode(stayChords, forKey: .stayChords)
        try container.encode(stayKeys, forKey: .stayKeys)
        try container.encode(stayStrings, forKey: .stayStrings)
        try container.encodeIfPresent(stayFrom, forKey: .stayFrom)
        try container.encode(gapIntervals, forKey: .gapIntervals)
        try container.encode(gapPlays, forKey: .gapPlays)
        try container.encode(chordToneKinds, forKey: .chordToneKinds)
        try container.encode(chordTonesByEarKinds, forKey: .chordTonesByEarKinds)
        try container.encode(whichChordKinds, forKey: .whichChordKinds)
        try container.encode(whichChordPlays, forKey: .whichChordPlays)
        try container.encode(whichScales, forKey: .whichScales)
        try container.encode(modesToMake, forKey: .modesToMake)
        try container.encode(modeStart, forKey: .modeStart)
        try container.encode(modeShapes, forKey: .modeShapes)
        try container.encode(modeLabels, forKey: .modeLabels)
        try container.encode(scalesToFinish, forKey: .scalesToFinish)
        try container.encode(finishShapes, forKey: .finishShapes)
        try container.encode(finishLabels, forKey: .finishLabels)
        try container.encode(scaleChordsAsk, forKey: .scaleChordsAsk)
        try container.encode(scaleChordNumbers, forKey: .scaleChordNumbers)
        try container.encode(scaleChordShapes, forKey: .scaleChordShapes)
        try container.encode(scaleChordLabels, forKey: .scaleChordLabels)
        try container.encode(numbers, forKey: .numbers)
        try container.encode(numberKeys, forKey: .numberKeys)
        try container.encode(numbersAsk, forKey: .numbersAsk)
        try container.encode(fillChords, forKey: .fillChords)
        try container.encode(hide, forKey: .hide)
        if !looks.isEmpty { try container.encode(looks, forKey: .looks) }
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
