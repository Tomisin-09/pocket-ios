import Foundation

/// The progressions the two progression quizzes play (ADR 0378 D2), and the keys they play them in. The
/// common ones are the band's built-in progressions without the blues (`ProgressionTemplate.catalog`), the
/// seven the mockup had. They're named by numerals, never after a song (0218 D1).
enum QuizProgressions {
    /// The catalog's, without the 12-bar blues, whose bars are its form.
    static let common = ProgressionTemplate.catalog.filter { !$0.hasFixedLengths }
    /// Which progression?'s eighth, as the mockup had it: I–V–IV, which has no name of its own.
    static let oneFiveFour = [ProgressionStep(0), ProgressionStep(7), ProgressionStep(5)]
    /// A major progression plays in C, G, D, A or F, where the guitar's open shapes are…
    static let majorTonics = [0, 7, 2, 9, 5]
    /// …and a minor one in A, E or D minor.
    static let minorTonics = [9, 4, 2]

    static func key(for steps: [ProgressionStep], besides last: Int? = nil,
                    using generator: inout some RandomNumberGenerator) -> ProgressionKey {
        let minor = steps.readsAsMinor
        let tonics = (minor ? minorTonics : majorTonics).filter { $0 != last }
        return ProgressionKey(tonic: tonics.randomElement(using: &generator) ?? 0, isMinor: minor)
    }

    /// Four chords from the chips, starting on I, none the same as the one before it.
    static func four(from chips: [Numeral], using generator: inout some RandomNumberGenerator) -> [ProgressionStep] {
        var chords = [Numeral.one]
        for _ in 0..<1000 where chords.count < 4 {
            if let next = chips.randomElement(using: &generator), next != chords.last { chords.append(next) }
        }
        return chords.map(\.step)
    }

    /// Whether `four(from:using:)` could have made these steps from the chips.
    static func isFour(_ steps: [ProgressionStep], from chips: [Numeral]) -> Bool {
        let chords = steps.map { Numeral($0) }
        return chords.count == 4 && chords.first == .one && chords.map(\.step) == steps
            && chords.allSatisfy(chips.contains) && !zip(chords, chords.dropFirst()).contains { $0 == $1 }
    }

    /// Which chords hide (D2): none; every one when all hide; otherwise that many at random, never the first,
    /// so the player hears where the progression starts. A question that comes back keeps hidden as many of the
    /// places it hid as still hide (ADR 0404 D1).
    static func hidden(count: Int, hide: Hide, keeping before: [Int] = [],
                       using generator: inout some RandomNumberGenerator) -> [Int] {
        switch hide {
        case .listenOnly: return []
        case .all: return Array(0..<count)
        case .one, .two, .three:
            guard count > 1 else { return [] }
            let places = (1..<count).shuffled(using: &generator)
            let ranked = places.filter(before.contains) + places.filter { !before.contains($0) }
            return ranked.prefix(min(hide.rawValue, count - 1)).sorted()
        }
    }
}

/// Fill the gaps (ADR 0378 D2): a progression plays with chords hidden, and the player fills them in from
/// the chips. With none hidden it's listening only; with all hidden the player starts by finding home.
struct FillQuestion: Equatable, Codable, Sendable {
    let steps: [ProgressionStep]
    let tonic: Int
    let isMinor: Bool
    /// The catalog's id when it's a common progression, for its name ("Four-chord loop").
    let template: String?
    /// What the gaps are filled from.
    let chips: FillChords
    /// The hidden chords' places, rising; none when it's listening only.
    let hidden: [Int]

    var key: ProgressionKey { ProgressionKey(tonic: tonic, isMinor: isMinor) }

    var isListening: Bool { hidden.isEmpty }

    /// The chip that fills a place rightly: its chord, the seventh left out.
    func answer(at place: Int) -> Numeral? { steps.indices.contains(place) ? Numeral(steps[place]) : nil }

