import SwiftUI

/// The note being named's marks, drawn on the neck (ADR 0227 D5): a bend as an arrow to a dashed ghost
/// where it lands (the fretLIVE idea), pointing the way the pitch moves (ADR 0288), vibrato as a wave over the note, a hammer-on or pull-off as a curve
/// under the string marked *h* or *p*, a slide as an arrow marked `/` or `\`. A lead-in draws the same
/// curve or arrow from a ring where it started, or, from nowhere, a short arrow in; a slide off the end is that
/// arrow out (ADR 0420 D4). A bend let down on a tap of its own is drawn coming down from where it was bent,
/// marked *r* (ADR 0296 D7). Only the current note's.
/// The bend and the wave are `BendMarks`', which the run screen's board draws a drill's with (ADR 0336 D6).
struct NeckMarksLayer: View {
    let notes: [FrettedNote]
    /// The tap before's notes, where a join starts.
    let previous: [FrettedNote]
    /// The join into this tap as written (`h`, `p`, `/`, `\`, `r`), when it has one that fits.
    let join: String?
    let stringCount: Int
    let maxFret: Int
    let headroom: CGFloat
    /// Whether the notes these marks go on carry their number, top right: a note the editor has moved past
    /// does (ADR 0234 D3), and that corner is where a bend's arc meets the note. Then every bend lifts its
    /// start clear of the number, as a release always has (1.5, item 2c).
    var notesNumbered = false
    @Environment(\.neckAccent) private var accent

    /// How far a bend's start rises to clear a note's number: ADR 0296's release lift, used by every shape.
    static let numberLift: CGFloat = 6

    var body: some View {
        Canvas { context, _ in
            let ink = GraphicsContext.Shading.color(accent)
            drawShapeLinks(in: context, ink: ink)
            // A shape's lead-ins are one move: one pill, on the top string that moves. In a chord where one
            // note is hammered and the rest held (ADR 0252 D1), that's the moving note's own string.
            let top = notes.filter { $0.leadIn != nil }.map(\.string).min()
            let topOff = notes.filter { $0.slideOff != nil }.map(\.string).min()
            for note in notes {
                drawNoteMarks(note, in: context)
                drawLeadIn(note, labelled: note.string == top, in: context)
                drawSlideOff(note, labelled: note.string == topOff, in: context)
            }
            if let join { drawJoin(join, in: context) }
        }
        .frame(width: CGFloat(maxFret + 1) * NeckGeometry.pitch,
               height: headroom + CGFloat(stringCount) * NeckGeometry.pitch + 20)
        .accessibilityHidden(true)
    }

    private func center(_ string: Int, _ fret: Int) -> CGPoint {
        NeckGeometry.center(string: string, fret: fret, headroom: headroom)
    }

    /// A shape's notes joined string to string, so a spread grip reads as one shape, not scattered dots.
    private func drawShapeLinks(in context: GraphicsContext, ink: GraphicsContext.Shading) {
        let sorted = notes.sorted { $0.string < $1.string }
        for (upper, lower) in zip(sorted, sorted.dropFirst()) {
            let start = center(upper.string, upper.fret)
            let end = center(lower.string, lower.fret)
            let length = hypot(end.x - start.x, end.y - start.y)
            guard length > 26 else { continue }
            let unit = CGPoint(x: (end.x - start.x) / length, y: (end.y - start.y) / length)
            var link = Path()
            link.move(to: CGPoint(x: start.x + unit.x * 12, y: start.y + unit.y * 12))
            link.addLine(to: CGPoint(x: end.x - unit.x * 12, y: end.y - unit.y * 12))
            context.stroke(link, with: ink, style: StrokeStyle(lineWidth: 3, lineCap: .round))
        }
    }

