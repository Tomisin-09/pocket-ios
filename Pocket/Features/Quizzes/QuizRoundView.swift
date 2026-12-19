import SwiftUI

/// A round, full screen (ADR 0378 D3–D5): a question at a time under a bar that says how far through it is,
/// then the end. Closing it early keeps nothing and logs nothing (D10), like any stopped run. The guitar
/// opens with the screen and closes with it.
struct QuizRoundView: View {
    let model: QuizRoundModel
    /// The next round's questions, made from the list as it stands, or from a saved exercise. `nil` in a
    /// routine, where a block is one round and more reps are more rounds (ADR 0380 D5).
    let anotherRound: (() -> [QuizRound.Item])?
    /// *Save as exercise* at the end (ADR 0380 D2): closes the round, then the list opens New puzzles. `nil`
    /// where the round is already a saved exercise's.
    var save: (() -> Void)?
    /// What the end's Done says, and what it does where it isn't only closing: a saved exercise's goes on to its
    /// Done screen, and in a routine it's the block's Done or Finish (ADR 0380 D5).
    var doneTitle = QuizCopy.done
    var done: (() -> Void)?

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            if model.progress.isOver {
                QuizEndView(model: model,
                            anotherRound: anotherRound.map { next in { model.restart(with: next()) } },
                            doneTitle: doneTitle, done: done ?? { dismiss() },
                            save: save.map { save in { save(); dismiss() } })
            } else {
                bar
                GeometryReader { geometry in
                    ScrollView {
                        page.frame(minHeight: geometry.size.height)
                    }
                    .id(model.progress.index)
                }
            }
        }
        .background(PocketColor.background.ignoresSafeArea())
        .task {
            await model.guitar.open()
            model.begin()
        }
        .onDisappear { model.guitar.close() }
        .onChange(of: model.guitar.heard) { _, heard in model.light(from: heard) }
    }

    // MARK: - Where the round is

    private var bar: some View {
        HStack(spacing: 12) {
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(PocketColor.textPrimary)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(PocketColor.surfaceStandard))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(QuizCopy.endTheRound)
            .accessibilityIdentifier(UITestHooks.quizEndRound)
            ProgressView(value: through)
                .progressViewStyle(QuizProgressStyle())
                .accessibilityHidden(true)
            // One line at every size: the bar gives way, not the count (at AX5 on the SE it broke as *11 /*
            // over *20*).
            Text(QuizCopy.counter(model.progress.index, of: model.progress.items.count))
                .font(.pocketMono(.subheadline))
                .foregroundStyle(PocketColor.textSecondary)
                .lineLimit(1)
                .fixedSize()
                .frame(minWidth: 64, alignment: .trailing)
                .accessibilityLabel("Question \(model.progress.index + 1) of \(model.progress.items.count)")
                .accessibilityIdentifier(UITestHooks.quizCounter)
        }
        .padding(.horizontal, 12)
        .padding(.top, 12)
        .padding(.bottom, 6)
    }

    /// How much of the round is done: the questions answered, the one showing counted once it is.
    private var through: Double {
        let count = max(1, model.progress.items.count)
        return Double(model.progress.index + (model.isAnswered ? 1 : 0)) / Double(count)
    }

    // MARK: - The question

    @ViewBuilder private var page: some View {
        if let item = model.item {
            switch item.question {
            case .nameTheNote(let question): NameTheNotePage(model: model, question: question, isBack: item.isBack)
            case .findTheNote(let question): FindTheNotePage(model: model, question: question, isBack: item.isBack)
            case .twoNotes(let question): TwoNotesPage(model: model, question: question, isBack: item.isBack)
            case .triads(let question): TriadsPage(model: model, question: question, isBack: item.isBack)
            case .hearTheGap(let question): HearTheGapPage(model: model, question: question, isBack: item.isBack)
            case .chordTones(let question):
                ChordTonesPage(model: model, question: question, byEar: false, isBack: item.isBack)
            case .chordTonesByEar(let question):
                ChordTonesPage(model: model, question: question, byEar: true, isBack: item.isBack)
            case .whichChord(let question): WhichChordPage(model: model, question: question, isBack: item.isBack)
            case .numbersInAKey(let question): NumbersPage(model: model, question: question, isBack: item.isBack)
            case .fillTheGaps(let question): FillTheGapsPage(model: model, question: question, isBack: item.isBack)
            case .whichProgression(let question):
                WhichProgressionPage(model: model, question: question, isBack: item.isBack)
            }
        }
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
