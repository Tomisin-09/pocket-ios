import Foundation
import SwiftData

/// Reads a chord, a progression or a tab somebody sent (ADR 0394 D3), or a metronome preset (`+Preset`, ADR 0415), and
/// works out where it lands.
///
/// **What lands is what was sent, or nothing does.** A drill whose content can't be read falls back to the plain
/// metronome. These *are* their content, so there's nothing to fall back to: a chord quality this build doesn't
/// know would play as major, and a note it doesn't know would be drawn as an unnamed one. Those say *made by a newer
/// version*. A number that's only out of range is held, as ADR 0356 D2 has it.
@MainActor
enum ReceivedToolkitBuilder {
    private typealias Limits = ReceivedPracticeLimits

    /// A checked file whose kind is one of the four.
    static func received(_ payload: SharedPractice) -> Result<ReceivedToolkitItem, ReceiveFailure> {
        switch payload.kind {
        case .chord: chord(payload)
        case .progression: progression(payload)
        case .tab: tab(payload)
        case .preset: preset(payload)
        default: .failure(.unsupportedKind)
        }
    }

    // MARK: - Reading each

    private static func chord(_ payload: SharedPractice) -> Result<ReceivedToolkitItem, ReceiveFailure> {
        guard let record = payload.savedChords?.first, let raw = record.voicing else {
            return .failure(.incomplete(.chord))
        }
        // Counted before it's held, which cuts a chord to six strings.
        guard let frets = raw["frets"]?.items else { return .failure(.corrupt) }
        guard ToolkitContent.isANeck(frets.count) else { return .failure(.newer) }
        guard let data = ArchiveRestoreWriter.templateData(raw),
              var voicing = (try? JSONDecoder().decode(ChordVoicing.self, from: data))?.held else {
            return .failure(.corrupt)
        }
        voicing.name = record.name.isEmpty ? Limits.name(voicing.name) : record.name
        return checked(.chord(voicing), named: voicing.name, from: payload)
    }

    private static func progression(_ payload: SharedPractice) -> Result<ReceivedToolkitItem, ReceiveFailure> {
        guard let record = payload.savedProgressions?.first, let raw = record.payload else {
            return .failure(.incomplete(.progression))
        }
        if isNewer(raw, than: SavedProgressionPayload.currentVersion) { return .failure(.newer) }
        guard let steps = raw["steps"]?.items else { return .failure(.corrupt) }
        guard steps.count <= Limits.mostProgressionChords else { return .failure(.tooLarge) }
        // A quality this build doesn't know reads as major in the player's own library, where losing the row is worse.
        guard steps.allSatisfy({ ChordGrip.Quality(rawValue: $0["quality"]?.word ?? "") != nil }) else {
            return .failure(.newer)
        }
        guard let data = ArchiveRestoreWriter.templateData(raw),
              let read = SavedProgressionPayload.decoded(from: data) else { return .failure(.corrupt) }
        return checked(.progression(SavedProgressionPayload(steps: read.steps, tonic: read.tonic)),
                       named: record.name, from: payload)
    }

    private static func tab(_ payload: SharedPractice) -> Result<ReceivedToolkitItem, ReceiveFailure> {
        guard let record = payload.writtenTabs?.first, let raw = record.payload else {
            return .failure(.incomplete(.tab))
        }
        if isNewer(raw, than: WrittenTabPayload.currentVersion) { return .failure(.newer) }
        guard let notes = raw["labels"]?.items else { return .failure(.corrupt) }
        let lists = [notes] + ["bars", "sections", "openMidi", "lengths", "ties"].compactMap { raw[$0]?.items }
        guard lists.allSatisfy({ $0.count <= Limits.mostTabNotes }) else { return .failure(.tooLarge) }
        guard let data = ArchiveRestoreWriter.templateData(raw), let read = WrittenTabPayload.decoded(from: data) else {
            return .failure(.corrupt)
        }
        guard readsWhole(raw, notes: notes, as: read), let strings = read.openMidi,
              let instrument = Instrument.allCases.first(where: { $0.stringCount == strings.count }) else {
            return .failure(.newer)
        }
        // Built again as the writer builds one: tidied, and its strings named by Red Moon and not by the file.
        let tuning = PieceTuning.label(openMidi: strings, near: instrument.displayName)
        let tab = WrittenTabPayload(content: Limits.words(in: read).content, openMidi: strings, tuningLabel: tuning)
        return checked(.tab(tab), named: record.title, from: payload)
    }

    /// Whether every note, and every part of the tab the file has, came through, and every mark is one this build knows.
    private static func readsWhole(_ raw: JSONValue, notes: [JSONValue], as read: WrittenTabPayload) -> Bool {
        let kept = ["bars": read.bars != nil, "sections": read.sections != nil, "openMidi": read.openMidi != nil,
                    "lengths": read.lengths?.count == notes.count, "ties": read.ties != nil,
                    "meter": read.meter != nil]
        return kept.allSatisfy { key, isKept in isKept || (raw[key] ?? .null) == .null }
            && zip(notes, read.labels).allSatisfy { $0 == .null || $1 != nil }
            && [nil, .null, .integer(4), .integer(8)].contains(raw["meter"]?["noteValue"])
            && notes.allSatisfy(knowsTheMarks)
    }

