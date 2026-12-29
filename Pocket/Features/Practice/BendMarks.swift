import SwiftUI

/// **A bend and vibrato, drawn** (ADR 0227 D5, 0288): a dashed ghost where a bend lands, an arc from the note
/// to it with the arrow the way the pitch is heard to move, and vibrato's wave over where the note ends up.
/// One painter for the editors' neck (`NeckMarksLayer`) and the run screen's board (`BendCue`, ADR 0336 D6), so
/// a drill shows the marks Name the notes draws. `Metrics` sizes them to a neck's dots; the editor's are the
/// numbers it has always drawn with.
struct BendMarks {
    struct Metrics {
        /// The ghost's radius, and how far above a note's centre the arc leaves it and the wave sits.
        var radius: CGFloat
        /// How far above the note the arc's control point sits.
        var rise: CGFloat

        /// The editors' neck: 24-point dots.
        static let editor = Metrics(radius: 12, rise: 34)
    }

    let metrics: Metrics
    let accent: Color

    /// A bend: the ghost, and an arc from the note to it. Up for a bend, up and back for a release, down for a
    /// pre-bend let down. A pre-bend held has its arc dashed, since the string was pushed before anything
    /// sounded. `lift` raises the note's end of the arc, and leaves its height (`NeckMarksLayer.numberLift`).
    func drawBend(_ shape: FrettedNote.BendShape, from: CGPoint, to ghost: CGPoint, lift: CGFloat = 0,
                  in context: GraphicsContext) {
        let ink = GraphicsContext.Shading.color(accent)
        let radius = metrics.radius
        var style = StrokeStyle(lineWidth: 1.75, lineCap: .round, lineJoin: .round)
        context.stroke(Path(ellipseIn: CGRect(x: ghost.x - radius, y: ghost.y - radius,
                                              width: radius * 2, height: radius * 2)),
                       with: ink, style: StrokeStyle(lineWidth: 1.5, dash: [3, 2.5]))
        let start = CGPoint(x: from.x + 4 - lift / 2, y: from.y - radius - lift)
        let control = CGPoint(x: (from.x + ghost.x) / 2 + 2, y: from.y - metrics.rise)
        let end = CGPoint(x: ghost.x - 3, y: ghost.y - (radius + 1))
        var arc = Path()
        arc.move(to: start)
        arc.addQuadCurve(to: end, control: control)
        if shape == .preBend { style.dash = [3, 3] }
        context.stroke(arc, with: ink, style: style)
        if shape != .preBendAndRelease { context.fill(Self.arrowhead(at: end, from: control), with: ink) }
        if shape == .bendAndRelease || shape == .preBendAndRelease {
            context.fill(Self.arrowhead(at: start, from: control), with: ink)
        }
    }

    /// A quarter-step bend (ADR 0420 D3): a short curl up off the note's shoulder with ¼ beside its tip. It has
    /// no ghost, since it lands on no fret. `lift` starts it clear of the note's number, as a bend's arc.
    func drawQuarter(at note: CGPoint, lift: CGFloat = 0, in context: GraphicsContext) {
        let ink = GraphicsContext.Shading.color(accent)
        let radius = metrics.radius
        let start = CGPoint(x: note.x + radius * 0.5 - lift / 2, y: note.y - radius * 0.9 - lift)
        let tip = CGPoint(x: note.x + radius * 1.4, y: note.y - radius * 1.9 - lift / 2)
        let control = CGPoint(x: tip.x, y: start.y)
        var curl = Path()
        curl.move(to: start)
        curl.addQuadCurve(to: tip, control: control)
        context.stroke(curl, with: ink, style: StrokeStyle(lineWidth: 1.75, lineCap: .round, lineJoin: .round))
        context.fill(Self.arrowhead(at: CGPoint(x: tip.x, y: tip.y - 2), from: control), with: ink)
        context.draw(Text("¼").font(.system(size: radius * 0.8, weight: .bold)).foregroundStyle(accent),
                     at: CGPoint(x: tip.x + radius * 0.75, y: note.y - radius * 1.4 - lift / 2))
    }

    /// Vibrato's wave: four small humps from `left`, just above a note whose centre is at `noteY`.
    func drawVibrato(from left: CGFloat, noteY: CGFloat, in context: GraphicsContext) {
        let line = StrokeStyle(lineWidth: 1.75, lineCap: .round, lineJoin: .round)
        let waveY = noteY - (metrics.radius + 5)
        var wave = Path()
        wave.move(to: CGPoint(x: left, y: waveY))
        for step in 0..<4 {
            let start = left + CGFloat(step) * 4.5
            wave.addQuadCurve(to: CGPoint(x: start + 4.5, y: waveY),
                              control: CGPoint(x: start + 2.25, y: waveY + (step.isMultiple(of: 2) ? -3 : 3)))
        }
        context.stroke(wave, with: .color(accent), style: line)
    }

    /// Where vibrato's wave starts, from the centre of the note it's over. Clear of the arc: right of a held
    /// bend's arrowhead, left of a released one's and of a quarter step's curl. Over an unbent note it's centred,
    /// unless the note carries its number, top right, which the wave's end ran into until 1.5: then it sits
    /// left, ending short of it.
    static func vibratoOffset(held: Bool, bent: Bool, numbered: Bool) -> CGFloat {
        if held { return 3 }
        if bent { return -21 }
        return numbered ? -15 : -9
    }

    /// A small filled triangle at `tip`, pointing away from `from`.
    static func arrowhead(at tip: CGPoint, from: CGPoint) -> Path {
        let angle = atan2(tip.y - from.y, tip.x - from.x)
        let back = CGPoint(x: tip.x - 6 * cos(angle), y: tip.y - 6 * sin(angle))
        let side = CGPoint(x: -sin(angle) * 3.5, y: cos(angle) * 3.5)
        var head = Path()
        head.move(to: tip)
        head.addLine(to: CGPoint(x: back.x + side.x, y: back.y + side.y))
        head.addLine(to: CGPoint(x: back.x - side.x, y: back.y - side.y))
        head.closeSubpath()
        return head
    }
}
