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
    ///
    /// **A loop grown since it was counted** (ADR 0376, `newPart`) has counting to do again, so Count is next,
    /// and a step that would have been next waits as later: there's only ever one next.
    static func steps(labels: [PieceLabel?]?, chords: Bool, newPart: Bool = false) -> [Step] {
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
        guard newPart else { return steps }
        return [Step(title: "Count", state: .next)]
            + steps.dropFirst().map { Step(title: $0.title, state: $0.state == .next ? .later : $0.state) }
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
        "Saved, \(count) \(noun(count, chords: chords)). Next, name \(count == 1 ? "it" : "them")."
    }

    /// *note* or *notes*, *chord* or *chords*.
    private static func noun(_ count: Int, chords: Bool) -> String {
        chords ? (count == 1 ? "chord" : "chords") : (count == 1 ? "note" : "notes")
    }

    // MARK: - A resized loop (ADR 0376)

    /// Where *Name the notes* opens (D7): the first unnamed note, or the first note when none or all are named.
    static func firstToName(_ labels: [PieceLabel?]) -> Int {
        labels.firstIndex { $0 == nil } ?? 0
    }

    /// The line over *Count the new part* (D3): *The loop is longer than when you counted it: 3.2 s more at the
    /// end.* `nil` when it hasn't grown.
    static func grown(_ parts: [PieceFit.NewPart]) -> String? {
        guard let first = parts.first else { return nil }
        let said = parts.count > 1
            ? "\(seconds(first.length)) more at the start and \(seconds(parts[1].length)) at the end"
            : "\(seconds(first.length)) more at the \(first.side == .start ? "start" : "end")"
        return "The loop is longer than when you counted it: \(said)."
    }

    /// *3.2 s*, with a no-break space, so the number and its unit never wrap apart.
    private static func seconds(_ value: TimeInterval) -> String {
        String(format: "%.1f\u{00A0}s", value)
    }

    /// The line over *Take them out* (D6): *3 notes are past the loop's end now.* `nil` when every note is in
    /// the loop.
    static func outside(_ fit: PieceFit, chords: Bool) -> String? {
        guard !fit.outside.isEmpty else { return nil }
        if fit.noneInside { return "None of this piece is in the loop now." }
        let count = fit.outside.count
        let place = fit.before.isEmpty ? "past the loop's end"
            : fit.after.isEmpty ? "before the loop's start" : "outside the loop"
        return "\(count) \(noun(count, chords: chords)) \(count == 1 ? "is" : "are") \(place) now."
    }

    /// The button that takes them out (D6).
    static func trimButton(count: Int) -> String {
        count == 1 ? "Take it out" : "Take them out"
    }

    /// What the card says after a trim, until you leave (D6), and what VoiceOver hears.
    static func trimmed(count: Int, chords: Bool) -> String {
        "Took \(count) \(noun(count, chords: chords)) out. The whole piece is in Versions."
    }

    /// What VoiceOver hears once the new part is saved (D4), or *No new notes* is (D5).
    static func added(count: Int, chords: Bool) -> String {
        guard count > 0 else { return "Nothing added. The piece covers the whole loop." }
        return "Added \(count) \(noun(count, chords: chords)). Next, name \(count == 1 ? "it" : "them")."
    }

    /// The count sheet's line under its title, counting a new part (D3).
    static func newPartAsk(chords: Bool) -> String {
        "tap once for every \(chords ? "chord" : "note") in the part you added"
    }

    /// Under the pass rows, counting a new part (D3): what the shaded part of each row is.
    static func newPartLead(_ side: PieceFit.Side) -> String {
        switch side {
        case .end:
            "It plays from a moment before the new part, shaded on each row, so you hear the way in. Taps there "
                + "aren't counted."
        case .start:
            "It plays on a moment past the new part, shaded on each row, so you hear it run into what you counted. "
                + "Taps there aren't counted."
        }
    }

    /// What the pad says to a tap in the lead-in (D3).
    static func newPartNudge(_ side: PieceFit.Side) -> String {
        side == .end ? "Wait for the new part" : "That part's counted"
    }
}
