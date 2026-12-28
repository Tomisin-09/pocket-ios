import Foundation

/// Which way the notes moved into a tap (ADR 0227 D5). It decides which join a tap can have: up is a
/// hammer-on or `/`, down a pull-off or `\`.
enum JoinDirection: Equatable, Sendable {
    case upward, downward

    /// The mark a join writes in the tab and between the chips: `h`, `p`, `/` or `\`, and `r` for a
    /// release, which only ever comes down (ADR 0296 D6).
    func symbol(for join: Join) -> String {
        switch (join, self) {
        case (.legato, .upward): return "h"
        case (.legato, .downward): return "p"
        case (.slide, .upward): return "/"
        case (.slide, .downward): return "\\"
        case (.release, _): return NeckJoin.releaseMark
        }
    }
}

/// The **joins** between taps (ADR 0227 D5): hammer-on, pull-off and slide live on the second tap, as
/// *Into it*. Pure and SwiftUI-free (AGENTS.md), so the rule is unit-tested.
enum NeckJoin {

    /// Why the tap at `index` can't be joined to the one before, for the line under *Into it*, or `nil`
    /// when it can. A join is valid only when the tap before is on the neck and had a note on each of this
    /// tap's strings, every one of them moving the same way. The tap before can hold more: a chord rings on
    /// while one of its strings is hammered (ADR 0420 D2). A dead note has no fret to come from or go to (ADR
    /// 0262 D2): muted strings beside notes ride along, and the join reads only the notes.
    enum Blocker: Equatable {
        case notPlaced, muted, first, previousUnnamed, previousMuted, previousByEar, otherStrings, sameFret,
             mixedDirections
        /// Some of its notes are where the tap before had them and the rest moved: still ringing, they aren't
        /// this tap's, and played again it isn't a join.
        case someStill
        /// The tap before slid off to no fret, so there's none to come from (ADR 0420 D4).
        case previousSlidOff
    }

    /// The way the notes moved from tap `index - 1` into tap `index`, when a join could go there.
    static func direction(into index: Int, of labels: [PieceLabel?]) -> JoinDirection? {
        guard case .joinable(let direction) = check(into: index, of: labels) else { return nil }
        return direction
    }

    /// What stops a join into tap `index`, or `nil` when one can go there.
    static func blocker(into index: Int, of labels: [PieceLabel?]) -> Blocker? {
        guard case .blocked(let blocker) = check(into: index, of: labels) else { return nil }
        return blocker
    }

    private enum Outcome {
        case joinable(JoinDirection)
        case blocked(Blocker)
    }

    private static func check(into index: Int, of labels: [PieceLabel?]) -> Outcome {
        if labels.indices.contains(index), labels[index]?.isMuted == true { return .blocked(.muted) }
        guard labels.indices.contains(index), let current = labels[index]?.frettedNotes, !current.isEmpty else {
            return .blocked(.notPlaced)
        }
        guard index > 0 else { return .blocked(.first) }
        guard let before = labels[index - 1] else { return .blocked(.previousUnnamed) }
        guard !before.isMuted else { return .blocked(.previousMuted) }
        guard !before.frettedNotes.isEmpty else { return .blocked(.previousByEar) }
        return moved(current, from: before.frettedNotes)
    }

    /// Whether `current`'s notes each come from the one `previous` has on its string, all the same way.
    private static func moved(_ current: [FrettedNote], from previous: [FrettedNote]) -> Outcome {
        let sources = current.compactMap { note in previous.first { $0.string == note.string } }
        guard sources.count == current.count else { return .blocked(.otherStrings) }
        guard sources.allSatisfy({ $0.slideOff == nil }) else { return .blocked(.previousSlidOff) }
        let moves = zip(current, sources).map { ($0.fret - $1.fret).signum() }
        let ways = Set(moves).subtracting([0])
        guard let way = ways.first else { return .blocked(.sameFret) }
        guard ways.count == 1 else { return .blocked(.mixedDirections) }
        guard !moves.contains(0) else { return .blocked(.someStill) }
        return .joinable(way > 0 ? .upward : .downward)
    }

    /// The join into tap `index` as written (`h`, `p`, `/`, `\`, `r`), or `nil` when it has none or one
    /// that no longer fits. A note heard as one carries its join inside it, as its lead-in, and has none
    /// here.
    static func symbol(into index: Int, of labels: [PieceLabel?]) -> String? {
        guard labels.indices.contains(index), case .fretted(let notes, _, let into?) = labels[index],
              !notes.contains(where: { $0.leadIn != nil }) else { return nil }
        if into == .release { return releases(into: index, of: labels) ? releaseMark : nil }
        return direction(into: index, of: labels)?.symbol(for: into)
    }

