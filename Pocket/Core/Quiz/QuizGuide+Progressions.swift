import Foundation

/// The guides to the progression puzzles (ADR 0418).
extension QuizGuide {
    static func numbersInAKey(on neck: QuizNeck) -> QuizGuide {
        QuizGuide(
            tips: [
                Tip(title: "Count up the major scale",
                    text: "The key's own note is 1. Climb its major scale to the number, and you're on the chord's "
                        + "root. In G that's G, A, B, C, so the IV is C."),
                Tip(title: "Use the neck",
                    text: "From the key note on the \(lowest(on: neck)) or A string, the IV is on the next string at "
                        + "the same fret. The V is two frets up from there."),
                Tip(title: "Capitals are major",
                    text: "I, IV and V are major. ii, iii and vi are minor.")
            ],
            heading: "See and hear a key",
            why: [
                "Build a chord on each note of a major scale, using only that scale's notes. Three come out major and "
                    + "three minor, the same three in every key. The seventh is diminished, and this puzzle leaves it "
                    + "out.",
                "That's why numbers are useful: a progression written in numbers can be played in any key."
            ])
    }

    static let fillTheGaps = QuizGuide(
        tips: [
            Tip(title: "Find home first",
                text: "Home is the chord that sounds finished: I, or i in a minor key."),
            Tip(title: "Follow the lowest note",
                text: "Hum the bottom of each chord. It's always the root here, so how far it moves tells you which "
                    + "number is next."),
            Tip(title: "Major or minor?",
                text: "In a major key, I, IV, V and ♭VII are major, and ii, iii and vi are minor. In a minor key, only "
                    + "i is minor here."),
            Tip(title: "Try one and listen",
                text: "A chord plays as you put it in. You can change it until you tap Check.")
        ],
        heading: "Hear the common moves",
        why: [
            "V has the note one fret below home in it, and it pulls you back. IV has home itself in it, so it comes "
                + "back more gently.",
            "I and vi share two of their three notes, so that move is a small one."
        ])

    static let whichProgression = QuizGuide(
        tips: [
            Tip(title: "Start with the first chord",
                text: "If it's minor, it's ii7–V7–Imaj7, vi–IV–I–V, or the one that walks down. Otherwise it starts on "
                    + "I."),
            Tip(title: "Then the second",
                text: "If it starts on I, the second chord settles it. No two of the four answers go to the same one."),
            Tip(title: "Tap a box to hear one chord",
                text: "Before you answer, each box plays its own chord as often as you like.")
        ],
        heading: "Hear all eight",
        why: [
            "The numbers say how far each chord is from home, so a progression sounds like itself in any key. That's "
                + "why the puzzle moves to a new key every time.",
            "These are all in C, except the one that starts on i, which is in A minor."
        ])
}
