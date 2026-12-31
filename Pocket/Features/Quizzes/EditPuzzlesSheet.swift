import SwiftData
import SwiftUI

/// **Edit puzzles** (ADR 0380 D3): a saved round's puzzles, their settings and its length, changed from its run
/// screen, as a drill's shape is changed from its own. It's the Puzzles list's rows, ticking this exercise's.
/// Under them, what it will work on, which follows the ticks; the length; and the name, which doesn't follow
/// them: renaming is Exercise details'. Done writes the round and Works on together (`setQuizContent`).
///
/// It opens from the library only, since a routine plays the exercise as saved, and never on a round a newer Red
/// Moon saved with something this one can't read (`quizContentIsReadInPart`): Done would drop it.
struct EditPuzzlesSheet: View {
    let exercise: Exercise

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dynamicTypeSize) private var typeSize
    @AppStorage(AppSettings.Key.accidentalPreference) private var accidentalRaw = NoteSpelling.default.rawValue

    @State private var ticks: Set<Quiz>
    @State private var settings: QuizSettings
    @State private var length: Int
    @State private var asksForTime: Bool
    @State private var saveFailed = false
    /// The round as the sheet opened: Cancel asks first once it has changed (ADR 0343).
    private let opened: QuizExerciseContent

    init(exercise: Exercise, content: QuizExerciseContent) {
        self.exercise = exercise
        opened = content
        _ticks = State(initialValue: content.quizzes)
        _settings = State(initialValue: content.settings)
        _length = State(initialValue: content.length)
        _asksForTime = State(initialValue: content.isTimed)
    }

    private var spelling: NoteSpelling { NoteSpelling(rawValue: accidentalRaw) ?? .default }
    /// The round Done keeps: `nil` with nothing ticked, when there'd be nothing to ask.
    private var edited: QuizExerciseContent? {
        QuizExerciseContent(quizzes: ticks, settings: settings, length: length, isTimed: asksForTime)
    }
    private var hasChanged: Bool { edited != opened }
    private var name: String { exercise.name.isEmpty ? ExerciseTemplate.quiz.displayName : exercise.name }

    var body: some View {
        NavigationStack {
            QuizChoiceList(intro: QuizCopy.tickForExercise, ticks: $ticks, settings: $settings,
                           instrument: exercise.instrument, spelling: spelling, place: .savedRound) {
                if typeSize.isAccessibilitySize {
                    footing
                        .padding(.horizontal, 4)
                        .padding(.top, 16)
                }
            }
            .safeAreaInset(edge: .bottom) {
                if !typeSize.isAccessibilitySize { bar }
            }
            .navigationTitle(QuizCopy.editPuzzles)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    LeaveButton("Cancel", unsaved: hasChanged, losing: LeaveWarning.changes) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { done() }
                        .disabled(edited == nil)
                        .accessibilityIdentifier(UITestHooks.editPuzzlesDone)
                }
            }
        }
        .tint(PocketColor.practice)
        .sheetHoldsWork(hasChanged, losing: LeaveWarning.changes)
        .saveFailedAlert(isPresented: $saveFailed, retry: closeIfSaved)
    }

    /// Pinned under the rows, as the list's Start is. At the accessibility sizes the same lines sit at the foot of
    /// the rows instead, so nothing is pinned and the rows keep the screen.
    private var bar: some View {
        footing
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 12)
            .readableWidth()
            .frame(maxWidth: .infinity)
            .background(PocketColor.background)
            .overlay(alignment: .top) {
                Rectangle().fill(PocketColor.surfaceStandard).frame(height: 1)
            }
    }

    private var footing: some View {
        VStack(alignment: .leading, spacing: 10) {
            worksOn
            QuizLengthPicker(length: length, identifier: { UITestHooks.editPuzzlesLength($0) },
                             timing: QuizTimingButton(isOn: asksForTime, isOffered: ticks.allSatisfy(\.canBeTimed),
                                                      identifier: UITestHooks.editPuzzlesTimed,
                                                      turn: { asksForTime.toggle() }),
                             choose: { length = $0 })
            Text(QuizCopy.nameStays(name))
                .font(.futura(.footnote))
                .foregroundStyle(PocketColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// *Works on Note names across the fretboard · Intervals*: what Done would set it to work on, from the ticks
    /// (D3). With none ticked, what Done is waiting for.
    private var worksOn: some View {
        let vocabulary = SkillVocabulary()
        let names = QuizExerciseContent.skills(for: ticks, settings: settings).map { vocabulary.name($0) }
        let label = Text(QuizCopy.worksOn).foregroundStyle(PocketColor.textSecondary)
        return Group {
            if names.isEmpty {
                Text(QuizCopy.noneTicked).foregroundStyle(PocketColor.textSecondary)
            } else {
                Text("\(label) \(names.joined(separator: " · "))")
            }
        }
        .font(.futura(.subheadline))
        .foregroundStyle(PocketColor.textPrimary)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityIdentifier(UITestHooks.editPuzzlesWorksOn)
    }

    // MARK: - Done

    /// Keeps the round and Works on with it, then closes once it's saved. Unchanged, it just closes.
    private func done() {
        guard let edited else { return }
        guard edited != opened else { return dismiss() }
        exercise.setQuizContent(edited)
        closeIfSaved()
    }

    private func closeIfSaved() {
        guard modelContext.saveOrLog() else {
            saveFailed = true
            return
        }
        dismiss()
    }
}
