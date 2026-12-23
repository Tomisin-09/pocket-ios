import SwiftUI
import UIKit

/// One row of the song's tab (ADR 0232 D10): bar numbers or times along the top, then a line per lane
/// with something in it. Chord symbols and names sit at their taps, notes on the neck sit on their
/// strings, and an unnamed tap is a slash. A row with nothing in it is an empty bar: a gap (D4).
///
/// Set in the fixed-width font tab is set in, so `SongTabLayout` can space the columns in characters. A
/// row too crowded for the width it has draws wider and scrolls sideways rather than overprinting.
struct SongTabRowView: View {
    let row: SongTab.Row
    let scale: SongMap.Scale
    /// Drawn on a panel's card, beside an iPad's song player (ADR 0386), rather than straight on the screen.
    var isOnCard = false
    @Environment(\.dynamicTypeSize) private var typeSize

    /// A row's measures at a text size. The heights are set for the default size and grow with the tab's font
    /// above it: at a fixed 14 pt apart, the largest text printed one string's name over the next.
    struct Metrics: Equatable {
        static let lineSpacing: CGFloat = 10
        /// The left margin, in characters: room for a string's name.
        static let gutterCharacters: CGFloat = 3

        /// One character of the tab's font. It's fixed-width, so every column's width is its length times this.
        let character: CGFloat
        let ruler: CGFloat
        /// From one string to the next.
        let string: CGFloat
        /// A line of names, or the names over a line of tab.
        let words: CGFloat
        /// A row with nothing in it.
        let empty: CGFloat

        var gutter: CGFloat { Self.gutterCharacters * character }

        init(_ typeSize: DynamicTypeSize) {
            let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(typeSize))
            let size = UIFont.preferredFont(forTextStyle: .caption1, compatibleWith: traits).pointSize
            let font = UIFont.monospacedSystemFont(ofSize: size, weight: .regular)
            character = ("0" as NSString).size(withAttributes: [.font: font]).width
            let grown = max(1, size / 12)       // 12 pt at the default size
            ruler = 16 * grown
            string = 14 * grown
            words = 20 * grown
            empty = 14 * grown
        }

        func height(of row: SongTab.Row) -> CGFloat {
            let lines = row.lines.map(height(of:))
            let body = lines.isEmpty ? empty : lines.reduce(0, +) + Self.lineSpacing * CGFloat(lines.count - 1)
            return ruler + Self.lineSpacing + body
        }

        func height(of line: SongTab.Line) -> CGFloat {
            guard line.isTab else { return words }
            return (line.hasWordsAboveTab ? words : 0) + string * CGFloat(line.strings.count)
        }

        /// The middle of a string, counted from the thinnest, in tab that starts at `top`.
        func stringY(_ index: Int, top: CGFloat) -> CGFloat {
            top + string * (CGFloat(index) + 0.5)
        }

