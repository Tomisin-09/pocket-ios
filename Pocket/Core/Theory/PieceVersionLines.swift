import Foundation

/// The words on a version's card in **Versions** (ADR 0375): where it sits on the neck (D2), how it relates
/// to the one in use (D3), and the pill *Watch it on the neck* switches by (D6). Read from the player's own
/// names and frets alone: they say what differs, never which is right (ADR 0070).
///
/// Pure and SwiftUI-free (AGENTS.md), so the comparisons are unit-tested.
enum PieceVersionLines {

    // MARK: - Where it sits (D2)

    /// *Frets 5–8 · E to B strings*, *Fret 7 · G string*, or, with nothing on the neck, *Named by ear, not on
    /// the neck* or *Counted, not named yet*. The frets are where the fingers go: a bend's reach isn't a
    /// fret, and a grace note's start is. Strings go from the low one to the high one, as a player says them.
    /// A Chords loop named by ear is finished there (ADR 0373 D7), so it says *Named by ear* and nothing about
    /// the neck.
    static func whereItSits(_ piece: PieceTranscription, chords: Bool, tunerOpenMidi: [Int]) -> String {
        guard let frets = fretSpan(piece.labels), let strings = stringSpan(piece.labels) else {
            if piece.labels.contains(where: { $0?.isOnTheNeck == true }) { return "Muted on the neck" }
            guard piece.labels.contains(where: { $0 != nil }) else { return "Counted, not named yet" }
            return chords ? "Named by ear" : "Named by ear, not on the neck"
        }
        let names = stringNames(piece.openMidi ?? tunerOpenMidi)
        return "\(fretWords(frets, capital: true)) · \(stringWords(strings, names: names))"
    }

    /// *Frets 5–8*, or *Fret 7*.
    static func fretWords(_ frets: ClosedRange<Int>, capital: Bool) -> String {
        let word = frets.count == 1 ? "fret \(frets.lowerBound)" : "frets \(frets.lowerBound)–\(frets.upperBound)"
        return capital ? word.prefix(1).uppercased() + word.dropFirst() : word
    }

    /// The frets the fingers go to, low to high, or `nil` when nothing is placed.
    static func fretSpan(_ labels: [PieceLabel?]) -> ClosedRange<Int>? {
        let frets = labels.compactMap { $0 }.flatMap(\.frettedNotes).flatMap { note -> [Int] in
            if case .fret(let start)? = note.leadIn?.from { return [note.fret, start] }
            return [note.fret]
        }
        guard let low = frets.min(), let high = frets.max() else { return nil }
        return low...high
    }

    /// The strings fretted, as engine indices (0 = the thinnest), or `nil` when nothing is placed.
    private static func stringSpan(_ labels: [PieceLabel?]) -> ClosedRange<Int>? {
        let strings = labels.compactMap { $0 }.flatMap(\.frettedNotes).map(\.string)
        guard let thin = strings.min(), let thick = strings.max() else { return nil }
        return thin...thick
    }

    private static func stringWords(_ strings: ClosedRange<Int>, names: [String]) -> String {
        func name(_ index: Int) -> String { names.indices.contains(index) ? names[index] : "\(index + 1)" }
        if strings.count == 1 { return "\(name(strings.lowerBound)) string" }
        return "\(name(strings.upperBound)) to \(name(strings.lowerBound)) strings"
    }

    private static func stringNames(_ openMidi: [Int]) -> [String] {
        TabLine.stringNames(openMidi: openMidi).map { $0.trimmingCharacters(in: .whitespaces) }
    }

    // MARK: - How it relates to the one in use (D3)

    /// *Same notes, same frets* · *Same notes, played another way* · *Same count · 2 notes differ* · *Same
    /// count · not all named yet* · *8 notes · a different count*. Notes are compared note for note, in tap
    /// order: two placed notes by the pitch they sound, each against its own strings; anything else by its
    /// name. A note either version hasn't named is unknown, and only says so when nothing else differs.
    static func relation(of version: PieceTranscription, to inUse: PieceTranscription, chords: Bool,
                         tunerOpenMidi: [Int]) -> String {
        let noun = chords ? "chord" : "note"
        guard version.count == inUse.count else { return "\(counted(version.count, noun)) · a different count" }
        let mine = version.openMidi ?? tunerOpenMidi
        let theirs = inUse.openMidi ?? tunerOpenMidi
        var differ = 0
        var unknown = 0
        var sameFrets = true
        for (one, other) in zip(version.labels, inUse.labels) {
            guard let one, let other else {
                unknown += 1
                continue
            }
            if !same(one, mine, other, theirs) { differ += 1 }
            if one.frettedNotes.map(\.place) != other.frettedNotes.map(\.place)
                || one.mutedStrings != other.mutedStrings || one.isOnTheNeck != other.isOnTheNeck {
                sameFrets = false
            }
        }
        if differ > 0 { return "Same count · \(differ) \(noun)\(differ == 1 ? " differs" : "s differ")" }
        if unknown > 0 { return "Same count · not all named yet" }
        let placed = version.labels.contains { $0?.isOnTheNeck == true }
        if sameFrets { return placed ? "Same \(noun)s, same frets" : "Same \(noun)s" }
        return "Same \(noun)s, played another way"
    }

    /// The same note: two single placed notes sound the same pitch, octave and bend included; otherwise they
    /// read the same, by one spelling, so *D♯* and *E♭* are one note.
    private static func same(_ one: PieceLabel, _ mine: [Int], _ other: PieceLabel, _ theirs: [Int]) -> Bool {
        if one == other, mine == theirs { return true }
        if let low = one.midiNote(openMidi: mine), let high = other.midiNote(openMidi: theirs) { return low == high }
        if one.isMuted || other.isMuted { return one.isMuted && other.isMuted }
        let left = one.name(openMidi: mine, spelling: .sharps)
        return left != nil && left == other.name(openMidi: theirs, spelling: .sharps)
    }

    // MARK: - Watch's pills (D6)

    /// What a version's pill over the neck says: *Frets 5–8*, or *8 notes, frets 3–5* when its count differs
    /// from the one in use. The view puts the ✓ before the one in use. `nil` for a version with nothing placed,
    /// which Watch can't open on.
    static func pill(_ piece: PieceTranscription, inUseCount: Int?, chords: Bool) -> String? {
        guard let frets = fretSpan(piece.labels) else { return nil }
        guard let inUseCount, inUseCount != piece.count else { return fretWords(frets, capital: true) }
        return "\(counted(piece.count, chords ? "chord" : "note")), \(fretWords(frets, capital: false))"
    }
}

extension PieceVersionLines {
    /// *8 notes*, *1 chord*.
    static func counted(_ count: Int, _ noun: String) -> String { "\(count) \(noun)\(count == 1 ? "" : "s")" }
}

private extension FrettedNote {
    /// Where the finger goes, for comparing two versions' frets.
    var place: [Int] { [string, fret] }
}