    private func drawNoteMarks(_ note: FrettedNote, in context: GraphicsContext) {
        let from = center(note.string, note.fret)
        let shape = note.bentFret <= maxFret ? note.bendShape : nil
        let lift = notesNumbered ? Self.numberLift : 0
        if shape == .quarter {
            painter.drawQuarter(at: from, lift: lift, in: context)
        } else if let shape {
            painter.drawBend(shape, from: from, to: center(note.string, note.bentFret), lift: lift, in: context)
        }
        if note.vibrato {
            // Over where the note ends up: the bent pitch, unless it's let back down to the fret, or never left it.
            let held = shape != nil && shape != .quarter && !note.releases
            let over = held ? center(note.string, note.bentFret) : from
            let offset = BendMarks.vibratoOffset(held: held, bent: shape != nil, numbered: notesNumbered)
            painter.drawVibrato(from: over.x + offset, noteY: over.y, in: context)
        }
    }

    /// The bend and vibrato painter, shared with the run screen's board (ADR 0336 D6), at the editor's size.
    private var painter: BendMarks { BendMarks(metrics: .editor, accent: accent) }

    private func drawJoin(_ join: String, in context: GraphicsContext) {
        if join == NeckJoin.releaseMark { return drawRelease(in: context) }
        for (position, note) in notes.sorted(by: { $0.string < $1.string }).enumerated() {
            guard let before = previous.first(where: { $0.string == note.string }) else { continue }
            drawLink(join, from: center(note.string, before.fret), to: center(note.string, note.fret),
                     labelled: position == 0, in: context)
        }
    }

    /// The bend held on the tap before, coming down on this one: a pre-bend let down's ghost and arc, from
    /// where it was bent to the note (0288 D4), and the *r* in a pill under the string, once, as a join's.
    private func drawRelease(in context: GraphicsContext) {
        let bent = notes.sorted { $0.string < $1.string }.filter { note in
            previous.contains { $0.string == note.string && $0.bend > 0 && $0.bentFret <= maxFret }
        }
        for (position, note) in bent.enumerated() {
            guard let before = previous.first(where: { $0.string == note.string }) else { continue }
            let end = center(note.string, note.fret)
            let ghost = center(note.string, before.bentFret)
            painter.drawBend(.preBendAndRelease, from: end, to: ghost, lift: Self.numberLift, in: context)
            // Between the frets, under the string, where *h* and *p* sit: under the note itself it would cover
            // the next string's dot.
            if position == 0 {
                pill(NeckJoin.releaseMark, at: CGPoint(x: (end.x + ghost.x) / 2, y: end.y + 21), in: context)
            }
        }
    }

    /// A lead-in inside the note: a ring on the fret it started from, or from nowhere a short arrow in
    /// from the side it came, and the join's curve or arrow into the note.
    private func drawLeadIn(_ note: FrettedNote, labelled: Bool, in context: GraphicsContext) {
        guard let leadIn = note.leadIn, let way = leadIn.direction(into: note.fret) else { return }
        let end = center(note.string, note.fret)
        let start: CGPoint
        if case .fret(let fret) = leadIn.from {
            start = center(note.string, fret)
            context.stroke(Path(ellipseIn: CGRect(x: start.x - 12, y: start.y - 12, width: 24, height: 24)),
                           with: .color(accent), lineWidth: 1.5)
        } else {
            start = CGPoint(x: end.x + (way == .upward ? -1.4 : 1.4) * NeckGeometry.pitch, y: end.y)
        }
        drawLink(way.symbol(for: leadIn.join), from: start, to: end, labelled: labelled, in: context)
    }

    /// A slide off the end (ADR 0420 D4): a short arrow out from the note, down or up the neck, to no fret.
    /// Under the string as a slide's is, or over it when the way in is drawn on that side already.
    private func drawSlideOff(_ note: FrettedNote, labelled: Bool, in context: GraphicsContext) {
        guard let slideOff = note.slideOff else { return }
        let from = center(note.string, note.fret)
        let isDown = slideOff == .downward
        let cameIn = note.leadIn?.direction(into: note.fret) ?? previous.first { $0.string == note.string }.flatMap {
            join == nil || $0.fret == note.fret ? nil : $0.fret < note.fret ? .upward : .downward
        }
        drawLink(slideOff.symbol, from: from,
                 to: CGPoint(x: from.x + (isDown ? -1.4 : 1.4) * NeckGeometry.pitch, y: from.y),
                 labelled: labelled, over: cameIn == (isDown ? .upward : .downward), in: context)
    }

