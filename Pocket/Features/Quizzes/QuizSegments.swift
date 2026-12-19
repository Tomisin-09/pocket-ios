import SwiftUI

/// Pills in a row, one of them chosen (ADR 0378 D3): the list's *Questions 10 · 15 · 20*, and the sheets'
/// quick picks and *How it plays* and *Hide*. The chosen pill wears the Toolkit's wash and colour. A quick
/// pick can have none chosen, when the intervals picked are a set of the player's own.
struct QuizSegments<Value: Hashable>: View {
    struct Option {
        let value: Value
        let text: String
        var spoken: String?
    }

    let options: [Option]
    let selection: Value?
    var monospaced = false
    var identifier: ((Value) -> String)?
    let choose: (Value) -> Void

    var body: some View {
        // Side by side where every pill's words fit, else one over another: at AX5 on the SE the quick picks
        // and *How it plays* cut to *3rds, 5th…* and *Every int…*.
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 4) { pills }
            VStack(spacing: 4) { pills }
        }
        .padding(4)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(PocketColor.surfaceStandard))
    }

    @ViewBuilder private var pills: some View {
        ForEach(options, id: \.value) { option in
            let isSelected = option.value == selection
            Button {
                haptic(.light)
                choose(option.value)
            } label: {
                Text(option.text)
                    .font(monospaced ? .pocketMono(.subheadline).weight(.bold)
                                     : .futura(.subheadline, weight: .bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .foregroundStyle(isSelected ? PocketColor.toolkit : PocketColor.textSecondary)
                    .padding(.horizontal, 4)
                    .frame(maxWidth: .infinity, minHeight: 36)
                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(isSelected ? PocketColor.toolkitCircleWash : Color.clear))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(option.spoken ?? option.text)
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
            .accessibilityIdentifier(identifier?(option.value) ?? "")
        }
    }
}

/// The twelve intervals as chips, each on or off (ADR 0378 D2). The last one on can't be turned off: a quiz
/// never asks about no intervals.
struct QuizIntervalChips: View {
    let picked: IntervalSet
    let flip: (Int) -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        // Two columns at the accessibility sizes: in three, AX5 on the SE cut them to *Mino…* and *Majo…*.
        let columns = typeSize.isAccessibilitySize ? 2 : 3
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: columns), spacing: 6) {
            ForEach(Array(IntervalSet.range), id: \.self) { interval in
                chip(interval)
            }
        }
    }

    private func chip(_ interval: Int) -> some View {
        let isOn = picked.semitones.contains(interval)
        let isLast = isOn && picked.semitones.count == 1
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        return Button {
            haptic(.light)
            flip(interval)
        } label: {
            Text(QuizCopy.capitalised(QuizCopy.interval(interval)))
                .font(.futura(.subheadline, weight: .bold))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .foregroundStyle(isOn ? PocketColor.toolkit : PocketColor.textSecondary)
                .padding(.horizontal, 4)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(shape.fill(isOn ? PocketColor.toolkitCircleWash : PocketColor.surfaceSubtle))
                .overlay { shape.strokeBorder(isOn ? PocketColor.toolkit : Color.clear, lineWidth: 2) }
                .contentShape(shape)
        }
        .buttonStyle(.plain)
        .disabled(isLast)
        .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
        .accessibilityHint(isLast ? "The last interval picked stays on." : "")
        .accessibilityIdentifier(UITestHooks.quizIntervalChip(interval))
    }
}
