import SwiftUI

/// A note on a quiz's neck (ADR 0378 D4): **shape is the note's role, colour is its status.** A circle, or a
/// square for the root; its label inside, at a fixed size because the dot has one; a ring for the note asked
/// about or the answer's; a stroke through a wrong tap. Every fill is laid on the background first, so no
/// string shows through a dot.
struct QuizNeckDot: View {
    let dot: QuizNeckView.Dot
    let size: CGFloat
    var textSize: CGFloat?

    /// The gap between a dot and its ring, and the ring's width: less for a small dot, or on a whole neck the ring
    /// reaches the note a fret away.
    static func ringGap(_ size: CGFloat) -> CGFloat { size > 20 ? 3 : 2 }
    static func ringWidth(_ ring: QuizDotStyle, size: CGFloat) -> CGFloat { ring == .focus && size > 20 ? 3 : 2 }

    /// How far a dot reaches from its centre, its ring included: what a fret marker keeps clear of.
    static func reach(of dot: QuizNeckView.Dot, size: CGFloat) -> CGFloat {
        size / 2 + (dot.ring.map { ringGap(size) + ringWidth($0, size: size) } ?? 0)
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: corner(size), style: .continuous)
        ZStack {
            shape.fill(PocketColor.background)
            shape.fill(fill)
            shape.strokeBorder(border, lineWidth: 2)
            // A label's line is taller than the options' small dots: one left in the stack, empty, would
            // stretch them into pills.
            if !dot.text.isEmpty {
                Text(dot.text)
                    .font(.custom("Futura-Bold", fixedSize: textSize ?? defaultTextSize))
                    .foregroundStyle(ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(.horizontal, 2)
            }
        }
        .frame(width: size, height: size)
        .background { ring }
        .overlay { if dot.struck { stroke } }
    }

    private var defaultTextSize: CGFloat { size >= 28 ? 13 : (size >= 26 ? 12 : 11) }

    /// A circle, or the root's square: its corners a quarter and a bit of its size.
    private func corner(_ side: CGFloat) -> CGFloat { dot.square ? side / 4.5 : side / 2 }

    @ViewBuilder private var ring: some View {
        if let style = dot.ring {
            let width = Self.ringWidth(style, size: size)
            let reach = Self.ringGap(size) + width, outer = size + 2 * reach
            ZStack {
                RoundedRectangle(cornerRadius: dot.square ? corner(size) + reach : outer / 2, style: .continuous)
                    .fill(PocketColor.background)
                RoundedRectangle(cornerRadius: dot.square ? corner(size) + reach : outer / 2, style: .continuous)
                    .strokeBorder(colour(of: style), lineWidth: width)
            }
            .frame(width: outer, height: outer)
        }
    }

    private var stroke: some View {
        Capsule()
            .fill(PocketColor.textPrimary)
            .frame(width: 2, height: size + 8)
            .rotationEffect(.degrees(45))
    }

    private var fill: Color {
        if let colour = dot.colour { return colour }
        return switch dot.style {
        case .landmark, .another, .left: .clear
        case .pick: PocketColor.ink.opacity(0.29)
        default: colour(of: dot.style)
        }
    }

    private var border: Color {
        if let colour = dot.colour { return colour }
        return switch dot.style {
        case .landmark: PocketColor.toolkit
        case .another: PocketColor.ink
        case .pick, .left: PocketColor.line(0.43, increased: 0.75)
        default: colour(of: dot.style)
        }
    }

    private var ink: Color {
        if dot.colour != nil { return PocketColor.chordInk }
        return switch dot.style {
        case .landmark: PocketColor.toolkit
        case .another: PocketColor.textPrimary
        case .pick: PocketColor.textPrimary
        case .left: PocketColor.textSecondary
        default: PocketColor.background
        }
    }

    private func colour(of style: QuizDotStyle) -> Color {
        switch style {
        case .focus, .landmark: PocketColor.toolkit
        case .answer: PocketColor.confirmText
        case .note, .another: PocketColor.ink
        case .pick, .left: PocketColor.line(0.43, increased: 0.75)
        }
    }
}
