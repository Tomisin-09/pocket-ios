import Foundation

/// **The Name row on an exercise's details sheet** (ADR 0339 D2): what the drill is called while the
/// sheet is open, and what Done keeps.
///
/// The field is held on the sheet and written on Done, as the description is (ADR 0077), so a quick
/// open-and-close never writes. Two rules, and nothing else:
///
/// - **An empty field keeps the old name.** A drill is always called something: the library sorts by
///   name, a routine block reads it, and the share sheet titles the file with it. Clearing the field to
///   type a new name is ordinary; leaving it empty is taken as not having renamed it.
/// - **Spaces at the ends don't count.** *"Spider Walk "* is *Spider Walk*, as Create already trims it
///   (`ConfigureExerciseForm.trimmedName`).
///
/// Names don't have to be unique: two drills could already share one through Duplicate, and a rename
/// adds no rule a new drill doesn't have. Pure and SwiftUI-free, so the rules are unit-tested.
enum ExerciseRename {
    /// The name the drill goes by while the sheet is open: the field, trimmed, or the stored name while
    /// the field is empty. The share control titles the file with this, so a drill handed over mid-rename
    /// carries the name on screen (ADR 0209 D3's rule for the description).
    static func onScreen(typed: String, stored: String) -> String {
        let trimmed = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? stored : trimmed
    }

    /// The name Done writes, or `nil` when nothing should change: the field is empty, or says what the
    /// drill is already called.
    static func committed(typed: String, stored: String) -> String? {
        let trimmed = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed != stored else { return nil }
        return trimmed
    }
}
