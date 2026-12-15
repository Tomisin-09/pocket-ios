import SwiftUI
import UIKit

/// A piece drawn for reading (ADR 0234 D8), the one view the Transcribe card, **Versions**, the Journal's
/// Pieces rows and the map's piece sheet all use, so they can't drift apart again. A line saying what it
/// is ("98 notes · Guitar · Standard · 6 unnamed"), then its tab in rows that fit the width, each saying
/// which notes it holds, with what the strings can't say above them: a name given by ear, a chord, `·` for
/// an unnamed note, `(5)` for a run of them (`PieceStaff`). A piece with nothing on the neck is its names,
/// in fours. It replaces the line of names that ran to a wall on a long piece and the one line of tab that
/// ran off the side.
///
/// Drawn from the piece every time, never kept as text (**edit pieces, never the picture**). It reads the
/// notes alone, never their seconds, so a tab written on the neck (ADR 0235) draws the same way.
struct PieceDrawing: View {
    let piece: PieceNotes
    let spelling: NoteSpelling
    /// Folded to its line until *See the notes* is tapped: the Journal's Pieces rows, so the feed stays a
    /// feed (ADR 0234 D8, after the second design round).
    var folds = false
    /// *Copy tab* on a hold: the map's piece sheet, where the tab could be selected as text before.
    var copyable = false
    /// Lines under its own line, over the drawing: in **Versions**, where a version sits on the neck and,
    /// once every note is named, 0373's green line (ADR 0375 D2).
    var detail: AnyView?

    init(notes: PieceNotes, spelling: NoteSpelling, folds: Bool = false, copyable: Bool = false,
         detail: AnyView? = nil) {
        self.piece = notes
        self.spelling = spelling
        self.folds = folds
        self.copyable = copyable
        self.detail = detail
    }

    init(piece: PieceTranscription, spelling: NoteSpelling, folds: Bool = false, copyable: Bool = false,
         detail: AnyView? = nil) {
        self.init(notes: piece.notes, spelling: spelling, folds: folds, copyable: copyable, detail: detail)
    }

    @State private var isOpen = false
    @State private var width: CGFloat = 0

    private static let stringSpacing: CGFloat = 14
    private static let aboveHeight: CGFloat = 16
    private static let gap = 2
    private static let gutterCharacters: CGFloat = 2
    private static let barWidth: CGFloat = 1

