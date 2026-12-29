import Foundation

/// **What *Into it* says about a start inside the note** (ADR 0230, 0252, 0420): where to tap while the neck
/// waits for one, and where the note started once it's told. In a chord each string that's hammered or
/// pulled can start at a fret of its own, so the line names every one of them.
///
/// Pure and SwiftUI-free (AGENTS.md), so the words are unit-tested.
struct LeadInWords {
    /// The strings' names, thinnest first, as the tab names them.
    let strings: [String]
    /// *heard as one note*, or the writer's *as one note* (`NeckEditorVoice.asOneNote`).
    let asOneNote: String

    init(openMidi: [Int], asOneNote: String) {
        strings = TabLine.stringNames(openMidi: openMidi).map { $0.trimmingCharacters(in: .whitespaces) }
        self.asOneNote = asOneNote
    }

    // MARK: - Where to tap

    /// Where to tap for the start: on the note's own string; in a chord, on the string of the note that moved,
    /// the rest held (0252 D1), or on a string still to be told (0420 D1); or for a shape moving as one, on any
    /// of its strings, the others following.
    func prompt(_ request: LeadInRequest, _ notes: [FrettedNote]) -> String {
        let isUp = request.direction == .upward
        let how = isUp ? "hammered on" : "pulled off"
        let side = isUp ? "below" : "above"
        if notes.count == 1, let note = notes.first {
            let string = stringWords(note.string)
            return request.join == .legato ? "Tap the fret it was \(how) from, \(side) it on the \(string)."
                : "Tap the fret it slid from on the \(string), or it slid in from nowhere:"
        }
        // A release never waits for a start (ADR 0296 D8), so what isn't legato is a slide.
        guard request.join == .legato else {
            return "Tap the fret one of its notes slid from; the others move with it. Or it slid in from nowhere:"
        }
        if let among = request.among {
            return "Tap the fret the \(oneOf(among)) string was \(how) from, \(side) its note."
        }
        guard !request.together else {
            return "Tap the fret one of its notes was \(how) from, \(side) it. The others move with it."
        }
        return "Tap the fret it was \(how) from, \(side) it, on the string of the note that moved. "
            + "If another string moved too, add it next."
    }

    // MARK: - Where it started

    /// Where the tap's notes started: *Started at fret 5, heard as one note.*, *Started 2 frets lower, moving as
    /// one.*, or in a chord the strings that moved, each with its fret. `nil` when none has a start.
    func line(_ notes: [FrettedNote]) -> String? {
        guard let moving = notes.first(where: { $0.leadIn != nil }), let leadIn = moving.leadIn else { return nil }
        if notes.count > 1, !NeckJoin.movesAsOne(notes) { return stringByString(notes, by: leadIn) }
        let heard = notes.count == 1 ? asOneNote : "moving as one"
        switch leadIn.from {
        case .fret(let start) where notes.count == 1: return "Started at fret \(start), \(heard)."
        case .fret(let start):
            let frets = abs(start - moving.fret)
            let side = start < moving.fret ? "lower" : "higher"
            return "Started \(frets) fret\(frets == 1 ? "" : "s") \(side), \(heard)."
        case .below: return "Slid in from below, \(heard)."
        case .above: return "Slid in from above, \(heard)."
        }
    }