    /// Whether every gap is filled with its chord. Listening only has nothing to get right.
    func isRight(_ fills: [Int: Numeral]) -> Bool {
        !isListening && hidden.allSatisfy { fills[$0] == answer(at: $0) }
    }

    /// What asks, and what *Hear it* plays: the progression, a chord every 1.15 s.
    var sound: GuitarPhrase { QuizSound.progression(steps, in: key) }

    /// *Hear yours*: the progression with the player's chips in the gaps. A chip that's right plays the
    /// chord as written, seventh and all.
    func sound(of fills: [Int: Numeral]) -> GuitarPhrase {
        var played = steps
        for (place, chip) in fills where steps.indices.contains(place) && chip != answer(at: place) {
            played[place] = chip.step
        }
        return QuizSound.progression(played, in: key)
    }

    /// A progression, never the one just asked while there's another, in a key for it, with as many chords
    /// hidden as set.
    static func make(chords: FillChords, hide: Hide, previous: FillQuestion?,
                     using generator: inout some RandomNumberGenerator) -> FillQuestion {
        var made = pick(chords, &generator)
        for _ in 0..<400 where made.steps == previous?.steps { made = pick(chords, &generator) }
        let key = QuizProgressions.key(for: made.steps, using: &generator)
        return FillQuestion(steps: made.steps, tonic: key.tonic, isMinor: key.isMinor, template: made.template,
                            chips: chords,
                            hidden: QuizProgressions.hidden(count: made.steps.count, hide: hide, using: &generator))
    }

    private static func pick(_ chords: FillChords, _ generator: inout some RandomNumberGenerator)
        -> (steps: [ProgressionStep], template: String?) {
        if chords == .common, let common = QuizProgressions.common.randomElement(using: &generator) {
            return (common.steps, common.id)
        }
        return (QuizProgressions.four(from: chords.chips, using: &generator), nil)
    }
}

/// Which progression? (ADR 0378 D2): a progression plays, and which of four it is. The four are the common
/// progressions of its length, I–V–IV among those with three chords.
struct WhichQuestion: Equatable, Codable, Sendable {
    /// The four, in the order shown.
    let options: [[ProgressionStep]]
    /// The catalog's ids for them, in the same order: `nil` for I–V–IV, which isn't one.
    let templates: [String?]
    /// Which of them plays.
    let answer: Int
    let tonic: Int
    let isMinor: Bool

    var steps: [ProgressionStep] { options.indices.contains(answer) ? options[answer] : [] }

    var key: ProgressionKey { ProgressionKey(tonic: tonic, isMinor: isMinor) }

    func isRight(_ pick: Int) -> Bool { pick == answer }

    /// What asks, and what *Hear it* plays.
    var sound: GuitarPhrase { QuizSound.progression(steps, in: key) }

    /// *Hear yours*: the one picked, in the same key.
    func sound(ofPick pick: Int) -> GuitarPhrase? {
        options.indices.contains(pick) ? QuizSound.progression(options[pick], in: key) : nil
    }

    /// One of the eight, each as likely, among the others of its length in random order. The one just asked is as
    /// likely as any other, since it's the answer, as in Hear the gap. It's never in the key just heard: the same key
    /// again would say it's another progression.
    static func make(previous: WhichQuestion?, using generator: inout some RandomNumberGenerator) -> WhichQuestion {
        let all = QuizProgressions.common.map { (steps: $0.steps, template: Optional($0.id)) }
            + [(steps: QuizProgressions.oneFiveFour, template: nil)]
        let steps = all.randomElement(using: &generator)?.steps ?? QuizProgressions.oneFiveFour
        let options = all.filter { $0.steps.count == steps.count }.shuffled(using: &generator)
        let key = QuizProgressions.key(for: steps, besides: previous?.tonic, using: &generator)
        return WhichQuestion(options: options.map(\.steps), templates: options.map(\.template),
                             answer: options.firstIndex { $0.steps == steps } ?? 0,
                             tonic: key.tonic, isMinor: key.isMinor)
    }
}
