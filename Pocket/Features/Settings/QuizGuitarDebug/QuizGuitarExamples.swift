#if DEBUG
import Foundation

/// What the quiz guitar's Debug screen offers to play (ADR 0378 D11, slice 1) beyond what can be dialled
/// in: progressions, and the quizzes' own phrasings with the mockup's timings. The phrasings are the
/// quizzes' (`QuizSound`), so what's heard here is what a quiz plays.
enum QuizGuitarExamples {

    struct Progression: Identifiable {
        let id: String
        let chords: [LoopChord]
    }

    static let progressions = [
        Progression(id: "I–V–vi–IV in G",
                    chords: [LoopChord(letter: 4), LoopChord(letter: 1), LoopChord(letter: 2, quality: .minor),
                             LoopChord(letter: 0)]),
        Progression(id: "I–IV–V in A", chords: [LoopChord(letter: 5), LoopChord(letter: 1), LoopChord(letter: 2)]),
        Progression(id: "ii–V–I in C",
                    chords: [LoopChord(letter: 1, quality: .min7), LoopChord(letter: 4, quality: .dom7),
                             LoopChord(letter: 0, quality: .maj7)]),
        Progression(id: "i–VI–III–VII in A minor",
                    chords: [LoopChord(letter: 5, quality: .minor), LoopChord(letter: 3), LoopChord(letter: 0),
                             LoopChord(letter: 4)])
    ]

    struct Phrasing: Identifiable {
        let id: String
        let detail: String
        let phrase: GuitarPhrase
    }

    /// C3 on the A string and G3 on the D string.
    private static let fifth = (NeckSpot(string: 4, fret: 3), NeckSpot(string: 3, fret: 5))
    /// C major in root position on the top three strings: C4, E4 and G4.
    private static let triad = [NeckSpot(string: 2, fret: 5), NeckSpot(string: 1, fret: 5),
                                NeckSpot(string: 0, fret: 3)]
    /// Open C major, high e first: x32010.
    private static let openC: [Int?] = [0, 1, 0, 2, 3, nil]

    static let phrasings = [
        Phrasing(id: "Two notes", detail: "C3, then G3, then the two together",
                 phrase: QuizSound.twoNotes(fifth.0, fifth.1)),
        Phrasing(id: "Triads", detail: "C, E and G one at a time, then together",
                 phrase: QuizSound.arpeggioThenChord(triad)),
        Phrasing(id: "Chord tones by ear", detail: "Open C, then its 3rd, E3 on the D string",
                 phrase: QuizSound.chordThenNote(openC, NeckSpot(string: 3, fret: 2)))
    ]
}
#endif