        /// How many characters a full row holds in `width` points, after its margin.
        func characters(in width: CGFloat) -> Double {
            Double((width - gutter) / character)
        }
    }

    var body: some View {
        let metrics = Metrics(typeSize)
        GeometryReader { geo in
            let available = max((geo.size.width - metrics.gutter) * row.widthFraction / metrics.character, 1)
            let width = SongTabLayout.width(of: row, available: Double(available))
            if CGFloat(width) * metrics.character + metrics.gutter > geo.size.width + 1 {
                ScrollView(.horizontal, showsIndicators: false) { drawing(width, metrics) }
            } else {
                drawing(width, metrics)
            }
        }
        .frame(height: metrics.height(of: row))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
    }

    private func drawing(_ width: Double, _ metrics: Metrics) -> some View {
        let points = CGFloat(width) * metrics.character
        return VStack(alignment: .leading, spacing: Metrics.lineSpacing) {
            ruler(points, metrics)
            if row.lines.isEmpty {
                HStack(spacing: 0) {
                    Color.clear.frame(width: metrics.gutter, height: 1)
                    emptyLine(points, metrics)
                }
            }
            ForEach(row.lines) { line in
                HStack(alignment: .top, spacing: 0) {
                    stringNames(line, metrics)
                    lineView(line, width: width, metrics)
                }
            }
        }
    }

    // MARK: - Ruler and bar lines

    private func ruler(_ points: CGFloat, _ metrics: Metrics) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(row.ticks, id: \.time) { tick in
                Text(tick.bar.map(String.init) ?? timecode(tick.time))
                    .font(.pocketMono(.caption2))
                    .foregroundStyle(PocketColor.textSecondary)
                    .fixedSize()
                    .offset(x: x(tick.time, points))
            }
        }
        .frame(width: points, height: metrics.ruler, alignment: .topLeading)
        .padding(.leading, metrics.gutter)
    }

    /// A bar line at every downbeat and at the row's end, or a faint mark every two seconds. A row that ends
    /// partway through a bar isn't closed by one.
    private func barLines(_ points: CGFloat, top: CGFloat, height: CGFloat) -> some View {
        let color = scale == .bars ? PocketColor.textSecondary.opacity(0.6) : PocketColor.surfaceBorder
        return ZStack(alignment: .topLeading) {
            ForEach(row.ticks, id: \.time) { tick in
                Rectangle().fill(color).frame(width: 1, height: height).offset(x: x(tick.time, points), y: top)
            }
            if !row.endsMidBar {
                Rectangle().fill(color).frame(width: 1, height: height).offset(x: points - 1, y: top)
            }
        }
    }

    private func emptyLine(_ points: CGFloat, _ metrics: Metrics) -> some View {
        ZStack(alignment: .topLeading) {
            Rectangle().fill(PocketColor.surfaceBorder).frame(width: points, height: 1)
                .offset(y: metrics.empty / 2)
            barLines(points, top: 0, height: metrics.empty)
        }
        .frame(width: points, height: metrics.empty, alignment: .topLeading)
    }

    // MARK: - Lines

    @ViewBuilder private func stringNames(_ line: SongTab.Line, _ metrics: Metrics) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            if line.hasWordsAboveTab { Color.clear.frame(height: metrics.words) }
            ForEach(Array(line.strings.enumerated()), id: \.offset) { _, name in
                Text(name)
                    .font(.pocketMono(.caption))
                    .foregroundStyle(PocketColor.textSecondary)
                    .frame(height: metrics.string)
            }
        }
        .frame(width: metrics.gutter, alignment: .leading)
    }

    private func lineView(_ line: SongTab.Line, width: Double, _ metrics: Metrics) -> some View {
        let points = CGFloat(width) * metrics.character
        let positions = SongTabLayout.spread(line.columns, in: row, width: width)
        let staffTop = line.hasWordsAboveTab ? metrics.words : 0
        let tint = SongMapStyle.tint(line.layer)
        return ZStack(alignment: .topLeading) {
            if line.isTab {
                ForEach(line.strings.indices, id: \.self) { string in
                    Rectangle().fill(PocketColor.textSecondary.opacity(0.35)).frame(width: points, height: 1)
                        .offset(y: metrics.stringY(string, top: staffTop))
                }
                barLines(points, top: metrics.stringY(0, top: staffTop),
                         height: metrics.string * CGFloat(line.strings.count - 1) + 1)
            } else {
                barLines(points, top: 2, height: metrics.words - 4)
            }
            ForEach(Array(zip(line.columns, positions).enumerated()), id: \.offset) { _, pair in
                mark(pair.0.mark, metrics, staffTop: staffTop, tint: tint)
                    .offset(x: CGFloat(pair.1) * metrics.character)
            }
        }
        .frame(width: points, height: metrics.height(of: line), alignment: .topLeading)
    }

    @ViewBuilder private func mark(_ mark: SongTab.Mark, _ metrics: Metrics, staffTop: CGFloat,
                                   tint: Color) -> some View {
        switch mark {
        case .name(let name):
            words(name, metrics, color: tint)
        case .slash:
            words("/", metrics, color: tint.opacity(0.7))
        case .frets(let cells):
            ForEach(cells, id: \.string) { cell in
                Text(cell.text)
                    .font(.pocketMono(.caption))
                    .foregroundStyle(PocketColor.textPrimary)
                    .fixedSize()
                    // Breaks the string behind the number, as tab on paper does.
                    .background { ground }
                    .frame(height: metrics.string)
                    .offset(y: metrics.stringY(cell.string, top: staffTop) - metrics.string / 2)
            }
        case .repeats(let passes):
            // The board's symbol, not a ↻ character: the fixed-width font draws that small and low.
            HStack(spacing: 2) {
                Image(systemName: "repeat").font(.caption2.weight(.semibold))
                Text("×\(passes)").font(.pocketMono(.caption).weight(.semibold))
            }
            .foregroundStyle(tint.opacity(0.8))
            .fixedSize()
            .frame(height: metrics.words)
            .background { ground }
        }
    }

    /// A name pushed right of its time can land on a bar line; it breaks the line, as a fret number does.
    private func words(_ text: String, _ metrics: Metrics, color: Color) -> some View {
        Text(text)
            .font(.pocketMono(.caption).weight(.semibold))
            .foregroundStyle(color)
            .fixedSize()
            .frame(height: metrics.words)
            .background { ground }
    }

    /// What the row is drawn on, for its words to break its strings with. A card's fill is see-through, so it's
    /// laid over the screen's own colour, as it is behind the row.
    @ViewBuilder private var ground: some View {
        if isOnCard {
            PocketColor.background.overlay(PocketColor.surfaceStandard)
        } else {
            PocketColor.background
        }
    }

    // MARK: - Geometry

    private func x(_ time: TimeInterval, _ points: CGFloat) -> CGFloat {
        CGFloat(row.position(of: time)) * points
    }

    // MARK: - VoiceOver

    /// *Bars 5 to 8. Chords: Gm7, C7. Notes: F, G, unnamed.*
    private var spoken: String {
        let bars = row.ticks.compactMap(\.bar)
        let span = bars.isEmpty
            ? "\(timecode(row.start)) to \(timecode(row.end))"
            : (bars.count == 1 ? "Bar \(bars[0])" : "Bars \(bars[0]) to \(bars[bars.count - 1])")
        guard !row.lines.isEmpty else { return "\(span). Nothing counted here." }
        let lines = row.lines.map { line in
            "\(SongMapStyle.name(line.layer)): " + line.columns.map { $0.name ?? "unnamed" }.joined(separator: ", ")
        }
        return ([span] + lines).joined(separator: ". ")
    }
}
