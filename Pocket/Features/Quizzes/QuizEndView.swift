import SwiftUI

/// A round's end (ADR 0378 D5): how many were right, once, and nowhere after; the questions missed, each to
/// hear again; that they come back sooner, as slow answers do where the player asked (ADR 0379 D3); and that
/// Red Moon keeps which were missed, not the score. In a routine a block is one round, so there's no other: Done,
/// alone, takes the wide button (ADR 0380 D5).
struct QuizEndView: View {
    let model: QuizRoundModel
    let anotherRound: (() -> Void)?
    /// *Try these 4*, beside *Another round*: only the questions missed. `nil` with none (ADR 0417 D5).
    var tryMissed: (() -> Void)?
    var doneTitle = QuizCopy.done
    let done: () -> Void
    /// *Save as exercise*, under *Another round* (ADR 0380 D2), on a round from the list only.
    var save: (() -> Void)?

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.quizIsShort) private var isShort

    private var progress: QuizRoundProgress { model.progress }

    var body: some View {
        if isShort { sideways } else { upright }
    }

    /// Full screen (ADR 0404 D7): the count and the buttons beside the questions missed, each side scrolling on its
    /// own, since pinned buttons would take half a phone's height there.
    private var sideways: some View {
        HStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    title
                    score
                    keepsMissedNotScore
                    buttons.padding(.top, 4)
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 12) { results }
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    private var title: some View {
        Text(QuizCopy.endTitle(model.askedQuizzes, settings: model.settings, on: model.instrument,
                               preference: model.spelling))
            .font(.futura(.subheadline))
            .foregroundStyle(PocketColor.textSecondary)
    }

    private var keepsMissedNotScore: some View {
        Text(QuizCopy.keepsMissedNotScore)
            .font(.futura(.subheadline))
            .foregroundStyle(PocketColor.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder private var results: some View {
        if progress.missed.isEmpty {
            Text(model.isRetry ? QuizCopy.noneMissedAgain : QuizCopy.noneMissed)
                .font(.futura(.callout))
                .foregroundStyle(PocketColor.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 8)
        } else {
            missed
        }
        if progress.slow > 0 {
            Text(QuizCopy.slowComeBack(progress.slow))
                .font(.futura(.subheadline))
                .foregroundStyle(PocketColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier(UITestHooks.quizSlowComeBack)
        }
    }

    private var upright: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                title
                score
                results
                keepsMissedNotScore
                // At the accessibility sizes the buttons follow the words, so the missed questions get the
                // screen: pinned, on the SE at AX5 they covered every row.
                if typeSize.isAccessibilitySize {
                    buttons
                        .padding(.top, 8)
                        .padding(.bottom, 12)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 28)
            .frame(maxWidth: .infinity, alignment: .leading)
            .readableWidth()
        }
        .safeAreaInset(edge: .bottom) {
            if !typeSize.isAccessibilitySize {
                buttons
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .padding(.bottom, 12)
                    .readableWidth()
                    .background(PocketColor.background)
            }
        }
    }

    private var score: some View {
        let shown = QuizCopy.score(right: progress.right, answered: progress.answered, asked: progress.items.count)
        return HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(shown.number)
                .font(.system(size: 64, weight: .bold, design: .monospaced))
                .foregroundStyle(PocketColor.textPrimary)
            Text(shown.words)
                .font(.futura(.title2))
                .foregroundStyle(PocketColor.textSecondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(UITestHooks.quizScore)
    }

    private var missed: some View {
        let questions = progress.missed
        return VStack(alignment: .leading, spacing: 8) {
            Text(QuizCopy.missedHeading)
                .font(.futura(.callout, weight: .bold))
                .foregroundStyle(PocketColor.textPrimary)
                .accessibilityAddTraits(.isHeader)
                .padding(.top, 8)
            ForEach(Array(questions.prefix(QuizCopy.missedShown).enumerated()), id: \.offset) { _, question in
                row(question)
            }
            if questions.count > QuizCopy.missedShown {
                Text(QuizCopy.andMore(questions.count - QuizCopy.missedShown))
                    .font(.futura(.subheadline))
                    .foregroundStyle(PocketColor.textSecondary)
            }
            Text(QuizCopy.comeBackSooner)
                .font(.futura(.subheadline))
                .foregroundStyle(PocketColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func row(_ question: QuizQuestion) -> some View {
        let words = QuizCopy.missed(question, preference: model.spelling)
        return HStack(spacing: 12) {
            Button { model.play(question.sound) } label: {
                Image(systemName: "play.fill")
                    .font(.system(size: 14))
                    .foregroundStyle(PocketColor.toolkit)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(PocketColor.toolkitCircleWash))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Hear \(words.name)")
            VStack(alignment: .leading, spacing: 1) {
                Text(words.name)
                    .font(.futura(.callout, weight: .bold))
                    .foregroundStyle(PocketColor.textPrimary)
                Text(words.detail)
                    .font(.futura(.footnote))
                    .foregroundStyle(PocketColor.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 6)
        .padding(.leading, 6)
        .padding(.trailing, 12)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(PocketColor.surfaceStandard))
        .accessibilityIdentifier(UITestHooks.quizMissedRow)
    }

    /// *Try these 4* beside *Another round*, and with the largest text under it, where they'd be too narrow to read.
    @ViewBuilder private func rounds(another: @escaping () -> Void) -> some View {
        let another = QuizWideButton(title: QuizCopy.anotherRound, action: another)
            .accessibilityIdentifier(UITestHooks.quizAnotherRound)
        if let tryMissed {
            let missed = QuizWideButton(title: QuizCopy.tryMissed(progress.missed.count), isOutlined: true,
                                        action: tryMissed)
                .accessibilityIdentifier(UITestHooks.quizTryMissed)
            if typeSize.isAccessibilitySize {
                another
                missed
            } else {
                HStack(spacing: 8) {
                    missed
                    another
                }
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            }
        } else {
            another
        }
    }

    private var buttons: some View {
        VStack(spacing: 8) {
            if let anotherRound {
                rounds(another: anotherRound)
            } else {
                QuizWideButton(title: doneTitle, action: done)
                    .accessibilityIdentifier(UITestHooks.quizDone)
            }
            if let save {
                Button(action: save) {
                    Label(QuizCopy.saveAsExercise, systemImage: "plus.square.on.square")
                        .font(.futura(.callout))
                        .foregroundStyle(PocketColor.toolkit)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier(UITestHooks.quizEndSave)
            }
            if anotherRound != nil {
                Button(action: done) {
                    Text(doneTitle)
                        .font(.futura(.callout))
                        .foregroundStyle(PocketColor.toolkit)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier(UITestHooks.quizDone)
            }
        }
    }
}
