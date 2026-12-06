import CoreGraphics
import Foundation

/// A written tab with a time signature, laid out **by length** (ADR 0341 D9): each note sits where it falls
/// in its bar, a quarter twice as far from the next note as an eighth, with stems, beams, flags, a triplet's
/// 3, a rest's length and ties under and over the strings, as Draw your own's row draws them (D3). Each
/// section on rows of its own, and **whole bars on a row** while they fit, as the reading view without
/// rhythm keeps them (ADR 0235 D5).
///
/// The layout is in points for the metrics it's given, so the screen (`PieceDrawing`) and the PDF
/// (`TabPDF`) draw the same marks at their own sizes. Pure and SwiftUI-free, so it's unit-tested.
extension PieceStaff {

    /// The sizes a staff is laid out at.
    struct StaffMetrics: Equatable, Sendable {
        /// One character of the tab's fixed-width font.
        var characterWidth: CGFloat
        var stringSpacing: CGFloat = 14
        /// The band over the strings where a shape's name goes.
        var aboveHeight: CGFloat = 16
        /// The string names' column, before the first bar line.
        var gutter: CGFloat
        /// From the bottom string's band to the end of a stem, where the beam sits.
        var stem: CGFloat = 14

        init(characterWidth: CGFloat, gutterCharacters: CGFloat = 2) {
            self.characterWidth = characterWidth
            self.gutter = gutterCharacters * characterWidth
        }

        /// An eighth's room at the least: two and a half characters, so a bar of eighths in 4/4 is a third of
        /// a phone's width and two bars fit a row.
        var leastPerTwelfth: CGFloat { 2.5 * characterWidth / CGFloat(NoteLength.eighth.twelfths) }
        /// Room before a bar's first note.
        var lead: CGFloat { 0.75 * characterWidth }
        /// Room after a note's text before the next can start.
        var gap: CGFloat { 0.5 * characterWidth }
    }

    /// What a line on a staff is.
    enum StaffLine: Equatable, Sendable { case string, bar, stem }

    /// What words on a staff are.
    enum StaffWords: Equatable, Sendable {
        /// A fret on its string, centred.
        case cell
        /// A shape's name over the strings, centred; `quiet` for one that names nothing.
        case above(quiet: Bool)
        /// A triplet's 3, or a rest's length, under the strings, centred.
        case caption(triplet: Bool)
        /// A string's name in the gutter, from its left edge.
        case stringName
    }

    /// What a staff draws, in the row's points.
    enum StaffMark: Equatable, Sendable {
        case line(from: CGPoint, to: CGPoint, kind: StaffLine)
        case beam(CGRect)
        case tie(from: CGPoint, to: CGPoint, control: CGPoint)
        case text(String, point: CGPoint, kind: StaffWords)
    }

    /// One row of a staff: the notes it holds, 1-based, its size, and what it draws.
    struct StaffRow: Equatable, Sendable {
        let notes: ClosedRange<Int>
        let size: CGSize
        let marks: [StaffMark]
    }

    /// A section of a staff: its heading, if it has one, and its rows.
    struct StaffSystem: Equatable, Sendable {
        let heading: String?
        let rows: [StaffRow]
    }

    /// A bar, or what of one a section holds: the notes starting in it, and the twelfths it spans.
    private struct Measure {
        var notes: [Int]
        var from: Int
        var to: Int
        /// The least points a twelfth needs for its notes' text to fit.
        var need: CGFloat
        /// Room before its first note: more when that note is wider than a character, as a tied *(5)* is.
        var lead: CGFloat
    }

