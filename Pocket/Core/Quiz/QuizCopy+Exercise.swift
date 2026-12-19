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
}