    /// The join into tap `index` as a tab writes it, string by string: on all of the tap's notes, since every one of them
    /// moved, and for a release only on those whose bend comes down. The rest of the shape is held (ADR 0296 D4). Empty
    /// when it has none.
    static func tabMarks(into index: Int, of labels: [PieceLabel?]) -> [Int: String] {
        guard let mark = symbol(into: index, of: labels), case .fretted(let notes, _, let into)? = labels[index] else {
            return [:]
        }
        let bent = (labels[index - 1]?.frettedNotes ?? []).filter(\.isHeldBent).map(\.string)
        let joined = notes.map(\.string).filter { into != .release || bent.contains($0) }
        return Dictionary(joined.map { ($0, mark) }, uniquingKeysWith: { first, _ in first })
    }

    /// The mark a release writes: `10b11r10` across two columns, as a release inside one tap writes it.
    static let releaseMark = "r"

    /// Whether `join` still fits tap `index`: a release by `releases(into:of:)`, and any other join when
    /// the notes move from the tap before. The one answer the tab, the strip, the glow and the tidy step
    /// all read.
    static func fits(_ join: Join, into index: Int, of labels: [PieceLabel?]) -> Bool {
        join == .release ? releases(into: index, of: labels) : direction(into: index, of: labels) != nil
    }

    // MARK: - A bend let down on a tap of its own (ADR 0296)

    /// Whether tap `index` can be where a bend held on the tap before comes back down (ADR 0296 D4): the
    /// tap before is on the neck, on the same strings and frets, with a note bent and held (a pre-bend
    /// counts, and one that slid off doesn't); this tap's notes are unbent and have no lead-in. In a shape
    /// the other notes are held.
    static func releases(into index: Int, of labels: [PieceLabel?]) -> Bool {
        guard index > 0, labels.indices.contains(index), let current = labels[index]?.frettedNotes,
              !current.isEmpty, let previous = labels[index - 1]?.frettedNotes, !previous.isEmpty,
              previous.count == current.count else { return false }
        let samePlaces = current.allSatisfy { note in
            previous.contains { $0.string == note.string && $0.fret == note.fret }
        }
        let unbent = current.allSatisfy { $0.bend == 0 && !$0.quarterBend && $0.leadIn == nil }
        return samePlaces && unbent && previous.contains(where: \.isHeldBent)
    }

    /// Whether *Release* is offered on tap `index` (ADR 0296 D2): the tap before has a bent note on the
    /// neck, held or released. Choosing it moves this tap to fit (`NeckEditing.release(at:of:)`).
    static func canRelease(into index: Int, of labels: [PieceLabel?]) -> Bool {
        guard index > 0, labels.indices.contains(index) else { return false }
        return (labels[index - 1]?.frettedNotes ?? []).contains { $0.bend > 0 }
    }

    /// The answers with every join that no longer fits dropped: when the note before moves, the join
    /// into this one can stop making sense, and it goes rather than claim a hammer-on that isn't one.
    /// Lead-ins go when they can't be played (`leadInsFit`). A note with a lead-in has no join from the
    /// tap before as well; it was heard as one. A slide off an open string goes too: no finger is on it.
    static func tidied(_ labels: [PieceLabel?]) -> [PieceLabel?] {
        labels.indices.map { index in
            guard case .fretted(var notes, let muted, var into) = labels[index] else { return labels[index] }
            for position in notes.indices where !notes[position].canSlideOff { notes[position].slideOff = nil }
            if notes.contains(where: { $0.leadIn != nil }), !leadInsFit(notes) {
                for position in notes.indices { notes[position].leadIn = nil }
            }
            if notes.contains(where: { $0.leadIn != nil }) || into.map({ fits($0, into: index, of: labels) }) != true {
                into = nil
            }
            return .fretted(notes, muted: muted, into: into)
        }
    }
}

// MARK: - Lead-ins (ADR 0230)

extension NeckJoin {

    /// Whether a tap's lead-ins can be played. At least one note has one. The notes that move share one
    /// join and one direction, and each can be played into its fret; **the rest are held**, the way a
    /// finger hammers inside a chord (ADR 0252 D1). Hammered or pulled, each string can start at a fret of
    /// its own, as a barred double-stop does (ADR 0420 D1). A slide where every note moves goes the same
    /// number of frets: a shape moving as one (0230 D6), the way a hand slides it.
    static func leadInsFit(_ notes: [FrettedNote]) -> Bool {
        let moving = notes.filter { $0.leadIn != nil }
        guard let first = moving.first?.leadIn, let way = first.direction(into: moving[0].fret) else { return false }
        let shared = moving.allSatisfy { note in
            note.leadIn?.join == first.join && note.leadIn?.direction(into: note.fret) == way
        }
        return shared && (first.join == .legato || moving.count < notes.count || movesAsOne(notes))
    }

