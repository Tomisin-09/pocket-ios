import SwiftUI

/// **The two ends of a line**, or the second under the first once the line is too short for both (ADR 0440 D7): a label and its
/// time, a heading and its button, *Cancel* and *Trim*. It's measured, so a line gives way where it has to, on that screen and in
/// that font, and looks as it did everywhere else.
///
/// For short things, which are whole on one line or not at all. A name can be longer than any line: that's a `RowOrColumn`.
///
/// On a line each keeps its own width. A stack offers the first of them half of what's left, and *0:47* took it and broke in
/// two with room to spare.
struct LineEnds<Leading: View, Trailing: View>: View {
    var alignment: VerticalAlignment = .center
    var spacing: CGFloat = 8
    @ViewBuilder let leading: Leading
    @ViewBuilder let trailing: Trailing

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: alignment, spacing: spacing) {
                leading.fixedSize()
                Spacer(minLength: 0)
                trailing.fixedSize()
            }
            VStack(alignment: .leading, spacing: 4) {
                leading
                trailing
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// **A row, or a column at the accessibility text sizes** (ADR 0440 D7), where what's beside a name or a note would leave it half
/// the width and break its words. In the column each has all its lines: a stack offers the first of two texts half of its height,
/// and a text given less than it needs cuts itself.
struct RowOrColumn<Content: View>: View {
    var alignment: VerticalAlignment = .center
    var spacing: CGFloat = 8
    /// Between one and the next in the column.
    var columnSpacing: CGFloat = 4
    @Environment(\.dynamicTypeSize) private var textSize
    @ViewBuilder let content: Content

    var body: some View {
        let layout = textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: columnSpacing))
            : AnyLayout(HStackLayout(alignment: alignment, spacing: spacing))
        layout { content }
            .fixedSize(horizontal: false, vertical: textSize.isAccessibilitySize)
    }
}

/// **The title of a row that opens something**, and the arrow that says so (ADR 0440 D7), or whatever else stands at a row's
/// end. At the accessibility text sizes it's written after the title, and the words have the whole row: in a column of its own
/// it took a fifth of a small iPhone's, and *Afternoons* was broken in two beside it. At every other size this is the title, and
/// the row draws its own end: `RowArrow`, where it's an arrow.
///
/// Without a symbol it's the title alone, whose words are whole for as long as they can be (`WholeWords`).
struct RowTitle: View {
    private let text: String
    private let symbol: String?
    private let tint: Color
    private let isFavorite: Bool
    @Environment(\.dynamicTypeSize) private var textSize

    /// A favourite's star is written after the title too, before the symbol.
    init(_ text: String, symbol: String? = "chevron.right", tint: Color = PocketColor.textSecondary,
         isFavorite: Bool = false) {
        self.text = text
        self.symbol = symbol
        self.tint = tint
        self.isFavorite = isFavorite
    }

    var body: some View {
        if textSize.isAccessibilitySize {
            WholeWords(text, then: end, spoken: isFavorite ? "\(text), Favourite" : nil)
        } else {
            Text(text)
        }
    }

    private var end: Text? {
        let star = isFavorite ? Text(Image(systemName: "star.fill")).foregroundStyle(PocketColor.practice) : nil
        let mark = symbol.map { Text(Image(systemName: $0)).foregroundStyle(tint) }
        guard let star, let mark else { return star ?? mark }
        return Text("\(star)\u{A0}\(mark)")
    }
}

/// **A name and the ⓘ that explains it** (ADR 0440 D7), side by side. At the accessibility text sizes the ⓘ goes under the name
/// where a word of it would be broken beside it.
struct NameAndInfo<Name: View, Info: View>: View {
    var spacing: CGFloat = 4
    @Environment(\.dynamicTypeSize) private var textSize
    @ViewBuilder let name: Name
    @ViewBuilder let info: Info

