import Foundation

/// **What Draw your own's shut *Techniques* row says** (ADR 0340): the techniques on the note they go on,
/// the way in, the bend and its shape, and vibrato, so the row can stay shut and still say what's there.
/// That note is the one *Into it*, *Bend* and *Vibrato* change (`NeckCursor.marked`): the note in hand, or the
/// note just placed while the + has moved on past it.
///
/// Pure and SwiftUI-free (AGENTS.md); the row is `EditorDisclosureHeader`, which shows the first two and
/// counts the rest.
enum NeckTechniques {
    /// The techniques on the marked note, in the order the controls run: the way in, the bend, *Pre-bend*,
    /// *Release*, *Vibrato*, *Slide off*. Empty for a plain picked note, a rest, or the empty +.
    static func parts(labels: [PieceLabel?], cursor: NeckCursor) -> [String] {
        let marked = cursor.marked(count: labels.count)
        guard labels.indices.contains(marked), let notes = labels[marked]?.frettedNotes, !notes.isEmpty else {
            return []
        }
        var parts: [String] = []
        let ways = IntoChoice.allCases.filter { $0 != .picked }
        if let way = ways.first(where: { NeckJoin.holds($0, into: marked, of: labels) }) {
            parts.append(way.title)
        }
        if let note = NeckEditing.ringedNote(labels: labels, cursor: cursor) {
            if note.bendSize != .unbent { parts.append(bendWords(note.bendSize)) }
            if note.bend > 0, note.preBent { parts.append("Pre-bend") }
            if note.bend > 0, note.releases { parts.append("Release") }
            if note.vibrato { parts.append("Vibrato") }
        }
        if NeckEditing.slideOff(labels: labels, cursor: cursor) != nil { parts.append("Slide off") }
        return parts
    }

    /// What the row says, shut: the techniques, or that the note has none. *None on this note* for the note
    /// in hand; *None on note 4* for the note just placed, since the + is lit and "this" would read as the +.
    /// With no note to put one on, the empty + or a rest, it says to place one, as *Into it* does.
    static func summary(labels: [PieceLabel?], cursor: NeckCursor) -> [String] {
        let parts = parts(labels: labels, cursor: cursor)
        guard parts.isEmpty else { return parts }
        let marked = cursor.marked(count: labels.count)
        guard labels.indices.contains(marked), labels[marked]?.frettedNotes.isEmpty == false else {
            return ["Place a note first"]
        }
        return [marked == cursor.active ? "None on this note" : "None on note \(marked + 1)"]
    }

    /// A bend as the summary says it: *¼ bend*, *½ bend*, *Whole bend*, *1½ bend*.
    static func bendWords(_ size: FrettedNote.BendSize) -> String {
        size == .unbent ? "" : bendTitle(size) + " bend"
    }

    /// What a bend button says: *None*, *¼*, *½*, *Whole*, *1½* (steps).
    static func bendTitle(_ size: FrettedNote.BendSize) -> String {
        switch size {
        case .unbent: "None"
        case .quarter: "¼"
        case .half: "½"
        case .whole: "Whole"
        case .wholeAndHalf: "1½"
        }
    }
}
