import SwiftUI

/// **Hand this drill over** (ADR 0209 S1) — the share control on the exercise detail sheet, and the
/// payload it builds. Split into its own file to keep `ExerciseDetailSheet.swift` under the 400-line
/// cap, the same reason `RoutineDetailView+Share.swift` exists.
///
/// This is the sending half of ADR 0209, and it ships first for ADR 0188 S1's reason: it writes a
/// file and reads none, so nothing here can damage a library, and the file it produces is the
/// fixture the receiving door is built against.
///
/// **Why this sheet.** It is the drill's read-only reference surface (ADR 0077) — the place you go to
/// see what an exercise *is*. A drill is handed over deliberately, usually after looking at it, which
/// is the same argument ADR 0188 made for putting the routine's share on its detail screen rather
/// than in the library's hold menu. That menu is where the bulk verbs live (details, duplicate,
/// favourite, delete), and a share buried among them is a share nobody finds at the moment they want
/// it.
extension ExerciseDetailSheet {

    /// The share control.
    ///
    /// There while nothing on the sheet is waiting for Done, as the routine's is while it isn't being
    /// edited: handed over mid-edit, either could hold something the sender then cancelled (ADR 0400 D2).
    @ToolbarContentBuilder
    var shareToolbarItem: some ToolbarContent {
        // Leading, so the bar's title can centre between it and Done (ADR 0339 D1).
        ToolbarItem(placement: .topBarLeading) {
            ExerciseSendControl(file: handover, name: sharedName, tooBig: $tooBigForALink)
        }
    }

    /// The name as the sheet shows it (ADR 0339 D3): the field, or the stored name while the field is empty, which is
    /// what Done would keep.
    var sharedName: String { ExerciseRename.onScreen(typed: name, stored: exercise.name) }

    /// The file, built from the drill as it stands **on screen**.
    ///
    /// The name and the description are `@State` until Done (see `ExerciseDetailSheet.notes`). While this can be tapped
    /// they're what's stored, since the control goes as soon as they differ. Read from the sheet all the same (ADR 0209
    /// D3, 0339 D3): a payload built from the model alone would be the one to go wrong, silently, if that ever changed.
    ///
    /// Rebuilt on every pass of the view's body, which is why `SharedPracticeFile` holds the payload
    /// rather than encoded bytes: this maps one drill and stops. The JSON is written once, later,
    /// only if the player actually picks a destination.
    var handover: SharedPracticeFile { .exercise(exercise, name: sharedName, notes: notes) }
}