    /// Whether every note has a lead-in, with the same join, from the same side and the same number of
    /// frets: the shape moves as one (0230 D6). A lone note with one does too.
    static func movesAsOne(_ notes: [FrettedNote]) -> Bool {
        guard let first = notes.first?.leadIn else { return false }
        let move = shift(of: notes[0])
        return notes.allSatisfy { $0.leadIn?.join == first.join && shift(of: $0) == move }
    }

    /// The notes with a start tapped at `string`, `fret` given to the note on that string alone, the rest
    /// held (ADR 0252 D1): the string tapped picks the note. `nil` when the tap isn't on their strings, or
    /// the start can't be played (its own fret, off the neck). Any other note's start goes, unless it's
    /// `keepingOthers` (ADR 0420 D1).
    static func start(string: Int, fret: Int, of notes: [FrettedNote], join: Join,
                      keepingOthers: Bool = false) -> [FrettedNote]? {
        guard let moving = notes.firstIndex(where: { $0.string == string }),
              LeadIn(from: .fret(fret), join: join).direction(into: notes[moving].fret) != nil else { return nil }
        var started = notes
        if !keepingOthers {
            for position in started.indices { started[position].leadIn = nil }
        }
        started[moving].leadIn = LeadIn(from: .fret(fret), join: join)
        return started
    }

    /// The notes with the lead-ins a start tapped at `string`, `fret` gives them: the note on that string
    /// starts there, and every other note as many frets from its own. `nil` when the tap isn't on their
    /// strings, or any start can't be played (its own fret, off the neck).
    static func starts(string: Int, fret: Int, of notes: [FrettedNote], join: Join) -> [FrettedNote]? {
        guard let anchor = notes.first(where: { $0.string == string }) else { return nil }
        let frets = fret - anchor.fret
        let started = notes.map { note in
            var note = note
            note.leadIn = LeadIn(from: .fret(note.fret + frets), join: join)
            return note
        }
        return started.allSatisfy { $0.leadIn?.direction(into: $0.fret) != nil } ? started : nil
    }

    /// *The whole chord moved?* (ADR 0252 D2): a hammer-on or pull-off on one note of a shape, given to
    /// every note as many frets from its own, so the shape moves as one. `nil` unless one note's start is
    /// a fret and the rest are held, or when a note would start off the neck.
    static func movedAsOne(_ notes: [FrettedNote]) -> [FrettedNote]? {
        let moving = notes.filter { $0.leadIn != nil }
        guard notes.count > 1, moving.count == 1, let leadIn = moving[0].leadIn, leadIn.join == .legato,
              case .fret(let start) = leadIn.from else { return nil }
        return starts(string: moving[0].string, fret: start, of: notes, join: leadIn.join)
    }

    /// The shape's move given to the note at `index`, just moved or added, from another note that has one,
    /// so a shape keeps sliding as one. With none to copy, the note has none.
    static func carryingLeadIn(_ notes: [FrettedNote], to index: Int) -> [FrettedNote] {
        var notes = notes
        let other = notes.indices.first { $0 != index && notes[$0].leadIn != nil }
        notes[index].leadIn = other.flatMap { source in
            notes[source].leadIn.map { leadIn in
                guard case .fret(let start) = leadIn.from else { return leadIn }
                return LeadIn(from: .fret(notes[index].fret + start - notes[source].fret), join: leadIn.join)
            }
        }
        return notes
    }

    /// How far, and from which side, a note's lead-in starts: what a shape's notes share.
    private enum Shift: Equatable {
        case frets(Int), below, above
    }

    private static func shift(of note: FrettedNote) -> Shift? {
        switch note.leadIn?.from {
        case .fret(let start)?: .frets(start - note.fret)
        case .below?: .below
        case .above?: .above
        case nil: nil
        }
    }
}

// MARK: - The four ways in (ADR 0230)

/// The choices under the neck: **Picked**, **Hammer-on**, **Pull-off** and **Slide**, always all four, so
/// a pull-off is there to be seen before a note goes down to one; and **Release** after a bent note (ADR
/// 0296 D2).
enum IntoChoice: CaseIterable, Equatable, Sendable {
    case picked, hammerOn, pullOff, slide, release

    var title: String {
        switch self {
        case .picked: "Picked"
        case .hammerOn: "Hammer-on"
        case .pullOff: "Pull-off"
        case .slide: "Slide"
        case .release: "Release"
        }
    }

    /// The choices shown for tap `index`: the four, and *Release* when the tap before is bent.
    static func offered(into index: Int, of labels: [PieceLabel?]) -> [IntoChoice] {
        allCases.filter { $0 != .release || NeckJoin.canRelease(into: index, of: labels) }
    }
}

