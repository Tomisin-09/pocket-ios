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
                Tip(title: "From Major, add them up",
                    text: "Each takes the changes of the one before it, and adds one more.",
                    table: QuizGuideShapes.addingUpFromMajor.enumerated().map { place, mode in
                        let last = place == 0 ? nil : QuizGuideShapes.addingUpFromMajor[place - 1]
                        return Row(name: mode.displayName, value: QuizCopy.addedFromMajor(mode, after: last))
                    },
                    more: "Lydian goes the other way. Only its 4th moves, and it goes up."),
                Tip(title: "Count up from the square",
                    text: "The square is the root, so it's 1. Follow the scale up to the number that changes. The 2nd "
                        + "is the first note after a root, and the 7th is the last one before it."),
                Tip(title: "Any place will do",
                    text: hasTheOddStep(neck)
                        ? "The note is in the shape two or three times, and any of them is right."
                        : "The note can be in the shape twice, and either one is right.")
            ],
            heading: "See what moves",
            why: ["The root stays the same, so moving even one note changes how all the others sound."])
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
                    text: "A pentatonic shape has two notes on every string. The others have two or three."),
                Tip(title: "With a mode, start with its own note",
                    text: "It's always one of the three: the \(ownNotes). It's what tells the mode from plain major or "
                        + "minor."),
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

    /// The same on a guitar and a bass: a chord is in a scale the same way on both (ADR 0436 D6).
    static let chordsInTheScale = QuizGuide(
        tips: [
            Tip(title: "Take every other note",
                text: "Start on the chord's own number and skip one each time.",
                table: NumberSet.allSix.numerals.map { numeral in
                    Row(name: QuizCopy.numeral(numeral), value: QuizCopy.everyOther(numeral))
                }),
            Tip(title: "Finding one?",
                text: "The square is 1. Count up the scale from it to the chord's number. If you run out of strings, "
                    + "count down instead. The other two notes are on the other two strings, one on each."),
            Tip(title: "A right note, but no mark?",
                text: "The chord has that note on another of the three strings. Try it there."),
            Tip(title: "Naming one?",
                text: "Look at the squares. If one's ringed, the chord is the I, the IV or the vi. If none is, it's "
                    + "the ii, the iii or the V."),
            Tip(title: "Filling in the scale?",
                text: "Every string has two or three notes of it, one or two frets apart. The chord has one of them, "
                    + "so there's one or two left on each.")
        ],
        heading: "See all six",
        why: [
            "A key's own chords use nothing but its scale. That's what lets you land on a note of the chord as the "
                + "chords change, without leaving the shape.",
            "The scale's steps aren't all the same size, so three of its chords come out major, the I, IV and V, and "
                + "three minor, the ii, iii and vi. The seventh is diminished, and this puzzle leaves it out."
        ])

    /// "6th in Dorian, the ♭2nd in Phrygian, the ♯4th in Lydian and the ♭7th in Mixolydian".
    private static var ownNotes: String {
        String(QuizCopy.list(ScaleSet.toMake.scales.map { mode in
            let own = FinishTheScaleQuestion.own(mode).map { QuizCopy.spoken(mark: $0.mark) }
            return "the \(QuizCopy.list(own)) in \(mode.displayName)"
        }).dropFirst("the ".count))
    }
}
