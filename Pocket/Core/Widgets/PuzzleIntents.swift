import AppIntents
import WidgetKit

/// What the widget's own settings call them. The puzzle's row in the app says the same (`QuizCopy.name`).
extension WidgetPuzzle: AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Puzzle"
    static let caseDisplayRepresentations: [WidgetPuzzle: DisplayRepresentation] = [
        .nameTheNote: DisplayRepresentation(title: "Name the note"),
        .twoNotes: DisplayRepresentation(title: "Two notes", subtitle: "Part of the plan"),
        .numbersInAKey: DisplayRepresentation(title: "Numbers in a key", subtitle: "Part of the plan")
    ]
}

/// Which puzzle a widget asks, picked by holding it and choosing **Edit Widget** (ADR 0407 D1).
struct PickPuzzleIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Pick a puzzle"

    @Parameter(title: "Puzzle", default: .nameTheNote)
    var puzzle: WidgetPuzzle
}

/// An answer tapped on the widget (ADR 0407 D3). Red Moon stays closed: all this does is change a small file. Only the
/// widget's own buttons call it and the one below, so neither is offered to Shortcuts or Siri. Both are on the main actor so
/// that taps on two widgets take turns, or the second to write the file would undo the first.
struct AnswerPuzzleIntent: AppIntent {
    static let title: LocalizedStringResource = "Answer the puzzle"
    static let isDiscoverable = false

    @Parameter(title: "Question")
    var question: String
    @Parameter(title: "Answer")
    var pick: Int

    init() {}

    init(_ question: UUID, pick: Int) {
        self.question = question.uuidString
        self.pick = pick
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        if let id = UUID(uuidString: question) {
            PuzzleAnswers.change { $0.answer(id, with: pick, in: $1, at: .now) }
        }
        return .result()
    }
}

/// **Next**.
struct NextPuzzleIntent: AppIntent {
    static let title: LocalizedStringResource = "Next puzzle"
    static let isDiscoverable = false

    @Parameter(title: "Question")
    var question: String

    init() {}

    init(after question: UUID) { self.question = question.uuidString }

    @MainActor
    func perform() async throws -> some IntentResult {
        if let id = UUID(uuidString: question) {
            PuzzleAnswers.change { $0.next(after: id, in: $1, at: .now) }
        }
        return .result()
    }
}

extension PuzzleAnswers {
    /// Change where the widget is up to, and have it drawn again. Every one of them: a small one beside the one that was
    /// tapped has the same question up.
    static func change(in folder: URL? = WidgetSnapshot.folder(),
                       _ change: (inout PuzzleAnswers, WidgetPuzzles) -> Void) {
        guard let folder, let puzzles = WidgetPuzzles.read(from: folder) else { return }
        var answers = read(from: folder) ?? PuzzleAnswers()
        change(&answers, puzzles)
        if (try? answers.write(to: folder)) == true {
            WidgetCenter.shared.reloadTimelines(ofKind: WidgetPuzzles.widget)
        }
    }
}
