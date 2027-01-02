import SwiftUI

/// The **presentational chord diagram** (ADR 0065) — a standard vertical chord box for one
/// `ChordVoicing`: one column per string (lowest left → highest right), a four-fret window, dots for
/// fretted notes (finger number inside when known), and ×/○ over the nut for muted/open strings. A
/// high shape drops the nut for a "n fr." caption and windows at its lowest fret. A shape that reaches
/// further than four frets, a bass tenth, stretches the window to fit (1.5, item 2b).
///
/// **The neck is the voicing's own** (ADR 0164): six columns for a guitar shape, four for a bass one,
/// read from `frets.count`. No instrument is passed in — a shape carries its neck with it, which is
/// what lets a saved bass chord draw correctly in the instrument-free My Chords library.
///
/// Pure and stateless — it just draws the voicing it's handed, so the live change view and any
/// static preview render pixel-identically. **T10**: every colour resolves through a semantic
/// `PocketColor` role (strings/frets the grid-line role, the nut and captions the ink roles, the
/// active dot the content `tint`), so it reskins under light/dark and any theme.
struct ChordDiagramView: View {
    let voicing: ChordVoicing
    /// The active chord shows solid `tint` dots; a dimmed "up next" preview passes `false`.
    var isActive: Bool = true
    var tint: Color = PocketColor.practice
    /// The fewest frets the window shows. A longer shape (a bass tenth) stretches it to its own
    /// reach; see `ChordVoicing.displayFretWindow`.
    var fretWindow: Int = 4
    /// Whether to draw the chord's name above the box. On by default (the labelled chart); the My Chords
    /// detail passes `false` because its navigation title already names the chord (ADR 0096).
    var showsName: Bool = true
    /// The widest the box is drawn. The name keeps the whole width, which in large text it can need more than the box does.
    var widestBoard: CGFloat = .infinity
    @Environment(\.dynamicTypeSize) private var textSize

    /// The box's width to its height.
    static let shape: CGFloat = 0.82

    /// How many strings this chart draws — the voicing's own length (ADR 0164): six for a guitar
    /// shape, four for a bass one. Read from the shape rather than a constant so the same diagram
    /// serves both necks with no instrument passed in.
    private var stringCount: Int { voicing.frets.count }
    /// Display order left → right: lowest string first … highest last — the standard way a chart is
    /// drawn when the instrument faces you.
    private var displayStrings: [Int] { Array((0..<stringCount).reversed()) }
    private var baseFret: Int { voicing.displayBaseFret }
    private var showsNut: Bool { baseFret == 1 }
    /// The frets this diagram actually draws: `fretWindow`, or more for a shape that reaches further.
    private var window: Int { voicing.displayFretWindow(minimum: fretWindow) }

