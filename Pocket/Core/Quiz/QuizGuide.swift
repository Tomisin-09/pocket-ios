import Foundation

/// A puzzle's guide (ADR 0418): how to work its answer out, then something to see or hear, then why it works. These are
/// its words. What it shows and plays comes from the puzzle's own shapes and sounds (`QuizGuideShapes`), so the two
/// can't disagree.
///
/// Every fact in them holds for each question the puzzle can ask, on a guitar and on a bass (`QuizGuideFactsTests`). A
/// bass's guide leaves out what only a guitar has: the odd step between the G and B strings, and the other E (D6).
struct QuizGuide: Equatable, Sendable {
    /// A way to work an answer out.
    struct Tip: Equatable, Sendable {
        let title: String
        let text: String
        /// Under the text, in two columns: where each interval is, or what each mode changes.
        var table: [Row] = []
        /// After those, a paragraph of its own.
        var more: String?
        /// What the tip's button says, where it has something to play.
        var hear: String?
    }

    struct Row: Equatable, Sendable {
        let name: String
        let value: String
    }

    let tips: [Tip]
    /// Over what the guide shows and plays: "See every interval".
    let heading: String
    /// Why it works, a paragraph each.
    let why: [String]

    // swiftlint:disable:next cyclomatic_complexity
    static func of(_ quiz: Quiz, on instrument: Instrument = .guitar) -> QuizGuide {
        let neck = QuizNeck.of(instrument)
        switch quiz {
        case .nameTheNote: return nameTheNote(on: neck)
        case .findTheNote: return findTheNote(on: neck)
        case .twoNotes: return twoNotes(on: neck)
        case .triads: return triads(on: neck)
        case .stayInPosition: return stayInPosition
        case .hearTheGap: return hearTheGap
        case .chordTones: return chordTones
        case .chordTonesByEar: return chordTonesByEar
        case .whichChord: return whichChord
        case .whichScale: return whichScale
        case .makeTheMode: return makeTheMode(on: neck)
        case .finishTheScale: return finishTheScale(on: neck)
        case .chordsInTheScale: return chordsInTheScale
        case .numbersInAKey: return numbersInAKey(on: neck)
        case .fillTheGaps: return fillTheGaps
        case .whichProgression: return whichProgression
        }
    }

    /// The lowest string as a sentence names it: "low E" on a guitar, which has two of them, and "E" on a bass.
    static func lowest(on neck: QuizNeck) -> String { QuizCopy.string(neck.strings.upperBound - 1, on: neck) }

    /// Whether one pair of its neighbouring strings isn't a 4th apart, as a guitar's G and B aren't.
    static func hasTheOddStep(_ neck: QuizNeck) -> Bool {
        neck.crossesTheOddStep(neck.strings.lowerBound, neck.strings.upperBound - 1)
    }
}
