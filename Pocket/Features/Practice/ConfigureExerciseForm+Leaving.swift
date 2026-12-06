import SwiftUI

/// **Leaving a new exercise** (ADR 0343): what the form has authored, as it opened and as it is.
extension ConfigureExerciseForm {
    /// What the form's editors make: the content a template draws or plays, and a freeform block's words. Not
    /// the name, which follows the options (ADR 0334), nor the tempo, meter, songs or skills, which are settings
    /// rather than work. A mode switched with nothing drawn isn't work either: each mode's content is compared
    /// with its own seed.
    var authoredFields: FormFields {
        FormFields(strum, run, scale, arpeggio, triads, customDrill, chords, strumChords, instructions)
    }

    /// Whether leaving now would lose what the player has made.
    var hasUnkeptWork: Bool { opened.map { $0 != authoredFields } ?? false }
}
