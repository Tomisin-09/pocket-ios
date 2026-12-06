import Foundation

/// A tab being written (ADR 0235 D3, D4): the shared row draft over a tab's content. What only a tab does,
/// its bar lines and sections, is below; the slot, the neck and the strip are `NoteRowDraft`'s.
typealias TabDraft = NoteRowDraft<TabContent>

extension NoteRowDraft where Content == TabContent {
    /// *Bar line* at the lit chip. Refused before the first note and where a section starts.
    mutating func toggleBar() {
        let lit = position
        change { $0.togglingBar(at: lit) }
    }

    /// *Section* at the lit chip: start or rename one, or with `nil` take the heading off, keeping its bar.
    mutating func setSection(_ name: String?) {
        let lit = position
        change { $0.settingSection(at: lit, name: name) }
    }

    // MARK: - Undo (ADR 0234 D6, for a tab)

    /// The draft as a step of the history: its content, and the note picked, or the end.
    var step: TabStep { TabStep(content: content, active: selected ?? count) }

    /// A step put back: on the note it changed, else where it was.
    mutating func restore(_ step: TabStep) {
        change { _ in step.content }
        land(on: step.active)
    }
}

/// One step of the writer's history: the whole content (notes, bar lines, sections), so a heading taken off
/// comes back with its notes as one step; the strings, since a new instrument clears the frets and undoing
/// it has to bring the strings back with them; and where the writer was.
struct TabStep: EditStep {
    var content: TabContent
    /// The note picked, or the note count for the + at the end.
    var active: Int
    /// The strings, set by the writer, which holds them (`TabDraft` doesn't).
    var openMidi: [Int] = []
    var tuningLabel = ""

    func changes(_ other: TabStep) -> Bool { content != other.content || openMidi != other.openMidi }

    /// The first note that differs, by its note, its length or its tie (ADR 0341 D9), so what changed is in
    /// front of the player; where it was when only a bar line, a heading or the time signature did, the + at
    /// the end included.
    func landing(from current: TabStep) -> Int {
        let now = current.content
        let then = content
        let shared = min(now.count, then.count)
        let differing = (0..<shared).first { now.differs(from: then, at: $0) }
            ?? (now.count == then.count ? nil : shared)
        if let differing, differing < then.count { return differing }
        return min(active, then.count)
    }
}

extension TabContent {
    /// Whether note `index` is written differently in `other`: another note, length or tie.
    func differs(from other: TabContent, at index: Int) -> Bool {
        labels[index] != other.labels[index] || lengths[index] != other.lengths[index]
            || ties[index] != other.ties[index]
    }
}
