import SwiftUI
import UIKit

/// A written tab with a time signature, drawn **by length** (ADR 0341 D9, board 4): what `PieceDrawing` shows
/// in place of its evenly spaced rows when a tab has rhythm, in the writer's *The tab so far* and the reading
/// view. Each section under its heading, whole bars on a row, a note where it falls in its bar, with stems,
/// beams, ties and a rest's length. What goes where is `PieceStaff.staff`'s; this only draws it, as `TabPDF`
/// draws the same marks on paper.
struct TabStaffView: View {
    let piece: PieceNotes
    let spelling: NoteSpelling

    @State private var width: CGFloat = 0

    /// One character of the tab's font, as `PieceDrawing` measures it.
    private let metrics: PieceStaff.StaffMetrics = {
        let size = UIFont.preferredFont(forTextStyle: .caption1).pointSize
        let font = UIFont.monospacedSystemFont(ofSize: size, weight: .regular)
        return PieceStaff.StaffMetrics(characterWidth: ("0" as NSString).size(withAttributes: [.font: font]).width)
    }()

    var body: some View {
        let systems = width > 0 ? PieceStaff.staff(of: piece, spelling: spelling, metrics: metrics, width: width) : []
        let captions = piece.sectionsWithNotes.isEmpty
        let rows = systems.reduce(0) { $0 + $1.rows.count }
        VStack(alignment: .leading, spacing: 0) {
            // Measured on an empty line that takes the width it's offered, never on the rows, as
            // `PieceDrawing` measures.
            Color.clear
                .frame(height: 0)
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
            TabRows(spacing: 18) {
                ForEach(systems.indices, id: \.self) { index in
                    system(systems[index], captions: captions)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Tab in \(piece.meter?.name ?? ""), spaced by length, \(rows) row\(rows == 1 ? "" : "s")")
        .accessibilityIdentifier("piece.tab")
    }

    private func system(_ system: PieceStaff.StaffSystem, captions: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if let heading = system.heading {
                Text(heading)
                    .font(.futura(.footnote, weight: .bold))
                    .foregroundStyle(PocketColor.textPrimary)
            }
            TabRows(spacing: 10) {
                ForEach(system.rows.indices, id: \.self) { index in
                    let row = system.rows[index]
                    VStack(alignment: .leading, spacing: 2) {
                        if captions {
                            Text(row.notes.count == 1 ? "Note \(row.notes.lowerBound)"
                                                      : "Notes \(row.notes.lowerBound)–\(row.notes.upperBound)")
                                .font(.futura(.caption2))
                                .monospacedDigit()
                                .foregroundStyle(PocketColor.textSecondary)
                        }
                        canvas(row)
                    }
                }
            }
        }
    }

    private func canvas(_ row: PieceStaff.StaffRow) -> some View {
        Canvas { context, _ in
            for mark in row.marks {
                switch mark {
                case let .line(from, to, kind):
                    var path = Path()
                    path.move(to: from)
                    path.addLine(to: to)
                    context.stroke(path, with: .color(Self.colour(kind)), lineWidth: kind == .string ? 1 : 1.5)
                case .beam(let rect):
                    context.fill(Path(rect), with: .color(PocketColor.textSecondary))
                case let .tie(from, to, control):
                    var path = Path()
                    path.move(to: from)
                    path.addQuadCurve(to: to, control: control)
                    context.stroke(path, with: .color(PocketColor.textSecondary),
                                   style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
                case let .text(words, point, kind):
                    context.draw(Self.text(words, kind), at: point, anchor: kind == .stringName ? .leading : .center)
                }
            }
        }
        .frame(width: row.size.width, height: row.size.height)
    }

    private static func colour(_ line: PieceStaff.StaffLine) -> Color {
        switch line {
        case .string: PocketColor.textSecondary.drawn(at: 0.35, increased: 0.7)
        case .bar: PocketColor.textSecondary.drawn(at: 0.6, increased: 0.9)
        case .stem: PocketColor.textSecondary
        }
    }

    private static func text(_ words: String, _ kind: PieceStaff.StaffWords) -> Text {
        switch kind {
        case .cell:
            Text(words).font(.pocketMono(.caption)).foregroundStyle(PocketColor.textPrimary)
        case .above(let quiet):
            Text(words).font(.pocketMono(.caption).weight(.semibold))
                .foregroundStyle(quiet ? PocketColor.textSecondary : KindChip.tint(for: .transcribed))
        case .caption(let triplet):
            Text(words).font(.futura(.caption2, weight: triplet ? .semibold : .regular)).italic(triplet)
                .foregroundStyle(PocketColor.textSecondary)
        case .stringName:
            Text(words).font(.pocketMono(.caption2)).foregroundStyle(PocketColor.textSecondary)
        }
    }
}

/// A tab's rows down the page, for this drawing and `PieceDrawing`'s. On a screen that's only the tab they're made as they
/// scroll into view: all at once, the longest somebody can send held the simulator still for sixteen seconds (ADR 0394).
struct TabRows<Rows: View>: View {
    let spacing: CGFloat
    @ViewBuilder let rows: Rows

    @Environment(\.tabRowsWaitToBeSeen) private var wait

    var body: some View {
        if wait {
            LazyVStack(alignment: .leading, spacing: spacing) { rows }
        } else {
            VStack(alignment: .leading, spacing: spacing) { rows }
        }
    }
}

private struct TabRowsWaitKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// Set by a screen that scrolls a tab by itself. In a list's row or a card its height has to be known at once.
    var tabRowsWaitToBeSeen: Bool {
        get { self[TabRowsWaitKey.self] }
        set { self[TabRowsWaitKey.self] = newValue }
    }
}
