import SwiftUI

/// A progression's chords in a row (ADR 0378 D2): each its numeral on its colour, its name under it, and lit
/// while it's heard. A hidden chord is a dashed gap until it's filled or answered; a wrong fill stays under its
/// chord's name, grey and struck through, with the chord it was (D4). Its numeral alone, struck, didn't read:
/// a struck *I* looks like an arrow. A tap plays the chord, or picks the gap a chip goes in.
struct QuizChordSlots: View {
    struct Slot: Identifiable {
        let id: Int
        let text: String
        var colour: Color?
        var under: String?
        /// A wrong fill, as *I · F*: drawn under the name, struck through.
        var picked: String?
        var isActive = false
        let spoken: String
        let action: () -> Void
    }

    let slots: [Slot]
    let lit: Int?
    /// One under another, each with its name beside it: next to a neck on a short window, which has the width and not the
    /// height (ADR 0434 D4).
    var isColumn = false
    /// Over a neck that has closed up as far as it can: the chords are less tall too.
    var closesUp = false

    @Environment(\.quizTallestRow) private var tallestRow

    private var height: CGFloat {
        if isColumn { return 46 }
        return closesUp && (tallestRow ?? QuizNeckView.Metrics.tallestRow) < 36 ? 48 : 64
    }

    var body: some View {
        if isColumn {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(slots) { slot in
                    HStack(spacing: 8) {
                        button(slot).frame(width: 58)
                        name(slot.under ?? "").frame(width: 44, alignment: .leading)
                    }
                }
            }
        } else {
            row
        }
    }

    private func button(_ slot: Slot) -> some View {
        Button(action: slot.action) { face(slot) }
            .buttonStyle(.plain)
            .accessibilityLabel(slot.spoken)
            .accessibilityAddTraits(slot.isActive ? .isSelected : [])
            .accessibilityIdentifier(UITestHooks.quizSlot(slot.id))
    }

    private func name(_ text: String) -> some View {
        Text(text)
            .font(.futura(.footnote))
            .foregroundStyle(PocketColor.textPrimary)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .accessibilityHidden(true)
    }

    private var row: some View {
        HStack(alignment: .top, spacing: 10) {
            ForEach(slots) { slot in
                VStack(spacing: 4) {
                    button(slot)
                    VStack(spacing: 2) {
                        name(slot.under ?? " ")
                        if let picked = slot.picked {
                            Text(picked)
                                .font(.futura(.footnote))
                                .foregroundStyle(PocketColor.textSecondary)
                                .strikethrough()
                        }
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .accessibilityHidden(true)
                }
                .frame(maxWidth: 74)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func face(_ slot: Slot) -> some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        return Text(slot.text)
            .font(.custom("Futura-Bold", fixedSize: slot.text.count > 3 ? 17 : 24))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .foregroundStyle(slot.colour == nil ? PocketColor.textSecondary : PocketColor.chordInk)
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity, minHeight: height)
            .background(shape.fill(slot.colour ?? Color.clear))
            .overlay { border(slot, shape) }
            .overlay {
                shape.inset(by: -3)
                    .strokeBorder(lit == slot.id ? PocketColor.ink : Color.clear, lineWidth: 3)
            }
            .contentShape(shape)
    }

    @ViewBuilder private func border(_ slot: Slot, _ shape: RoundedRectangle) -> some View {
        if slot.isActive {
            shape.strokeBorder(PocketColor.toolkit, lineWidth: 2)
        } else if slot.colour == nil {
            shape.strokeBorder(PocketColor.line(0.5), style: StrokeStyle(lineWidth: 2, dash: [5, 4]))
        }
    }
}
