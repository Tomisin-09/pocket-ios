import SwiftUI
import WidgetKit

/// **Six frets of neck on a widget** (ADR 0407 D5): the strings, the frets, the fingerboard's markers and a puzzle's notes,
/// drawn as the puzzles draw theirs (ADR 0378 D4): the highest string on top, the root a square, and the answer green once
/// it shows. One picture, so VoiceOver reads the question's own words for it.
struct WidgetNeck: View {
    let neck: WidgetPuzzles.Neck
    let isAnswered: Bool
    let look: WidgetLook
    var dotSize: CGFloat = 19
    @Environment(\.widgetRenderingMode) private var rendering

    var body: some View {
        Canvas { context, size in
            let grid = Grid(neck: neck, size: size)
            drawStrings(on: grid, in: context)
            drawFrets(on: grid, in: context)
            neck.dots.forEach { draw($0, on: grid, in: context) }
        }
        .frame(maxWidth: .infinity, minHeight: 84, maxHeight: .infinity)
    }

    // MARK: - The neck

    private func drawStrings(on grid: Grid, in context: GraphicsContext) {
        for (string, letter) in neck.strings.enumerated() {
            let isMuted = neck.muted.contains(string), middle = grid.middle(of: string)
            let width = 1 + CGFloat(string) * 0.25
            let line = CGRect(x: Grid.letters, y: middle - width / 2, width: grid.right - Grid.letters, height: width)
            let drawn = isMuted ? PocketColor.line(0.18, increased: 0.4) : PocketColor.line(0.43, increased: 0.65)
            context.fill(Path(line), with: .color(drawn))
            let name = Text(isMuted ? "×" : letter).font(.custom("Futura-Medium", fixedSize: isMuted ? 13 : 10))
                .foregroundStyle(PocketColor.line(isMuted ? 0.7 : 0.8, increased: 1))
            context.draw(name, at: CGPoint(x: Grid.letters / 2 - 1, y: middle))
        }
    }

    private func drawFrets(on grid: Grid, in context: GraphicsContext) {
        let wire = GraphicsContext.Shading.color(PocketColor.line(0.23, increased: 0.5))
        if neck.first > 0 { context.fill(grid.wire(at: Grid.letters, width: 1), with: wire) }
        for fret in grid.frets {
            let edge = grid.column(of: fret).upperBound
            if fret == 0 {
                context.fill(grid.wire(at: edge, width: 3), with: .color(PocketColor.line(0.54, increased: 0.8)))
            } else {
                context.fill(grid.wire(at: edge, width: 1), with: wire)
            }
            for string in grid.shownMarkers(at: fret) {
                let place = grid.marker(at: fret, above: string)
                context.fill(Path(ellipseIn: CGRect(x: place.x - 3, y: place.y - 3, width: 6, height: 6)),
                             with: .color(PocketColor.line(0.36)))
            }
            if let number = grid.number(at: fret) {
                context.draw(Text(number.text).font(.custom("Futura-Medium", fixedSize: 10))
                    .foregroundStyle(PocketColor.line(0.8, increased: 1)), at: number.place)
            }
        }
    }

    // MARK: - Its notes

    private func draw(_ dot: WidgetPuzzles.Dot, on grid: Grid, in context: GraphicsContext) {
        let column = grid.column(of: dot.fret), across = (column.lowerBound + column.upperBound) / 2
        let frame = CGRect(x: across - dotSize / 2, y: grid.middle(of: dot.string) - dotSize / 2, width: dotSize,
                           height: dotSize)
        let shape = dot.role == .root ? Path(roundedRect: frame, cornerRadius: dotSize / 4.5) : Path(ellipseIn: frame)
        context.fill(shape, with: .color(color(of: dot)))
        guard let mark = mark(on: dot) else { return }
        let letter = Text(mark).font(.custom("Futura-Bold", fixedSize: dotSize * (mark.count > 1 ? 0.5 : 0.62)))
            .foregroundStyle(PocketColor.background)
        // A tinted Home Screen drops every colour, so there the letter is cut out of its dot.
        var ink = context
        if rendering != .fullColor { ink.blendMode = .destinationOut }
        ink.draw(letter, at: CGPoint(x: frame.midX, y: frame.midY))
    }

    private func color(of dot: WidgetPuzzles.Dot) -> Color {
        switch dot.role {
        case .root: look.color(.toolkit)
        case .asked: isAnswered ? PocketColor.confirmText : look.color(.toolkit)
        case .other: isAnswered ? PocketColor.confirmText : PocketColor.ink
        }
    }

    private func mark(on dot: WidgetPuzzles.Dot) -> String? {
        switch dot.role {
        case .root: dot.answer
        case .asked: isAnswered ? dot.answer : "?"
        case .other: isAnswered ? dot.answer : nil
        }
    }
}

extension WidgetNeck {
    /// Where everything on the neck goes. Apart from the drawing, so it can be tested.
    struct Grid {
        /// The strings' letters, and the open strings when they show.
        static let letters: CGFloat = 14
        static let open: CGFloat = 20
        /// The frets' numbers, under a neck that doesn't start at the nut: nothing else tells the 5th from the 7th.
        static let numbers: CGFloat = 12

        let neck: WidgetPuzzles.Neck
        let size: CGSize

        var frets: Range<Int> { neck.first..<(neck.first + WidgetPuzzles.Neck.fretsShown) }
        var right: CGFloat { size.width }
        private var isAtTheNut: Bool { neck.first == 0 }
        private var bottom: CGFloat { size.height - (isAtTheNut ? 0 : Self.numbers) }
        private var row: CGFloat { bottom / CGFloat(max(neck.strings.count, 1)) }

        func middle(of string: Int) -> CGFloat { row * (CGFloat(string) + 0.5) }

        func column(of fret: Int) -> Range<CGFloat> {
            let start = Self.letters + (isAtTheNut ? Self.open : 0)
            if fret == 0 { return Self.letters..<start }
            let shown = CGFloat(WidgetPuzzles.Neck.fretsShown - (isAtTheNut ? 1 : 0))
            let width = (right - start) / shown, place = CGFloat(fret - max(neck.first, 1))
            return (start + width * place)..<(start + width * (place + 1))
        }

        /// Down every string, no further.
        func wire(at edge: CGFloat, width: CGFloat) -> Path {
            Path(CGRect(x: edge - width, y: 0, width: width, height: bottom))
        }

        /// The string under each of a fret's markers: one in the middle at 3, 5, 7 and 9, and two at 12, each a string
        /// further out, as a fingerboard has them.
        func markers(at fret: Int) -> [Int] {
            let middle = neck.strings.count / 2
            switch fret {
            case 3, 5, 7, 9: return [middle]
            case 12: return [middle - 1, middle + 1]
            default: return []
            }
        }

        /// The ones that show. A note on either string beside a marker would cover part of it.
        func shownMarkers(at fret: Int) -> [Int] {
            markers(at: fret).filter { below in
                !neck.dots.contains { $0.fret == fret && ($0.string == below || $0.string == below - 1) }
            }
        }

        /// Between two strings: `string` and the one above it.
        func marker(at fret: Int, above string: Int) -> CGPoint {
            let column = column(of: fret)
            return CGPoint(x: (column.lowerBound + column.upperBound) / 2, y: row * CGFloat(string))
        }

        func number(at fret: Int) -> (text: String, place: CGPoint)? {
            guard !isAtTheNut, !markers(at: fret).isEmpty else { return nil }
            let column = column(of: fret), across = (column.lowerBound + column.upperBound) / 2
            return ("\(fret)", CGPoint(x: across, y: size.height - Self.numbers / 2))
        }
    }
}
