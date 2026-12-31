import SwiftUI

/// Pills in a row, one of them chosen (ADR 0378 D3): the list's *Questions 10 · 15 · 20*, and the sheets'
/// quick picks and *How it plays* and *Hide*. The chosen pill wears the Toolkit's wash and colour. A quick
/// pick can have none chosen, when the intervals picked are a set of the player's own.
struct QuizSegments<Value: Hashable>: View {
    struct Option {
        let value: Value
        let text: String
        var spoken: String?
        /// Choosing it plays it, so a play mark comes before its words.
        var plays = false
    }

    let options: [Option]
    let selection: Value?
    var monospaced = false
    /// Four pills of words: at the usual size only the longest would shrink to fit.
    var isSmall = false
    var identifier: ((Value) -> String)?
    let choose: (Value) -> Void

    @ScaledMetric(relativeTo: .subheadline) private var playSize: CGFloat = 10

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
                words(option)
                    .font(monospaced ? .pocketMono(.subheadline).weight(.bold)
                                     : .futura(isSmall ? .footnote : .subheadline, weight: .bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .foregroundStyle(isSelected ? PocketColor.toolkit : PocketColor.textSecondary)
                    .padding(.horizontal, 4)
                    .frame(maxWidth: .infinity, minHeight: 36)
                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(isSelected ? PocketColor.toolkitCircleWash : Color.clear))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plainInSheet)
            .accessibilityLabel(option.spoken ?? option.text)
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
            .accessibilityIdentifier(identifier?(option.value) ?? "")
        }
    }

    private func words(_ option: Option) -> Text {
        option.plays ? Text("\(Text(Image(systemName: "play.fill")).font(.system(size: playSize)))  \(option.text)")
            : Text(option.text)
    }
}
