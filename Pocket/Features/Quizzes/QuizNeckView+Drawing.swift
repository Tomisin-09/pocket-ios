import SwiftUI

/// The neck under its notes: the strings, frets and markers, and what's lit or pressed on them (ADR 0404 D2).
/// Where the answer can be is a pink block with its strings pink, and the rest of the neck fades.
extension QuizNeckView {
    /// `light`, unless it's everything shown: with nothing else to tell it from, it would only colour the neck.
    var shownLight: QuizNeckLight? {
        guard let light else { return nil }
        return light.strings.isSuperset(of: strings) && light.frets.isSuperset(of: frets) ? nil : light
    }

    /// The lit strings, where that's only some of them.
    var litStrings: Set<Int>? {
        shownLight.flatMap { $0.strings.isSuperset(of: strings) ? nil : $0.strings }
    }

    func draw(_ grid: QuizNeckGrid, pressed: NeckSpot?, in context: inout GraphicsContext) {
        let light = shownLight
        if let pressed {
            let column = grid.frame(of: pressed)
            context.fill(Path(CGRect(x: column.minX, y: 0, width: column.width, height: grid.size.height)),
                         with: .color(PocketColor.toolkit.opacity(0.18)))
        }
        let blocks = light?.blocks.map { (block: $0, frame: grid.frame(of: $0)) } ?? []
        for lit in blocks {
            context.fill(Self.shape(of: lit.frame, inset: 0), with: .color(PocketColor.toolkit.opacity(0.24)))
        }
        if let pressed {
            context.fill(Path(grid.frame(of: pressed)), with: .color(PocketColor.toolkit.opacity(0.62)))
        }
        for string in strings { drawString(string, isFaded: light != nil, on: grid, in: &context) }
        for lit in blocks {
            let edge = Self.shape(of: lit.frame, inset: Self.edgeWidth / 2)
            context.stroke(edge, with: .color(PocketColor.toolkit), lineWidth: Self.edgeWidth)
            for string in lit.block.strings {
                context.fill(line(string, along: lit.frame, on: grid), with: .color(PocketColor.toolkit))
            }
        }
        for fret in frets {
            drawWire(fret, light: light, on: grid, in: &context)
            drawMarkers(fret, light: light, on: grid, in: &context)
        }
        if !opensAtNut {
            context.fill(Path(CGRect(x: grid.labelWidth - metrics.wireWidth, y: 0, width: metrics.wireWidth,
                                     height: grid.size.height)), with: .color(QuizNeckColor.wire))
        }
        for octave in octaves {
            let low = grid.frame(of: octave.low), high = grid.frame(of: octave.high)
            var line = Path()
            line.move(to: CGPoint(x: low.midX, y: low.midY))
            line.addLine(to: CGPoint(x: high.midX, y: high.midY))
            context.stroke(line, with: .color(PocketColor.toolkit.opacity(0.7)), lineWidth: 3)
        }
    }

    private static let edgeWidth: CGFloat = 2.5

    /// A lit block, its corners rounded.
    private static func shape(of frame: CGRect, inset: CGFloat) -> Path {
        Path(roundedRect: frame.insetBy(dx: inset, dy: inset), cornerRadius: 9 - inset, style: .continuous)
    }

    // MARK: - Strings

    private func drawString(_ string: Int, isFaded: Bool, on grid: QuizNeckGrid, in context: inout GraphicsContext) {
        let whole = CGRect(x: grid.labelWidth, y: 0, width: grid.size.width - grid.labelWidth, height: 0)
        let colour = muted.contains(string) ? QuizNeckColor.mutedString : QuizNeckColor.string
        context.fill(line(string, along: whole, on: grid), with: .color(isFaded ? colour.opacity(0.34) : colour))
    }

    private func line(_ string: Int, along frame: CGRect, on grid: QuizNeckGrid) -> Path {
        let middle = grid.frame(of: NeckSpot(string: string, fret: frets.lowerBound)).midY
        let width = stringWidth(string)
        return Path(CGRect(x: frame.minX, y: middle - width / 2, width: frame.width, height: width))
    }

    private func stringWidth(_ string: Int) -> CGFloat {
        if let width = metrics.stringWidth { return width }
        let graded: [CGFloat] = [1, 1.3, 1.6, 2, 2.4, 2.8]
        // A bass's strings are the guitar's four lowest.
        let index = string + (graded.count - strings.count)
        return graded.indices.contains(index) ? graded[index] : 2
    }

    // MARK: - Frets and markers

    /// The wire at a fret's far edge, or the nut, fainter beside the strings that aren't lit.
    private func drawWire(_ fret: Int, light: QuizNeckLight?, on grid: QuizNeckGrid,
                          in context: inout GraphicsContext) {
        let colour = fret == 0 ? QuizNeckColor.nut : QuizNeckColor.wire
        let width = fret == 0 ? metrics.nutWidth : metrics.wireWidth
        for string in strings {
            let spot = NeckSpot(string: string, fret: fret)
            let cell = grid.frame(of: spot)
            let isFaded = light.map { !$0.contains(spot) } ?? false
            context.fill(Path(CGRect(x: cell.maxX - width, y: cell.minY, width: width, height: cell.height)),
                         with: .color(isFaded ? colour.opacity(0.5) : colour))
        }
    }

    /// One marker at 3, 5, 7 and 9 between the middle strings, two at 12, each a string pair further out,
    /// as a fingerboard has them. A marker steps aside where a note would cover part of it (D4), and where a lit
    /// block's edge runs through it.
    private func drawMarkers(_ fret: Int, light: QuizNeckLight?, on grid: QuizNeckGrid,
                             in context: inout GraphicsContext) {
        let middle = strings.count / 2
        let rows = fret == 12 ? [middle - 1, middle + 1] : (Self.markerFrets.contains(fret) ? [middle] : [])
        for row in rows where strings.indices.contains(row - 1) && !isCovered(fret: fret, between: row) {
            let below = NeckSpot(string: strings[row], fret: fret)
            let isLit = light?.contains(below) ?? false
            guard isLit == (light?.contains(NeckSpot(string: strings[row - 1], fret: fret)) ?? false) else { continue }
            let cell = grid.frame(of: below)
            let mark = CGRect(x: cell.midX - metrics.markSize / 2, y: cell.minY - metrics.markSize / 2,
                              width: metrics.markSize, height: metrics.markSize)
            let isFaded = light != nil && !isLit
            context.fill(Path(ellipseIn: mark),
                         with: .color(isFaded ? QuizNeckColor.marker.opacity(0.4) : QuizNeckColor.marker))
        }
    }

    /// Whether a note on either string beside the marker would reach it.
    private func isCovered(fret: Int, between boundary: Int) -> Bool {
        [boundary - 1, boundary].contains { row in
            guard strings.indices.contains(row), let dot = dots[NeckSpot(string: strings[row], fret: fret)] else {
                return false
            }
            return QuizNeckDot.reach(of: dot, size: dotSize) + metrics.markSize / 2 > rowHeight / 2
        }
    }
}
