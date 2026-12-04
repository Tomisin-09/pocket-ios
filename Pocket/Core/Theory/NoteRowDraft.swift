import Foundation

/// What a row of notes written on the neck holds: the notes in order, and how one goes in or comes out.
/// A written tab (`TabContent`) and a drawn drill (`DrillContent`, ADR 0336 D1) are both one, so the same
/// draft writes either.
protocol NoteRowContent: Equatable, Sendable {
    var labels: [PieceLabel?] { get set }
    var count: Int { get }
    /// The content with its rules applied: a join that no longer fits dropped, and whatever else the kind
    /// keeps.
    var normalised: Self { get }
    /// `label` put in at `index`, the note after dropping its join.
    func inserting(_ label: PieceLabel?, at index: Int) -> Self
    /// The note at `index` taken out, the note after dropping its join.
    func removing(at index: Int) -> Self
}

/// A row of notes being written on the shared neck (ADR 0235 D3, D9; ADR 0336 D1): its content, and where
/// the writer is in it. The row has **one open slot, a +**: at the end while writing, or in front of a note
/// after *Insert before*. Either a note is picked or the + is lit, and what the neck does follows from which.
///
/// The shared neck editor sees the notes with an empty note at the +, so *Into it*, the marks and the
/// neighbours work here exactly as on Name the notes, and a tap on the neck comes here to become a new note
/// or a changed one. The slot is never stored: what's written is only its content.
///
/// The writer's kind is `TabDraft`, Draw your own's `DrillDraft`; what only one of them does is in an
/// extension for its content. Pure and SwiftUI-free (AGENTS.md), so the rules are unit-tested.
struct NoteRowDraft<Content: NoteRowContent>: Equatable, Sendable {
    /// Changed only through the methods; a kind's own rule goes through `change`.
    private(set) var content: Content
    /// Where the + is, `0...count`.
    private(set) var slot: Int
    /// The note picked, or `nil` while the + is lit.
    private(set) var selected: Int?
    /// The note the marks go on, when one has been placed or picked.
    private(set) var marked: Int?
    /// A shape's ringed string, *Chords*, and *Into it* waiting: the neck editor's, kept here.
    var ringed: Int?
    var chordsOn = false
    var awaitingStart: LeadInRequest?

    /// Opened at the end, with the marks on the last note, as the writer opens.
    init(content: Content) {
        self.content = content.normalised
        self.slot = self.content.count
        self.selected = nil
        self.marked = self.content.labels.indices.last
        self.ringed = marked.flatMap { self.content.labels[$0]?.frettedNotes.last?.string }
    }

    var count: Int { content.count }
    var isEmpty: Bool { content.labels.isEmpty }

    /// Where the lit chip is: the note picked, or the +.
    var position: Int { selected ?? slot }

    // MARK: - What the neck editor sees

    /// The notes with an empty note at the +.
    var editorLabels: [PieceLabel?] {
        var labels = content.labels
        labels.insert(nil, at: slot)
        return labels
    }

    /// The editor's cursor: on the picked note or the +, the marks on `marked` when it isn't that.
    var cursor: NeckCursor {
        let active = selected ?? slot
        return NeckCursor(active: active, placedNote: marked == active ? nil : marked, ringed: ringed,
                          chordsOn: chordsOn, awaitingStart: awaitingStart)
    }

    /// Take the editor's ringed string, *Chords* and *Into it* back. Where it is stays this draft's to say.
    mutating func adopt(_ cursor: NeckCursor) {
        ringed = cursor.ringed
        chordsOn = cursor.chordsOn
        awaitingStart = cursor.awaitingStart
    }

    /// The editor's notes written back (a mark, a join, a lead-in): the + dropped out again.
    mutating func write(editorLabels labels: [PieceLabel?]) {
        guard labels.count == count + 1, labels.indices.contains(slot) else { return }
        var notes = labels
        let atSlot = notes.remove(at: slot)
        content.labels = notes
        if let atSlot { insert(atSlot) } else { content = content.normalised }
    }

    // MARK: - The neck

    /// A tap on the neck. On the + it's a **new note**: the + moves on past it, the marks go on it, and with
    /// *Chords* on the strip stays on it, since a shape takes several taps. On a note it **changes** it (by
    /// `NeckPlacement`, so its marks stay) and moves on. While *Into it* waits, the tap says where the note
    /// started.
    mutating func place(string: Int, fret: Int) {
        if let request = awaitingStart {
            let edit = NeckEditing.takeStart(string: string, fret: fret, for: request, labels: editorLabels,
                                             cursor: cursor)
            adopt(edit.cursor)
            write(editorLabels: edit.labels)
            return
        }
        let chords = chordsOn
        apply { current, ringed in
            NeckPlacement.tap(string: string, fret: fret, on: current, ringed: ringed, chords: chords)
        }
    }

