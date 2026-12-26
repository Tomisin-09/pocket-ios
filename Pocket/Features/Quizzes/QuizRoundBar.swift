import SwiftUI

/// Where a round is (ADR 0378 D3): closing it, how far through, and *Full screen* (ADR 0404 D7). On a short window
/// the question's row runs between its two ends, so there it's only those, and the count says how far. The two buttons
/// change ends there: the corner *Full screen* is pressed in is the turned page's first, and the round would end on a
/// second tap if closing it were there.
struct QuizRoundBar: View {
    let progress: QuizRoundProgress
    let isAnswered: Bool
    /// `nil` on an iPad, whose window turns with it.
    let isFullScreen: Bool?
    let turn: () -> Void
    let close: () -> Void

    @Environment(\.quizIsShort) private var isShort

    /// A short window's row, and what it leaves the question between the bar's ends: one button's side, and the count's
    /// with the other.
    static let shortHeight: CGFloat = 54
    static let shortLeading: CGFloat = 70
    static let shortTrailing: CGFloat = 68 + shortCount
    private static let shortCount: CGFloat = 74

    var body: some View {
        HStack(spacing: 12) {
            if isShort, let isFullScreen {
                turnButton(isFullScreen)
                Spacer(minLength: 0)
                count
                closeButton
            } else {
                closeButton
                if isShort {
                    Spacer(minLength: 0)
                } else {
                    ProgressView(value: through)
                        .progressViewStyle(QuizProgressStyle())
                        .accessibilityHidden(true)
                }
                count
                if let isFullScreen { turnButton(isFullScreen) }
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, isShort ? 5 : 12)
        .padding(.bottom, isShort ? 5 : 6)
        .readableWidth(isShort ? .infinity : PocketLayout.readableContentWidth)
    }

    /// One line at every size. The bar gives way to it, not the other way round: at AX5 on the SE it broke as *11 /*
    /// over *20*. On a short window the question has the rest of the row, so there it shrinks into its place.
    private var count: some View {
        let words = Text(QuizCopy.counter(progress.index, of: progress.items.count))
            .font(.pocketMono(.subheadline))
            .foregroundStyle(PocketColor.textSecondary)
            .lineLimit(1)
        return Group {
            if isShort {
                words.minimumScaleFactor(0.5).frame(width: Self.shortCount, alignment: .trailing)
            } else {
                words.fixedSize().frame(minWidth: 64, alignment: .trailing).layoutPriority(1)
            }
        }
        .accessibilityLabel("Question \(progress.index + 1) of \(progress.items.count)")
        .accessibilityIdentifier(UITestHooks.quizCounter)
    }

    private var closeButton: some View {
        button("xmark", spoken: QuizCopy.endTheRound, action: close)
            .accessibilityIdentifier(UITestHooks.quizEndRound)
    }

    private func turnButton(_ isFullScreen: Bool) -> some View {
        button(isFullScreen ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right",
               spoken: isFullScreen ? QuizCopy.leaveFullScreen : QuizCopy.fullScreen, action: turn)
            .accessibilityIdentifier(UITestHooks.quizFullScreen)
    }

    private func button(_ symbol: String, spoken: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(PocketColor.textPrimary)
                .frame(width: 44, height: 44)
                .background(Circle().fill(PocketColor.surfaceStandard))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(spoken)
    }

    /// How much of the round is done: the questions answered, the one showing counted once it is.
    private var through: Double {
        Double(progress.index + (isAnswered ? 1 : 0)) / Double(max(1, progress.items.count))
    }
}

/// The round's bar: the Toolkit's colour on the quiet track, six points tall.
private struct QuizProgressStyle: ProgressViewStyle {
    func makeBody(configuration: Configuration) -> some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule().fill(PocketColor.surfaceStandard)
                Capsule()
                    .fill(PocketColor.toolkit)
                    .frame(width: geometry.size.width * (configuration.fractionCompleted ?? 0))
            }
        }
        .frame(height: 6)
    }
}
