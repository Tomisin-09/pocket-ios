import Foundation

/// **How a generated run comes round** (ADR 0367 D1): straight from its last note into its first, as every
/// run always has, or after a rest that brings the next time through in on beat 1. A key of the four run
/// recipes (`FretboardRun`, `ScaleRun`, `ArpeggioRun`, `TriadRun`), read through each one's `repeats`.
///
/// **Optional in the payload** (D9). Each recipe stores it String-backed (ADR 0036) as `repeatsRaw`, written
/// only when the run rests, so a run that goes straight on encodes exactly as it did before Repeats existed.
/// A recipe with no key goes straight on (D3), and so does a value this build doesn't know.
///
/// Pure and Foundation-only (AGENTS.md): what the rest comes to is worked out here, in slots of the run's own
/// rhythm, and unit-tested in `RunRepeatsTests`.
enum RunRepeats: String, CaseIterable, Identifiable, Sendable {
    /// The last note leads straight into the first. A new run's value, and what no value reads as (D3).
    case straightOn
    /// Rests until the bar line, so every time through starts on beat 1. No rest if it ends there already.
    case onBeatOne
    /// Rests until the bar line, then one bar more: a breath even for a run that fills whole bars.
    case afterABarsRest

    var id: String { rawValue }

    /// The value a recipe stored, or `nil` when it stored none. Missing or unknown reads as *Straight on*.
    init(storage raw: String?) { self = raw.flatMap(Self.init(rawValue:)) ?? .straightOn }

    /// What a recipe stores for this value: nothing for *Straight on*, so a run that doesn't rest keeps the
    /// payload it always had.
    var storage: String? { rests ? rawValue : nil }

    /// The menu's words (D8).
    var label: String {
        switch self {
        case .straightOn: return "Straight on"
        case .onBeatOne: return "On beat 1"
        case .afterABarsRest: return "After a bar's rest"
        }
    }

    /// The ⓘ beside the row: what each value does, a line each, named in the menu's own words so the two
    /// can't drift apart (added after the phone pass, 2026-12-14).
    static var info: String {
        "How the run comes round.\n"
            + "\(straightOn.label): the last note leads straight into the first.\n"
            + "\(onBeatOne.label): it rests until the bar line, so every time through starts on beat 1.\n"
            + "\(afterABarsRest.label): it rests until the bar line, then one bar more."
    }

    /// Whether the run rests before it repeats, and so comes home first (D2).
    var rests: Bool { self != .straightOn }

    /// What an editor's collapsed summary adds (D8): the value, unless the run goes straight on.
    var summaryPart: String? { rests ? label : nil }
}

// MARK: - What the rest comes to (pure)

extension RunRepeats {
    /// The slots in one bar of a run: its notes per beat, times the exercise's beats per bar. A 7/8 bar of
    /// eighths at two notes a beat is 14.
    static func slotsPerBar(notesPerBeat: Int, beatsPerBar: Int) -> Int {
        max(1, notesPerBeat) * max(1, beatsPerBar)
    }

    /// The rest slots after `slots` slots of a run, in its own rhythm (D1): to the bar line, and a bar more
    /// after a bar's rest. A run that goes straight on, and a run of nothing, don't rest.
    func restSlots(afterSlots slots: Int, notesPerBeat: Int, beatsPerBar: Int) -> Int {
        guard rests, slots > 0 else { return 0 }
        let perBar = Self.slotsPerBar(notesPerBeat: notesPerBeat, beatsPerBar: beatsPerBar)
        let toBarLine = (perBar - slots % perBar) % perBar
        return self == .afterABarsRest ? toBarLine + perBar : toBarLine
    }

    /// The way down of an up-and-back run, as indices into its way up, in the order they play (D2).
    ///
    /// Going straight on, it leaves off the peak, just played, and the home note, because the next time
    /// through starts on it: `[1, 2, 3, 4]` comes back `3, 2`. A run that rests comes home first, so its way
    /// down ends on the note it started from: `3, 2, 1`. A way up of one note has no way down.
    func descentIndices(ascentCount count: Int) -> [Int] {
        if rests { return count >= 2 ? Array((0..<(count - 1)).reversed()) : [] }
        return count > 2 ? Array((1..<(count - 1)).reversed()) : []
    }

    /// The line under the Repeats row (D8): what the rest comes to for a run of `slots` slots. `nil` when it
    /// goes straight on, or plays nothing yet.
    func line(afterSlots slots: Int, notesPerBeat: Int, beatsPerBar: Int) -> String? {
        guard rests, slots > 0 else { return nil }
        let perBar = Self.slotsPerBar(notesPerBeat: notesPerBeat, beatsPerBar: beatsPerBar)
        let toBarLine = (perBar - slots % perBar) % perBar
        let notes = toBarLine == 1 ? "1 note" : "\(toBarLine) notes"
        switch self {
        case .straightOn:
            return nil
        case .onBeatOne:
            return toBarLine == 0
                ? "Ends on the bar line, so it starts again on beat 1 with no rest."
                : "Rests for \(notes), then starts again on beat 1."
        case .afterABarsRest:
            return toBarLine == 0
                ? "Rests for a bar, then starts again on beat 1."
                : "Rests for \(notes) and a bar, then starts again on beat 1."
        }
    }
}

// MARK: - A drill with its rest

extension FretboardDrill {
    /// This drill with a run's rest on the end (ADR 0367 D1), in its own rhythm: rest slots to the bar line,
    /// and a bar more after a bar's rest. The board's lists grow with it: a rest keeps the last note's pass,
    /// so the focus doesn't move while nothing plays, and sounds no companions.
    ///
    /// A drill with a length per note is a drawn one, whole bars already (0336 D3), so it comes back as it
    /// is. A generated run never has lengths.
    func resting(_ repeats: RunRepeats, beatsPerBar: Int) -> FretboardDrill {
        guard lengths == nil else { return self }
        let rest = repeats.restSlots(afterSlots: noteCount, notesPerBeat: notesPerBeat, beatsPerBar: beatsPerBar)
        guard rest > 0 else { return self }
        var padded = self
        padded.notes += Array(repeating: nil, count: rest)
        padded.noteGroups = noteGroups.map { $0 + Array(repeating: $0.last ?? 0, count: rest) }
        padded.companions = companions.map { $0 + Array(repeating: [], count: rest) }
        return padded
    }
}