    /// `notes` laid out by length in rows `width` points wide, or empty when it has no rhythm to lay out.
    static func staff(of notes: PieceNotes, spelling: NoteSpelling, metrics: StaffMetrics,
                      width: CGFloat) -> [StaffSystem] {
        guard let rhythm = notes.rhythm, let meter = notes.meter else { return [] }
        let starts = rhythm.starts.map { $0 + meter.start }
        let columns: [Int: Column] = Dictionary(uniqueKeysWithValues: notes.labels.indices.compactMap { index in
            notes.labels[index].map { (index, column($0, at: index, of: notes, spelling: spelling)) }
        })
        let room = max(width - metrics.gutter, metrics.characterWidth * 8)
        let ranges = sectionRanges(of: notes)
        return ranges.enumerated().map { number, range in
            // Every note is centred where it falls, half a character in, so a wider cell spills both ways: it
            // needs half its own width and half the next note's before that note starts.
            let half = { (index: Int) in Self.width(of: columns[index], metrics: metrics) / 2 }
            var measures: [Measure] = []
            for index in range.notes {
                let barStart = starts[index] / meter.bar * meter.bar
                let sameBar = range.notes.contains(index + 1)
                    && starts[index + 1] / meter.bar == starts[index] / meter.bar
                let next = sameBar ? half(index + 1) : metrics.characterWidth / 2
                let need = (half(index) + next + metrics.gap) / CGFloat(max(1, rhythm.lengths[index]))
                if let last = measures.last, starts[last.notes[0]] / meter.bar == starts[index] / meter.bar {
                    measures[measures.count - 1].notes.append(index)
                    measures[measures.count - 1].need = max(last.need, need)
                } else {
                    let from = measures.last.map { max(barStart, $0.to) } ?? starts[index]
                    let lead = metrics.lead + max(0, half(index) - metrics.characterWidth / 2)
                    measures.append(Measure(notes: [index], from: from, to: from, need: need, lead: lead))
                }
                let end = starts[index] + rhythm.lengths[index]
                measures[measures.count - 1].to = max(end, barStart + meter.bar)
            }
            // A section that stops partway through a bar stops there; only the tab's last bar is drawn whole,
            // with room for what's still to come.
            if number < ranges.count - 1, let last = measures.last?.notes.last {
                measures[measures.count - 1].to = starts[last] + rhythm.lengths[last]
            }
            let layout = RowLayout(notes: notes, rhythm: rhythm, starts: starts, columns: columns, metrics: metrics)
            let rows = pack(measures, room: room, metrics: metrics).map { layout.row($0.measures, scale: $0.scale) }
            return StaffSystem(heading: range.heading, rows: rows)
        }
    }

    /// The widest thing a column puts at its note: a cell, or the name over it. A rest has a character's
    /// room for its length under it.
    fileprivate static func width(of column: Column?, metrics: StaffMetrics) -> CGFloat {
        guard let column else { return metrics.characterWidth }
        return CGFloat(column.width) * metrics.characterWidth
    }

    /// Whole measures on a row while they fit at the scale the row's most crowded measure needs; a measure
    /// too wide for any row has one to itself, squeezed to fit. Every row but the last is then spread to the
    /// width, as a tab book sets them, at most twice as wide.
    private static func pack(_ measures: [Measure], room: CGFloat,
                             metrics: StaffMetrics) -> [(measures: [Measure], scale: CGFloat)] {
        var rows: [(measures: [Measure], scale: CGFloat)] = []
        var current: [Measure] = []
        func natural(_ row: [Measure]) -> (scale: CGFloat, width: CGFloat) {
            let scale = row.map(\.need).reduce(metrics.leastPerTwelfth, max)
            let width = row.reduce(0) { $0 + $1.lead + CGFloat($1.to - $1.from) * scale }
            return (scale, width)
        }
        func fitted(_ row: [Measure]) -> CGFloat {
            let (scale, width) = natural(row)
            guard width > room else { return scale }
            let leads = row.reduce(0) { $0 + $1.lead }
            let span = CGFloat(row.reduce(0) { $0 + $1.to - $1.from })
            return max(0.1, (room - leads) / max(1, span))
        }
        for measure in measures {
            if !current.isEmpty, natural(current + [measure]).width > room {
                rows.append((current, fitted(current)))
                current = []
            }
            current.append(measure)
        }
        if !current.isEmpty { rows.append((current, fitted(current))) }
        return rows.enumerated().map { index, row in
            guard index < rows.count - 1 else { return row }
            let leads = row.measures.reduce(0) { $0 + $1.lead }
            let span = CGFloat(row.measures.reduce(0) { $0 + $1.to - $1.from })
            let spread = (room - leads) / max(1, span)
            return (row.measures, max(row.scale, min(spread, row.scale * 2)))
        }
    }

    /// Where a row's strings and rhythm lane are, top to bottom.
    private struct Frame {
        let names: [String]
        let top: CGFloat
        let spacing: CGFloat

        func string(_ index: Int) -> CGFloat { top + spacing / 2 + CGFloat(index) * spacing }
        var bottom: CGFloat { string(max(names.count - 1, 0)) }
        /// Where the stems start, under the bottom string's band.
        var lane: CGFloat { bottom + spacing / 2 }
    }

    /// What every row of one section is laid out from.
    private struct RowLayout {
        let notes: PieceNotes
        let rhythm: DrillRowRhythm
        /// Where each note starts in its bar's count, the pickup included, in twelfths.
        let starts: [Int]
        let columns: [Int: Column]
        let metrics: StaffMetrics

