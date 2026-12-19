import Foundation

/// The eight quizzes (ADR 0378 D2), in the order the list shows them, in three groups. A quiz asks what the
/// player knows and never how they play (D1): the answer is a tap, and then the app shows which is right.
///
/// The raw values are what a missed question is kept under (D5), so they never change.
enum Quiz: String, CaseIterable, Codable, Sendable {
    case nameTheNote, twoNotes, triads
    case hearTheGap, chordTones, chordTonesByEar
    case fillTheGaps, whichProgression

    /// The list's three groups (D3).
    enum Group: String, CaseIterable, Sendable {
        case fretboard, intervals, progressions
    }

    var group: Group {
        switch self {
        case .nameTheNote, .twoNotes, .triads: .fretboard
        case .hearTheGap, .chordTones, .chordTonesByEar: .intervals
        case .fillTheGaps, .whichProgression: .progressions
        }
    }

    /// Name the note is free for good, and the other seven are the plan (D9).
    var isFree: Bool { self == .nameTheNote }

    /// Whether a question plays as it's asked, because the sound is the question: the two ear quizzes and
    /// the two progression quizzes. The rest play when the answer shows, or when the player asks.
    var playsWhenAsked: Bool {
        switch self {
        case .hearTheGap, .chordTonesByEar, .fillTheGaps, .whichProgression: true
        case .nameTheNote, .twoNotes, .triads, .chordTones: false
        }
    }
}