    /// A tap on a string's ✕ (ADR 0262 D2), as `place` but by `NeckPlacement.mute`. While *Into it* waits for
    /// a start it does nothing: a start is a fret.
    mutating func mute(string: Int) {
        guard awaitingStart == nil else { return }
        let chords = chordsOn
        apply { current, ringed in
            NeckPlacement.mute(string: string, on: current, ringed: ringed, chords: chords)
        }
    }

    /// A placement on the selected note, or on the + as a new one, moving on as placing does.
    private mutating func apply(_ placement: (PieceLabel?, Int?) -> NeckPlacement.Outcome) {
        guard let note = selected else {
            let outcome = placement(nil, nil)
            ringed = outcome.ringed
            insert(outcome.label)
            return
        }
        let outcome = placement(content.labels[note], ringed)
        ringed = outcome.ringed
        replace(note, with: outcome.label)
    }

    /// `label` written over the picked note `note`, moving on as placing does, unless *Chords* keeps the
    /// strip on it.
    mutating func replace(_ note: Int, with label: PieceLabel?) {
        content.labels[note] = label
        content = content.normalised
        marked = note
        if !chordsOn { selected = next(after: note) }
    }

    /// `label` written at the +, which moves on past it.
    mutating func insert(_ label: PieceLabel?) {
        let index = slot
        content = content.inserting(label, at: index)
        marked = index
        slot = index + 1
        selected = chordsOn ? index : nil
    }

    /// Where the strip goes after a note is changed: the + when it sits just after it, else the next note,
    /// else the + at the end.
    private func next(after note: Int) -> Int? {
        if note == slot - 1 { return nil }
        if note + 1 < count { return note + 1 }
        return slot == count ? nil : note
    }

    // MARK: - The strip

    /// Pick a note: the neck changes it. The + goes back to the end.
    mutating func pick(_ note: Int) {
        guard content.labels.indices.contains(note) else { return }
        slot = count
        selected = note
        marked = note
        awaitingStart = nil
        ringed = content.labels[note]?.frettedNotes.last?.string
    }

    /// Light the +, sent back to the end, with the marks on the last note.
    mutating func pickEnd() {
        slot = count
        selected = nil
        marked = content.labels.indices.last
        awaitingStart = nil
        ringed = marked.flatMap { content.labels[$0]?.frettedNotes.last?.string }
    }

    /// The + lit where it is: in front of a note after *Insert before*, when a shape written there with
    /// *Chords* on had the strip on it.
    mutating func lightSlot() {
        selected = nil
        marked = slot == count ? content.labels.indices.last : nil
        awaitingStart = nil
    }

    /// *Insert before N*: the + in front of note N, lit. Each tap adds one more there.
    mutating func insertBefore(_ note: Int) {
        guard content.labels.indices.contains(note) else { return }
        slot = note
        selected = nil
        marked = nil
        awaitingStart = nil
    }

    /// *Take note N out*: the note after drops its join; the strip stays on what's now note N, or the + if
    /// it was the last.
    mutating func takeOut(_ note: Int) {
        guard content.labels.indices.contains(note) else { return }
        content = content.removing(at: note)
        slot = count
        selected = note < count ? note : nil
        marked = selected ?? content.labels.indices.last
        awaitingStart = nil
    }

    /// New strings (`NamingTuning.carrying`): a new tuning keeps the frets, a new instrument clears them.
    /// What else the content holds stays, so the notes can be placed again.
    mutating func retune(_ labels: [PieceLabel?]) {
        guard labels.count == count else { return }
        content.labels = labels
        content = content.normalised
        awaitingStart = nil
    }

    /// The content changed by a rule of its own kind (a bar line, a section, a new subdivision), with the
    /// rules applied after. Where the writer is stays put.
    mutating func change(_ transform: (Content) -> Content) {
        content = transform(content).normalised
    }

    /// Where a step put back lands: on the note it changed, else the + at the end.
    mutating func land(on active: Int) {
        awaitingStart = nil
        if active < count {
            pick(active)
        } else {
            pickEnd()
        }
    }
}
