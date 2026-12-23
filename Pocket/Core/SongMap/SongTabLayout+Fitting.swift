import Foundation

/// The song's tab broken into lines that fit a width, for the panel beside an iPad's song player (ADR 0386 D5).
/// The map lets a crowded row scroll sideways (ADR 0232 D10). Beside a song that's playing nobody has a hand
/// free to do that, so there the row is broken where tab on paper would be, at a bar line.
extension SongTabLayout {

    /// The same tab, with every row that holds more than `width` characters broken until it fits.
    static func fitting(_ tab: SongTab, width: Double) -> SongTab {
        SongTab(scale: tab.scale, sections: tab.sections.map { section in
            SongTab.Section(heading: section.heading, start: section.start, end: section.end, bars: section.bars,
                            rows: section.rows.flatMap { broken($0, width: width) }, sameAs: section.sameAs)
        })
    }

    /// A row in halves, and those in halves again, until each fits: 4 bars to 2 and 2. By time rather than by
    /// how much fits, so a riff that comes round again is broken in the same places. Without a grid it breaks at
    /// the two-second marks.
    static func broken(_ row: SongTab.Row, width: Double) -> [SongTab.Row] {
        guard self.width(of: row, available: 0) > width, let middle = middle(of: row) else { return [row] }
        return [part(of: row, from: row.start, to: middle.time, endsMidBar: middle.isMidBar),
                part(of: row, from: middle.time, to: row.end, endsMidBar: row.endsMidBar)]
            .flatMap { broken($0, width: width) }
    }

    /// Where a row is broken: at the bar line nearest its middle, or, when it's one bar that's too full by
    /// itself, at the middle note of its fullest line. That leaves something to play on both sides, wherever in
    /// the bar the notes are. `nil` for a row with nowhere left to break it.
    static func middle(of row: SongTab.Row) -> (time: TimeInterval, isMidBar: Bool)? {
        let barLines = row.ticks.map(\.time).filter { $0 > row.start + epsilon }
        if !barLines.isEmpty { return (barLines[barLines.count / 2], false) }
        let fullest = row.lines.max { needed(by: $0) < needed(by: $1) }
        // A repeat sign shares its time with the tap it stands in front of, and they stay together.
        let times = (fullest?.columns ?? []).map(\.time).reduce(into: [TimeInterval]()) { times, time in
            if time > (times.last ?? -.infinity) + epsilon { times.append(time) }
        }
        return times.count > 1 ? (times[(times.count + 1) / 2], true) : nil
    }

    /// The part of a row from one time to another, drawn as wide as a full row. A lane with nothing in it has no
    /// line, as in any row, and one that's tab stays tab even where only names are left of it.
    static func part(of row: SongTab.Row, from start: TimeInterval, to end: TimeInterval,
                     endsMidBar: Bool = false) -> SongTab.Row {
        let lines = row.lines.compactMap { line -> SongTab.Line? in
            let columns = line.columns.filter { $0.time >= start - epsilon && $0.time < end - epsilon }
            guard !columns.isEmpty else { return nil }
            return SongTab.Line(layer: line.layer, lane: line.lane, strings: line.strings, columns: columns,
                                isSameAs: line.isSameAs)
        }
        return SongTab.Row(start: start, end: end, widthFraction: 1,
                           ticks: row.ticks.filter { $0.time >= start - epsilon && $0.time < end - epsilon },
                           lines: lines, pieces: drew(lines),
                           sourceStart: row.sourceStart.map { $0 + start - row.start }, endsMidBar: endsMidBar)
    }
}
