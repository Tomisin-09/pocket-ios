import Foundation

/// Where an editor on the neck is (ADR 0235 D9): the note being named or written, the note the marks are
/// still on after a placement moved past it, a shape's ringed string, *Chords*, and *Into it* waiting for
/// a start. Name the notes and the tab writer both keep one, so the rules below read and write it the same
/// way for both.
struct NeckCursor: Equatable, Sendable {
    /// The note being named or written.
    var active: Int
    /// The note just placed, while the editor has moved on past it (ADR 0234 D3): the marks stay on it
    /// until the next note is placed or another is picked. `nil` whenever the marks go with `active`.
    var placedNote: Int?
    /// The string of the **ringed** note in a shape, the one bend and vibrato go on.
    var ringed: Int?
    /// **Chords** on the neck (0227 D4): one note per string, so a tap adds rather than replaces.
    var chordsOn = false
    /// *Into it* waiting for the neck to say where the note started (0227 D5, a lead-in).
    var awaitingStart: LeadInRequest?

    init(active: Int, placedNote: Int? = nil, ringed: Int? = nil, chordsOn: Bool = false,
         awaitingStart: LeadInRequest? = nil) {
        self.active = active
        self.placedNote = placedNote
        self.ringed = ringed
        self.chordsOn = chordsOn
        self.awaitingStart = awaitingStart
    }

    /// The note the marks go on: the one just placed while the editor has moved past it, else `active`.
    func marked(count: Int) -> Int {
        placedNote.flatMap { (0..<count).contains($0) ? $0 : nil } ?? active
    }

    /// Whether the note the marks go on carries its number: it does once the editor has moved past it,
    /// since it's then a neighbour, numbered top right (0234 D3). The marks lift clear of that corner
    /// (1.5, item 2c).
    func marksNoteIsNumbered(count: Int) -> Bool {
        marked(count: count) != active
    }
}

/// **What a touch on the neck does** (ADR 0227 D3–D5, 0230, 0234 D3), lifted out of Name the notes so the
/// tab writer can share it (ADR 0235 D9): place a note and move on, mark it, join it from the note before
/// or start it inside itself. Each rule takes the answers and the cursor and gives back both; the editor
/// writes the answers as one step of its history and keeps the cursor.
///
/// Pure and SwiftUI-free (AGENTS.md), so the rules are unit-tested.
enum NeckEditing {

    struct Edit: Equatable {
        var labels: [PieceLabel?]
        var cursor: NeckCursor
    }

    /// A tap on the neck, by `NeckPlacement`'s rules: with Chords off it replaces the note (which keeps its
    /// marks), with Chords on it builds a shape one note per string. With Chords off, **placing a note moves
    /// on** and the marks stay on it (`NamingCursor`). While *Into it* waits for where a note started, the
    /// tap says that instead.
    static func place(string: Int, fret: Int, labels: [PieceLabel?], cursor: NeckCursor) -> Edit {
        if let request = cursor.awaitingStart {
            return takeStart(string: string, fret: fret, for: request, labels: labels, cursor: cursor)
        }
        let active = cursor.active
        guard labels.indices.contains(active) else { return Edit(labels: labels, cursor: cursor) }
        let outcome = NeckPlacement.tap(string: string, fret: fret, on: labels[active], ringed: cursor.ringed,
                                        chords: cursor.chordsOn)
        return placed(outcome, at: active, labels: labels, cursor: cursor)
    }

    /// A tap on a string's ✕ (ADR 0262 D2), by `NeckPlacement.mute`: with Chords off the answer becomes that
    /// string muted and the editor **moves on**, as placing a note does; with Chords on it adds, swaps or
    /// takes out a ✕ in the chord. While *Into it* waits for a start it does nothing: a start is a fret.
    static func mute(string: Int, labels: [PieceLabel?], cursor: NeckCursor) -> Edit {
        let active = cursor.active
        guard cursor.awaitingStart == nil, labels.indices.contains(active) else {
            return Edit(labels: labels, cursor: cursor)
        }
        let outcome = NeckPlacement.mute(string: string, on: labels[active], ringed: cursor.ringed,
                                         chords: cursor.chordsOn)
        return placed(outcome, at: active, labels: labels, cursor: cursor)
    }

    /// Write what a placement gave back, and move on as placing does.
    private static func placed(_ outcome: NeckPlacement.Outcome, at active: Int, labels: [PieceLabel?],
                               cursor: NeckCursor) -> Edit {
        var labels = labels
        var cursor = cursor
        labels[active] = outcome.label
        cursor.ringed = outcome.ringed
        guard outcome.label.isOnTheNeck else { return Edit(labels: labels, cursor: cursor) }
        let move = NamingCursor.afterPlacing(at: active, count: labels.count, chords: cursor.chordsOn)
        // Where it doesn't move on (Chords on, the last note), the marks are the note's own again.
        cursor.placedNote = move.marked
        cursor.active = move.active
        return Edit(labels: labels, cursor: cursor)
    }

