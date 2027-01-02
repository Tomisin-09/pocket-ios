import Foundation

extension Quiz {
    /// Whether a round of it can be timed (ADR 0435 D1): the ones on the neck, where being quicker is the point of
    /// knowing it. In the ones by ear the time would be the sound's, and *Numbers in a key* is worked out, not found.
    var canBeTimed: Bool {
        switch self {
        case .nameTheNote, .findTheNote, .twoNotes, .triads, .stayInPosition, .chordTones, .makeTheMode,
             .finishTheScale, .chordsInTheScale:
            true
        case .hearTheGap, .chordTonesByEar, .whichChord, .whichScale, .numbersInAKey, .fillTheGaps, .whichProgression:
            false
        }
    }
}

/// **What two rounds share for one to be quicker than the other** (ADR 0435 D3): the puzzles, what each is set to ask, how many
/// questions, and the neck. Settings that don't change what's asked aren't part of it, so nothing a player can't see makes it
/// another round: a puzzle's that isn't in it, a key picked and then left for *Naturals*, *Slow answers come back*.
struct QuizTimedRound: Equatable, Sendable {
    let quizzes: Set<Quiz>
    let settings: QuizSettings
    let length: Int
    let instrument: Instrument

    /// `nil` with no puzzle, or one that can't be timed.
    init?(quizzes: some Sequence<Quiz>, settings: QuizSettings, length: Int, instrument: Instrument) {
        let quizzes = Set(quizzes)
        guard !quizzes.isEmpty, quizzes.allSatisfy(\.canBeTimed) else { return nil }
        self.quizzes = quizzes
        self.settings = settings.asPlayed(in: quizzes, on: instrument)
        self.length = QuizChoices.length(from: length)
        self.instrument = instrument
    }

    /// The same round with Quick look off.
    var withoutLooks: QuizTimedRound {
        var settings = settings
        settings.looks = QuizLooks()
        return QuizTimedRound(quizzes: quizzes, settings: settings, length: length, instrument: instrument) ?? self
    }

    /// Its puzzles' raw values, in the alphabet's order and not the list's, which a later build can change.
    var names: [String] { quizzes.map(\.rawValue).sorted() }
    /// Them in one: what its times are found by, before the rest of the round is compared.
    var key: String { names.joined(separator: ",") }
}

/// Kept as JSON with a time. Anything in it this build doesn't know makes the whole of it unreadable: a puzzle, a setting or
/// its value, a length, a neck. A list reads round what it doesn't know, but read that way here, a later build's round would
/// pass for one of this build's, and its time for that round's.
extension QuizTimedRound: Codable {
    private enum CodingKeys: String, CodingKey, CaseIterable { case quizzes, settings, length, instrument }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let names = try container.decode([String].self, forKey: .quizzes)
        let known = names.compactMap { Quiz(rawValue: $0) }
        let instrument = Instrument(rawValue: try container.decode(String.self, forKey: .instrument))
        let length = try container.decode(Int.self, forKey: .length)
        // As they were read, before `asPlayed`: what that leaves out can change, and shouldn't cost a time already kept.
        let settings = try container.decode(QuizSettings.self, forKey: .settings)
        let stored = try container.decode(JSONValue.self, forKey: .settings)
        let written = JSONValue.decoding(try JSONEncoder().encode(settings))
        guard known.count == names.count, let instrument, QuizRound.lengths.contains(length),
              written?.holds(stored) == true, case .object(let fields) = try JSONValue(from: decoder),
              Set(fields.keys) == Set(CodingKeys.allCases.map(\.rawValue)),
              let round = Self(quizzes: known, settings: settings, length: length, instrument: instrument) else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath,
                                                    debugDescription: "A round this build can't time"))
        }
        self = round
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(names, forKey: .quizzes)
        try container.encode(settings, forKey: .settings)
        try container.encode(length, forKey: .length)
        try container.encode(instrument.rawValue, forKey: .instrument)
    }
}

extension QuizSettings {
    /// What these settings come to in a round of `quizzes`: theirs, as far as each changes what's asked, and the rest
    /// where a list starts.
    func asPlayed(in quizzes: Set<Quiz>, on instrument: Instrument) -> QuizSettings {
        let neck = QuizNeck.of(instrument)
        var played = QuizSettings()
        if quizzes.contains(.nameTheNote) { played.nameTheNote = nameTheNote.asPlayed(on: neck, finds: false) }
        if quizzes.contains(.findTheNote) { played.findTheNote = findTheNote.asPlayed(on: neck, finds: true) }
        if quizzes.contains(.twoNotes) {
            played.twoNotesIntervals = twoNotesIntervals
            played.twoNotesSameNote = twoNotesSameNote
        }
        if quizzes.contains(.chordTones) { played.chordToneKinds = chordToneKinds }
        // Triads has one only where it names a shape (ADR 0439).
        for quiz in quizzes where quiz != .triads || triadsAsk != .find { played.looks[quiz] = looks[quiz] }
        copyTriads(of: quizzes, to: &played, on: neck)
        copyScales(of: quizzes, to: &played)
        return played
    }

    /// A bass has one set of three strings, so which are picked is nothing to it. A spot is the one it's asked in: one too
    /// far up for its strings is asked from the highest they have.
    private func copyTriads(of quizzes: Set<Quiz>, to played: inout QuizSettings, on neck: QuizNeck) {
        if quizzes.contains(.triads) {
            played.triadKinds = triadKinds
            played.triadsAsk = triadsAsk
            if TriadStrings.on(neck).count > 1 { played.triadStrings = triadStrings }
        }
        if quizzes.contains(.stayInPosition) {
            let strings = StayInPositionQuestion.strings(stayStrings, on: neck)
            played.stayChords = stayChords
            played.stayKeys = stayKeys
            played.stayStrings = strings
            played.stayFrom = stayFrom.map { StayInPositionQuestion.frets(from: $0, on: strings).lowerBound }
        }
    }

    private func copyScales(of quizzes: Set<Quiz>, to played: inout QuizSettings) {
        if quizzes.contains(.makeTheMode) {
            played.modeStart = modeStart
            played.modesToMake = modesToMake
            played.modeShapes = modeShapes
            played.modeLabels = modeLabels
        }
        if quizzes.contains(.finishTheScale) {
            played.scalesToFinish = scalesToFinish
            played.finishShapes = finishShapes
            played.finishLabels = finishLabels
        }
        if quizzes.contains(.chordsInTheScale) {
            played.scaleChordsAsk = scaleChordsAsk
            played.scaleChordNumbers = scaleChordNumbers
            played.scaleChordShapes = scaleChordShapes
            played.scaleChordLabels = scaleChordLabels
        }
    }
}

private extension NoteOptions {
    /// The options as a round on `neck` asks them: a key and the player's own frets only where they're what's asked, the strings
    /// the neck has, and the ways Find the note asks only where it `finds`. What doesn't count goes back to where it starts.
    func asPlayed(on neck: QuizNeck, finds: Bool) -> NoteOptions {
        let start = Self(), count = neck.strings.count
        var played = self
        if notes != .key { played.key = start.key }
        if frets != .own { played.setOwn(low: start.low, high: start.high) }
        played.setStrings(Set(strings(on: neck).map { count - 1 - $0 }))
        played.slowComesBack = start.slowComesBack
        if !finds { played.asksFor = start.asksFor }
        played.mixesNames = finds && asksByBothNames
        return played
    }
}
