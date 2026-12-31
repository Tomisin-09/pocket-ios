import Foundation

/// The words around a saved round of puzzles (ADR 0380): saving it, the New puzzles form, its run screen and
/// *Edit puzzles*.
extension QuizCopy {
    /// The Puzzles list's toolbar button, and the one under *Another round* at a round's end (D2).
    static let saveAsExercise = "Save as exercise"

    // MARK: New puzzles (D2)

    /// Under the name, which opens on the suggestion.
    static let nameFooter = "Suggested from its puzzles. Change it now, or later in Exercise details."
    /// The row under the puzzles that opens them to tick.
    static let changePuzzles = "Change puzzles"
    /// In place of the puzzles when none is ticked: there would be nothing to ask.
    static let noneTicked = "Tick a puzzle to save it."
    /// Over the puzzles where a saved round's are chosen.
    static let tickForExercise = "Tick the puzzles this exercise asks."
    /// Under Works on, which isn't chosen: it comes from the puzzles (D3).
    static let worksOnFromPuzzles = "From its puzzles, so it changes when they do."

    // MARK: The saved exercise (D5)

    /// Over its puzzles: "Each round · 15 questions, mixed".
    static func eachRound(_ content: QuizExerciseContent) -> String { "Each round · " + round(content) }

    /// What a saved round asks, as its rows say it.
    static func round(_ content: QuizExerciseContent) -> String {
        round(quizzes: content.quizzes.count, length: content.length, isTimed: content.isTimed)
    }

    static let worksOn = "Works on"

    // MARK: Edit puzzles (D3)

    /// Under a saved round's puzzles on its run screen, and the sheet it opens.
    static let editPuzzles = "Edit puzzles"
    /// Under the sheet's length: the name doesn't follow the ticks, and is changed where every exercise's is.
    static func nameStays(_ name: String) -> String { "Its name stays \(name). Rename it in Exercise details." }
    /// In place of its puzzles where a newer Red Moon saved puzzles this one doesn't have, so it can't ask them.
    static let newerVersionTitle = "Made in a newer version of Red Moon"
    static let newerVersionDetail = "This version can't read its puzzles. Update Red Moon to play it. "
        + "Nothing here will touch it."

    // MARK: A shared round (D5)

    /// What a shared round asks, on the preview before it lands: up to three puzzles by name, and more by how
    /// many, so a mixed round of them all is one short row rather than a paragraph.
    static func sharedPuzzles(_ quizzes: [Quiz]) -> String {
        quizzes.count > 3 ? "\(quizzes.count) puzzles" : list(quizzes.map { name($0) })
    }
}
