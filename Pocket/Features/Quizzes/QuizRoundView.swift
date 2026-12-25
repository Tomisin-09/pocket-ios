import SwiftUI

/// A round (ADR 0378 D3–D5): a question at a time under a bar that says how far through it is, then the end.
/// Closing it early keeps nothing and logs nothing (D10), like any stopped run. The guitar opens with the screen
/// and closes with it. *Full screen* turns the whole round on its side, so a neck has the phone's length (ADR
/// 0404 D7).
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

    @AppStorage(AppSettings.Key.quizFullScreen) private var isFullScreen = AppSettings.quizFullScreenDefault
    @State private var layout = WindowLayout.phone
    @Environment(\.dismiss) private var dismiss

    /// A phone on its side: what's asked and its answers go side by side (`QuizPage`).
    private var isShort: Bool { layout == .short }

    var body: some View {
        VStack(spacing: 0) {
            if model.progress.isOver {
                QuizEndView(model: model,
                            anotherRound: anotherRound.map { next in { model.restart(with: next()) } },
                            doneTitle: doneTitle, done: done ?? { dismiss() },
                            save: save.map { save in { save(); dismiss() } })
            } else {
                if !isShort { bar }
                page.id(model.progress.index)
            }
        }
        // On a short window the bar shares its row with the question.
        .overlay(alignment: .top) {
            if isShort, !model.progress.isOver { bar }
        }
        .environment(\.quizIsShort, isShort)
        // Past this a short window has no room left for the neck it was turned for. Upright the text grows all the way.
        .dynamicTypeSize(...(isShort ? .xxxLarge : .accessibility5))
        .background(PocketColor.background.ignoresSafeArea())
        .onWindowLayoutChange { layout = $0 }
        .heldSideways(isFullScreen && !OrientationLease.onPad)
        .task {
            await model.guitar.open()
            model.begin()
        }
        .onDisappear { model.guitar.close() }
        .onChange(of: model.guitar.heard) { _, heard in model.light(from: heard) }
    }

    private var bar: some View {
        QuizRoundBar(progress: model.progress, isAnswered: model.isAnswered,
                     isFullScreen: OrientationLease.onPad ? nil : $isFullScreen, close: { dismiss() })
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
            case .whichScale(let question): WhichScalePage(model: model, question: question, isBack: item.isBack)
            case .makeTheMode(let question): MakeTheModePage(model: model, question: question, isBack: item.isBack)
            case .finishTheScale(let question):
                FinishTheScalePage(model: model, question: question, isBack: item.isBack)
            case .numbersInAKey(let question): NumbersPage(model: model, question: question, isBack: item.isBack)
            case .fillTheGaps(let question): FillTheGapsPage(model: model, question: question, isBack: item.isBack)
            case .whichProgression(let question):
                WhichProgressionPage(model: model, question: question, isBack: item.isBack)
            }
        }
    }
}
