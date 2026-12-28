import Foundation

/// The guides to the scale puzzles (ADR 0418).
extension QuizGuide {
    /// Its scales are heard as the puzzle plays them, over an organ that holds the root (D4).
    static let whichScale = QuizGuide(
        tips: [
            Tip(title: "Catch the third note",
                text: "It splits the seven in two. With a major 3rd it's Major, Lydian or Mixolydian. With a minor 3rd "
                    + "it's Natural Minor, Dorian, Phrygian or Locrian."),
            Tip(title: "Then wait for the odd one",
                // Not *in pink*: the Toolkit's colour is the player's theme's.
                text: "Each mode has a note a fret away from plain major or minor. They're in colour below. Phrygian "
                    + "and Locrian show theirs first, on the second note."),
            Tip(title: "Nothing stands out?",
                text: "Then it's plain Major or Natural Minor.")
        ],
        heading: "Hear all seven",
        why: [
            "The organ underneath holds the root. Every note is heard against it, so moving one by a fret changes the "
                + "mood of the whole scale.",
            "A mode is also a major scale started from another note. C major from D to D is D Dorian, and from G to G "
                + "it's G Mixolydian."
        ])

    static func makeTheMode(on neck: QuizNeck) -> QuizGuide {
        QuizGuide(
            tips: [
                Tip(title: "Learn the four changes",
                    text: "Each is one fret away from a scale you know.",
                    table: ScaleSet.toMake.scales.map { mode in
                        Row(name: mode.displayName, value: QuizCopy.howToMake(mode))
                    }),
                Tip(title: "Count up from the square",
                    text: "The square is the root, so it's 1. Follow the scale up to the number that changes."),
                Tip(title: "Two are next to the root",
                    text: "The 2nd is the first note after a root, and the 7th is the last one before it."),
                Tip(title: "Any place will do",
                    text: hasTheOddStep(neck)
                        ? "The note is in the shape two or three times, and any of them is right."
                        : "The note can be in the shape twice, and either one is right.")
            ],
            heading: "See the note move",
            why: ["The root stays the same, so moving one note is enough to change how all the others sound."])
    }

    /// The rest of why, about the mode the guide shows: "A Dorian has the same notes as G major. Make A the home note
    /// instead of G, and it's Dorian."
    static func sameNotes(as question: MakeTheModeQuestion, preference: NoteSpelling) -> String {
        let mode = question.mode.displayName
        let root = ScaleSpelling.rootName(question.root, for: question.mode, preference: preference)
        let major = ProgressionKey(tonic: question.root + question.mode.relativeMajorSemitones)
            .tonicName(preference: preference)
        return "\(root) \(mode) has the same notes as \(major) major. Make \(root) the home note instead of \(major), "
            + "and it's \(mode)."
    }

    static func finishTheScale(on neck: QuizNeck) -> QuizGuide {
        let twins = Tip(title: "Check the other E string",
                        text: "The low E and high E strings always have the same frets. What's missing from one is "
                            + "often still on the other.")
        return QuizGuide(
            tips: (hasTheOddStep(neck) ? [twins] : []) + [
                Tip(title: "Count what's on each string",
                    text: "A pentatonic shape has two notes on every string. Major and natural minor have two or "
                        + "three."),
                Tip(title: "Follow the steps",
                    text: "Climb from the square and count the frets between notes. A jump that's too big has a note "
                        + "missing.")
            ],
            heading: "See a whole shape",
            why: [
                "A scale is a pattern of steps from its root, so a shape stays the same in every key. Only the fret it "
                    + "starts from changes.",
                "A pentatonic leaves two notes out. Major loses its 4th and 7th, and natural minor its 2nd and ♭6th. "
                    + "That takes away every pair that's one fret apart."
            ])
    }
}