    /// One character of the tab's font; it's fixed-width, so a column's width is its length times this.
    private let characterWidth: CGFloat = {
        let size = UIFont.preferredFont(forTextStyle: .caption1).pointSize
        let font = UIFont.monospacedSystemFont(ofSize: size, weight: .regular)
        return ("0" as NSString).size(withAttributes: [.font: font]).width
    }()

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                metaLine
                if let detail { detail }
            }
            if folds && !isOpen {
                toggle("See the \(noun)s")
            } else {
                drawing
                if folds { toggle("Hide the \(noun)s") }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var noun: String {
        piece.countsChords ? "chord" : "note"
    }

    private var metaLine: some View {
        let parts = PieceStaff.meta(of: piece).components(separatedBy: " · ")
        let rest = parts.dropFirst().map { " · " + $0 }.joined()
        let count = Text(parts.first ?? "").fontWeight(.semibold).foregroundStyle(PocketColor.textPrimary)
        return Text("\(count)\(rest)")
            .font(.futura(.subheadline))
            .foregroundStyle(PocketColor.textSecondary)
            // The names in full, for VoiceOver: the drawing below is read as a whole, not note by note.
            .accessibilityLabel(piece.summary(spelling: spelling).map(PieceLabel.spoken) ?? PieceStaff.meta(of: piece))
    }

    private func toggle(_ title: String) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) { isOpen.toggle() }
        } label: {
            Text("\(title) \(Image(systemName: isOpen ? "chevron.up" : "chevron.down"))")
                .font(.futura(.footnote, weight: .semibold))
        }
        .buttonStyle(.borderless)
        .tint(PocketColor.practice)
        .accessibilityIdentifier("piece.toggle")
    }

    @ViewBuilder private var drawing: some View {
        if piece.hasFrettedLabels && piece.rhythm != nil {
            // A written tab with a time signature, spaced by length (ADR 0341 D9).
            TabStaffView(piece: piece, spelling: spelling)
        } else if piece.hasFrettedLabels && piece.hasStructure {
            // A written tab with bar lines or sections (ADR 0235 D5). A loop's piece has neither, and takes
            // the path below, unchanged.
            sectionedStaff
        } else if piece.hasFrettedLabels {
            if copyable, let tab = TabLine.render(piece.labels, openMidi: piece.openMidi ?? []) {
                staff.contextMenu {
                    Button("Copy tab", systemImage: "doc.on.doc") { UIPasteboard.general.string = tab }
                }
            } else {
                staff
            }
        } else {
            groups
        }
    }

    // MARK: - Tab rows

    private var staff: some View {
        let strings = TabLine.stringNames(openMidi: piece.openMidi ?? [])
            .map { $0.trimmingCharacters(in: .whitespaces) }
        let columns = PieceStaff.columns(of: piece, spelling: spelling)
        // A row is the gutter, a bar each side, and each column with the gap after it, so the gap is paid
        // once more than `rows` counts it.
        let room = width - Self.gutterCharacters * characterWidth - 2 * Self.barWidth
        let rows = PieceStaff.rows(columns, fitting: max(Int(room / characterWidth) - Self.gap, 6), gap: Self.gap)
        return VStack(alignment: .leading, spacing: 0) {
            // Measured on an empty line that takes the width it's offered, never on the rows: a flexible
            // frame reports a wider child's width, and the rows are laid out from what's measured, so
            // measuring them would feed back.
            Color.clear
                .frame(height: 0)
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
            VStack(alignment: .leading, spacing: 12) {
                if width > 0 {
                    ForEach(rows.indices, id: \.self) { index in
                        // Every row but the last is spread to the width, as a tab book sets them, so the
                        // bars line up down the page.
                        let natural = CGFloat(rows[index].columns.map { $0.width + Self.gap }.reduce(0, +))
                            * characterWidth
                        let spread = index < rows.count - 1 && natural > 0 ? min(room / natural, 1.5) : 1
                        row(rows[index], strings: strings, spread: max(spread, 1))
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Tab, \(rows.count) row\(rows.count == 1 ? "" : "s")")
        .accessibilityIdentifier("piece.tab")
    }

    private func row(_ row: PieceStaff.Row, strings: [String], spread: CGFloat, caption: Bool = true) -> some View {
        let hasAbove = row.columns.contains { $0.above != nil }
        let notes = row.notes
        return VStack(alignment: .leading, spacing: 2) {
            if caption {
                Text(notes.count == 1 ? "Note \(notes.lowerBound)" : "Notes \(notes.lowerBound)–\(notes.upperBound)")
                    .font(.futura(.caption2))
                    .monospacedDigit()
                    .foregroundStyle(PocketColor.textSecondary)
            }
            HStack(alignment: .top, spacing: 0) {
                VStack(alignment: .leading, spacing: 0) {
                    if hasAbove { Color.clear.frame(height: Self.aboveHeight) }
                    ForEach(strings.indices, id: \.self) { string in
                        Text(strings[string])
                            .font(.pocketMono(.caption2))
                            .foregroundStyle(PocketColor.textSecondary)
                            .frame(height: Self.stringSpacing)
                    }
                }
                .frame(width: Self.gutterCharacters * characterWidth, alignment: .leading)
                bar(strings: strings.count, hasAbove: hasAbove)
                ForEach(row.columns, id: \.id) { column in
                    if column.isBar {
                        barColumn(strings: strings.count, hasAbove: hasAbove, spread: spread)
                    } else {
                        columnView(column, strings: strings.count, hasAbove: hasAbove, spread: spread)
                    }
                }
                bar(strings: strings.count, hasAbove: hasAbove)
            }
        }
    }

    private func columnView(_ column: PieceStaff.Column, strings: Int, hasAbove: Bool,
                            spread: CGFloat) -> some View {
        VStack(spacing: 0) {
            if hasAbove {
                Text(column.above ?? "")
                    .font(.pocketMono(.caption).weight(.semibold))
                    .foregroundStyle(column.isQuiet ? PocketColor.textSecondary : KindChip.tint(for: .transcribed))
                    .lineLimit(1)
                    .fixedSize()
                    .frame(height: Self.aboveHeight)
            }
            ForEach(0..<strings, id: \.self) { string in
                HStack(spacing: 0) {
                    stringLine
                    if let cell = column.cells.first(where: { $0.string == string }) {
                        Text(cell.text)
                            .font(.pocketMono(.caption))
                            .foregroundStyle(PocketColor.textPrimary)
                            .fixedSize()
                            .padding(.horizontal, 1)
                        stringLine
                    }
                }
                .frame(height: Self.stringSpacing)
            }
        }
        .frame(width: CGFloat(column.width + Self.gap) * characterWidth * spread)
    }

    private var stringLine: some View {
        Rectangle().fill(PocketColor.textSecondary.opacity(0.35)).frame(height: 1)
    }

    /// A bar line from the top string to the bottom one, at each end of a row.
    private func bar(strings: Int, hasAbove: Bool) -> some View {
        Rectangle()
            .fill(PocketColor.textSecondary.opacity(0.6))
            .frame(width: Self.barWidth, height: Self.stringSpacing * CGFloat(max(strings - 1, 0)))
            .padding(.top, (hasAbove ? Self.aboveHeight : 0) + Self.stringSpacing / 2)
    }

    // MARK: - Names, in fours

    private var groups: some View {
        let groups = PieceStaff.groups(of: piece, spelling: spelling)
        return LazyVGrid(columns: [GridItem(.adaptive(minimum: 152), spacing: 8, alignment: .leading)],
                         alignment: .leading, spacing: 8) {
            ForEach(groups.indices, id: \.self) { index in
                HStack(spacing: 4) {
                    ForEach(groups[index], id: \.note) { cell in
                        VStack(spacing: 0) {
                            Text(cell.name ?? "–")
                                .font(.futura(.subheadline, weight: cell.name == nil ? .regular : .semibold))
                                .foregroundStyle(cell.name == nil ? PocketColor.textSecondary : PocketColor.textPrimary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                            Text("\(cell.note + 1)")
                                .font(.futura(.caption2))
                                .monospacedDigit()
                                .foregroundStyle(PocketColor.textSecondary)
                        }
                        .frame(minWidth: 32)
                    }
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 4)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(PocketColor.surfaceSubtle))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(piece.summary(spelling: spelling).map(PieceLabel.spoken) ?? "")
        .accessibilityIdentifier("piece.names")
    }
}

// MARK: - A written tab's sections and bar lines (ADR 0235 D5)

// In an extension so the struct's body stays inside SwiftLint's cap; the same file, so it shares the
// drawing's private measures.
extension PieceDrawing {

    /// Each section on rows of its own under its heading, in ink, whole bars kept on a row. Every row but a
    /// section's last is spread to the width. The rows drop their *Notes 12–23* captions when there are
    /// headings: the headings already say where you are.
    private var sectionedStaff: some View {
        let strings = TabLine.stringNames(openMidi: piece.openMidi ?? [])
            .map { $0.trimmingCharacters(in: .whitespaces) }
        let room = width - Self.gutterCharacters * characterWidth - 2 * Self.barWidth
        let systems = PieceStaff.systems(of: piece, spelling: spelling,
                                         fitting: max(Int(room / characterWidth) - Self.gap, 6), gap: Self.gap)
        let captions = piece.sectionsWithNotes.isEmpty
        let rowCount = systems.reduce(0) { $0 + $1.rows.count }
        let sections = piece.sectionsWithNotes.count
        return VStack(alignment: .leading, spacing: 0) {
            // Measured as `staff` measures, on an empty line, never on the rows.
            Color.clear
                .frame(height: 0)
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
            VStack(alignment: .leading, spacing: 18) {
                if width > 0 {
                    ForEach(systems.indices, id: \.self) { index in
                        system(systems[index], strings: strings, room: room, captions: captions)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Tab, \(sections) section\(sections == 1 ? "" : "s"), "
                            + "\(rowCount) row\(rowCount == 1 ? "" : "s")")
        .accessibilityIdentifier("piece.tab")
    }

    private func system(_ system: PieceStaff.System, strings: [String], room: CGFloat,
                        captions: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if let heading = system.heading {
                Text(heading)
                    .font(.futura(.footnote, weight: .bold))
                    .foregroundStyle(PocketColor.textPrimary)
            }
            VStack(alignment: .leading, spacing: 12) {
                ForEach(system.rows.indices, id: \.self) { index in
                    let natural = CGFloat(system.rows[index].columns.map { $0.width + Self.gap }.reduce(0, +))
                        * characterWidth
                    let spread = index < system.rows.count - 1 && natural > 0 ? min(room / natural, 1.5) : 1
                    row(system.rows[index], strings: strings, spread: max(spread, 1), caption: captions)
                }
            }
        }
    }

    /// A bar line inside a row: the strings run through it, as a tab book draws them.
    private func barColumn(strings: Int, hasAbove: Bool, spread: CGFloat) -> some View {
        VStack(spacing: 0) {
            if hasAbove { Color.clear.frame(height: Self.aboveHeight) }
            ForEach(0..<strings, id: \.self) { _ in
                stringLine.frame(height: Self.stringSpacing)
            }
        }
        .overlay(alignment: .top) { bar(strings: strings, hasAbove: hasAbove) }
        .frame(width: CGFloat(1 + Self.gap) * characterWidth * spread)
    }
}