    var body: some View {
        if textSize.isAccessibilitySize {
            ViewThatFits(in: .horizontal) {
                sideBySide
                VStack(alignment: .leading, spacing: 4) {
                    name
                    info
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        } else {
            sideBySide
        }
    }

    private var sideBySide: some View {
        HStack(spacing: spacing) {
            name
            info
        }
    }
}

/// A name of measured words, for a switch's row (ADR 0440 D7). Asked how big it would like to be, `WholeWords` says as wide as its
/// longest word, and so as tall as a line for each of them. iOS 26 makes a switch's row that tall: *Feel the song as you drag* had
/// four empty lines under it. This says what a `Text` does, all of it on one line, and given a width it's the name it always was.
struct LikesOneLine: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) -> CGSize {
        let asked = proposal.width == nil ? ProposedViewSize(width: .infinity, height: proposal.height) : proposal
        return subviews.first?.sizeThatFits(asked) ?? .zero
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) {
        subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
    }
}

/// **A symbol, a title, and the line under it** in a row of a list (ADR 0440 D7). At the accessibility text sizes the symbol is written
/// into the title's line, as a `HubRow` has it, and the line under has the whole row. A `Label` writes its words round its symbol
/// there, so the second line began under the title and went on under the symbol.
struct SymbolRow: View {
    let symbol: String
    let title: String
    let line: String
    let tint: Color
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        if textSize.isAccessibilitySize {
            words(Text("\(Text(Image(systemName: symbol))) \(title)"))
        } else {
            Label { words(Text(title)) } icon: { Image(systemName: symbol).foregroundStyle(tint) }
        }
    }

    private func words(_ title: Text) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            title.foregroundStyle(tint)
            Text(line).font(.futura(.caption)).foregroundStyle(PocketColor.textSecondary)
        }
        .fixedSize(horizontal: false, vertical: textSize.isAccessibilitySize)
    }
}

/// The arrow at the far end of a row, and the room before it, until `RowTitle` has it.
struct RowArrow: View {
    var color: Color = PocketColor.textSecondary
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        if !textSize.isAccessibilitySize {
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.futura(.footnote, weight: .semibold))
                .foregroundStyle(color)
                .accessibilityHidden(true)
        }
    }
}

/// **Tiles or chips in equal columns**, as many as their widest allows (ADR 0440 D7): four to a row, then two, then one, so no
/// word is cut, or made smaller to fit. Each row is as tall as its tallest.
struct EvenGrid: Layout {
    /// The numbers of columns to try, the most first. The last is used whether its words fit or not.
    var columns: [Int] = [4, 2, 1]
    var spacing: CGFloat = 8

    /// The most columns in which a tile `widest` across isn't squeezed.
    static func count(from columns: [Int], widest: CGFloat, spacing: CGFloat, in width: CGFloat) -> Int {
        columns.first { CGFloat($0) * widest + CGFloat($0 - 1) * spacing <= width + 0.5 } ?? columns.last ?? 1
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) -> CGSize {
        let most = CGFloat(columns.first ?? 1)
        let width = proposal.width ?? widest(subviews) * most + spacing * (most - 1)
        let heights = rows(subviews, in: width).map(\.height)
        return CGSize(width: width, height: heights.reduce(0, +) + spacing * CGFloat(max(0, heights.count - 1)))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) {
        var top = bounds.minY
        for row in rows(subviews, in: bounds.width) {
            for (place, tile) in row.tiles.enumerated() {
                tile.place(at: CGPoint(x: bounds.minX + CGFloat(place) * (row.width + spacing), y: top),
                           proposal: ProposedViewSize(width: row.width, height: row.height))
            }
            top += row.height + spacing
        }
    }

    private struct Row {
        let tiles: [LayoutSubview]
        let width, height: CGFloat
    }

    private func widest(_ subviews: Subviews) -> CGFloat {
        subviews.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0
    }

    private func rows(_ subviews: Subviews, in width: CGFloat) -> [Row] {
        // Where there's nothing to choose between, nothing is measured.
        let count = columns.count < 2 ? columns.first ?? 1
            : Self.count(from: columns, widest: widest(subviews), spacing: spacing, in: width)
        let each = max(0, width - spacing * CGFloat(count - 1)) / CGFloat(count)
        let all = Array(subviews)
        return stride(from: 0, to: all.count, by: count).map { first in
            let tiles = Array(all[first..<min(first + count, all.count)])
            let heights = tiles.map { $0.sizeThatFits(ProposedViewSize(width: each, height: nil)).height }
            return Row(tiles: tiles, width: each, height: heights.max() ?? 0)
        }
    }
}