    /// The note bend and vibrato go on: the marked note, or a shape's ringed note (0227 D5).
    static func ringedNote(labels: [PieceLabel?], cursor: NeckCursor) -> FrettedNote? {
        let marked = cursor.marked(count: labels.count)
        let notes = labels.indices.contains(marked) ? labels[marked]?.frettedNotes ?? [] : []
        return notes.first { $0.string == cursor.ringed } ?? notes.last
    }

    /// Change the marks on the marked note, or on a shape's ringed note.
    static func mark(_ change: (inout FrettedNote) -> Void, labels: [PieceLabel?],
                     cursor: NeckCursor) -> [PieceLabel?] {
        let marked = cursor.marked(count: labels.count)
        guard labels.indices.contains(marked), case .fretted(var notes, let muted, let into) = labels[marked],
              !notes.isEmpty else { return labels }
        let index = notes.firstIndex { $0.string == cursor.ringed } ?? notes.count - 1
        change(&notes[index])
        var labels = labels
        labels[marked] = .fretted(notes, muted: muted, into: into)
        return labels
    }

    /// The way the marked note slides off, or `nil`: a shape's one way, whichever note is ringed.
    static func slideOff(labels: [PieceLabel?], cursor: NeckCursor) -> SlideOff? {
        let marked = cursor.marked(count: labels.count)
        guard labels.indices.contains(marked) else { return nil }
        return labels[marked]?.frettedNotes.compactMap(\.slideOff).first
    }

    /// Slide the marked note off, `way`, or take that off with `nil` (ADR 0420 D4). A hand slides the shape, so
    /// in a chord every note with a finger on it goes, not the ringed one alone.
    static func slideOff(_ way: SlideOff?, labels: [PieceLabel?], cursor: NeckCursor) -> [PieceLabel?] {
        let marked = cursor.marked(count: labels.count)
        guard labels.indices.contains(marked), case .fretted(var notes, let muted, let into) = labels[marked] else {
            return labels
        }
        for position in notes.indices { notes[position].slideOff = notes[position].canSlideOff ? way : nil }
        var labels = labels
        labels[marked] = .fretted(notes, muted: muted, into: into)
        return labels
    }

    /// The marked tap's notes that are where the tap before had them while the rest moved: a chord still ringing,
    /// not this tap's (ADR 0420 D2). Empty unless that's what stops a join.
    static func stillRinging(labels: [PieceLabel?], cursor: NeckCursor) -> [FrettedNote] {
        let marked = cursor.marked(count: labels.count)
        guard NeckJoin.blocker(into: marked, of: labels) == .someStill else { return [] }
        let before = labels[marked - 1]?.frettedNotes ?? []
        return (labels[marked]?.frettedNotes ?? []).filter { note in
            before.contains { $0.string == note.string && $0.fret == note.fret }
        }
    }

    /// *Take G9 out* (ADR 0420 D2): leave the marked tap only the notes that moved, so they can join from the tap
    /// before. No change when none is still ringing.
    static func takeOutStillRinging(labels: [PieceLabel?], cursor: NeckCursor) -> Edit {
        let still = Set(stillRinging(labels: labels, cursor: cursor).map(\.string))
        let marked = cursor.marked(count: labels.count)
        guard !still.isEmpty, case .fretted(let notes, let muted, let into)? = labels[marked] else {
            return Edit(labels: labels, cursor: cursor)
        }
        let moved = notes.filter { !still.contains($0.string) }
        var labels = labels
        var cursor = cursor
        labels[marked] = .fretted(moved, muted: muted, into: into)
        if !moved.contains(where: { $0.string == cursor.ringed }) { cursor.ringed = moved.last?.string }
        return Edit(labels: labels, cursor: cursor)
    }

    // MARK: - Into it (ADR 0230)

    /// Join from the tap before when it fits, else ask the neck for where the note started. Tapping the
    /// choice already held changes nothing, so it can't swap a lead-in for the tap before by surprise.
    static func choose(_ choice: IntoChoice, labels: [PieceLabel?], cursor: NeckCursor) -> Edit {
        let marked = cursor.marked(count: labels.count)
        let route = NeckJoin.route(choice, into: marked, of: labels)
        var cursor = cursor
        let waiting = cursor.awaitingStart != nil
        cursor.awaitingStart = nil
        guard waiting || choice == .picked || !NeckJoin.holds(choice, into: marked, of: labels) else {
            return Edit(labels: labels, cursor: cursor)
        }
        switch route {
        case .clear:
            return Edit(labels: setInto(nil, at: marked, of: labels), cursor: cursor)
        case .fromBefore(let join):
            return Edit(labels: setInto(join, at: marked, of: labels), cursor: cursor)
        case .inside(let request):
            cursor.awaitingStart = request
            return Edit(labels: labels, cursor: cursor)
        case .release:
            return Edit(labels: release(at: marked, of: labels), cursor: cursor)
        case .unavailable:
            return Edit(labels: labels, cursor: cursor)
        }
    }

