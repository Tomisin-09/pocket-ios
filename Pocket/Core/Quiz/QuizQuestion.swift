import Foundation

/// One question of a round, whichever quiz asked it (ADR 0378 D2). It's what a missed question keeps (D5):
/// enough to ask it again.
enum QuizQuestion: Equatable, Sendable {
    case nameTheNote(NameTheNoteQuestion)
    case twoNotes(TwoNotesQuestion)
    case triads(TriadQuestion)
    case hearTheGap(GapQuestion)
    case chordTones(ChordToneQuestion)
    case chordTonesByEar(ChordToneQuestion)
    case fillTheGaps(FillQuestion)
    case whichProgression(WhichQuestion)

    var quiz: Quiz {
        switch self {
        case .nameTheNote: .nameTheNote
        case .twoNotes: .twoNotes
        case .triads: .triads
        case .hearTheGap: .hearTheGap
        case .chordTones: .chordTones
        case .chordTonesByEar: .chordTonesByEar
        case .fillTheGaps: .fillTheGaps
        case .whichProgression: .whichProgression
        }
    }

    /// The neck a neck question was asked on (D12); `nil` for the rest, which every player shares.
    var instrument: Instrument? {
        switch self {
        case .nameTheNote(let question): question.instrument
        case .twoNotes(let question): question.instrument
        case .triads(let question): question.instrument
        case .hearTheGap, .chordTones, .chordTonesByEar, .fillTheGaps, .whichProgression: nil
        }
    }

    /// What *Hear it* plays (D4). For the quizzes that play when asked (`Quiz.playsWhenAsked`), it's the
    /// question itself.
    var sound: GuitarPhrase {
        switch self {
        case .nameTheNote(let question): question.sound
        case .twoNotes(let question): question.sound
        case .triads(let question): question.sound
        case .hearTheGap(let question): question.sound
        case .chordTones(let question), .chordTonesByEar(let question): question.sound
        case .fillTheGaps(let question): question.sound
        case .whichProgression(let question): question.sound
        }
    }

    /// What the tile at `index` under an answer plays, in the order the tiles show: a chord tone in the
    /// chord-tone quizzes, a note low to high in Triads. `nil` where the answer has no tiles, or the tile no
    /// place on the neck.
    func tileSound(_ index: Int) -> GuitarPhrase? {
        switch self {
        case .chordTones(let question), .chordTonesByEar(let question):
            question.choices.indices.contains(index) ? question.sound(of: question.choices[index]) : nil
        case .triads(let question): question.sound(ofNote: index)
        case .nameTheNote, .twoNotes, .hearTheGap, .fillTheGaps, .whichProgression: nil
        }
    }
}

/// Kept as the quiz that asked it and the question, so a list of missed questions reads plainly and a
/// quiz's own questions decode by its own rules.
extension QuizQuestion: Codable {
    private enum CodingKeys: String, CodingKey { case quiz, question }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        switch try container.decode(Quiz.self, forKey: .quiz) {
        case .nameTheNote: self = try .nameTheNote(container.decode(NameTheNoteQuestion.self, forKey: .question))
        case .twoNotes: self = try .twoNotes(container.decode(TwoNotesQuestion.self, forKey: .question))
        case .triads: self = try .triads(container.decode(TriadQuestion.self, forKey: .question))
        case .hearTheGap: self = try .hearTheGap(container.decode(GapQuestion.self, forKey: .question))
        case .chordTones: self = try .chordTones(container.decode(ChordToneQuestion.self, forKey: .question))
        case .chordTonesByEar:
            self = try .chordTonesByEar(container.decode(ChordToneQuestion.self, forKey: .question))
        case .fillTheGaps: self = try .fillTheGaps(container.decode(FillQuestion.self, forKey: .question))
        case .whichProgression:
            self = try .whichProgression(container.decode(WhichQuestion.self, forKey: .question))
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(quiz, forKey: .quiz)
        switch self {
        case .nameTheNote(let question): try container.encode(question, forKey: .question)
        case .twoNotes(let question): try container.encode(question, forKey: .question)
        case .triads(let question): try container.encode(question, forKey: .question)
        case .hearTheGap(let question): try container.encode(question, forKey: .question)
        case .chordTones(let question), .chordTonesByEar(let question):
            try container.encode(question, forKey: .question)
        case .fillTheGaps(let question): try container.encode(question, forKey: .question)
        case .whichProgression(let question): try container.encode(question, forKey: .question)
        }
    }
}
