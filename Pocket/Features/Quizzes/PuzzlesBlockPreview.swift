import SwiftUI

/// A **Puzzles** block in a routine, opened by tapping it in the editor (ADR 0380 D5). A drill's preview is its
/// tempo and staircase, which a round hasn't got, and its length is a round, not minutes to fit. So it shows what a
/// round of it asks, read-only: a routine plays it as saved, and its puzzles are changed from the library.
struct PuzzlesBlockPreview: View {
    let exercise: Exercise

    @AppStorage(AppSettings.Key.accidentalPreference) private var accidentalRaw = NoteSpelling.default.rawValue

    var body: some View {
        ScrollView {
            if let content = exercise.quizContent {
                SavedPuzzlesSummary(content: content, instrument: exercise.instrument,
                                    spelling: NoteSpelling(rawValue: accidentalRaw) ?? .default)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)
                    .readableWidth()
            } else {
                SavedPuzzlesNewerVersion()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(PocketColor.background.ignoresSafeArea())
        .navigationTitle(exercise.name.isEmpty ? ExerciseTemplate.quiz.displayName : exercise.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}
