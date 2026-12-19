import SwiftUI

/// What a question says above itself: its group in the Toolkit's colour, *From last round* on a missed
/// question that's back (ADR 0378 D5), the question, and a line under it where it has one.
struct QuizQuestionHeader: View {
    let quiz: Quiz
    let isBack: Bool
    let title: String
    var sub: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 8) {
                Text(QuizCopy.name(quiz.group))
                    .font(.futura(.footnote, weight: .bold))
                    .foregroundStyle(PocketColor.toolkit)
                if isBack {
                    Text(QuizCopy.fromLastRound)
                        .font(.futura(.caption))
                        .foregroundStyle(PocketColor.toolkit)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(PocketColor.toolkitCircleWash))
                        .accessibilityIdentifier(UITestHooks.quizFromLastRound)
                }
            }
            Text(title)
                .font(.futura(.title2, weight: .bold))
                .foregroundStyle(PocketColor.textPrimary)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier(UITestHooks.quizTitle)
            if let sub {
                Text(sub)
                    .font(.futura(.subheadline))
                    .foregroundStyle(PocketColor.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20)
        .padding(.top, 14)
    }
}

/// The name a question shows big above its neck: a triad's or a chord's.
struct QuizBigName: View {
    let name: String

    var body: some View {
        Text(name)
            .font(.futura(.largeTitle, weight: .bold))
            .foregroundStyle(PocketColor.textPrimary)
            .frame(maxWidth: .infinity)
            .padding(.top, 18)
    }
}

/// The big play button of a question that's a sound, and what it plays.
struct QuizPlayButton: View {
    let caption: String
    let spoken: String
    let action: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            Button(action: action) {
                Image(systemName: "play.fill")
                    .font(.system(size: 34))
                    .foregroundStyle(PocketColor.toolkit)
                    .frame(width: 96, height: 96)
                    .background(Circle().fill(PocketColor.toolkitCircleWash))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(spoken)
            .accessibilityIdentifier(UITestHooks.quizPlay)
            Text(caption)
                .font(.futura(.subheadline))
                .foregroundStyle(PocketColor.textSecondary)
                .multilineTextAlignment(.center)
                .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity)
    }
}

/// A question's page: what's asked at the top, and the answers at the foot, however tall the text grows.
struct QuizPage<Top: View, Bottom: View>: View {
    @ViewBuilder let top: () -> Top
    @ViewBuilder let bottom: () -> Bottom

    var body: some View {
        VStack(spacing: 0) {
            top()
            Spacer(minLength: 20)
            bottom()
        }
    }
}

/// *Tap a fret on the A string*, while a tap is the answer.
struct QuizHint: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.futura(.subheadline))
            .foregroundStyle(PocketColor.textSecondary)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: 52)
            .padding(.horizontal, 16)
            .padding(.bottom, 40)
            .accessibilityIdentifier(UITestHooks.quizHint)
    }
}

/// A full-width filled button: *Check*, and *Next* where nothing is answered.
struct QuizWideButton: View {
    let title: String
    var isEnabled = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.futura(.headline))
                .foregroundStyle(isEnabled ? PocketColor.background : PocketColor.textSecondary)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(isEnabled ? PocketColor.toolkitCTA : PocketColor.surfaceStandard))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
    }
}
