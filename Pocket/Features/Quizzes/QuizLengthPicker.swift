import SwiftUI

/// *Questions 10 · 15 · 20* (ADR 0378 D3): a round's length, its name beside its pills. The Puzzles list has it
/// over Start, and Edit puzzles in its bar (ADR 0380 D3). At the accessibility sizes it's its name over its
/// pills, and each screen moves it to the foot of its list, so the rows keep the screen: on the SE at AX5 the
/// list's whole bar took half the screen and broke *Questions* mid-word.
struct QuizLengthPicker: View {
    let length: Int
    /// A pill's identifier, by its length: the list's, or the sheet's, named apart from the list's, which a sheet
    /// keeps in the tree beneath it.
    var identifier: (Int) -> String = { UITestHooks.quizLength($0) }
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
            VStack(alignment: .leading, spacing: 8) { name; pills }
        } else {
            HStack(spacing: 12) { name; pills }
        }
    }
}