    /// The strings that moved, lowest first as the notes are written, and what was held: *G and B strings hammered
    /// on from fret 9.*, *G string pulled off from fret 11, B string from fret 10.*, *B string hammered on from
    /// fret 5; the others held.*
    private func stringByString(_ notes: [FrettedNote], by leadIn: LeadIn) -> String {
        let moving = notes.filter { $0.leadIn != nil }.sorted { $0.string > $1.string }
        let how: String
        switch leadIn.join {
        case .legato: how = leadIn.direction(into: moving[0].fret) == .downward ? "pulled off" : "hammered on"
        case .slide, .release: how = "slid"
        }
        // Strings from one fret are said together, as a barre is played.
        var starts: [(from: LeadIn.Start, strings: [Int])] = []
        for note in moving {
            guard let from = note.leadIn?.from else { continue }
            if starts.last?.from == from {
                starts[starts.count - 1].strings.append(note.string)
            } else {
                starts.append((from: from, strings: [note.string]))
            }
        }
        let said = starts.enumerated().map { place, start in
            let names = list(start.strings, "and") + (start.strings.count == 1 ? " string" : " strings")
            return names + (place == 0 ? " \(how) " : " ") + Self.from(start.from)
        }
        let held = notes.filter { $0.leadIn == nil }
        let rest = held.count > 1 ? "; the others held"
            : held.first.map { "; the \(stringWords($0.string)) held" } ?? ""
        return said.joined(separator: ", ") + rest + "."
    }

    private static func from(_ start: LeadIn.Start) -> String {
        switch start {
        case .fret(let fret): "from fret \(fret)"
        case .below: "in from below"
        case .above: "in from above"
        }
    }

    // MARK: - Strings

    /// A string as the lines say it: *B string*.
    func stringWords(_ string: Int) -> String {
        strings.indices.contains(string) ? strings[string] + " string" : "same string"
    }

    /// *G*, *G or B*, *D, G or B*: the strings a tap can be on, lowest first.
    private func oneOf(_ among: Set<Int>) -> String { list(among.sorted(by: >), "or") }

    private func list(_ indices: [Int], _ last: String) -> String {
        let names = indices.map { strings.indices.contains($0) ? strings[$0] : "\($0 + 1)" }
        guard names.count > 1 else { return names.first ?? "" }
        return names.dropLast().joined(separator: ", ") + " \(last) " + names[names.count - 1]
    }
}

// MARK: - The links under *Into it* (ADR 0252 D2, 0420 D1)

extension LeadInRequest {

    /// *Another string too?*: some of a chord's strings were hammered on or pulled off and some weren't, so the
    /// neck waits for where one more started, that way, and keeps the starts there. `nil` when nothing moved that
    /// way, every string has its start, or none that's left could have one (an open string can't be hammered).
    static func anotherString(of notes: [FrettedNote]) -> LeadInRequest? {
        guard let moving = notes.first(where: { $0.leadIn != nil }), let leadIn = moving.leadIn,
              leadIn.join == .legato, let way = leadIn.direction(into: moving.fret) else { return nil }
        let left = notes.filter { note in
            note.leadIn == nil && (way == .upward ? note.fret > 0 : note.fret < PieceLabel.maxFret)
        }
        return left.isEmpty ? nil
            : LeadInRequest(join: .legato, direction: way, among: Set(left.map(\.string)))
    }

    /// *Change where it started*, asked the way the note moved: a shape moving as one moves again as one, one
    /// note of a chord picks its note again, and of several, each from its own fret, the one tapped changes and
    /// the rest stay. `nil` when nothing has a start.
    static func change(_ notes: [FrettedNote]) -> LeadInRequest? {
        guard let first = notes.first(where: { $0.leadIn != nil }), let leadIn = first.leadIn else { return nil }
        let way = leadIn.join == .legato ? leadIn.direction(into: first.fret) : nil
        let asOne = NeckJoin.movesAsOne(notes)
        let moving = Set(notes.filter { $0.leadIn != nil }.map(\.string))
        return LeadInRequest(join: leadIn.join, direction: way, together: asOne,
                             among: moving.count > 1 && !asOne ? moving : nil)
    }

    /// *Heard as one?* on a tap joined from the one before: the join moves inside it, and the neck asks where it
    /// started. A slide moves the shape as one; hammered or pulled, the strings are told one at a time, as they
    /// are when the move is chosen on the chord itself.
    static func inside(_ join: Join, _ way: JoinDirection?) -> LeadInRequest {
        LeadInRequest(join: join, direction: join == .legato ? way : nil)
    }
}
