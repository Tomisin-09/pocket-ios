import Foundation

/// The guides to the puzzles on the neck (ADR 0418).
extension QuizGuide {
    // MARK: - Name the note

    static func nameTheNote(on neck: QuizNeck) -> QuizGuide {
        let low = lowest(on: neck)
        return QuizGuide(
            tips: [
                Tip(title: "Learn the dots first",
                    text: "Frets 3, 5, 7 and 9 on the \(low) string are "
                        + "\(dots(neck.strings.upperBound - 1, on: neck)). On the A string they're "
                        + "\(dots(neck.strings.upperBound - 2, on: neck))."),
                Tip(title: "Jump by octaves",
                    text: "From the \(low) or A string, go two strings over and two frets up. It's the same note, an "
                        + "octave higher."),
                Tip(title: "Two pairs are neighbours",
                    text: "B and C are one fret apart, and so are E and F. Every other natural has a sharp or flat "
                        + "between it and the next.")
            ],
            heading: "See a note everywhere",
            why: [
                "There are twelve notes, and each fret is one semitone, the step from one to the next. So at fret 12 "
                    + "every string is back at the note it started on, an octave up.",
                "Seven have a letter to themselves. The five between them have two names each, so C♯ and D♭ are the "
                    + "same fret."
            ])
    }

    /// A string's dots, 3 to 9, by their sharps: "G, A, B and C♯".
    private static func dots(_ string: Int, on neck: QuizNeck) -> String {
        QuizCopy.list([3, 5, 7, 9].map { fret in
            NoteSpelling.sharps.name(pitchClass: (neck.midi(NeckSpot(string: string, fret: fret)) ?? 0) % 12)
        })
    }

    // MARK: - Find the note

    static func findTheNote(on neck: QuizNeck) -> QuizGuide {
        let low = lowest(on: neck), hasOddStep = hasTheOddStep(neck)
        let twins = Tip(title: "The two E strings match",
                        text: "Whatever fret a note is at on the low E, it's at that fret on the high E too.")
        return QuizGuide(
            tips: [
                Tip(title: "Start from a place you know",
                    text: "On any string, learn the open note and the dots at 3, 5, 7, 9 and 12. Every other fret is "
                        + "one away from one of those."),
                Tip(title: "Skip a string for the octave",
                    text: "From the \(low) or A, the same note is two strings over and two frets up."
                        + (hasOddStep ? " From the D or G it's three frets up." : ""))
            ] + (hasOddStep ? [twins] : []),
            heading: "See the jumps",
            why: [
                "An octave is twelve frets. Skip a string and you've covered ten of them, so two more get you there."
                    + (hasOddStep ? " Cross from G to B on the way and it's only nine, so it takes three." : "")
            ])
    }

    // MARK: - Two notes

    static func twoNotes(on neck: QuizNeck) -> QuizGuide {
        let low = lowest(on: neck), hasOddStep = hasTheOddStep(neck)
        let step = Tip(title: "Watch the G and B strings",
                       text: "Cross from G to B and every shape is one fret further up.")
        return QuizGuide(
            tips: [
                Tip(title: "Start from two shapes",
                    text: "On the next string up, a 4th is at the same fret and a 5th is two frets up. Count the "
                        + "others from those."),
                Tip(title: "Skip a string for 6ths and wider",
                    text: "From the \(low) or A, go two strings over.",
                    table: twoStringsOver(on: neck),
                    more: "That puts 6ths under one hand"
                        + (hasOddStep ? ", so they're usually played together with a string between them." : "."))
            ] + (hasOddStep ? [step] : []) + [
                Tip(title: "Moving a note?",
                    text: "Count the difference. A 4th to a 5th is two frets up the same string.")
            ],
            heading: "See every interval",
            why: hasOddStep
                ? ["An interval is a number of frets, so between the same two strings its shape is the same wherever "
                    + "you start.",
                   "Most strings are 5 frets apart, which is a 4th. G and B are 4 apart, a major 3rd. That's where the "
                    + "extra fret comes from."]
                : ["An interval is a number of frets, so its shape is the same wherever you start.",
                   "The strings are all 5 frets apart, which is a 4th, so a shape works from any of them."])
    }

    /// Where the wide intervals are, two strings over from the lowest: "Octave", "2 frets up", down to the minor 6th.
    private static func twoStringsOver(on neck: QuizNeck) -> [Row] {
        let string = neck.strings.upperBound - 1
        let over = neck.openMidi[string - 2] - neck.openMidi[string]
        return stride(from: 12, through: 8, by: -1).map { interval in
            Row(name: QuizCopy.capitalised(QuizCopy.interval(interval)), value: QuizCopy.moved(interval - over))
        }
    }

    // MARK: - Triads

    static func triads(on neck: QuizNeck) -> QuizGuide {
        let shapes = TriadStrings.on(neck).count > 1
            ? Tip(title: "Learn one set of strings first",
                  text: "Each inversion has its own shape there, and it keeps that shape in every key.")
            : Tip(title: "Learn the three shapes",
                  text: "Each inversion has its own, and it keeps that shape in every key.")
        return QuizGuide(
            tips: [
                Tip(title: "Find the root",
                    text: "It's the note the chord is named after. At the bottom, it's root position. On top, it's 1st "
                        + "inversion. In the middle, it's 2nd inversion."),
                Tip(title: "Or name the lowest note",
                    text: "The root at the bottom is root position, the 3rd is 1st inversion and the 5th is 2nd "
                        + "inversion."),
                Tip(title: "Finding one?",
                    text: "Put the root on the string its inversion has it on. The other two notes are within three "
                        + "frets of it."),
                shapes
            ],
            heading: "See all three",
            why: [
                "A triad is three notes: a root, a 3rd and a 5th. Change which one is at the bottom and it's still the "
                    + "same chord, so it keeps its name.",
                "The 3rd makes it major or minor. It's one fret lower in a minor triad, and the other two stay where "
                    + "they are."
            ])
    }

    // MARK: - Stay in position

    /// The same on a guitar and a bass: it's about three neighbouring strings, whichever they are.
    static let stayInPosition = QuizGuide(
        tips: [
            Tip(title: "Go up in order",
                text: "Find one note of the chord. The next string up has the next one: root, 3rd, 5th, then the root "
                    + "again."),
            Tip(title: "Keep what they share",
                text: "The I shares one note with the IV and one with the V, and two with the vi. Look there first."),
            Tip(title: "Look close by",
                text: "The last chord stays on the neck as outlines. On each string, the next note is usually there or "
                    + "within two frets."),
            Tip(title: "A right note, but no mark?",
                text: "It's in the chord, but not in a shape you can finish here. Look for the chord's other notes.")
        ],
        heading: "See how little moves",
        why: [
            "On three strings a chord has three shapes, one for each inversion, one after another up the neck. So "
                + "wherever your hand is, one of them is close.",
            "It sounds smoother too: notes two chords share can often stay where they are, and the others usually have "
                + "only a fret or two to go."
        ])
}
