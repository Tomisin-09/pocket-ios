import SwiftData
import SwiftUI

/// *Questions 10 · 15 · 20* (ADR 0378 D3): a round's length, its name beside its pills, and after them the stopwatch that times
/// the round (ADR 0435 D1). The Puzzles list has it over Start, and Edit puzzles in its bar (ADR 0380 D3). At the accessibility
/// sizes it's its name over its pills, and each screen moves it to the foot of its list, so the rows keep the screen: on the SE
/// at AX5 the list's whole bar took half the screen and broke *Questions* mid-word.
struct QuizLengthPicker: View {
    let length: Int
    /// A pill's identifier, by its length: the list's, or the sheet's, named apart from the list's, which a sheet
    /// keeps in the tree beneath it.
    var identifier: (Int) -> String = { UITestHooks.quizLength($0) }
    let timing: QuizTimingButton
    let choose: (Int) -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let name = Text(QuizCopy.questionsLabel)
            .font(.futura(.subheadline))
            .foregroundStyle(PocketColor.textSecondary)
            .accessibilityHidden(true)
        let pills = QuizSegments(options: QuizRound.lengths.map {
            QuizSegments<Int>.Option(value: $0, text: "\($0)", spoken: "\($0) questions")
        }, selection: length, monospaced: true, identifier: identifier, choose: choose)
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 8) { name; pills; timing }
        } else {
            HStack(spacing: 12) { name; pills; timing }
        }
    }
}

/// *Time the round* (ADR 0435 D1): a stopwatch that stays lit while it's on, as a length does. Greyed out where a puzzle picked
/// can't be timed, and it comes back as it was left. With the largest text it has its name beside it.
struct QuizTimingButton: View {
    let isOn: Bool
    /// Whether every puzzle picked can be timed.
    let isOffered: Bool
    var identifier = UITestHooks.quizTimeTheRound
    let turn: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    private var isLit: Bool { isOn && isOffered }

    var body: some View {
        Button {
            haptic(.light)
            turn()
        } label: {
            label
                .foregroundStyle(isLit ? PocketColor.toolkit : PocketColor.textSecondary)
                .frame(minWidth: 44, maxWidth: typeSize.isAccessibilitySize ? .infinity : nil, minHeight: 44)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isLit ? PocketColor.toolkitCircleWash : Color.clear)
                    .padding(4))
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(PocketColor.surfaceStandard))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plainInSheet)
        .disabled(!isOffered)
        .opacity(isOffered ? 1 : 0.4)
        .accessibilityLabel(QuizCopy.timeTheRound)
        .accessibilityValue(isLit ? "On" : "Off")
        .accessibilityAddTraits(.isToggle)
        .accessibilityHint(isOffered ? "" : QuizCopy.cantBeTimed)
        .accessibilityIdentifier(identifier)
    }

    @ViewBuilder private var label: some View {
        if typeSize.isAccessibilitySize {
            Label(QuizCopy.timeTheRound, systemImage: "stopwatch")
                .font(.futura(.subheadline, weight: .bold))
                .padding(12)
        } else {
            Image(systemName: "stopwatch").font(.system(size: 18, weight: .semibold))
        }
    }
}

/// Over Start while a round is timed (ADR 0435 D3): the quickest it's been, or, until there's one, what a miss adds. It has the
/// times itself, so it's right as soon as a round has set one. At the accessibility sizes each screen has it in its page instead,
/// as the lengths are, so only Start stays pinned.
struct QuizToBeatLine: View {
    let round: QuizTimedRound
    @Query private var times: [QuizBestTime]

    init(round: QuizTimedRound) {
        self.round = round
        _times = Query(filter: QuizTimeKeeper.ofItsPuzzles(round))
    }

    var body: some View {
        let quickest = QuizTimeKeeper.quickest(round, among: times)
        QuizLineOverStart(text: QuizCopy.toBeat(quickest), spoken: QuizCopy.spokenToBeat(quickest))
            .accessibilityIdentifier(UITestHooks.quizToBeat)
    }
}

struct QuizLineOverStart: View {
    let text: String
    let spoken: String

    var body: some View {
        Text(text)
            .font(.futura(.subheadline))
            .foregroundStyle(PocketColor.textSecondary)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
            .accessibilityLabel(spoken)
    }
}
