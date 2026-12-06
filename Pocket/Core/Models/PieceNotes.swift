import Foundation

/// A piece's notes **in order, without their seconds** (ADR 0235 D9): what the reading view and the tab
/// need, and all a tab written on the neck has. A loop's piece gives one (`PieceTranscription.notes`); a
/// written tab has nothing else. Keeping seconds out means a written tab never has to fake them, and
/// nothing that reads seconds (the song's tab, the map, a snag's note) can be handed one that has none.
///
/// Order only, as `TabLine` is. Pure and SwiftUI-free (AGENTS.md).
struct PieceNotes: Equatable, Sendable {
    /// One per note, `nil` where it's unnamed.
    var labels: [PieceLabel?]
    /// The open strings any fretted label was placed against, highest-first; `nil` when none is fretted.
    var openMidi: [Int]?
    /// How the strings were described when it was written, e.g. "Guitar · Standard".
    var tuningLabel: String?
    /// A written tab's bar lines and sections (ADR 0235 D4), between its notes. A loop's piece has neither.
    var bars: [Int]
    var sections: [TabSection]
    /// A written tab's rhythm (ADR 0341 D9): each note's length in twelfths of a beat, which notes are held
    /// on from the one before, and its time signature. A loop's piece has none of them, and a tab on *None*
    /// has no meter, so it's drawn in order.
    var lengths: [Int]
    var ties: [Bool]
    var meter: TabMeter?

    init(labels: [PieceLabel?], openMidi: [Int]? = nil, tuningLabel: String? = nil, bars: [Int] = [],
         sections: [TabSection] = [], lengths: [Int] = [], ties: [Bool] = [], meter: TabMeter? = nil) {
        self.labels = labels
        self.openMidi = openMidi
        self.tuningLabel = tuningLabel
        self.bars = bars
        self.sections = sections
        self.lengths = lengths
        self.ties = ties
        self.meter = meter
    }

    /// Whether it has bar lines, sections or a rhythm to draw, which only a written tab can.
    var hasStructure: Bool { !drawnBars.isEmpty || !sections.isEmpty || rhythm != nil }

    /// Its rhythm, when it has a time signature and a length for every note: what the staff spaces it by.
    var rhythm: DrillRowRhythm? {
        guard let meter, !labels.isEmpty, lengths.count == labels.count else { return nil }
        return DrillRowRhythm(lengths: lengths, isNote: labels.map { $0 != nil }, meter: meter)
    }

    /// The bar lines drawn: from the lengths with a time signature, else the ones placed by hand.
    var drawnBars: [Int] {
        guard let rhythm else { return bars }
        return (1..<max(1, count)).filter { rhythm.barLine(before: $0) }
    }

    /// Whether note `index` is held on from the one before: written `(7)`.
    func isTied(_ index: Int) -> Bool { ties.indices.contains(index) && ties[index] }

    /// The sections with a note in them: a heading waiting for the next note written isn't one yet.
    var sectionsWithNotes: [TabSection] { sections.filter { $0.start < count } }

    var count: Int { labels.count }
    var hasFrettedLabels: Bool {
        labels.contains { if case .fretted = $0 { return true } else { return false } }
    }

    /// The names in order, `nil` where a note is unnamed.
    func names(spelling: NoteSpelling) -> [String?] {
        labels.map { $0?.name(openMidi: openMidi ?? [], spelling: spelling) }
    }

    /// The line, *"11 notes. A C D D♯ E"*. A piece whose every answer is a chord counts chords, its dead
    /// notes aside (ADR 0262 D4).
    func summary(spelling: NoteSpelling) -> String? {
        TapTally.summary(count: count, names: names(spelling: spelling), perBeat: nil,
                         countsChords: countsChords)
    }

    /// Whether the piece is counted in chords: every answer that sounds is a chord (ADR 0262 D4).
    var countsChords: Bool { PieceLabel.countAsChords(labels.compactMap { $0 }, \.isChord) }
}

extension PieceTranscription {
    /// Its notes in tap order, the seconds left behind.
    var notes: PieceNotes { PieceNotes(labels: labels, openMidi: openMidi, tuningLabel: tuningLabel) }
}
