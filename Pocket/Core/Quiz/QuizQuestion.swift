import Foundation

/// One question of a round, whichever puzzle asked it (ADR 0378 D2). It's what a missed question keeps (D5):
/// enough to ask it again.
enum QuizQuestion: Equatable, Sendable {
    case nameTheNote(NameTheNoteQuestion)
    case findTheNote(FindTheNoteQuestion)
    case twoNotes(TwoNotesQuestion)
    case triads(TriadQuestion)
    case stayInPosition(StayInPositionQuestion)
    case hearTheGap(GapQuestion)
    case chordTones(ChordToneQuestion)
    case chordTonesByEar(ChordToneQuestion)
    case whichChord(WhichChordQuestion)
    case whichScale(WhichScaleQuestion)
    case makeTheMode(MakeTheModeQuestion)
    case finishTheScale(FinishTheScaleQuestion)
    case chordsInTheScale(ChordInScaleQuestion)
    case numbersInAKey(NumbersQuestion)
    case fillTheGaps(FillQuestion)
    case whichProgression(WhichQuestion)

    var quiz: Quiz {
        switch self {
        case .nameTheNote: .nameTheNote
        case .findTheNote: .findTheNote
        case .twoNotes: .twoNotes
        case .triads: .triads
        case .stayInPosition: .stayInPosition
        case .hearTheGap: .hearTheGap
        case .chordTones: .chordTones
        case .chordTonesByEar: .chordTonesByEar
        case .whichChord: .whichChord
        case .whichScale: .whichScale
        case .makeTheMode: .makeTheMode
        case .finishTheScale: .finishTheScale
        case .chordsInTheScale: .chordsInTheScale
        case .numbersInAKey: .numbersInAKey
        case .fillTheGaps: .fillTheGaps
        case .whichProgression: .whichProgression
        }
    }

    /// The neck a neck question was asked on (D12); `nil` for the rest, which every player shares.
    var instrument: Instrument? {
        switch self {
        case .nameTheNote(let question): question.instrument
        case .findTheNote(let question): question.instrument
        case .twoNotes(let question): question.instrument
        case .triads(let question): question.instrument
        case .stayInPosition(let question): question.instrument
        case .makeTheMode(let question): question.instrument
        case .finishTheScale(let question): question.instrument
        case .chordsInTheScale(let question): question.instrument
        case .hearTheGap, .chordTones, .chordTonesByEar, .whichChord, .whichScale, .numbersInAKey, .fillTheGaps,
             .whichProgression: nil
        }
    }

    /// What *Hear it* plays (D4). For the puzzles that play when asked (`Quiz.playsWhenAsked`), it's the
    /// question itself.
    var sound: GuitarPhrase {
        switch self {
        case .nameTheNote(let question): question.sound
        case .findTheNote(let question): question.sound
        case .twoNotes(let question): question.sound
        case .triads(let question): question.sound
        case .stayInPosition(let question): question.sound
        case .hearTheGap(let question): question.sound
        case .chordTones(let question), .chordTonesByEar(let question): question.sound
        case .whichChord(let question): question.sound
        case .whichScale(let question): question.sound
        case .makeTheMode(let question): question.sound
        case .finishTheScale(let question): question.sound
        case .chordsInTheScale(let question): question.sound
        case .numbersInAKey(let question): question.sound
        case .fillTheGaps(let question): question.sound
        case .whichProgression(let question): question.sound
        }
    }

    /// What the tile at `index` under an answer plays, in the order the tiles show: a chord tone in the
    /// chord-tone puzzles and Which chord?, a note low to high in Triads, a chord of the key in Numbers in a
    /// key. `nil` where the answer has no tiles, or the tile no place on the neck.
    func tileSound(_ index: Int) -> GuitarPhrase? {
        switch self {
        case .chordTones(let question), .chordTonesByEar(let question):
            question.choices.indices.contains(index) ? question.sound(of: question.choices[index]) : nil
        case .whichChord(let question):
            question.tones.indices.contains(index) ? question.sound(of: question.tones[index]) : nil
        case .numbersInAKey(let question):
            NumbersQuestion.keyChords.indices.contains(index)
                ? question.strum(NumbersQuestion.keyChords[index]) : nil
        case .triads(let question): question.sound(ofNote: index)
        case .nameTheNote, .findTheNote, .twoNotes, .stayInPosition, .hearTheGap, .whichScale, .makeTheMode,
             .finishTheScale, .chordsInTheScale, .fillTheGaps, .whichProgression: nil
        }
    }

