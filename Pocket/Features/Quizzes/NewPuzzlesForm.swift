import SwiftData
import SwiftUI

/// **New puzzles** (ADR 0380 D2): a round of puzzles saved as an exercise, from the Puzzles list or a round's
/// end. The name opens on what its puzzles suggest, so Create works at once, and follows them while the player
/// leaves it alone; cleared, Create saves the suggestion it then shows (ADR 0334). Below it are the puzzles, each
/// opening its settings, *Change puzzles* to tick others, the length, and what it works on, which isn't chosen:
/// it comes from the puzzles (D3). None of the drill form's tempo, meter or editors apply.
struct NewPuzzlesForm: View {
    let instrument: Instrument
    let create: (NewExercisePlan) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @AppStorage(AppSettings.Key.accidentalPreference) private var accidentalRaw = NoteSpelling.default.rawValue

    @State private var name: String
    @State private var ticks: Set<Quiz>
    @State private var settings: QuizSettings
    @State private var length: Int
    @State private var asksForTime: Bool
    /// The library's names, read as the form opens, so a suggestion steers clear of them.
    @State private var libraryNames: [String] = []
    @State private var settingsOf: SettingsOf?
    /// The round as it opened: leaving with it changed asks first (ADR 0343). The name isn't work, as on the
    /// drill form, since it follows the puzzles.
    private let opened: FormFields

    init(name: String, round: QuizExerciseContent, instrument: Instrument,
         create: @escaping (NewExercisePlan) -> Void) {
        self.instrument = instrument
        self.create = create
        _name = State(initialValue: name)
        _ticks = State(initialValue: round.quizzes)
        _settings = State(initialValue: round.settings)
        _length = State(initialValue: round.length)
        _asksForTime = State(initialValue: round.isTimed)
        opened = FormFields(round.quizzes, round.settings, round.length, round.isTimed)
    }

    private var spelling: NoteSpelling { NoteSpelling(rawValue: accidentalRaw) ?? .default }
    private var suggestion: String { QuizExerciseName.suggested(for: ticks, among: libraryNames) }
    private var round: QuizExerciseContent? {
        QuizExerciseContent(quizzes: ticks, settings: settings, length: length, isTimed: asksForTime)
    }
    private var canBeTimed: Bool { ticks.allSatisfy(\.canBeTimed) }
    /// What Create saves: the field, or the suggestion it shows once cleared (ADR 0334 D4).
    private var savedName: String {
        let typed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return typed.isEmpty ? suggestion : typed
    }
    private var hasChanged: Bool { FormFields(ticks, settings, length, asksForTime) != opened }

