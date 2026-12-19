import SwiftData
import SwiftUI

/// **Puzzles** (ADR 0378 D3, ADR 0379), from Home's Learn section: the eleven puzzles in three groups. Tick
/// one, or a few to mix them, pick how many questions, and start. The list remembers the ticks, each puzzle's
/// settings and the length. Name the note is free; without the plan the ten others draw the lock, a stored
/// tick on one is kept but never reaches a round, and its tick and lock open the wall, titled with the puzzle
/// (D9).
struct QuizzesView: View {
    @AppStorage(AppSettings.Key.quizTicks) private var ticksRaw = AppSettings.quizTicksDefault
    @AppStorage(AppSettings.Key.quizSettings) private var settingsRaw = AppSettings.quizSettingsDefault
    @AppStorage(AppSettings.Key.quizLength) private var storedLength = AppSettings.quizLengthDefault
    @AppStorage(AppSettings.Key.accidentalPreference) private var accidentalRaw = NoteSpelling.default.rawValue
    @Query private var profiles: [Profile]
    @Environment(PlanStore.self) private var plan: PlanStore?
    @Environment(\.modelContext) private var context
    @Environment(\.dynamicTypeSize) private var typeSize

    @State private var sheet: QuizSheet?
    @State private var round: QuizRoundModel?

    /// A puzzle's sheet: its settings, or the wall where it's one of the ten and the plan is off.
    enum QuizSheet: Identifiable {
        case settings(Quiz)
        case wall(Quiz)

        var id: String {
            switch self {
            case .settings(let quiz): "settings.\(quiz.rawValue)"
            case .wall(let quiz): "wall.\(quiz.rawValue)"
            }
        }
    }

    private var ticks: Set<Quiz> { QuizChoices.ticks(from: ticksRaw) }
    private var settings: QuizSettings { QuizChoices.settings(from: settingsRaw) }
    private var length: Int { QuizChoices.length(from: storedLength) }
    /// The quizzes a round would ask from now: the ticked ones, and without the plan only the free one.
    private var running: [Quiz] { QuizRound.quizzes(ticked: ticks, hasPlan: plan.planIsOn) }
    private var instrument: Instrument { profiles.first?.preferredInstrument ?? .guitar }
    private var spelling: NoteSpelling { NoteSpelling(rawValue: accidentalRaw) ?? .default }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 4) {
                Text(QuizCopy.intro)
                    .font(.futura(.subheadline))
                    .foregroundStyle(PocketColor.textSecondary)
                    .padding(.horizontal, 4)
                    .padding(.top, 2)
                ForEach(Quiz.Group.allCases, id: \.self) { group in
                    Text(QuizCopy.name(group))
                        .font(.futura(.footnote, weight: .bold))
                        .foregroundStyle(PocketColor.toolkit)
                        .accessibilityAddTraits(.isHeader)
                        .padding(.horizontal, 4)
                        .padding(.top, 8)
                        .padding(.bottom, 2)
                    ForEach(Quiz.allCases.filter { $0.group == group }, id: \.self) { quiz in
                        row(quiz)
                    }
                }
                if typeSize.isAccessibilitySize {
                    lengthPicker
                        .padding(.horizontal, 4)
                        .padding(.top, 16)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
            .readableWidth()
        }
        .safeAreaInset(edge: .bottom) { bar }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(PocketColor.background.ignoresSafeArea())
        .navigationTitle("Puzzles")
        .navigationBarTitleDisplayMode(.inline)
        .tint(PocketColor.toolkit)
        // One sheet at the body root, never on a row (the iOS 18 row-sheet trap).
        .sheet(item: $sheet) { sheet in sheetContent(sheet) }
        .fullScreenCover(item: $round) { model in
            QuizRoundView(model: model, anotherRound: { items() })
        }
    }

    // MARK: - The list

    private func row(_ quiz: Quiz) -> some View {
        let locked = isLocked(quiz)
        let value = QuizCopy.value(of: quiz, in: settings, on: instrument, preference: spelling)
        return QuizRow(quiz: quiz, value: value,
                       isTicked: !locked && ticks.contains(quiz), isLocked: locked,
                       toggle: { toggle(quiz) }, options: { openSheet(quiz) })
    }

    /// Locked while StoreKit says the plan is off, and never before it has said, and never Name the note.
    private func isLocked(_ quiz: Quiz) -> Bool { !quiz.isFree && plan.showsPlanLocks }

    private func isOpen(_ quiz: Quiz) -> Bool { quiz.isFree || plan.planIsOn }

    private func toggle(_ quiz: Quiz) {
        guard isOpen(quiz) else {
            sheet = .wall(quiz)
            return
        }
        haptic(.light)
        var next = ticks
        if next.contains(quiz) { next.remove(quiz) } else { next.insert(quiz) }
        ticksRaw = QuizChoices.stored(next)
    }

    private func tick(_ quiz: Quiz) {
        ticksRaw = QuizChoices.stored(ticks.union([quiz]))
    }

    private func openSheet(_ quiz: Quiz) {
        sheet = isOpen(quiz) ? .settings(quiz) : .wall(quiz)
    }

    private var settingsBinding: Binding<QuizSettings> {
        Binding(get: { settings }, set: { settingsRaw = QuizChoices.stored($0) })
    }

    /// A puzzle's sheet is gated like any screen (D9): the ten's settings sit behind the plan, and their wall,
    /// once the plan is bought there, ticks the puzzle tapped and closes, so the player stays where they were.
    @ViewBuilder private func sheetContent(_ sheet: QuizSheet) -> some View {
        switch sheet {
        case .settings(let quiz) where quiz.isFree:
            QuizSettingsSheet(quiz: quiz, settings: settingsBinding, neck: .of(instrument), spelling: spelling) {
                tick(quiz)
            }
        case .settings(let quiz):
            PlanGated(.quizzes, presentation: .modal, title: QuizCopy.name(quiz)) {
                QuizSettingsSheet(quiz: quiz, settings: settingsBinding, neck: .of(instrument), spelling: spelling) {
                    tick(quiz)
                }
            }
        case .wall(let quiz):
            PlanGated(.quizzes, presentation: .modal, title: QuizCopy.name(quiz)) {
                ThemeArrives { tick(quiz) }
            }
        }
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