/// A lead-in waiting on the neck for its start: *Tap the fret it started on*. A hammer-on starts lower and
/// a pull-off higher; a slide can start either side, or come in from nowhere.
struct LeadInRequest: Equatable, Sendable {
    let join: Join
    /// The way it has to move into the note, or `nil` for a slide.
    let direction: JoinDirection?
    /// In a shape, whether the start moves **every** note as many frets (0230 D6), or only the note on
    /// the string tapped while the rest are held (ADR 0252 D1). A slide always moves them all: a hand
    /// slides the shape, a finger hammers.
    let together: Bool
    /// The strings a tap can say the start of, the starts on the others kept (ADR 0420 D1): those with none,
    /// for *Another string too?*, or those with one, to change it. `nil` takes any string, which moves alone.
    let among: Set<Int>?

    init(join: Join, direction: JoinDirection?, together: Bool = false, among: Set<Int>? = nil) {
        self.join = join
        self.direction = direction
        self.together = together || join == .slide
        self.among = among
    }

    /// The choice it was asked for, lit while the neck waits.
    var choice: IntoChoice {
        join == .slide ? .slide : direction == .downward ? .pullOff : .hammerOn
    }
}

extension NeckJoin {

    /// What a choice does for the tap at `index`.
    enum Route: Equatable {
        /// Take any join and lead-in off: picked.
        case clear
        /// Join from the tap before, which fits this way.
        case fromBefore(Join)
        /// Start inside this note: ask for where, on the neck.
        case inside(LeadInRequest)
        /// Let the bend on the tap before down on this tap, which goes where the bend was (ADR 0296 D3).
        case release
        /// Nothing to do here: the note isn't on the neck, or it's a shape the tap before doesn't fit.
        case unavailable
    }

    /// The tap before when it fits the choice, else a lead-in inside this tap: for one note; in a chord,
    /// a hammer-on or pull-off on the note whose string is tapped (ADR 0252 D1); a slide for the shape as
    /// one.
    static func route(_ choice: IntoChoice, into index: Int, of labels: [PieceLabel?]) -> Route {
        // A release places the note itself, so it needs only a bend before it.
        if choice == .release { return canRelease(into: index, of: labels) ? .release : .unavailable }
        guard labels.indices.contains(index), let notes = labels[index]?.frettedNotes, !notes.isEmpty else {
            return .unavailable
        }
        let before = direction(into: index, of: labels)
        switch choice {
        case .picked:
            return .clear
        case .hammerOn, .pullOff:
            let way: JoinDirection = choice == .hammerOn ? .upward : .downward
            if before == way { return .fromBefore(.legato) }
            return .inside(LeadInRequest(join: .legato, direction: way))
        case .slide:
            if before != nil { return .fromBefore(.slide) }
            return .inside(LeadInRequest(join: .slide, direction: nil))
        case .release:
            return .unavailable
        }
    }

    /// Whether a choice is the one the tap at `index` holds now, from the tap before or inside the note.
    /// Inside a shape it's the moving note's, wherever it is (0252 D1).
    static func holds(_ choice: IntoChoice, into index: Int, of labels: [PieceLabel?]) -> Bool {
        guard labels.indices.contains(index), case .fretted(let notes, _, let into) = labels[index],
              !notes.isEmpty else { return false }
        let moving = notes.first { $0.leadIn != nil } ?? notes[0]
        let leadIn = moving.leadIn
        let join = leadIn?.join ?? into
        let way = leadIn.flatMap { $0.direction(into: moving.fret) } ?? direction(into: index, of: labels)
        switch choice {
        case .picked: return join == nil
        case .hammerOn: return join == .legato && way == .upward
        case .pullOff: return join == .legato && way == .downward
        case .slide: return join == .slide
        case .release: return join == .release
        }
    }

    /// Whether a tap on the neck at `string`, `fret` can be where `notes` started, for `request`.
    static func accepts(string: Int, fret: Int, asStartOf notes: [FrettedNote], for request: LeadInRequest) -> Bool {
        started(string: string, fret: fret, of: notes, for: request) != nil
    }

    /// The notes with the start a tap at `string`, `fret` gives them for `request`, or `nil` when it can't
    /// be one. On one of their strings, from the side the join moves from. When the request moves the
    /// shape, every note moves as many frets and stays on the neck (`starts`); otherwise only the note on
    /// that string moves and the rest are held (`start`, 0252 D1), so another note can't dim the fret.
    static func started(string: Int, fret: Int, of notes: [FrettedNote], for request: LeadInRequest) -> [FrettedNote]? {
        guard request.among?.contains(string) ?? true else { return nil }
        let started = request.together ? starts(string: string, fret: fret, of: notes, join: request.join)
            : start(string: string, fret: fret, of: notes, join: request.join, keepingOthers: request.among != nil)
        guard let started else { return nil }
        let fromTheSide = request.direction == nil || started.allSatisfy { note in
            note.leadIn.map { $0.direction(into: note.fret) == request.direction } ?? true
        }
        return fromTheSide ? started : nil
    }
}
