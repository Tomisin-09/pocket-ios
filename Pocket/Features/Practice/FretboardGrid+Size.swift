import SwiftUI

// `FretboardGrid`'s sizes, and the names and numbers round its board, out of the view's file for its length. A
// phone's sizes by default; in a run's card on an iPad on its side they follow the card (`RunShapeSize`, ADR 0382
// D4), so the dots and arrows keep their proportions to the strings.

extension FretboardGrid {
    /// Width of the string-label gutter, and the spacing to the board, shared by the fret-number row so its
    /// numbers line up under the board's columns.
    static let labelGutter: CGFloat = 16
    static let labelSpacing: CGFloat = 8

    /// Height of the fret-number row under the board. The labels column reserves the same below its names, so it
    /// shares the board's height exactly (see `body`).
    var fretNumberRowHeight: CGFloat { size.isInPanes ? 16 : 12 }

    /// The names and numbers' style: a step up in a card, which is read from further away. A string's row and a fret's column
    /// don't grow with the text, so past `NeckGeometry.largestText` they ran together, and stop there.
    private var labelStyle: Font.TextStyle { size.isInPanes ? .footnote : .caption2 }

    /// Dot size: enlarged when captions are on so a "♭7" fits, and enlarged again when lit.
    func dotDiameter(isActive: Bool, isRoot: Bool) -> CGFloat {
        let hasLabel = labelMode != .none
        let phone: CGFloat = isActive ? (hasLabel ? 21 : 18) : (hasLabel ? 18 : (isRoot ? 13 : 12))
        return phone * size.scale
    }

    /// The line a slide or a move's arrow is drawn with.
    var cueStroke: StrokeStyle { StrokeStyle(lineWidth: 2 * size.scale, lineCap: .round, lineJoin: .round) }

    /// The string names down the left edge (high e at top … low E at bottom), aligned to the rows.
    var stringLabels: some View {
        GeometryReader { geo in
            ForEach(0..<stringCount, id: \.self) { row in
                Text(Self.stringName(row, of: stringCount))
                    .font(.futura(labelStyle, weight: .semibold))
                    .dynamicTypeSize(...NeckGeometry.largestText)
                    .foregroundStyle(PocketColor.textSecondary)
                    .position(x: Self.labelGutter / 2, y: rowY(row, in: geo.size.height))
            }
        }
        .frame(width: Self.labelGutter)
    }

    /// The frets' numbers, under their columns.
    var fretNumbers: some View {
        GeometryReader { geo in
            ForEach(0..<span, id: \.self) { column in
                Text("\(lowestFret + column)")
                    .font(.futura(labelStyle))
                    .dynamicTypeSize(...NeckGeometry.largestText)
                    .foregroundStyle(PocketColor.textSecondary.opacity(0.7))
                    .position(x: (CGFloat(column) + 0.5) / CGFloat(span) * geo.size.width,
                              y: fretNumberRowHeight / 2)
            }
        }
        .frame(height: fretNumberRowHeight)
    }
}
