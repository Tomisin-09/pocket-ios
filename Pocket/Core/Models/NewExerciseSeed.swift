import Foundation

/// **What a door that already knows the exercise hands the New exercise form** (ADR 0313 D9). The form
/// opens on its template, instrument and name, with its content in place, and the player changes anything
/// before saving it. Nothing is saved until they do.
///
/// Two doors make one: *Practice as triads* on a progression in *My progressions*, and *Save as exercise* on
/// the Puzzles list or a round's end (ADR 0380 D2). Pure, so what each opens on is unit-tested
/// (`PracticeAsTriadsTests`, `QuizExerciseSeedTests`) and the buttons that make one can't disagree.
struct NewExerciseSeed: Equatable, Sendable {
    let template: ExerciseTemplate
    /// Triads is guitar only (D2), so a seed fixes the neck rather than taking the profile's.
    let instrument: Instrument
    /// The name the form opens on.
    let name: String
    /// What the form opens with in place: the one kind of content its door knows.
    let content: Content

    enum Content: Equatable, Sendable {
        /// The Triads run the Arpeggios editor opens on, under *Generate*.
        case triads(TriadRun)
        /// A round of puzzles: its puzzles, their settings and its length (ADR 0380 D2).
        case puzzles(QuizExerciseContent)
    }

    var triads: TriadRun? {
        guard case .triads(let run) = content else { return nil }
        return run
    }

    var puzzles: QuizExerciseContent? {
        guard case .puzzles(let round) = content else { return nil }
        return round
    }
}

extension NewExerciseSeed {
    /// *Practice as triads* (D9): an Arpeggios exercise, generating Triads, with this progression chosen
    /// in the key it was written in, and D10's defaults for the rest (G‑B‑e, *Stay in frets* 3 to 7,
    /// Broken, triplets since ADR 0317). Its name is the progression's with "as triads" after it.
    ///
    /// `nil` when no chord in it has a triad: no chords, or only power chords, which have no third (D5). A
    /// run of nothing but rests would open on a board that never lights.
    static func practiceAsTriads(name: String, steps: [ProgressionStep], tonic: Int?) -> NewExerciseSeed? {
        guard steps.contains(where: { $0.quality.triadQuality != nil }) else { return nil }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        var run = TriadRun.starter
        run.tonic = ((tonic ?? ProgressionDraft.defaultTonic) % 12 + 12) % 12
        // The progression reads its own major or minor (D5). The key's other sources keep that reading,
        // so switching *Chords* to the key's seven stays in the progression's key.
        run.isMinor = steps.readsAsMinor
        run.source = .progression
        run.progression = TriadRun.Progression(name: trimmed, steps: steps)
        return NewExerciseSeed(template: .arpeggios, instrument: .guitar,
                               name: practiceAsTriadsTitle(for: trimmed), content: .triads(run))
    }

    /// "Verse changes as triads". A progression always has a name, but one being edited can be cleared.
    static func practiceAsTriadsTitle(for name: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return (trimmed.isEmpty ? "Progression" : trimmed) + " as triads"
    }
}

extension NewExerciseSeed {
    /// *Save as exercise* (ADR 0380 D2): a Puzzles exercise on the player's neck, since the neck puzzles ask on
    /// it (ADR 0378 D12), named from its puzzles and clear of the names in `library`.
    static func puzzles(_ round: QuizExerciseContent, instrument: Instrument,
                        among library: [String]) -> NewExerciseSeed {
        NewExerciseSeed(template: .quiz, instrument: instrument,
                        name: QuizExerciseName.suggested(for: round.quizzes, among: library), content: .puzzles(round))
    }
}

extension SavedProgression {
    /// *Practice as triads* from this progression as saved, or `nil` when it has no chord a triad plays.
    var practiceAsTriadsSeed: NewExerciseSeed? {
        NewExerciseSeed.practiceAsTriads(name: name, steps: steps, tonic: payload.tonic)
    }
}
