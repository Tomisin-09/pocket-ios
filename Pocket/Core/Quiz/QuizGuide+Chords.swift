import Foundation

/// The guides to the puzzles about intervals and chords (ADR 0418). They're the same for every player: the chords are a
/// guitar's shapes, as the puzzles' are.
extension QuizGuide {
    static let hearTheGap = QuizGuide(
        tips: [
            Tip(title: "Listen for the feel first",
                text: "An octave, a 5th and a 4th sound open. 3rds and 6ths sound sweet. 2nds, 7ths and the tritone "
                    + "clash."),
            Tip(title: "Then count up to it",
                text: "Call the lower note 1 and sing up the major scale until you reach the top one. Where you land "
                    + "is the interval: on 5, it's a 5th.",
                more: "Just under 2, 3, 6 or 7 is the minor one. Between 4 and 5 is the tritone.",
                hear: "Hear the scale, 1 to 8"),
            Tip(title: "Going down?",
                text: "Hum the two notes in the other order, then count up as before.")
        ],
        heading: "Hear all twelve",
        why: [
            "An interval is the distance in pitch between two notes. Each fret is one semitone, and twelve make an "
                + "octave.",
            "Major and minor are one fret apart: a major 3rd is 4 frets, and a minor 3rd is 3.",
            "Turn an interval over and the two add up to an octave. From C up to E is a major 3rd, and from that E up "
                + "to the next C is a minor 6th: 4 and 8 make 12."
        ])

    static let chordTones = QuizGuide(
        tips: [
            Tip(title: "Find the root",
                text: "The chord's name tells you the note. In every shape this puzzle uses, it's the lowest one."),
            Tip(title: "Count from the nearest root",
                text: "On the next string up, the 3rd is one fret back, the ♭3rd is two back and the 5th is two up. On "
                    + "the B string, each is one fret further up."),
            Tip(title: "7ths sit just below a root",
                text: "The 7th is one fret under it, and the ♭7th is two.")
        ],
        heading: "See them in a chord",
        why: [
            "Build a chord by taking every other note of its scale: 1, 3, 5, then 7. Lower the 3rd a fret and it turns "
                + "minor. A sus chord swaps the 3rd for the 2nd or the 4th.",
            "A chord has three or four different notes and a guitar has six strings, so most shapes play some of "
                + "them twice, usually the root or the 5th."
        ])

    static let chordTonesByEar = QuizGuide(
        tips: [
            Tip(title: "Sing the root",
                text: "Hum the chord's lowest note, then the one that follows it. If they're the same note, even an "
                    + "octave apart, it's the root."),
            Tip(title: "Climb the chord",
                text: "Not the root? Sing up from it, root, 3rd, 5th, until you reach the note you heard."),
            Tip(title: "Ask what it's doing",
                text: "The 3rd makes the chord major or minor. The 5th sits still. A 7th wants to move.")
        ],
        heading: "Hear each one",
        why: [
            "Each one is an interval above the root, so this is Hear the gap with a chord underneath. A 3rd or a 7th "
                + "feels the same in every key."
        ])

    static let whichChord = QuizGuide(
        tips: [
            Tip(title: "Major or minor first",
                text: "Listen to the 3rd. Major sounds bright. Minor sounds darker."),
            Tip(title: "Then listen for a 7th",
                text: "Plain major and minor sound finished. A 7th adds a fourth note, so the chord is fuller and less "
                    + "settled."),
            Tip(title: "Neither bright nor dark?",
                text: "Then it's a sus chord. It has no 3rd to tell you.")
        ],
        heading: "Hear all seven",
        why: [
            "They all share the same root and 5th. The 3rd makes a chord major or minor, and a sus chord has the 2nd "
                + "or the 4th in its place.",
            "Add the ♭7th and you get 7 or m7. The 7th, one fret higher, gives you maj7."
        ])
}
