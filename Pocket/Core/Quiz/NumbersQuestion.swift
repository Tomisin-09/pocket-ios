import Foundation

/// Which numbers Numbers in a key asks (ADR 0379 D6): I, IV and V; those and the vi; or all six of a major
/// key's own chords.
enum NumberSet: String, CaseIterable, Codable, Sendable {
    case oneFourFive, addTheSix, allSix

    var numerals: [Numeral] {
        switch self {
        case .oneFourFive: [.one, .four, .five]
        case .addTheSix: [.one, .four, .five, .six]
        case .allSix: [.one, .two, .three, .four, .five, .six]
        }
    }
}

/// Which keys Numbers in a key asks in: the six most played on a guitar, or all twelve.
enum NumberKeys: String, CaseIterable, Codable, Sendable {
    case common, all

    /// The keys' tonics: C, G, D, A, E and F, or all twelve.
    var tonics: [Int] {
        switch self {
        case .common: [0, 7, 2, 9, 4, 5]
        case .all: Array(0...11)
        }
    }
}

/// Which way Numbers in a key asks: from the number to the chord, from the chord to the number, or both mixed.
enum NumbersAsk: String, CaseIterable, Codable, Sendable {
    case both, chord, number

    /// The ways a question may ask.
    var ways: [NumbersQuestion.AsksFor] {
        switch self {
        case .both: [.chord, .number]
        case .chord: [.chord]
        case .number: [.number]
        }
    }
}

/// Numbers in a key (ADR 0379 D6): a major key, and a number's chord in it, or a chord's number. The answer
/// shows all six of the key's chords, each played when tapped.
struct NumbersQuestion: Equatable, Codable, Sendable {
    /// What a question asks for: the chord, the number showing; or the number, the chord showing.
    enum AsksFor: String, Codable, Sendable {
        case chord, number
    }

    /// The major key's tonic, a pitch class.
    let key: Int
    let numeral: Numeral
    let asksFor: AsksFor
    /// The numbers it was asked among: the answers.
    let numbers: NumberSet

    var progressionKey: ProgressionKey { ProgressionKey(tonic: key) }

    /// The answers offered: the numbers, as chord names or as numbers.
    var choices: [Numeral] { numbers.numerals }

    func isRight(_ pick: Numeral) -> Bool { pick == numeral }

    /// The key's six chords, as the answer shows them.
    static let keyChords: [Numeral] = NumberSet.allSix.numerals

    /// What *Hear it* plays: the key's I, then the chord, so the chord is heard in its key.
    var sound: GuitarPhrase { sound(of: numeral) }

    /// *Hear yours*: the pick played the same way.
    func sound(of pick: Numeral) -> GuitarPhrase {
        QuizSound.progression(pick == .one ? [pick.step] : [Numeral.one.step, pick.step], in: progressionKey)
    }

    /// A chord tapped under the answer, on its own.
    func strum(_ chord: Numeral) -> GuitarPhrase { QuizSound.progression([chord.step], in: progressionKey) }

    /// A key and a number from those picked, never the pair just asked, and not one the round has asked the
    /// same way while there's another.
    static func make(numbers: NumberSet, keys: NumberKeys, asks: NumbersAsk, asked: [NumbersQuestion],
                     using generator: inout some RandomNumberGenerator) -> NumbersQuestion {
        let pool = keys.tonics.flatMap { key in
            numbers.numerals.flatMap { numeral in
                asks.ways.map { NumbersQuestion(key: key, numeral: numeral, asksFor: $0, numbers: numbers) }
            }
        }
        let previous = asked.last
        let notLast = pool.filter { !($0.key == previous?.key && $0.numeral == previous?.numeral) }
        let fresh = notLast.filter { !asked.contains($0) }
        return (fresh.isEmpty ? (notLast.isEmpty ? pool : notLast) : fresh).randomElement(using: &generator)
            ?? NumbersQuestion(key: 0, numeral: .one, asksFor: .chord, numbers: numbers)
    }
}