    var body: some View {
        VStack(spacing: 4) {
            if showsName {
                Text(voicing.name)
                    .font(.futura(.subheadline, weight: .semibold))
                    .foregroundStyle(isActive ? PocketColor.textPrimary : PocketColor.textSecondary)
            }
            GeometryReader { geo in
                board(in: geo.size)
            }
            .aspectRatio(Self.shape, contentMode: .fit)
            .frame(maxWidth: widestBoard)
            .opacity(isActive ? 1 : 0.55)           // the drawing steps back, and its name can still be read
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
        // Which neck this chart drew, where a UI test can read it — the same seam
        // `FretboardGrid.stringCountIdentifier` opened for the fretboard board.
        .accessibilityIdentifier("chord.strings.\(stringCount)")
    }

    // MARK: - Layout

    /// Inset the grid so the ×/○ row sits above the nut and a "n fr." caption fits at the left.
    private func board(in size: CGSize) -> some View {
        let topInset: CGFloat = size.height * 0.16
        let leftInset: CGFloat = showsNut ? size.width * 0.04 : size.width * 0.16
        let gridWidth = size.width - leftInset - size.width * 0.04
        let gridHeight = size.height - topInset - size.height * 0.04
        let origin = CGPoint(x: leftInset, y: topInset)

        return ZStack(alignment: .topLeading) {
            gridLines(origin: origin, width: gridWidth, height: gridHeight)
            nut(origin: origin, width: gridWidth)
            baseFretCaption(origin: origin, height: gridHeight)
            stringMarkers(origin: origin, width: gridWidth, topInset: topInset)
            dots(origin: origin, width: gridWidth, height: gridHeight)
        }
    }

    private func columnX(_ column: Int, origin: CGPoint, width: CGFloat) -> CGFloat {
        origin.x + CGFloat(column) / CGFloat(max(1, stringCount - 1)) * width
    }

    /// Vertical centre of the fret *space* holding an absolute `fret` (space 0 = the top window fret).
    private func spaceY(forFret fret: Int, origin: CGPoint, height: CGFloat) -> CGFloat {
        let space = CGFloat(fret - baseFret)
        return origin.y + (space + 0.5) / CGFloat(window) * height
    }

    // MARK: - Pieces

    private func gridLines(origin: CGPoint, width: CGFloat, height: CGFloat) -> some View {
        ZStack {
            ForEach(0..<stringCount, id: \.self) { column in
                Path { path in
                    let posX = columnX(column, origin: origin, width: width)
                    path.move(to: CGPoint(x: posX, y: origin.y))
                    path.addLine(to: CGPoint(x: posX, y: origin.y + height))
                }
                .stroke(PocketColor.gridLine, lineWidth: 1)
            }
            ForEach(0...window, id: \.self) { row in
                Path { path in
                    let posY = origin.y + CGFloat(row) / CGFloat(window) * height
                    path.move(to: CGPoint(x: origin.x, y: posY))
                    path.addLine(to: CGPoint(x: origin.x + width, y: posY))
                }
                .stroke(PocketColor.gridLine, lineWidth: 1)
            }
        }
    }

    /// The thick top rule at fret 1 — only for open-position shapes.
    @ViewBuilder
    private func nut(origin: CGPoint, width: CGFloat) -> some View {
        if showsNut {
            Path { path in
                path.move(to: CGPoint(x: origin.x, y: origin.y))
                path.addLine(to: CGPoint(x: origin.x + width, y: origin.y))
            }
            .stroke(PocketColor.textPrimary, lineWidth: 3)
        }
    }

    /// "5 fr." to the left of the window's top space, for a shape sitting above the nut. At the accessibility text sizes it's as
    /// large as the room beside the strings, and ends where they begin: at the words' own size it ran over them, or was drawn as
    /// *…* (ADR 0440 D7).
    @ViewBuilder
    private func baseFretCaption(origin: CGPoint, height: CGFloat) -> some View {
        if !showsNut {
            let fret = Text("\(baseFret) fr.").foregroundStyle(PocketColor.textSecondary)
            let middle = origin.y + 0.5 / CGFloat(window) * height
            if textSize.isAccessibilitySize {
                fret.font(.futura(size: max(14, origin.x / 1.9)))
                    .dynamicTypeSize(.large)        // its size is the line above
                    .fixedSize()
                    .frame(width: 0, alignment: .trailing)
                    .position(x: origin.x - 6, y: middle)
            } else {
                fret.font(.futura(.caption2))
                    .position(x: origin.x - 14, y: middle)
            }
        }
    }

    /// × for a muted string and ○ for an open one, above the nut. Drawn as shapes sized to the string
    /// spacing, as the dots are, not as text: a glyph keeps its point size however small the chart is, so
    /// on a picker chip's chart, strings about 8 pt apart, open and muted marks ran into each other
    /// (2026-12-01, on device). Capped near the old size, so a large chart looks as it did.
    private func stringMarkers(origin: CGPoint, width: CGFloat, topInset: CGFloat) -> some View {
        let spacing = width / CGFloat(max(1, stringCount - 1))
        let size = min(spacing * 0.55, topInset * 0.6, Self.largestMarker)
        let line = max(1, size * 0.15)
        return ForEach(displayStrings.indices, id: \.self) { column in
            let stringIndex = displayStrings[column]
            Group {
                switch voicing.frets[stringIndex] {
                case .none:
                    MutedMark()
                        .stroke(PocketColor.textSecondary, style: StrokeStyle(lineWidth: line, lineCap: .round))
                        .padding(line / 2)
                case .some(0):
                    Circle().inset(by: line / 2).stroke(PocketColor.textSecondary, lineWidth: line)
                default: EmptyView()
                }
            }
            .frame(width: size, height: size)
            .position(x: columnX(column, origin: origin, width: width), y: topInset * 0.42)
        }
    }

    /// The biggest an open or muted mark gets, about the old caption-sized glyph's.
    private static let largestMarker: CGFloat = 9

    /// A plain filled dot for each fretted string. Finger numbers are intentionally not drawn — at
    /// diagram scale they read as noise; the shape alone is what the player follows.
    private func dots(origin: CGPoint, width: CGFloat, height: CGFloat) -> some View {
        let diameter = min(width / CGFloat(max(1, stringCount - 1)),
                           height / CGFloat(window)) * 0.62
        return ForEach(displayStrings.indices, id: \.self) { column in
            let stringIndex = displayStrings[column]
            if let fret = voicing.frets[stringIndex], fret > 0, fret >= baseFret,
               fret < baseFret + window {
                Circle()
                    .fill(isActive ? tint : PocketColor.textSecondary)
                    .frame(width: diameter, height: diameter)
                    .position(x: columnX(column, origin: origin, width: width),
                              y: spaceY(forFret: fret, origin: origin, height: height))
            }
        }
    }

    /// Reads the outer two strings by name. Indexed off the voicing's own length (ADR 0164) — the
    /// literal `strings[5]` this replaced would have **crashed** on a four-string bass shape, and an
    /// accessibility label is exactly the code path a sighted test run never executes.
    private var accessibilityLabel: String {
        let strings = voicing.frets.map { fret -> String in
            switch fret {
            case .none: return "muted"
            case .some(0): return "open"
            case .some(let value): return "fret \(value)"
            }
        }
        guard let highest = strings.first, let lowest = strings.last else { return voicing.name }
        let highName = FretboardGrid.stringName(0, of: stringCount)
        let lowName = FretboardGrid.stringName(stringCount - 1, of: stringCount)
        return "\(voicing.name) chord: \(highName) \(highest), \(lowest) \(lowName)"
    }
}

/// The muted-string ×: two diagonals corner to corner.
private struct MutedMark: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.move(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        return path
    }
}

#Preview("Chord diagrams") {
    HStack(spacing: 16) {
        ChordDiagramView(voicing: .cMajor)
        ChordDiagramView(voicing: .dMajor, isActive: false)
        ChordDiagramView(voicing: .bMinorBarre)
        ChordDiagramView(voicing: .cTriad)
    }
    .frame(height: 160)
    .padding()
    .background(PocketColor.background)
    .preferredColorScheme(.dark)
}