    /// A number's chord as the question plays it, where a number is what it's answered with: Numbers in a key, and Chords in the
    /// scale's three notes ringed.
    func sound(of numeral: Numeral) -> GuitarPhrase? {
        switch self {
        case .numbersInAKey(let question): question.sound(of: numeral)
        case .chordsInTheScale(let question) where question.asksFor == .number: question.sound(of: numeral)
        default: nil
        }
    }

    func isRight(_ numeral: Numeral) -> Bool {
        switch self {
        case .numbersInAKey(let question): question.isRight(numeral)
        case .chordsInTheScale(let question): question.isRight(numeral)
        default: false
        }
    }
}

/// Kept as the puzzle that asked it and the question, so a list of missed questions reads plainly and a
/// puzzle's own questions decode by its own rules.
extension QuizQuestion: Codable {
    private enum CodingKeys: String, CodingKey { case quiz, question }

    // swiftlint:disable:next cyclomatic_complexity
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        switch try container.decode(Quiz.self, forKey: .quiz) {
        case .nameTheNote: self = try .nameTheNote(container.decode(NameTheNoteQuestion.self, forKey: .question))
        case .findTheNote: self = try .findTheNote(container.decode(FindTheNoteQuestion.self, forKey: .question))
        case .twoNotes: self = try .twoNotes(container.decode(TwoNotesQuestion.self, forKey: .question))
        case .triads: self = try .triads(container.decode(TriadQuestion.self, forKey: .question))
        case .stayInPosition:
            self = try .stayInPosition(container.decode(StayInPositionQuestion.self, forKey: .question))
        case .hearTheGap: self = try .hearTheGap(container.decode(GapQuestion.self, forKey: .question))
        case .chordTones: self = try .chordTones(container.decode(ChordToneQuestion.self, forKey: .question))
        case .chordTonesByEar:
            self = try .chordTonesByEar(container.decode(ChordToneQuestion.self, forKey: .question))
        case .whichChord: self = try .whichChord(container.decode(WhichChordQuestion.self, forKey: .question))
        case .whichScale: self = try .whichScale(container.decode(WhichScaleQuestion.self, forKey: .question))
        case .makeTheMode: self = try .makeTheMode(container.decode(MakeTheModeQuestion.self, forKey: .question))
        case .finishTheScale:
            self = try .finishTheScale(container.decode(FinishTheScaleQuestion.self, forKey: .question))
        case .chordsInTheScale:
            self = try .chordsInTheScale(container.decode(ChordInScaleQuestion.self, forKey: .question))
        case .numbersInAKey:
            self = try .numbersInAKey(container.decode(NumbersQuestion.self, forKey: .question))
        case .fillTheGaps: self = try .fillTheGaps(container.decode(FillQuestion.self, forKey: .question))
        case .whichProgression:
            self = try .whichProgression(container.decode(WhichQuestion.self, forKey: .question))
        }
    }

    // swiftlint:disable:next cyclomatic_complexity
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(quiz, forKey: .quiz)
        switch self {
        case .nameTheNote(let question): try container.encode(question, forKey: .question)
        case .findTheNote(let question): try container.encode(question, forKey: .question)
        case .twoNotes(let question): try container.encode(question, forKey: .question)
        case .triads(let question): try container.encode(question, forKey: .question)
        case .stayInPosition(let question): try container.encode(question, forKey: .question)
        case .hearTheGap(let question): try container.encode(question, forKey: .question)
        case .chordTones(let question), .chordTonesByEar(let question):
            try container.encode(question, forKey: .question)
        case .whichChord(let question): try container.encode(question, forKey: .question)
        case .whichScale(let question): try container.encode(question, forKey: .question)
        case .makeTheMode(let question): try container.encode(question, forKey: .question)
        case .finishTheScale(let question): try container.encode(question, forKey: .question)
        case .chordsInTheScale(let question): try container.encode(question, forKey: .question)
        case .numbersInAKey(let question): try container.encode(question, forKey: .question)
        case .fillTheGaps(let question): try container.encode(question, forKey: .question)
        case .whichProgression(let question): try container.encode(question, forKey: .question)
        }
    }
}
