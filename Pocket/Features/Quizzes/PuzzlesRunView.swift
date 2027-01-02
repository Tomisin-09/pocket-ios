import SwiftData
import SwiftUI

/// A saved **Puzzles** exercise (ADR 0380 D5): what each round asks, what it works on, and Start, which opens a
/// round of it as the Puzzles list's Start does. No metronome, tempo or ramp: a round is answered, not played.
/// In the library, *Edit puzzles* under its puzzles changes them, their settings and the length (D3).
///
/// A round that reaches its end is a run of the exercise (`QuizExerciseRun`): logged to it, in its routine, and
/// it marks it practised. Its missed questions are kept as any round's are. Standalone, the end's Done goes on to
/// the exercise's Done screen, the player's own rating and a note (ADR 0070), which the score never feeds, and
/// *Another round* is there as on the list. In a routine a block is one round, which ends after its last
/// question, right or wrong (ADR 0071), and more reps are more rounds: the end's one button is the block's Done
/// or Finish, and the routine's Done screen follows.
///
/// A block waits for its Start, whatever Settings says about blocks starting on their own. That setting keeps
/// your hands on the instrument, and a round is answered on the screen, so starting it would save no tap, and
/// the round would cover the routine's own controls: skip, back and close.
struct PuzzlesRunView: View {
    let exercise: Exercise
    /// Routine-session chrome when a block in a routine; `nil` standalone.
    var routineContext: RoutineRunContext?

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dynamicTypeSize) private var typeSize
    @AppStorage(AppSettings.Key.accidentalPreference) private var accidentalRaw = NoteSpelling.default.rawValue

    @State private var round: QuizRoundModel?
    /// Whether the round closing was its end's Done, so a routine block moves on once it has closed.
    @State private var finishedRound = false
    @State private var sheet: PuzzlesSheet?

    private var spelling: NoteSpelling { NoteSpelling(rawValue: accidentalRaw) ?? .default }
    private var title: String { exercise.name.isEmpty ? ExerciseTemplate.quiz.displayName : exercise.name }

    var body: some View {
        Group {
            if let content = exercise.quizContent {
                ScrollView {
                    VStack(spacing: 16) {
                        SavedPuzzlesSummary(content: content, instrument: exercise.instrument, spelling: spelling,
                                            edit: canEdit ? { sheet = .edit } : nil)
                        if typeSize.isAccessibilitySize { toBeat(content) }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)
                    .readableWidth()
                }
                .scrollsPastItsButtons()
                .safeAreaInset(edge: .bottom) { startBar(content) }
            } else {
                ScrollView { SavedPuzzlesNewerVersion() }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(PocketColor.background.ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { sheet = .details; haptic(.light) } label: { Image(systemName: "info.circle") }
                    .tint(PocketColor.practice)
                    .accessibilityLabel("Exercise details")
            }
        }
        .routineSessionChrome(routineContext)
        .sheet(item: $sheet) { shown in
            switch shown {
            case .details: ExerciseDetailSheet(exercise: exercise)
            case .edit:
                if let content = exercise.quizContent { EditPuzzlesSheet(exercise: exercise, content: content) }
            }
        }
        .fullScreenCover(item: $round, onDismiss: roundClosed) { model in
            PuzzlesSitting(model: model, exercise: exercise, title: title, routineContext: routineContext,
                           anotherRound: routineContext == nil ? { items() } : nil,
                           finish: { finishedRound = true; round = nil })
        }
    }

    /// Edit puzzles is the library's: a routine plays the exercise as saved, as a drill's shape is the library's
    /// (ADR 0077). Never on a round this build reads only in part, since Done would drop what it can't read.
    private var canEdit: Bool { routineContext == nil && !exercise.quizContentIsReadInPart }

    private func startBar(_ content: QuizExerciseContent) -> some View {
        VStack(spacing: 8) {
            if !typeSize.isAccessibilitySize { toBeat(content) }
            QuizWideButton(title: QuizCopy.start(quizzes: content.quizzes.count, length: content.length,
                                                 isTimed: content.isTimed)) { start() }
                .accessibilityIdentifier(UITestHooks.savedPuzzlesStart)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .readableWidth()
        .frame(maxWidth: .infinity)
        .background(PocketColor.background)
        .overlay(alignment: .top) {
            Rectangle().fill(PocketColor.surfaceStandard).frame(height: 1)
        }
    }

    @ViewBuilder private func toBeat(_ content: QuizExerciseContent) -> some View {
        if let timed = content.timed(on: exercise.instrument) {
            QuizToBeatLine(round: timed.asPlayedNow)
        }
    }

    // MARK: - Rounds

    /// A round of it, on its own neck, as a run of it.
    private func start() {
        guard let content = exercise.quizContent else { return }
        let items = items()
        guard !items.isEmpty else { return }
        finishedRound = false
        round = QuizRoundModel(items: items, quizzes: content.ordered, settings: content.settings,
                               spelling: spelling, instrument: exercise.instrument,
                               run: QuizExerciseRun(exercise: exercise, routineUID: routineContext?.routineUID),
                               timed: content.timed(on: exercise.instrument))
    }

    /// A round's questions from its puzzles, settings and length, with the missed questions that are coming back
    /// among them, as the list's rounds have (ADR 0378 D5).
    private func items() -> [QuizRound.Item] {
        guard let content = exercise.quizContent else { return [] }
        var generator = SystemRandomNumberGenerator()
        return QuizRound.make(quizzes: content.ordered, settings: content.settings, length: content.length,
                              missed: MissedQuizKeeper.kept(in: modelContext), on: exercise.instrument,
                              using: &generator)
    }

    /// In a routine, a round closed by its end's Done finishes the block. One closed early (✕) logged nothing,
    /// so the block stays, to start again or skip.
    private func roundClosed() {
        guard finishedRound else { return }
        finishedRound = false
        routineContext?.onFinished()
    }
}

/// The run screen's one sheet, at its root.
private enum PuzzlesSheet: String, Identifiable {
    case details, edit

    var id: String { rawValue }
}

/// A round of a saved Puzzles exercise, full screen (ADR 0380 D5). Standalone, its end's Done goes on to the
/// exercise's Done screen in the same cover, so the run screen doesn't show between them; in a routine it
/// finishes the block, and the routine's own Done screen follows.
private struct PuzzlesSitting: View {
    let model: QuizRoundModel
    let exercise: Exercise
    let title: String
    let routineContext: RoutineRunContext?
    let anotherRound: (() -> [QuizRound.Item])?
    let finish: () -> Void

    @Environment(\.modelContext) private var modelContext
    @State private var rating = false
    /// Its Finish comes up where the round's Done was.
    @State private var tapPause = QuizTapPause.inTheApp

    var body: some View {
        if rating {
            RoutineBlockDoneView(title: title, initialMastery: exercise.mastery, isLast: true,
                                 upNext: nil) { mastery, note, kind, _ in
                if tapPause.isOver { commit(mastery: mastery, note: note, kind: kind) }
            }
            .onAppear { tapPause.begin() }
        } else {
            QuizRoundView(model: model, anotherRound: anotherRound,
                          doneTitle: routineContext?.finishTitle ?? QuizCopy.done, done: { done() })
        }
    }

    private func done() {
        guard routineContext == nil else { return finish() }
        rating = true
    }

    /// The rating and the note, committed as a drill's Done screen commits them (`commitCompletion`), with no
    /// tempo to move: the rating is the player's, and nothing of the round's score is in it (ADR 0070).
    private func commit(mastery: Int?, note: String, kind: EntryKind) {
        exercise.rateMastery(mastery)
        _ = JournalWriter.add(to: .exercise(exercise), text: note, kind: kind, into: modelContext)
        modelContext.saveOrLog()
        haptic(.light)
        finish()
    }
}
