import Foundation

/// The eleven puzzles (ADR 0378 D2, ADR 0379 D4–D6), in the order the list shows them, in three groups. A
/// puzzle asks what the player knows and never how they play (D1): the answer is a tap, and then the app shows
/// which is right.
///
/// The raw values are what a missed question is kept under (D5), so they never change.
enum Quiz: String, CaseIterable, Codable, Sendable {
    case nameTheNote, findTheNote, twoNotes, triads
    case hearTheGap, chordTones, chordTonesByEar, whichChord
    case numbersInAKey, fillTheGaps, whichProgression

    /// The list's three groups (D3).
    enum Group: String, CaseIterable, Sendable {
        case fretboard, intervals, progressions
    }

    var group: Group {
        switch self {
        case .nameTheNote, .findTheNote, .twoNotes, .triads: .fretboard
        case .hearTheGap, .chordTones, .chordTonesByEar, .whichChord: .intervals
        case .numbersInAKey, .fillTheGaps, .whichProgression: .progressions
        }
    }

    /// Name the note is free for good, and the other ten are the plan (D9).
    var isFree: Bool { self == .nameTheNote }

    /// Whether a question plays as it's asked, because the sound is the question: the three ear puzzles and
    /// the two progression puzzles. The rest play when the answer shows, or when the player asks.
    var playsWhenAsked: Bool {
        switch self {
        case .hearTheGap, .chordTonesByEar, .whichChord, .fillTheGaps, .whichProgression: true
        case .nameTheNote, .findTheNote, .twoNotes, .triads, .chordTones, .numbersInAKey: false
        }
    }
}
