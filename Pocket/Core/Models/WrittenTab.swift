import Foundation
import SwiftData

/// **A tab the player wrote on the neck** (ADR 0235 D1, D8), kept in Toolkit ▸ *My tabs*. It belongs to no
/// song and no loop, and nothing plays it.
///
/// Built on `SavedProgression`'s pattern (ADR 0218): the content lives in an encoded blob (`tabData`), never
/// a stored custom type, which keeps `PieceLabel` out of the schema (`docs/swiftdata-gotchas.md`); `title`
/// and `changedAt` are primitive columns so the list sorts and shows without decoding. A business `uid`,
/// and a declaration default on every other non-optional attribute: a new entity is additive, so ADR 0189's
/// criteria have nothing to ask of it.
@Model
final class WrittenTab {
    /// Stable business id: list identity and the archive's key (never `persistentModelID`, ADR 0090).
    var uid: UUID

    /// What the player calls it. Empty until they name it; the list says *Untitled tab*.
    var title: String = ""

    var createdAt: Date = Date.now

    /// When it last changed. The list puts the tab changed last at the top.
    var changedAt: Date = Date.now

    /// A `WrittenTabPayload` as JSON. Read through `payload`.
    var tabData: Data = Data()

    init(uid: UUID = UUID(), title: String = "", createdAt: Date = .now, changedAt: Date = .now,
         tabData: Data = Data()) {
        self.uid = uid
        self.title = title
        self.createdAt = createdAt
        self.changedAt = changedAt
        self.tabData = tabData
    }

    /// The decoded content, or an empty tab for a blob this build can't read at all: the list still shows
    /// the title.
    var payload: WrittenTabPayload {
        WrittenTabPayload.decoded(from: tabData) ?? WrittenTabPayload(content: TabContent())
    }

    /// What the list and the reading view call it.
    var displayTitle: String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? WrittenTab.untitled : trimmed
    }

    static let untitled = "Untitled tab"

    /// Write new content, stamped as changed now.
    func write(_ payload: WrittenTabPayload, at now: Date = .now) {
        tabData = payload.encoded
        changedAt = now
    }
}

/// What `WrittenTab.tabData` holds (ADR 0235 D8): the notes in order, the bar lines and sections between
/// them, and the strings they were placed on. Versioned for a decode-time upgrade, never a store migration.
///
/// A note of a kind this build can't read decodes as `nil`, an unnamed note, rather than losing the tab: the
/// same leniency `PieceTranscription.Tap` has. Every field past `labels` is optional, so an older build
/// reads a newer tab and ignores what it doesn't know.
///
/// **Rhythm** (ADR 0341 D9) is three more optional keys, each written only when it says something:
/// `lengths` when a note isn't an eighth, `ties` (the tied notes' positions) when one is tied, and `meter`
/// when the tab has a time signature. A tab with none of them encodes exactly as before.
struct WrittenTabPayload: Codable, Equatable, Sendable {
    /// Raised by a key that changes what's read or heard: a tab somebody sends is refused above it (ADR 0394 D2).
    static let currentVersion = 1

    var version: Int = WrittenTabPayload.currentVersion
    var labels: [PieceLabel?]
    var bars: [Int]?
    var sections: [TabSection]?
    var openMidi: [Int]?
    var tuningLabel: String?
    var lengths: [Int]?
    var ties: [Int]?
    var meter: TabMeter?

    init(content: TabContent, openMidi: [Int]? = nil, tuningLabel: String? = nil) {
        labels = content.labels
        bars = content.bars.isEmpty ? nil : content.bars
        sections = content.sections.isEmpty ? nil : content.sections
        self.openMidi = openMidi
        self.tuningLabel = tuningLabel
        lengths = content.lengths.allSatisfy { $0 == TabContent.defaultLength } ? nil : content.lengths
        let tied = content.ties.indices.filter { content.ties[$0] }
        ties = tied.isEmpty ? nil : tied
        meter = content.meter
    }

    var content: TabContent {
        TabContent(labels: labels, bars: bars ?? [], sections: sections ?? [], lengths: fittedLengths,
                   ties: tiedFlags, meter: meter)
    }