    var body: some View {
        Form {
            Section {
                ClearableTextField(name.isEmpty ? suggestion : "Exercise name", label: "Exercise name",
                                   identifier: UITestHooks.exerciseNameField, text: $name)
                    .submitLabel(.done)
            } header: {
                Text("Name")
            } footer: {
                Text(QuizCopy.nameFooter)
            }
            Section("Puzzles") {
                if ticks.isEmpty {
                    Text(QuizCopy.noneTicked).foregroundStyle(PocketColor.textSecondary)
                }
                ForEach(Quiz.allCases.filter(ticks.contains), id: \.self) { puzzleRow($0) }
                NavigationLink { choices } label: { Text(QuizCopy.changePuzzles).foregroundStyle(.tint) }
                    .accessibilityIdentifier(UITestHooks.newPuzzlesChange)
            }
            questions
            worksOn
        }
        .readableRows()
        .navigationTitle("New \(ExerciseTemplate.quiz.displayName.lowercased())")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                LeaveButton("Cancel", unsaved: hasChanged, losing: LeaveWarning.new("exercise")) { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Create") { createTapped() }
                    .disabled(round == nil)
                    .accessibilityIdentifier(UITestHooks.newPuzzlesCreate)
            }
        }
        .sheetHoldsWork(hasChanged, losing: LeaveWarning.new("exercise"))
        .sheet(item: $settingsOf) { open in
            QuizSettingsSheet(quiz: open.quiz, settings: $settings, instrument: instrument, spelling: spelling) {
                ticks.insert(open.quiz)
            }
        }
        .onAppear { libraryNames = Self.libraryNames(in: context) }
        .onChange(of: suggestion) { old, new in name = SuggestedExerciseName.follow(name, from: old, to: new) }
    }

    /// How many, and whether its rounds are timed (ADR 0435 D1). Turned on, it stays so while a puzzle that can't be is in it.
    private var questions: some View {
        Section {
            Picker(QuizCopy.questionsLabel, selection: $length) {
                ForEach(QuizRound.lengths, id: \.self) { count in Text("\(count)").tag(count) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            Toggle(QuizCopy.timeTheRound, isOn: Binding(get: { asksForTime && canBeTimed }, set: { asksForTime = $0 }))
                .disabled(!canBeTimed)
                .accessibilityIdentifier(UITestHooks.newPuzzlesTimed)
        } header: {
            Text(QuizCopy.questionsLabel)
        } footer: {
            Text(canBeTimed ? QuizCopy.timeTheRoundDetail : QuizCopy.cantBeTimed)
        }
    }

    /// A ticked puzzle and its setting, opening its settings, as its arrow does on the list.
    private func puzzleRow(_ quiz: Quiz) -> some View {
        let value = QuizCopy.value(of: quiz, in: settings, on: instrument, preference: spelling)
        return Button { settingsOf = SettingsOf(quiz: quiz) } label: {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(QuizCopy.name(quiz)).foregroundStyle(PocketColor.textPrimary)
                    Text(value)
                        .font(.footnote)
                        .foregroundStyle(PocketColor.textSecondary)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(PocketColor.textSecondary)
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(QuizCopy.name(quiz))
        .accessibilityValue(value)
        .accessibilityIdentifier(UITestHooks.newPuzzlesRow(quiz.rawValue))
    }

    /// *Change puzzles*: the list's own rows, ticking this round's.
    private var choices: some View {
        QuizChoiceList(intro: QuizCopy.tickForExercise, ticks: $ticks, settings: $settings,
                       instrument: instrument, spelling: spelling, place: .savedRound) { EmptyView() }
            .navigationTitle(QuizCopy.changePuzzles)
            .navigationBarTitleDisplayMode(.inline)
            // This form's own hold goes while another page is over it.
            .sheetHoldsWork(hasChanged, losing: LeaveWarning.new("exercise"))
    }

    /// What it works on, from its puzzles, by name (D3). Rows built in a function, not inline in the `Section`:
    /// the shape that once segfaulted the routine editor.
    @ViewBuilder private var worksOn: some View {
        let skills = QuizExerciseContent.skills(for: ticks, settings: settings)
        if !skills.isEmpty {
            Section {
                ForEach(skills, id: \.self) { worksOnRow($0) }
            } header: {
                Text("Works on")
            } footer: {
                Text(QuizCopy.worksOnFromPuzzles)
            }
        }
    }

    private func worksOnRow(_ skillID: String) -> some View {
        let vocabulary = SkillVocabulary()
        let name = vocabulary.name(skillID)
        return HStack(spacing: 8) {
            Text(name).foregroundStyle(PocketColor.textPrimary)
            Spacer(minLength: 8)
            InfoPopoverButton(subject: name, info: vocabulary.explanation(skillID))
        }
    }

    private func createTapped() {
        guard let round else { return }
        create(NewExercisePlan(name: savedName, command: StandaloneMetronomeEngine.defaultCommandBPM,
                               signature: .standard, template: .quiz, instrument: instrument,
                               strum: nil, fretboard: nil, chords: nil, strumChords: nil, songs: [], quiz: round))
    }

    /// Every exercise's name, so a suggestion steers clear of them (D2).
    static func libraryNames(in context: ModelContext) -> [String] {
        ((try? context.fetch(FetchDescriptor<Exercise>())) ?? []).map(\.name)
    }

    /// The puzzle whose settings are open.
    struct SettingsOf: Identifiable {
        let quiz: Quiz
        var id: String { quiz.rawValue }
    }
}
