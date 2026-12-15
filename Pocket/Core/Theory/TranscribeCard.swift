import Foundation

/// The words and the path of Active listening's **Transcribe** card (ADR 0374): its title and opening line
/// by the loop's type, the steps *Count · Name · Tab* and where each one is, the line before a piece, the
/// passes counted this visit, and what VoiceOver hears once a pass is saved. Pure, so the steps and every
/// line are unit-tested. The steps say what you've done, never whether it's right (ADR 0070).
enum TranscribeCard {

    /// Where a step is (D1): done, the one to do next, or still to come.
    enum StepState: Equatable {
        case done
        case next
        case later
    }

    struct Step: Equatable {
        let title: String
        let state: StepState
    }

    // MARK: - The steps (D1)

    /// *Count · Name · Tab*, for the piece in use's labels, or `nil` with no piece. Count is done once a
    /// piece is saved, Name once every note has a name (ADR 0373's *all named*), and Tab once every note is
    /// on the neck. A Chords loop has no Tab: a progression named by ear is finished there (0373 D7).
    static func steps(labels: [PieceLabel?]?, chords: Bool) -> [Step] {
        guard let labels, !labels.isEmpty else {
            let rest = chords ? ["Name"] : ["Name", "Tab"]
            return [Step(title: "Count", state: .next)] + rest.map { Step(title: $0, state: .later) }
        }
        let named = AllNamed.isAllNamed(labels)
        var steps = [Step(title: "Count", state: .done), Step(title: "Name", state: named ? .done : .next)]
        if !chords {
            let onTheNeck = named && labels.allSatisfy { $0?.isOnTheNeck == true }
            steps.append(Step(title: "Tab", state: onTheNeck ? .done : (named ? .next : .later)))
        }
        return steps
    }

    /// The row as VoiceOver reads it, one element: *Count, done. Name, next. Tab, later.*
    static func spoken(_ steps: [Step]) -> String {
        steps.map { step in
            let state = switch step.state {
            case .done: "done"
            case .next: "next"
            case .later: "later"
            }
            return "\(step.title), \(state)."
        }
        .joined(separator: " ")
    }

    // MARK: - Words by the loop's type (D1, D2)

    /// The card's title: the loop's own word for what it holds, so the screen says it's for transcribing.
    static func title(for type: LoopType) -> String {
        type == .chords ? "Transcribe these chords" : "Transcribe this \(noun(type))"
    }

    /// Active listening's opening line, which points at the card.
    static func intro(for type: LoopType) -> String {
        "Listen it into your ear, then hum or sing it back, or work out its \(type == .chords ? "chords" : "tab") "
            + "below. No score, no right answer."
    }

    /// The line before a piece: what counting and naming make, and where it goes.
    static func before(for type: LoopType) -> String {
        if type == .chords {
            return "Count the chords, then name each one by ear. They go on the song map and in the Journal."
        }
        return "Count the notes in the \(noun(type)), then name each one on the neck. It becomes tab, on the "
            + "song map and in the Journal."
    }

    /// *Lick*, *riff* or *passage*, and *loop* for a loop with no type. Never asked of a Chords loop.
    private static func noun(_ type: LoopType) -> String {
        switch type {
        case .lick: "lick"
        case .riff: "riff"
        case .passage: "passage"
        case .chords, .unset: "loop"
        }
    }

    // MARK: - The visit (D2, D5)

    /// D2's third line, once a pass is counted: the passes outlast the count sheet, not the visit. `nil`
    /// with none.
    static func passesSoFar(_ count: Int) -> String? {
        guard count > 0 else { return nil }
        return "\(count) \(count == 1 ? "pass" : "passes") counted this visit. They're still there when you open it."
    }

    /// Beside Clear in the count sheet (D4): which pass *Save* keeps, now that Save is up in the bar.
    static func saveKeeps(pass: Int?) -> String? {
        pass.map { "Save keeps pass \($0)" }
    }

    /// What VoiceOver hears when Save closes the sheet (D5), in place of the mockup's toast.
    static func saved(count: Int, chords: Bool) -> String {
        let noun = chords ? (count == 1 ? "chord" : "chords") : (count == 1 ? "note" : "notes")
        return "Saved, \(count) \(noun). Next, name \(count == 1 ? "it" : "them")."
    }
}