    /// One join drawn under a string, `start` to `end`: a curve for *h* and *p*, an arrow for a slide, and
    /// the mark in a pill when `labelled` (once per shape). `over` draws an arrow above the string instead.
    private func drawLink(_ join: String, from start: CGPoint, to end: CGPoint, labelled: Bool,
                          over: Bool = false, in context: GraphicsContext) {
        let ink = GraphicsContext.Shading.color(accent)
        let line = StrokeStyle(lineWidth: 1.75, lineCap: .round, lineJoin: .round)
        let middle = (start.x + end.x) / 2
        let behind = behindNumbers(context)
        if join == "h" || join == "p" {
            var curve = Path()
            curve.move(to: CGPoint(x: start.x, y: start.y + 13))
            curve.addQuadCurve(to: CGPoint(x: end.x, y: end.y + 13), control: CGPoint(x: middle, y: end.y + 29))
            behind.stroke(curve, with: ink, style: line)
            if labelled { pill(join, at: clearOfNumbers(CGPoint(x: middle, y: end.y + 21)), in: context) }
        } else {
            let way: CGFloat = end.x > start.x ? 1 : -1
            let arrowY = end.y + (over ? -17 : 17)
            let tail = CGPoint(x: start.x + way * 6, y: arrowY)
            let tip = CGPoint(x: end.x - way * 9, y: arrowY)
            var arrow = Path()
            arrow.move(to: tail)
            arrow.addLine(to: tip)
            behind.stroke(arrow, with: ink, style: line)
            behind.fill(BendMarks.arrowhead(at: tip, from: tail), with: ink)
            if labelled { pill(join, at: clearOfNumbers(CGPoint(x: middle, y: arrowY)), in: context) }
        }
    }

    /// The dots with a number on them: the tap before's, and these notes' own once the editor has moved past them.
    /// One string hammered out of a chord (ADR 0420 D2) has the chord's next string under it, still ringing, and
    /// that one's number is in the way of the curve and of the *h*.
    private var numbered: [CGPoint] {
        (previous + (notesNumbered ? notes : [])).map { center($0.string, $0.fret) }
    }

    /// `context` with the numbers cut out of it, so a line across one passes behind it.
    private func behindNumbers(_ context: GraphicsContext) -> GraphicsContext {
        guard !numbered.isEmpty else { return context }
        var numbers = Path()
        for dot in numbered { numbers.addEllipse(in: CGRect(x: dot.x + 2, y: dot.y - 17.5, width: 17, height: 14)) }
        var behind = context
        behind.clip(to: numbers, options: .inverse)
        return behind
    }

    /// `point`, or just right of a number that's there.
    private func clearOfNumbers(_ point: CGPoint) -> CGPoint { Self.clear(point, of: numbered) }

    /// `point` moved right of the number on any of the notes at `centers`, when a mark there would cover it.
    nonisolated static func clear(_ point: CGPoint, of centers: [CGPoint]) -> CGPoint {
        // `NeighbourNumber` sits on a dot's top right corner, about as big as a mark.
        let numbers = centers.map { CGPoint(x: $0.x + 11.5, y: $0.y - 10.5) }
        guard let covered = numbers.first(where: { abs($0.x - point.x) < 14 && abs($0.y - point.y) < 13 }) else {
            return point
        }
        return CGPoint(x: covered.x + 14, y: point.y)
    }

    private func pill(_ text: String, at point: CGPoint, in context: GraphicsContext) {
        let box = CGRect(x: point.x - 6.5, y: point.y - 6.5, width: 13, height: 13)
        context.fill(Path(ellipseIn: box), with: .color(PocketColor.background))
        context.stroke(Path(ellipseIn: box), with: .color(accent), lineWidth: 1)
        // swiftlint:disable:next fixed_size_words - drawn in the neck's own mark
        context.draw(Text(text).font(.system(size: 9, weight: .bold, design: .monospaced))
            .foregroundStyle(accent), at: point)
    }
}