    /// Join from the tap before, or pick it: either way no lead-in. Never both (ADR 0230 D6).
    static func setInto(_ join: Join?, at index: Int, of labels: [PieceLabel?]) -> [PieceLabel?] {
        guard labels.indices.contains(index), case .fretted(var notes, let muted, _) = labels[index] else {
            return labels
        }
        for position in notes.indices { notes[position].leadIn = nil }
        var labels = labels
        labels[index] = .fretted(notes, muted: muted, into: notes.isEmpty ? nil : join)
        return labels
    }

    /// *Release* (ADR 0296 D3): the bend on the tap before comes down on tap `index`, which goes where the
    /// bend was, on the same strings and frets, unbent, whatever it held. Vibrato already on one of those
    /// notes stays. A bend that had its own release keeps the bend and loses the release, which is now
    /// this tap's, and one that slid off no longer does. No change when the tap before isn't bent.
    static func release(at index: Int, of labels: [PieceLabel?]) -> [PieceLabel?] {
        guard NeckJoin.canRelease(into: index, of: labels),
              case .fretted(var bent, let muted, let into)? = labels[index - 1] else { return labels }
        let current = labels[index]?.frettedNotes ?? []
        let landed = bent.map { note in
            let shaking = current.contains { $0.string == note.string && $0.fret == note.fret && $0.vibrato }
            return FrettedNote(string: note.string, fret: note.fret, vibrato: shaking)
        }
        for position in bent.indices {
            bent[position].releases = false
            bent[position].slideOff = nil
        }
        var labels = labels
        labels[index - 1] = .fretted(bent, muted: muted, into: into)
        labels[index] = .fretted(landed, into: .release)
        return labels
    }

    /// A tap on the neck while *Into it* waits for a start: where the lead-in began, when it can be. In a
    /// shape, a hammer-on or pull-off moves the note on the string tapped and the rest are held (ADR 0252
    /// D1), one tap and done; asked for one string more, it keeps the starts there (0420 D1); a slide, or a
    /// request to move the shape, moves every other note as many frets. A tap on one of the tap's own notes
    /// gives up; any other is left alone, since the dimmed dots say where to tap.
    static func takeStart(string: Int, fret: Int, for request: LeadInRequest, labels: [PieceLabel?],
                          cursor: NeckCursor) -> Edit {
        let marked = cursor.marked(count: labels.count)
        var cursor = cursor
        guard labels.indices.contains(marked), case .fretted(let notes, let muted, _) = labels[marked],
              !notes.isEmpty else {
            cursor.awaitingStart = nil
            return Edit(labels: labels, cursor: cursor)
        }
        if let started = NeckJoin.started(string: string, fret: fret, of: notes, for: request) {
            var labels = labels
            labels[marked] = .fretted(started, muted: muted, into: nil)
            cursor.awaitingStart = nil
            return Edit(labels: labels, cursor: cursor)
        }
        if notes.contains(where: { $0.string == string && $0.fret == fret }) {
            cursor.awaitingStart = nil
        }
        return Edit(labels: labels, cursor: cursor)
    }

    /// *The whole chord moved?* (ADR 0252 D2): the one note's hammer-on or pull-off given to every note,
    /// as many frets from its own, by `NeckJoin.movedAsOne`. No change when a note would start off the neck.
    static func moveTogether(labels: [PieceLabel?], cursor: NeckCursor) -> Edit {
        let marked = cursor.marked(count: labels.count)
        var cursor = cursor
        cursor.awaitingStart = nil
        guard labels.indices.contains(marked), case .fretted(let notes, let muted, _) = labels[marked],
              let moved = NeckJoin.movedAsOne(notes) else { return Edit(labels: labels, cursor: cursor) }
        var labels = labels
        labels[marked] = .fretted(moved, muted: muted, into: nil)
        return Edit(labels: labels, cursor: cursor)
    }

    /// A slide in from nowhere, for every note of the tap.
    static func slideIn(from start: LeadIn.Start, labels: [PieceLabel?], cursor: NeckCursor) -> Edit {
        let marked = cursor.marked(count: labels.count)
        guard labels.indices.contains(marked), case .fretted(var notes, let muted, _) = labels[marked],
              !notes.isEmpty else {
            return Edit(labels: labels, cursor: cursor)
        }
        for position in notes.indices { notes[position].leadIn = LeadIn(from: start, join: .slide) }
        var labels = labels
        labels[marked] = .fretted(notes, muted: muted, into: nil)
        var cursor = cursor
        cursor.awaitingStart = nil
        return Edit(labels: labels, cursor: cursor)
    }
}
