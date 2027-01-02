import SwiftData
import SwiftUI

/// A round gone on with from the puzzle's widget (ADR 0407 D4), over Home. **Another round** asks more of the same puzzle,
/// set and as long as in the list.
struct PuzzlesFromWidgetView: View {
    let model: QuizRoundModel
    @Environment(\.modelContext) private var context
    @Environment(PlanStore.self) private var plan: PlanStore?

    var body: some View {
        QuizRoundView(model: model, anotherRound: WidgetRound.another(of: model.quizzes, in: context,
                                                                      hasPlan: !plan.showsPlanLocks))
    }
}

/// A round from the widget: one puzzle, asked as the Puzzles list would ask it.
@MainActor
struct WidgetRound {
    let quizzes: [Quiz]
    let settings: QuizSettings
    let length: Int
    let source: WidgetPuzzles.Source
    let context: ModelContext

    init(of quizzes: [Quiz], in context: ModelContext) {
        (settings, length) = AppSettings.quizSettingsAndLength()
        source = WidgetPuzzles.Source(in: context)
        self.quizzes = quizzes
        self.context = context
    }

    /// Where the widget keeps its puzzles.
    private static var folder: URL? {
        #if DEBUG
        WidgetTapSeed.folder
        #else
        WidgetSnapshot.folder()
        #endif
    }

    /// The question the widget had up first, and then the rest. `nil` when the puzzle needs the plan and there isn't one,
    /// or its question has gone: the widget can be older than either.
    static func model(for question: UUID, from folder: URL? = Self.folder, in context: ModelContext,
                      isLocked: Bool) -> QuizRoundModel? {
        guard let folder, let puzzles = WidgetPuzzles.read(from: folder),
              let opened = puzzles.opened(question, answers: PuzzleAnswers.read(from: folder) ?? .init(), at: .now,
                                          isLocked: isLocked) else { return nil }
        // It's asked here now, so the widget goes on to the next.
        PuzzleAnswers.change(in: folder) { $0.goOn(from: question, in: $1, at: .now) }
        let round = WidgetRound(of: [opened.quiz], in: context)
        return QuizRoundModel(items: round.items(startingWith: opened.question), quizzes: round.quizzes,
                              settings: round.settings, spelling: round.source.spelling,
                              instrument: round.source.instrument, firstWasSeen: true)
    }

    /// More of the same, by the list's rule. The App Store can say there's no plan with a round of one of the plan's puzzles
    /// already going: that one is finished, and it's the last.
    static func another(of quizzes: [Quiz], in context: ModelContext, hasPlan: Bool) -> (() -> [QuizRound.Item])? {
        let quizzes = QuizRound.quizzes(ticked: Set(quizzes), hasPlan: hasPlan)
        return quizzes.isEmpty ? nil : { WidgetRound(of: quizzes, in: context).items() }
    }

    func items(startingWith first: QuizQuestion? = nil) -> [QuizRound.Item] {
        var generator = SystemRandomNumberGenerator()
        return QuizRound.make(quizzes: quizzes, settings: settings, length: length,
                              missed: MissedQuizKeeper.kept(in: context), on: source.instrument, startingWith: first,
                              using: &generator)
    }
}