        /// The row of `measures` at `scale` points a twelfth.
        func row(_ measures: [Measure], scale: CGFloat) -> StaffRow {
            let indices = measures.flatMap(\.notes)
            let hasAbove = indices.contains { columns[$0]?.above != nil }
            // A tie on the top string arcs over it: room for the arc.
            let topTied = indices.contains { notes.isTied($0) && columns[$0]?.cells.first?.string == 0 }
            let frame = Frame(names: TabLine.stringNames(openMidi: notes.openMidi ?? []).map {
                $0.trimmingCharacters(in: .whitespaces)
            }, top: (hasAbove ? metrics.aboveHeight : 0) + (topTied ? 6 : 0), spacing: metrics.stringSpacing)

            // Where each note's text is centred, and where each bar line falls.
            var centres: [Int: CGFloat] = [:]
            var bars: [CGFloat] = [metrics.gutter]
            var right = metrics.gutter
            for measure in measures {
                for index in measure.notes {
                    centres[index] = right + measure.lead + CGFloat(starts[index] - measure.from) * scale
                        + metrics.characterWidth / 2
                }
                right += measure.lead + CGFloat(measure.to - measure.from) * scale
                bars.append(right)
            }
            var marks = strings(frame, indices: indices, centres: centres, right: right)
            marks += bars.map { .line(from: CGPoint(x: $0, y: frame.string(0)), to: CGPoint(x: $0, y: frame.bottom),
                                      kind: .bar) }
            marks += indices.flatMap { noteMarks($0, centres: centres, frame: frame, hasAbove: hasAbove) }
            let ends = centres.mapValues { CGPoint(x: $0, y: frame.lane + metrics.stem) }
            marks += rhythm.beamRects(ends: ends).map(StaffMark.beam)
            let first = (indices.first ?? 0) + 1
            return StaffRow(notes: first...max(first, (indices.last ?? 0) + 1),
                            size: CGSize(width: right, height: frame.lane + metrics.stem + 14), marks: marks)
        }

        /// Each string's name in the gutter, and its line, broken around each fret on it as a tab book draws
        /// it.
        private func strings(_ frame: Frame, indices: [Int], centres: [Int: CGFloat],
                             right: CGFloat) -> [StaffMark] {
            var marks: [StaffMark] = []
            for (string, name) in frame.names.enumerated() {
                let height = frame.string(string)
                marks.append(.text(name, point: CGPoint(x: 0, y: height), kind: .stringName))
                var from = metrics.gutter
                for index in indices {
                    guard let cell = columns[index]?.cells.first(where: { $0.string == string }),
                          let centre = centres[index] else { continue }
                    let half = CGFloat(cell.text.count) * metrics.characterWidth / 2 + 1
                    if centre - half > from {
                        marks.append(.line(from: CGPoint(x: from, y: height), to: CGPoint(x: centre - half, y: height),
                                           kind: .string))
                    }
                    from = max(from, centre + half)
                }
                if right > from {
                    marks.append(.line(from: CGPoint(x: from, y: height), to: CGPoint(x: right, y: height),
                                       kind: .string))
                }
            }
            return marks
        }

        /// A note's frets, its name over the strings, its tie from the note before, and its stem and triplet
        /// 3 under them; a rest's length under the strings.
        private func noteMarks(_ index: Int, centres: [Int: CGFloat], frame: Frame, hasAbove: Bool) -> [StaffMark] {
            guard let centre = centres[index] else { return [] }
            var marks: [StaffMark] = []
            if let column = columns[index] {
                marks += column.cells.map {
                    .text($0.text, point: CGPoint(x: centre, y: frame.string($0.string)), kind: .cell)
                }
                if hasAbove, let above = column.above {
                    marks.append(.text(above, point: CGPoint(x: centre, y: metrics.aboveHeight / 2),
                                       kind: .above(quiet: column.isQuiet)))
                }
                if notes.isTied(index), let held = centres[index - 1], let string = column.cells.first?.string {
                    let height = frame.string(string) - 7
                    marks.append(.tie(from: CGPoint(x: held + 2, y: height), to: CGPoint(x: centre - 2, y: height),
                                      control: CGPoint(x: (held + centre) / 2, y: height - 9)))
                }
            }
            guard rhythm.stemmed(index) else {
                let length = DrillRowRhythm.number(rhythm.lengths[index])
                let point = CGPoint(x: centre, y: frame.lane + 7)
                return marks + [.text(length, point: point, kind: .caption(triplet: false))]
            }
            marks.append(.line(from: CGPoint(x: centre, y: frame.lane + 1),
                               to: CGPoint(x: centre, y: frame.lane + metrics.stem), kind: .stem))
            if rhythm.tripletMark(index) {
                marks.append(.text("3", point: CGPoint(x: centre, y: frame.lane + metrics.stem + 7),
                                   kind: .caption(triplet: true)))
            }
            return marks
        }
    }
}
