import SwiftUI

/// A drill that came in a routine you were sent, **to look at** while the plan is off (ADR 0393 D6): the tempo it's
/// heading for, what the sender wrote, and what it plays, drawn. Nothing here plays, changes or logs anything.
struct SentExerciseView: View {
    let exercise: Exercise

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                if !exercise.targetLabel.isEmpty {
                    Text(exercise.targetLabel)
                        .font(.futura(.subheadline))
                        .foregroundStyle(PocketColor.textSecondary)
                }
                if !exercise.notes.isEmpty {
                    Text(exercise.notes)
                        .font(.futura(.body))
                        .foregroundStyle(PocketColor.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if exercise.template == .quiz {
                    PuzzlesRoundSummary(exercise: exercise)
                } else {
                    ExerciseContentCards(exercise: exercise)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .readableWidth()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(PocketColor.background.ignoresSafeArea())
        .navigationTitle(exercise.name.isEmpty ? "Untitled exercise" : exercise.name)
        .navigationBarTitleDisplayMode(.inline)
        .tint(PocketColor.practice)
    }
}

/// What a drill plays, drawn: its strumming, its place on the neck, its chords. Shared with a routine block's preview.
struct ExerciseContentCards: View {
    let exercise: Exercise

    var body: some View {
        if let pattern = exercise.strumPattern { StrumPatternPreview(pattern: pattern) }
        if let drill = exercise.fretboardDrill { FretboardExercisePreview(drill: drill) }
        if let progression = exercise.chordProgression { ChordProgressionPreview(progression: progression) }
        if let sheet = exercise.strumChordSheet { StrumChordsPreview(sheet: sheet) }
    }
}
