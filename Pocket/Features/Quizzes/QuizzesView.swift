import SwiftData
import SwiftUI

/// **Puzzles** (ADR 0378 D3, ADR 0379), from Home's Learn section: the eleven puzzles in three groups. Tick
/// one, or a few to mix them, pick how many questions, and start. The list remembers the ticks, each puzzle's
/// settings and the length. Name the note is free; without the plan the ten others draw the lock, a stored
/// tick on one is kept but never reaches a round, and its tick and lock open the wall, titled with the puzzle
/// (D9). *Save as exercise*, here or at a round's end, keeps the round as a Puzzles exercise (ADR 0380 D2).
struct QuizzesView: View {
    @AppStorage(AppSettings.Key.quizTicks) private var ticksRaw = AppSettings.quizTicksDefault
    @AppStorage(AppSettings.Key.quizSettings) private var settingsRaw = AppSettings.quizSettingsDefault
    @AppStorage(AppSettings.Key.quizLength) private var storedLength = AppSettings.quizLengthDefault
    @AppStorage(AppSettings.Key.accidentalPreference) private var accidentalRaw = NoteSpelling.default.rawValue
    @Query private var profiles: [Profile]
    @Environment(PlanStore.self) private var plan: PlanStore?
    @Environment(\.modelContext) private var context
    @Environment(\.dynamicTypeSize) private var typeSize

    @State private var round: QuizRoundModel?
    /// *Save as exercise* (ADR 0380 D2): what the New puzzles form opens on, and whether it's up. From a round's
    /// end it waits for the round to close, since a sheet can't rise from a cover that's going.
    @State private var saveSeed: NewExerciseSeed?
    @State private var saving = false
    @State private var savesWhenRoundCloses = false

    private var ticks: Set<Quiz> { QuizChoices.ticks(from: ticksRaw) }
    private var settings: QuizSettings { QuizChoices.settings(from: settingsRaw) }
    private var length: Int { QuizChoices.length(from: storedLength) }
    /// The quizzes a round would ask from now: the ticked ones, and without the plan only the free one.
    private var running: [Quiz] { QuizRound.quizzes(ticked: ticks, hasPlan: plan.planIsOn) }
    private var instrument: Instrument { profiles.first?.preferredInstrument ?? .guitar }
    private var spelling: NoteSpelling { NoteSpelling(rawValue: accidentalRaw) ?? .default }

    var body: some View {
        QuizChoiceList(intro: QuizCopy.intro, ticks: ticksBinding, settings: settingsBinding,
                       instrument: instrument, spelling: spelling) {
            if typeSize.isAccessibilitySize {
                lengthPicker
                    .padding(.horizontal, 4)
                    .padding(.top, 16)
            }
        }
        .safeAreaInset(edge: .bottom) { bar }
        .navigationTitle("Puzzles")
        .navigationBarTitleDisplayMode(.inline)
        .tint(PocketColor.toolkit)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { beginSaving() } label: { Image(systemName: "plus.square.on.square") }
                    .disabled(running.isEmpty)
                    .accessibilityLabel(QuizCopy.saveAsExercise)
                    .accessibilityIdentifier(UITestHooks.quizSaveAsExercise)
            }
        }
        .fullScreenCover(item: $round, onDismiss: saveIfAsked) { model in
            QuizRoundView(model: model, anotherRound: { items() }, save: { savesWhenRoundCloses = true })
        }
        .newExerciseFlow(isPresented: $saving, seed: saveSeed)
    }

    private var ticksBinding: Binding<Set<Quiz>> {
        Binding(get: { ticks }, set: { ticksRaw = QuizChoices.stored($0) })
    }

    private var settingsBinding: Binding<QuizSettings> {
        Binding(get: { settings }, set: { settingsRaw = QuizChoices.stored($0) })
    }

    // MARK: - Saving (ADR 0380 D2)

    /// The New puzzles form, on what a round would ask now, on the player's neck, named from its puzzles.
    private func beginSaving() {
        guard let content = QuizExerciseContent(quizzes: Set(running), settings: settings, length: length) else {
            return
        }
        saveSeed = .puzzles(content, instrument: instrument, among: NewPuzzlesForm.libraryNames(in: context))
        saving = true
    }

    private func saveIfAsked() {
        guard savesWhenRoundCloses else { return }
        savesWhenRoundCloses = false
        beginSaving()
    }

    // MARK: - Starting

    private var bar: some View {
        VStack(spacing: 8) {
            if !typeSize.isAccessibilitySize { lengthPicker }
            QuizWideButton(title: QuizCopy.start(quizzes: running.count, length: length),
                           isEnabled: !running.isEmpty) { start() }
                .accessibilityIdentifier(UITestHooks.quizStart)
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 12)
        .readableWidth()
        .frame(maxWidth: .infinity)
        .background(PocketColor.background)
        .overlay(alignment: .top) {
            Rectangle().fill(PocketColor.surfaceStandard).frame(height: 1)
        }
    }

    /// *Questions 10 · 15 · 20*: beside Start in the bar, and at the accessibility sizes at the foot of the
    /// list, its name over its pills, so the rows keep the screen and only Start stays pinned. On the SE at
    /// AX5 the whole bar took half the screen and broke *Questions* mid-word.
    @ViewBuilder private var lengthPicker: some View {
        let name = Text(QuizCopy.questionsLabel)
            .font(.futura(.subheadline))
            .foregroundStyle(PocketColor.textSecondary)
            .accessibilityHidden(true)
        let pills = QuizSegments(options: QuizRound.lengths.map {
            QuizSegments<Int>.Option(value: $0, text: "\($0)", spoken: "\($0) questions")
        }, selection: length, monospaced: true, identifier: { UITestHooks.quizLength($0) },
                                 choose: { storedLength = $0 })
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 8) { name; pills }
        } else {
            HStack(spacing: 12) { name; pills }
        }
    }

    private func start() {
        let items = items()
        guard !items.isEmpty else { return }
        round = QuizRoundModel(items: items, quizzes: running, settings: settings, spelling: spelling,
                               instrument: instrument)
    }

    /// A round from the list as it stands, with the missed questions that are coming back (D5).
    private func items() -> [QuizRound.Item] {
        var generator = SystemRandomNumberGenerator()
        return QuizRound.make(quizzes: running, settings: settings, length: length,
                              missed: MissedQuizKeeper.kept(in: context), on: instrument, using: &generator)
    }
}

extension QuizRoundModel: Identifiable {}