    /// Ready to draw: its notes, bar lines, sections, strings and rhythm. The bar lines and headings are the tidied
    /// ones: a heading before the first note, which only a damaged backup can hold, stopped the app here (ADR 0394 D3).
    var notes: PieceNotes {
        let content = content
        return PieceNotes(labels: labels, openMidi: openMidi, tuningLabel: tuningLabel, bars: content.bars,
                          sections: content.sections, lengths: content.lengths, ties: content.ties,
                          meter: content.meter)
    }

    /// The stored lengths when they fit the notes, else `nil`, and every note an eighth: a list that doesn't
    /// match, from a damaged blob, is read as none rather than shifting the notes' rhythm.
    private var fittedLengths: [Int]? {
        guard let lengths, lengths.count == labels.count, lengths.allSatisfy({ $0 > 0 }) else { return nil }
        return lengths
    }

    private var tiedFlags: [Bool]? {
        guard let ties else { return nil }
        let tied = Set(ties)
        return labels.indices.map { tied.contains($0) }
    }

    private enum CodingKeys: String, CodingKey {
        case version, labels, bars, sections, openMidi, tuningLabel, lengths, ties, meter
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        version = try container.decodeIfPresent(Int.self, forKey: .version) ?? Self.currentVersion
        labels = try container.decode([LenientLabel].self, forKey: .labels).map(\.label)
        bars = try? container.decodeIfPresent([Int].self, forKey: .bars)
        sections = try? container.decodeIfPresent([TabSection].self, forKey: .sections)
        openMidi = try? container.decodeIfPresent([Int].self, forKey: .openMidi)
        tuningLabel = try? container.decodeIfPresent(String.self, forKey: .tuningLabel)
        lengths = try? container.decodeIfPresent([Int].self, forKey: .lengths)
        ties = try? container.decodeIfPresent([Int].self, forKey: .ties)
        meter = try? container.decodeIfPresent(TabMeter.self, forKey: .meter)
    }

    var encoded: Data { (try? JSONEncoder().encode(self)) ?? Data() }

    /// Held as it's read (ADR 0394 D3), so nothing past here meets a note that isn't on the neck.
    static func decoded(from data: Data) -> WrittenTabPayload? {
        (try? JSONDecoder().decode(WrittenTabPayload.self, from: data))?.held
    }
}

/// One note of a payload, read leniently: a label this build can't read is an unnamed note.
private struct LenientLabel: Decodable {
    let label: PieceLabel?

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        label = container.decodeNil() ? nil : try? container.decode(PieceLabel.self)
    }
}

// MARK: - In the list

extension WrittenTabPayload {
    /// The line under a tab's title in My tabs: *30 notes · 4/4 · 3 sections · Guitar · Standard*.
    var summary: String {
        let notes = labels.count
        guard notes > 0 else { return "No notes yet" }
        var parts = ["\(notes) note\(notes == 1 ? "" : "s")"]
        // With a time signature an empty note is a rest, and counted as one (ADR 0341 D9).
        if let meter {
            let rests = labels.filter { $0 == nil }.count
            parts = ["\(notes - rests) note\(notes - rests == 1 ? "" : "s")"
                     + (rests > 0 ? ", \(rests) rest\(rests == 1 ? "" : "s")" : ""), meter.name]
        }
        let sections = content.sections.filter { $0.start < notes }.count
        if sections > 0 { parts.append("\(sections) section\(sections == 1 ? "" : "s")") }
        if let tuningLabel { parts.append(tuningLabel) }
        return parts.joined(separator: " · ")
    }
}

extension WrittenTab {
    /// When it last changed, as the Journal says a day: *Today*, *Yesterday*, or the date.
    static func day(_ date: Date, now: Date = .now, calendar: Calendar = .current) -> String {
        if calendar.isDate(date, inSameDayAs: now) { return "Today" }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now),
           calendar.isDate(date, inSameDayAs: yesterday) { return "Yesterday" }
        return date.formatted(date: .abbreviated, time: .omitted)
    }
}
