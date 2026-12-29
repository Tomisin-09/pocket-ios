import SwiftUI

/// **A drill note's bend and vibrato on the walking board** (ADR 0336 D6; a quarter step, 0420 D3), drawn the way
/// Name the notes draws them (`BendMarks`), sized to the board's lit dot. Like a Legato join (`LegatoCue`) and a slide seam, only on
/// the step being played (2026-07-28): that's when "bend this one" is the instruction that applies, and the
/// board stays clean at rest. The spoken summary says the bend for every note.
struct BendCue: View {
    let note: FrettedNote
    /// The note's centre on the board.
    let center: CGPoint
    /// Where the bend lands, the bent fret's centre, or `nil` while that fret is off the board (a long climb's
    /// following window can leave it out). Then only the vibrato is drawn.
    let ghost: CGPoint?
    /// The lit dot's diameter, which the ghost matches.
    let dot: CGFloat
    var tint: Color = PocketColor.practice

    var body: some View {
        Canvas { context, _ in
            // Flatter than the editors' arc: the board's strings are closer, and the arc stays under the dots of
            // the string above.
            let painter = BendMarks(metrics: BendMarks.Metrics(radius: dot / 2 + 1, rise: dot + 2), accent: tint)
            let isQuarter = note.bendShape == .quarter
            let shape = ghost == nil && !isQuarter ? nil : note.bendShape
            if isQuarter { painter.drawQuarter(at: center, in: context) }
            if let shape, let ghost { painter.drawBend(shape, from: center, to: ghost, in: context) }
            if note.vibrato {
                // Over where the note ends up, as on the editors' neck: the bent pitch, unless it's let down.
                let held = shape != nil && !note.releases && !isQuarter
                let over = held ? ghost ?? center : center
                let offset = BendMarks.vibratoOffset(held: held, bent: shape != nil, numbered: false)
                painter.drawVibrato(from: over.x + offset, noteY: over.y, in: context)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