    /// The decoder reads a bend, a join or a lead-in it doesn't know as none, so the player's own tab keeps the note. From
    /// somebody else that would be drawing it as something it isn't (D2).
    private static func knowsTheMarks(of note: JSONValue) -> Bool {
        let into = note["into"] ?? .null
        guard into == .null || Join(rawValue: into.word ?? "") != nil else { return false }
        return (note["notes"]?.items ?? [note]).allSatisfy { one in
            let sizes = [one["bend"], one["release"]].map { $0 ?? .null }
            let leadIn = one["leadIn"] ?? .null
            let slideOff = one["slideOff"] ?? .null
            return sizes.allSatisfy { $0 == .null || FrettedNote.bends.map(JSONValue.integer).contains($0) }
                && (leadIn == .null || reads(leadIn, as: LeadIn.self))
                && (slideOff == .null || SlideOff(rawValue: slideOff.word ?? "") != nil)
        }
    }

    private static func reads(_ value: JSONValue, as type: (some Decodable).Type) -> Bool {
        ArchiveRestoreWriter.templateData(value).flatMap { try? JSONDecoder().decode(type, from: $0) } != nil
    }

    /// A key that changed what's read or heard raised its own version (D2), so one above this build's isn't read.
    private static func isNewer(_ raw: JSONValue, than version: Int) -> Bool {
        guard case let .integer(written)? = raw["version"] else { return false }
        return written > version
    }

    static func checked(_ content: ToolkitContent, named name: String,
                        from payload: SharedPractice) -> Result<ReceivedToolkitItem, ReceiveFailure> {
        if let refusal = content.refusal { return .failure(refusal) }
        return .success(ReceivedToolkitItem(content: content, name: name, senderName: payload.senderName,
                                            appVersion: payload.appVersion, exportedAt: payload.exportedAt))
    }

    // MARK: - Where it lands

    /// Pure: what's on the shelf comes in, so every case is a test with no store.
    ///
    /// A progression and a tab are named as a song is (ADR 0236 D5): *Chorus idea - Ade copy* beside one you have. A
    /// chord keeps its own name, since that name is the chord's and is drawn over it wherever it's used; My chords
    /// already holds two shapes under one name. Only the very same name is a clash there: Cm7 isn't CM7. A metronome preset
    /// keeps its name too: it has to fit on the metronome's screen, and *Slow shuffle - Ade copy* doesn't.
    static func landing(_ item: ReceivedToolkitItem, among shelf: [ToolkitShelfItem]) -> ToolkitLanding {
        let wanted = item.displayName
        let name = SongCopyName.title(for: wanted, sender: item.senderName, existing: shelf.map(\.name))
        let isHere = shelf.contains {
            $0.content.isSame(as: item.content) && SongCopyName.isCopy($0.name, of: wanted, sender: item.senderName)
        }
        guard item.content.kind == .chord || item.content.kind == .preset else {
            return ToolkitLanding(name: name, clashes: name != wanted, isHere: isHere)
        }
        return ToolkitLanding(name: wanted, clashes: shelf.contains { $0.name == wanted }, isHere: isHere)
    }

    /// What My chords, My progressions, My tabs or the metronome's Presets holds.
    static func shelf(for kind: SharedPracticeKind, in context: ModelContext) -> [ToolkitShelfItem] {
        switch kind {
        case .chord:
            let mine = (try? context.fetch(FetchDescriptor<SavedChord>())) ?? []
            return mine.map { ToolkitShelfItem(name: $0.name, content: .chord($0.voicing)) }
        case .progression:
            let mine = (try? context.fetch(FetchDescriptor<SavedProgression>())) ?? []
            return mine.map { ToolkitShelfItem(name: $0.name, content: .progression($0.payload)) }
        case .tab:
            let mine = (try? context.fetch(FetchDescriptor<WrittenTab>())) ?? []
            return mine.map { ToolkitShelfItem(name: $0.displayTitle, content: .tab($0.payload)) }
        case .preset:
            let mine = (try? context.fetch(FetchDescriptor<MetronomePreset>())) ?? []
            return mine.map { ToolkitShelfItem(name: $0.name, content: .preset($0.setting)) }
        case .routine, .exercise, .song:
            return []
        }
    }

    /// The row it becomes, **uninserted**, with an id and dates of its own (ADR 0188 D1). An unnamed tab with nothing
    /// to clash with keeps no name, as one of the player's own has none.
    static func landed(_ item: ReceivedToolkitItem, named name: String, at now: Date = .now) -> any PersistentModel {
        switch item.content {
        case let .chord(voicing):
            var named = voicing
            named.name = name
            let chord = SavedChord(named)
            chord.createdAt = now
            return chord
        case let .progression(payload):
            return SavedProgression(name: name, createdAt: now, stepsData: payload.encoded)
        case let .tab(payload):
            let title = item.name.isEmpty && name == item.content.untitled ? "" : name
            return WrittenTab(title: title, createdAt: now, changedAt: now, tabData: payload.encoded)
        case let .preset(setting):
            let preset = MetronomePreset(name: name, setting: setting)
            preset.createdAt = now
            return preset
        }
    }
}

// MARK: - The file's own JSON, before it's believed

private extension JSONValue {
    subscript(key: String) -> JSONValue? {
        guard case let .object(fields) = self else { return nil }
        return fields[key]
    }

    var items: [JSONValue]? {
        guard case let .array(items) = self else { return nil }
        return items
    }

    var word: String? {
        guard case let .string(word) = self else { return nil }
        return word
    }
}
