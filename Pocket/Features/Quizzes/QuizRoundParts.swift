import SwiftUI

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
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity)
    }
}

/// *Tap a fret on the A string*, while a tap is the answer. A short window has the question's own line for it.
struct QuizHint: View {
    let text: String

    @Environment(\.quizIsShort) private var isShort

    var body: some View {
        if !isShort {
            Text(text)
                .font(.futura(.subheadline))
                .foregroundStyle(PocketColor.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: 52)
                .padding(.horizontal, 16)
                .padding(.bottom, 40)
                .accessibilityIdentifier(UITestHooks.quizHint)
        }
    }
}

/// While places are looked for on the neck: how many are found, and *Show the rest*. Find the note's every place
/// (ADR 0379 D4) and Finish the scale (ADR 0404 D6).
struct QuizFoundRow: View {
    let found: Int
    let total: Int
    let showTheRest: () -> Void

    @Environment(\.quizIsShort) private var isShort
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if isShort {
            // In the question's own row. With larger text the question needs that room, and the count goes.
            HStack(spacing: 14) {
                if typeSize <= .large { count.fixedSize() }
                button
            }
        } else {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) { count.frame(maxWidth: .infinity, alignment: .leading); button }
                VStack(alignment: .leading, spacing: 10) {
                    count.frame(maxWidth: .infinity, alignment: .leading)
                    button
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 28)
        }
    }

    private var count: some View {
        Text(QuizCopy.found(found, of: total))
            .font(.futura(.callout))
            .foregroundStyle(PocketColor.textSecondary)
            .accessibilityIdentifier(UITestHooks.quizFound)
    }

    private var button: some View {
        Button(action: showTheRest) {
            Text(QuizCopy.showTheRest)
                .font(.futura(.callout))
                .foregroundStyle(PocketColor.textPrimary)
                .padding(.horizontal, 16)
                .frame(minHeight: isShort ? 44 : 48)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(PocketColor.surfaceStandard))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .fixedSize()
        .accessibilityIdentifier(UITestHooks.quizShowTheRest)
    }
}

/// A full-width filled button: *Check*, and *Next* where nothing is answered. Outlined, it's the one beside a filled
/// one: *Try these 4*.
struct QuizWideButton: View {
    let title: String
    var isEnabled = true
    var isOutlined = false
    let action: () -> Void

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: 14, style: .continuous) }

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.futura(.headline))
                .multilineTextAlignment(.center)
                .foregroundStyle(ink)
                .padding(.horizontal, 8)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(shape.fill(fill))
                .overlay { if isOutlined { shape.strokeBorder(PocketColor.toolkit, lineWidth: 2) } }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
    }

    private var ink: Color {
        if isOutlined { return PocketColor.toolkit }
        return isEnabled ? PocketColor.background : PocketColor.textSecondary
    }

    private var fill: Color {
        if isOutlined { return .clear }
        return isEnabled ? PocketColor.toolkitCTA : PocketColor.surfaceStandard
    }
}
