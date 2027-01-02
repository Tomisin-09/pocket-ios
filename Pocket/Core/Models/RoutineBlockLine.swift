import Foundation

/// One block of a routine in words (ADR 0393): what the routine's own list, the preview of one you were sent, and
/// the page it's read on all say. Made in one place, so the three can't come to disagree.
struct RoutineBlockLine: Equatable, Identifiable {
    enum Kind { case unit, rest, skipped }

    /// `.run` is the routine screen's own words. The other two are read by someone who may never have opened a drill,
    /// so a drill gives its target alone, and `.kept` says which songs still need a recording.
    enum Wording { case run, preview, kept }

    /// The block's own.
    let id: UUID
    let title: String
    let detail: String?
    let symbolName: String
    let kind: Kind
    let reps: Int
    /// It captures a take while it runs, by the same rule `RoutineSessionPlayer.stage(for:)` acts on
    /// (`RoutineItem.canRecordTake`), so a badge and its block can't disagree about it (ADR 0180 D2).
    let recordsTake: Bool
    /// It won't run because what it plays never crossed, and not because it was deleted: the one that says *not on
    /// this device*.
    let wasNotSent: Bool

    /// Whether it says how many times it runs (ADR 0076): only a block that plays, and only more than once.
    var repeats: Bool { kind == .unit && reps > 1 }

    /// What VoiceOver says for its row: the name, the line under it, and what its badges show. The editor says the repeats
    /// itself, as what its button sets.
    func spoken(sayingRepeats: Bool = true) -> String {
        [title, detail, sayingRepeats && repeats ? "Repeats \(reps) times" : nil, recordsTake ? "Records a take" : nil]
            .compactMap { $0 }.joined(separator: ". ")
    }
}

@MainActor
extension RoutineBlockLine {

    init(_ item: RoutineItem, wording: Wording = .run) {
        id = item.uid
        title = Self.title(of: item)
        detail = Self.detail(of: item, wording)
        symbolName = Self.symbol(of: item)
        kind = item.kind == .rest ? .rest : item.isOrphaned ? .skipped : .unit
        reps = item.effectiveReps
        recordsTake = item.recordsTake && item.canRecordTake
        wasNotSent = item.isOrphaned && Self.carriedLabel(of: item) != nil
    }

    private static func symbol(of item: RoutineItem) -> String {
        if item.kind == .rest { return "pause.fill" }
        if item.isOrphaned { return "questionmark" }
        if let exercise = item.exercise { return exercise.template.iconName }
        // A loop block carries a mode (ADR 0104, 0135), and each draws its own glyph.
        if item.loop != nil { return item.loopRunMode == .trainer ? "repeat" : item.loopRunMode.symbolName }
        return item.song == nil ? "questionmark" : "music.note"
    }

    /// The unit's name, *Rest*, or what a block that won't run was. One that **arrived named** says so (ADR 0188 S2): a
    /// routine somebody sent reads *Chorus — Slow Bend*, not *Unit removed*, because their audio staying with them is a
    /// different fact from a unit having been deleted, and the player needs the name to know what to put there.
    private static func title(of item: RoutineItem) -> String {
        if item.kind == .rest { return "Rest" }
        if item.isOrphaned { return carriedLabel(of: item) ?? "Unit removed" }
        if let exercise = item.exercise { return exercise.name.isEmpty ? "Untitled exercise" : exercise.name }
        if let loop = item.loop { return loop.name.isEmpty ? "Untitled loop" : loop.name }
        if let song = item.song { return song.title.isEmpty ? "Untitled song" : song.title }
        return carriedLabel(of: item) ?? "Unit removed"
    }

    /// The label an orphan arrived with, or `nil`, trimmed and checked in **one** place, because the title and the line
    /// under it both turn on it. A label of nothing but spaces (this door reads files the app didn't write) would
    /// otherwise say *Unit removed* over a line claiming it was somebody else's audio.
    private static func carriedLabel(of item: RoutineItem) -> String? {
        guard let label = item.orphanLabel?.trimmingCharacters(in: .whitespaces), !label.isEmpty else { return nil }
        return label
    }

    private static func detail(of item: RoutineItem, _ wording: Wording) -> String? {
        if item.kind == .rest { return "Breather" }
        // Two reasons a block won't run, told apart only here: it was deleted, or it never crossed (ADR 0188 D4). Both
        // are skipped, and only one is something the player can do anything about.
        if item.isOrphaned {
            return carriedLabel(of: item) == nil ? "Skipped — the unit was deleted" : "Skipped — not on this device"
        }
        if let exercise = item.exercise {
            let label = wording == .run ? exercise.commandProgressLabel : exercise.targetLabel
            return label.isEmpty ? nil : label
        }
        if let loop = item.loop {
            // The trainer is what a loop block has always meant, so only the other modes are named (ADR 0104, 0135).
            let mode = item.loopRunMode == .trainer ? nil : item.loopRunMode.label
            return joined([mode, loop.song?.title, missing(loop.song, wording)])
        }
        if let song = item.song {
            return joined([song.artist.isEmpty ? "Play-along" : song.artist, missing(song, wording)])
        }
        return nil
    }

    private static func joined(_ parts: [String?]) -> String? {
        let said = parts.compactMap { $0 }
        return said.isEmpty ? nil : said.joined(separator: " · ")
    }

    /// *add your recording*, on the page of a routine you keep, until its song has one.
    private static func missing(_ song: Song?, _ wording: Wording) -> String? {
        guard wording == .kept, let song, !song.hasImportedAudio, !song.playsGeneratedSample else { return nil }
        return "add your recording"
    }
}

/// *5 blocks, about 7 minutes*. Counts every block, rests too, as the numbers down the list do.
enum RoutineSizeLine {
    static func text(blocks: Int, minutes: Int) -> String {
        guard minutes > 0 else { return count(blocks) }
        return "\(count(blocks)), about \(minutes == 1 ? "1 minute" : "\(minutes) minutes")"
    }

    /// *5 blocks, ~7 min*, on a small widget (ADR 0406).
    static func short(blocks: Int, minutes: Int) -> String {
        minutes > 0 ? "\(count(blocks)), ~\(minutes) min" : count(blocks)
    }

    private static func count(_ blocks: Int) -> String { blocks == 1 ? "1 block" : "\(blocks) blocks" }
}
