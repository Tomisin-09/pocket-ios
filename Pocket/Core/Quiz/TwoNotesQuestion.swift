import Foundation

/// Two notes (ADR 0378 D2): two notes on two strings, the root a square, the other strings crossed out and
/// seven frets showing. It asks one of three things: which interval the two make; where an interval of the
/// root goes on a given string; or where a note moves along its string to become another interval.
struct TwoNotesQuestion: Equatable, Codable, Sendable {
    enum Ask: String, Codable, Sendable {
        /// *Which interval?*, from four.
        case whichInterval
        /// *Put its 5th on the A string*: tap the fret. It asks for the same note too, an interval of 0, where
        /// its chip is on (ADR 0404 D4).
        case put
        /// *Move its 4th to the 5th*: the 4th shows; tap where the 5th is on the same string.
        case move
    }

    let ask: Ask
    let root: NeckSpot
    /// Semitones above the root, 1 to 12; 0 only when *put* asks for the same note.
    let interval: Int
    /// *Move*: the interval the note starts as.
    let from: Int?
    /// Where the answer is.
    let target: NeckSpot
    /// *Which interval?*: four, rising. Empty otherwise.
    let choices: [Int]
    /// The neck it was asked on: a bass player's has four strings (D12).
    var instrument: Instrument = .guitar

    var neck: QuizNeck { .of(instrument) }

    /// The farthest the other note sits from the root's fret, so the two fit one hand.
    static let reach = 5
    /// How many frets show.
    static let fretsShown = 7

    /// The string a tap answers on.
    var answerString: Int { target.string }

    /// *Move*: where the note starts, on the answer string.
    var start: NeckSpot? {
        from.map { NeckSpot(string: target.string, fret: target.fret - interval + $0) }
    }

    /// The other note as the question shows it: the interval's for *Which interval?*, where it starts for
    /// *Move*, none for *Put*.
    var shown: NeckSpot? {
        switch ask {
        case .whichInterval: target
        case .move: start
        case .put: nil
        }
    }

    /// The strings in play; the rest are crossed out.
    var liveStrings: [Int] { [root.string, target.string] }

    /// The first of the seven frets shown (`window(around:)`).
    var firstFret: Int { Self.window(around: [root.fret, target.fret] + (start.map { [$0.fret] } ?? [])) }

    /// Whether the two strings lie either side of the G and B, so the shape shifts a fret there (D4).
    /// A bass has no such step.
    var crossesTheGBStep: Bool { neck.crossesTheOddStep(root.string, target.string) }

    /// *Which interval?*: whether `pick` is the interval the two make.
    func isRight(_ pick: Int) -> Bool { ask == .whichInterval && pick == interval }

    /// Whether a tap answers: on the answer string and, for *Move*, not where the note started. Any other
    /// tap just plays its note.
    func answers(_ tap: NeckSpot) -> Bool {
        ask != .whichInterval && tap.string == answerString && tap != start
    }

    /// The fret a finger anywhere on the neck means (ADR 0404 D2): the one level with it on the answer string. `nil`
    /// where that can't be the answer, and on the root, which is there to be heard: a tap plays what it's on.
    func meant(by touched: NeckSpot) -> NeckSpot? {
        let meant = NeckSpot(string: answerString, fret: touched.fret)
        return touched != root && answers(meant) ? meant : nil
    }

    /// Whether a tap that answers is the target.
    func isRight(tapped tap: NeckSpot) -> Bool { answers(tap) && tap.fret == target.fret }

    /// What a tapped note is to the root, in semitones, negative below it: a wrong tap is labelled with
    /// what it actually was (D4).
    func interval(of tap: NeckSpot) -> Int? {
        guard let note = neck.midi(tap), let rootNote = neck.midi(root) else { return nil }
        return note - rootNote
    }

    /// What *Hear it* plays: the root, then the other note, then the two together.
    var sound: GuitarPhrase { QuizSound.twoNotes(neck.played(root), neck.played(target)) }

    /// *Hear yours* for *Which interval?*: the root and the interval picked, on the answer string where it
    /// fits, otherwise on the string nearest it.
    func sound(ofPick pick: Int) -> GuitarPhrase? {
        guard let rootNote = neck.midi(root),
              let spot = neck.spot(of: rootNote + pick, on: target.string)
                ?? neck.spot(of: rootNote + pick, beside: root) else { return nil }
        return QuizSound.twoNotes(neck.played(root), neck.played(spot))
    }

    /// *Hear yours* for a tap.
    func sound(ofTap tap: NeckSpot) -> GuitarPhrase { QuizSound.twoNotes(neck.played(root), neck.played(tap)) }

    /// The first of seven frets that show every note: the nut when they all sit at or below the 6th,
    /// otherwise the notes as near the middle as the neck allows, so the 12th is the last fret shown.
    static func window(around frets: [Int]) -> Int {
        guard let low = frets.min(), let high = frets.max(), high > fretsShown - 1 else { return 0 }
        let room = fretsShown - 1
        return min(max(low - (room - (high - low)) / 2, high - room, 0), room, low)
    }

    /// Whether `other` asks the same as this: the choices aside, which are drawn at random.
    func asksTheSame(as other: TwoNotesQuestion) -> Bool {
        (ask, root, interval, from, target, instrument)
            == (other.ask, other.root, other.interval, other.from, other.target, other.instrument)
    }
}
